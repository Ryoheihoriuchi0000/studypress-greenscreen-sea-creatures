import FirebaseFirestore
import Foundation

/// Plus for everybody who signs in with the same account, also with another Apple Account: the device that bought it writes the plan to entitlements/{uid},
/// the others read it there. The same fields and the same rules as in TimeSpinner. Without an account nothing leaves the device.
@MainActor
final class PlusCloud {
    static let shared = PlusCloud()
    struct Grant: Equatable, Sendable { let id: String, until: Date? }  // nil: bought once, for good

    weak var store: PlusStore?
    private var uid: String?
    private var listener: ListenerRegistration?
    private var turn = 0, seen = false, asked = false  // nothing is written before the first look at what is there; asked whether the account is still there
    private var sent: Set<String> = []  // a write that was refused is not tried again and again
    nonisolated private static let key = "plus.remote", last = "plus.last", gave = "plus.gave", back = "plus.back"
    /// A renewal is written only when the app is opened where Plus was bought: one more day for the others.
    nonisolated private static let grace: TimeInterval = 86400

    /// What the account says, as last seen; there from the first frame and without a connection.
    nonisolated private static var kept: (uid: String, on: Bool, id: String, until: Date?)? {
        guard let d = UserDefaults.standard.dictionary(forKey: key), let u = d["uid"] as? String, let on = d["on"] as? Bool, let id = d["id"] as? String else { return nil }
        return (u, on, id, d["until"] as? Date)
    }
    /// Plus from another device, while it counts. The date this device has written itself is not one of another device: a plan that was ended here ends on its day.
    nonisolated static var grant: Grant? {
        guard let k = kept, k.on, list(back)[k.uid] != k.id else { return nil }
        guard let until = k.until else { return Grant(id: k.id, until: nil) }
        if let own = UserDefaults.standard.object(forKey: last) as? Date, abs(own.timeIntervalSince(until)) < 2 { return nil }
        return until.addingTimeInterval(grace) > .now ? Grant(id: k.id, until: until) : nil
    }
    /// Account → plan. "plus.gave": bought on this device and written there; "plus.back": of these, the money was given back and the account does not know yet.
    nonisolated private static func list(_ key: String) -> [String: String] { UserDefaults.standard.dictionary(forKey: key) as? [String: String] ?? [:] }
    nonisolated private static func note(_ key: String, _ uid: String, _ id: String?) { var l = list(key); if l[uid] != id { l[uid] = id; UserDefaults.standard.set(l, forKey: key) } }
    /// The day Plus from another device ended.
    nonisolated static var ended: Date? { kept?.until?.addingTimeInterval(grace) }

    private func place(_ uid: String) -> DocumentReference { _ = Sync.shared; return Firestore.firestore().document("entitlements/\(uid)") }  // Sync sets Firestore up

    func start(uid: String) {
        listener?.remove(); turn += 1; seen = false; asked = false; sent = []
        if self.uid != uid, let k = Self.kept, k.uid != uid { UserDefaults.standard.removeObject(forKey: Self.key) }
        self.uid = uid
        let mine = turn
        // With the changes of the metadata: opened without a connection, "nothing is there" comes only as such a change once it is back.
        listener = place(uid).addSnapshotListener(includeMetadataChanges: true) { [weak self] s, _ in
            MainActor.assumeIsolated {
                guard let self, mine == self.turn else { return }
                guard let s else { self.listener = nil; return }  // looked at again when the app comes back
                guard !(s.metadata.isFromCache && !s.exists) else { return }  // without a connection nothing is known
                // There before and gone now: is the account being deleted on another device? Writing it again would leave it there for ever.
                if !s.exists, !self.asked, UserDefaults.standard.dictionary(forKey: Self.key)?["there"] as? Bool == true { self.seen = false; self.ask(mine); return }
                self.seen = true
                let d = s.data() ?? [:]
                var k: [String: Any] = ["uid": uid, "there": s.exists, "on": d["iosPurchased"] as? Bool ?? false, "id": d["iosProductId"] as? String ?? ""]
                if let t = d["iosUntil"] as? Timestamp { k["until"] = t.dateValue() }
                UserDefaults.standard.set(k, forKey: Self.key)
                // Taken back and heard by the server, also when the app was closed in between: from here on a purchase on another device counts again.
                if !s.metadata.hasPendingWrites, !s.metadata.isFromCache, let b = Self.list(Self.back)[uid], !(d["iosPurchased"] as? Bool == true && d["iosProductId"] as? String == b) { Self.heard(uid, b) }
                self.tell()
                Task { await self.store?.refresh() }
            }
        }
    }
    private func ask(_ mine: Int) {
        Task {
            try? await Task.sleep(for: .seconds(12))
            guard mine == turn else { return }
            let answer = await Sync.shared.gone()
            guard mine == turn, let uid else { return }
            switch answer {
            case true?: return  // signed out by it
            case false?: start(uid: uid); asked = true
            case nil: ask(mine)  // no connection: nothing is written before it is known
            }
        }
    }
    func back() { if let uid, listener == nil { start(uid: uid) } }
    /// Signed out, or the account is gone: what came from it ends here.
    func stop() {
        listener?.remove(); listener = nil; turn += 1; uid = nil; seen = false
        guard Self.kept != nil else { return }
        UserDefaults.standard.removeObject(forKey: Self.key)
        Task { await store?.refresh() }
    }

    /// What was bought here goes to the account; never in the place of something that lasts longer.
    func give(_ id: String, _ until: Date?) {
        if let until { UserDefaults.standard.set(until, forKey: Self.last) }
        for (u, i) in Self.list(Self.back) where i == id { Self.note(Self.back, u, nil) }  // bought again
        guard let uid, seen else { return }
        if let k = Self.kept, k.on, k.id == id { Self.note(Self.gave, uid, id) }
        if let k = Self.kept, k.on {
            guard let theirs = k.until, until == nil || until! > theirs.addingTimeInterval(2) else { return }
        }
        guard sent.insert("\(id) \(until?.timeIntervalSince1970 ?? 0)").inserted else { return }
        sent.remove("back " + id); Self.note(Self.gave, uid, id)
        place(uid).setData(["iosPurchased": true, "iosProductId": id, "iosUntil": until.map { Timestamp(date: $0) as Any } ?? FieldValue.delete()], merge: true)
    }
    /// What this device has written to an account: asked about at every look at the purchases, as the money can be given back while the app is closed or nobody is signed in.
    var given: Set<String> { Set(Self.list(Self.gave).values) }
    /// The money was given back. It counts here at once; the account hears it as soon as it can.
    func takeBack(_ id: String, _ until: Date?) {
        for (u, i) in Self.list(Self.gave) where i == id {
            // What is there lasts longer than what was given back here: it was bought on another device.
            if let until, let k = Self.kept, k.uid == u, k.on, let theirs = k.until, theirs > until.addingTimeInterval(2) { continue }
            Self.note(Self.back, u, id)
        }
        tell()
    }
    private static func heard(_ uid: String, _ id: String) { note(back, uid, nil); if list(gave)[uid] == id { note(gave, uid, nil) } }
    private func tell() {
        guard let uid, seen, let id = Self.list(Self.back)[uid] else { return }
        // Something else is there by now, or it is written but not sent yet.
        guard let k = Self.kept, k.on, k.id == id else { return }
        guard sent.insert("back " + id).inserted else { return }
        sent = ["back " + id]  // bought again before the app is closed: that is written too
        place(uid).setData(["iosPurchased": false], merge: true) { error in
            MainActor.assumeIsolated {
                guard error == nil, Self.list(Self.back)[uid] == id else { return }  // not when it was bought again in between
                Self.heard(uid, id)
            }
        }
    }
    func delete(uid: String) async -> Bool {
        listener?.remove(); listener = nil; turn += 1
        guard (try? await FB.run(timeout: 30, { self.place(uid).delete(completion: $0) })) != nil else { return false }
        return true
    }
}
