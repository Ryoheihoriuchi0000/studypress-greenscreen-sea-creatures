import Foundation
import UIKit
import FirebaseAuth
import FirebaseCore
import FirebaseFirestore

extension Tag: Syncable {}

extension SyncLedger {

    struct Stash: Codable {
        var events: [SpiderEvent]
        var tags: [Tag]
        var deletedEvents: [String: Double]
        var deletedTags: [String: Double]
    }

    private static func stashURL(_ uid: String) -> URL? {
        SharedStore.container?.appendingPathComponent("unsent-\(uid).json")
    }

    static func stash(uid: String, events: [SpiderEvent], tags: [Tag]) {
        let pe = pending(.events), pt = pending(.tags)
        let s = Stash(events: events.filter { pe.contains($0.id.uuidString) },
                      tags: tags.filter { pt.contains($0.id.uuidString) },
                      deletedEvents: tombstones(.events), deletedTags: tombstones(.tags))
        guard !s.events.isEmpty || !s.tags.isEmpty || !s.deletedEvents.isEmpty || !s.deletedTags.isEmpty,
              let url = stashURL(uid), let data = try? JSONEncoder().encode(s) else { return }
        try? data.write(to: url, options: .atomic)
    }

    static func takeStash(uid: String) -> Stash? {
        guard let url = stashURL(uid), let data = try? Data(contentsOf: url),
              let s = try? JSONDecoder().decode(Stash.self, from: data) else { return nil }
        try? FileManager.default.removeItem(at: url)
        return s
    }
}

enum SyncKick {
    @MainActor static func push() {
        guard AuthService.isConfigured else { return }
        SpiderSync.shared.syncFromForeground()
    }
}

@MainActor
final class SpiderSync {
    static let shared = SpiderSync()

    private let db: Firestore
    private weak var calendar: CalendarStore?
    private weak var tagStore: TagStore?
    private var uid: String?
    private var listeners: [ListenerRegistration] = []

    private var generation = 0

    private var ready = false

    private var flushing = false
    private var flushStartedAt: Date?

    private var flushAgain = false
    private var retryScheduled = false
    private var startedAt: Date?

    private var copiesDuringMerge: [SyncKind: Set<String>] = [:]

    private static let waitLimit: TimeInterval = 30

    private init() {
        let store = Firestore.firestore()
        let settings = store.settings
        settings.cacheSettings = MemoryCacheSettings()
        if AuthService.usesEmulator {

            settings.host = "localhost:8080"
            settings.isSSLEnabled = false
        }
        store.settings = settings
        db = store
    }

    func attach(calendar: CalendarStore, tags: TagStore) {
        self.calendar = calendar
        self.tagStore = tags
    }

    var isRunning: Bool { uid != nil }

    private func collection(_ uid: String, _ k: SyncKind) -> CollectionReference {
        db.collection("users").document(uid).collection(k.rawValue)
    }

    private struct Side<T: Syncable> {
        let kind: SyncKind
        let load: @MainActor () -> [T]
        let replace: @MainActor ([T]) -> Void
    }

    private var eventSide: Side<SpiderEvent> {
        Side(kind: .events, load: { [weak self] in self?.calendar?.events ?? [] },
             replace: { [weak self] in self?.calendar?.applySynced($0) })
    }

    private var tagSide: Side<Tag> {
        Side(kind: .tags, load: { [weak self] in self?.tagStore?.tags ?? [] },
             replace: { [weak self] in self?.tagStore?.applySynced($0) })
    }

    func start(uid: String) {
        stop()
        self.uid = uid
        generation &+= 1
        let gen = generation
        ready = false
        startedAt = Date()
        copiesDuringMerge = [:]

        let previous = SyncLedger.lastUid

        let isSwitch = previous != nil && previous != uid
        if let previous, isSwitch {
            SyncLedger.stash(uid: previous, events: calendar?.events ?? [], tags: tagStore?.tags ?? [])
            SyncLedger.clearAllPending()
            SyncLedger.clearAllTombstones()

            SharedStore.calendarRebuild = true
            calendar?.applySynced([])
            tagStore?.resetToSeed()
        } else if previous == nil {

            SyncLedger.markPending((calendar?.events ?? []).filter { $0.syncedAt == nil }.map(\.id.uuidString), .events)
            SyncLedger.markPending((tagStore?.tags ?? []).filter { $0.syncedAt == nil }.map(\.id.uuidString), .tags)
        }
        SyncLedger.lastUid = uid

        let restored = restoreStash(uid: uid)

        Task {
            await initialMerge(eventSide, uid: uid, gen: gen)
            await initialMerge(tagSide, uid: uid, gen: gen)
            guard gen == generation else {
                SyncClock.note("同期開始 途中で打ち切られた（世代が変わった）")
                return
            }

            if isSwitch {
                SyncLedger.clearAllPending()
                SyncLedger.markPending(restored.events, .events)
                SyncLedger.markPending(restored.tags, .tags)
                for (kind, ids) in copiesDuringMerge { SyncLedger.markPending(ids, kind) }
            }
            ready = true
            SyncClock.note("同期開始")

            if SyncProbe.takeKillUid() {
                SyncClock.note("試験 uid を空にした")
                self.uid = nil
                ready = false
                return
            }
            if !SyncProbe.noListen {
                startListener(eventSide, uid: uid, gen: gen)
                startListener(tagSide, uid: uid, gen: gen)
            }
            await flushPending()
        }
    }

    func stop() {
        listeners.forEach { $0.remove() }
        listeners = []
        uid = nil
        ready = false
        retryScheduled = false
        generation &+= 1
    }

    private func restoreStash(uid: String) -> (events: [String], tags: [String]) {
        guard let s = SyncLedger.takeStash(uid: uid) else { return ([], []) }
        func merge<T: Syncable>(_ saved: [T], into side: Side<T>) -> [String] {
            var list = side.load()
            for var item in saved {
                item.syncedAt = nil
                if let i = list.firstIndex(where: { $0.id == item.id }) {

                    if (list[i].modifiedAt ?? .distantPast) >= (item.modifiedAt ?? .distantPast) { continue }
                    list[i] = item
                } else {
                    list.append(item)
                }
            }
            side.replace(list)
            return saved.map(\.id.uuidString)
        }
        let e = merge(s.events, into: eventSide)
        let t = merge(s.tags, into: tagSide)
        SyncLedger.setTombstones(SyncLedger.tombstones(.events).merging(s.deletedEvents) { a, _ in a }, .events)
        SyncLedger.setTombstones(SyncLedger.tombstones(.tags).merging(s.deletedTags) { a, _ in a }, .tags)
        let ids = (e + Array(s.deletedEvents.keys), t + Array(s.deletedTags.keys))
        SyncLedger.markPending(ids.0, .events)
        SyncLedger.markPending(ids.1, .tags)
        return ids
    }

    func syncFromForeground() {

        if let user = Auth.auth().currentUser, !user.isAnonymous {
            let stalled = uid == nil || (!ready && Date().timeIntervalSince(startedAt ?? .distantPast) > 60)
            if stalled {
                SyncClock.note("前面 同期が止まっていたので始め直す")
                start(uid: user.uid)
                return
            }
        }
        guard uid != nil, ready else {
            SyncClock.note("前面 見送り（\(uid == nil ? "uid が空" : "最初の取り込みの前")）")
            return
        }
        Task { await flushPending() }
    }

    func pushOnBackground() {
        guard uid != nil, ready else { return }
        SyncClock.note("背面へ 送信待ち \(SyncLedger.pending(.events).count)件")
        let hold = BackgroundHold()
        hold.begin()
        Task {
            await flushPending()
            hold.end()
        }
    }

    private typealias Remote<T: Syncable> = SyncMerge.Remote<T>

    private func initialMerge<T: Syncable>(_ side: Side<T>, uid: String, gen: Int) async {
        let ref = collection(uid, side.kind)
        guard let snap: QuerySnapshot = try? await FB.value(timeout: Self.waitLimit, {
            ref.getDocuments(source: .server, completion: $0)
        }) else { return }
        guard gen == generation, !snap.metadata.isFromCache else { return }
        let remote: [Remote<T>] = snap.documents.compactMap { Self.decode($0.data()) }
        apply(remote, side, full: true, gen: gen)
    }

    private func startListener<T: Syncable>(_ side: Side<T>, uid: String, gen: Int) {

        var primed = false
        let reg = collection(uid, side.kind).addSnapshotListener { [weak self] snap, _ in
            guard let self, let snap, gen == self.generation else { return }
            if primed, !snap.metadata.hasPendingWrites, !snap.metadata.isFromCache {
                let recv = Date()
                for change in snap.documentChanges where change.type != .removed {
                    guard let t = (change.document.data()["modified"] as? NSNumber)?.doubleValue else { continue }
                    let edit = Date(timeIntervalSinceReferenceDate: t)
                    SyncClock.note(String(format: "受信 %@ 直した=%@ 直した→受信=%.1fs", String(change.document.documentID.prefix(8)),
                                          SyncClock.stamp(edit), recv.timeIntervalSince(edit)))
                }
            }
            primed = true

            let changed: [Remote<T>] = snap.documentChanges.filter { $0.type != .removed }
                .compactMap { Self.decode($0.document.data()) }
            let gone = snap.documentChanges.filter { $0.type == .removed }.map(\.document.documentID)
            self.apply(changed, side, full: false, gen: gen)
            self.applyRemoved(gone, side, gen: gen)
        }
        listeners.append(reg)
    }

    private func apply<T: Syncable>(_ remote: [Remote<T>], _ side: Side<T>, full: Bool, gen: Int) {
        guard gen == generation else { return }
        let before = SyncLedger.pending(side.kind)
        guard let merged = SyncMerge.apply(remote, to: side.load(), kind: side.kind, full: full, losers: .newerWins) else { return }
        side.replace(merged)

        let copies = SyncLedger.pending(side.kind).subtracting(before)
        guard !copies.isEmpty else { return }
        copiesDuringMerge[side.kind, default: []].formUnion(copies)
        if ready { Task { await flushPending() } }
    }

    private func applyRemoved<T: Syncable>(_ ids: [String], _ side: Side<T>, gen: Int) {
        guard gen == generation, !ids.isEmpty else { return }
        let gone = Set(ids)
        let local = side.load()
        let kept = local.filter { !gone.contains($0.id.uuidString) || $0.syncedAt == nil }
        guard kept.count != local.count else { return }
        side.replace(kept)
    }

    func flushPending() async {
        guard let uid, ready else {
            if !SyncLedger.pending(.events).isEmpty {
                SyncClock.note("送信 見送り（\(self.uid == nil ? "uid が空" : "最初の取り込みの前")）")
            }
            return
        }

        if SyncProbe.noSend { return }
        if flushing, let t = flushStartedAt, Date().timeIntervalSince(t) > 600 {
            SyncClock.note("送信 札が10分残っていたので外した")
            flushing = false
        }
        guard !flushing else {
            flushAgain = true
            SyncClock.note("送信 見送り（送信中の札が立っている）")
            return
        }
        flushing = true
        flushStartedAt = Date()
        defer { flushing = false }
        repeat {
            flushAgain = false
            await flushOnce(eventSide, uid: uid)
            await flushOnce(tagSide, uid: uid)
        } while flushAgain && ready && self.uid == uid

        let left = !SyncLedger.pending(.events).isEmpty || !SyncLedger.pending(.tags).isEmpty
        if left, !retryScheduled {
            retryScheduled = true
            let gen = generation
            Task { [weak self] in
                try? await Task.sleep(nanoseconds: 15_000_000_000)
                guard let self, gen == self.generation else { return }
                self.retryScheduled = false
                SyncClock.note("送信 送り直し")
                await self.flushPending()
            }
        }
    }

    private func flushOnce<T: Syncable>(_ side: Side<T>, uid: String) async {
        let gen = generation
        let queued = SyncLedger.pending(side.kind).sorted()
        if !queued.isEmpty { SyncClock.note("送信開始 \(side.kind.rawValue) \(queued.count)件") }
        for id in queued {
            guard gen == generation else { return }
            let ref = collection(uid, side.kind).document(id)

            let theirs: DocumentSnapshot
            do {
                theirs = try await FB.value(timeout: Self.waitLimit) { (done: @escaping @Sendable (DocumentSnapshot?, Error?) -> Void) in
                    ref.getDocument(source: .server, completion: done)
                }
            } catch { continue }
            guard gen == generation else { return }
            let remote: Remote<T>? = theirs.exists ? Self.decode(theirs.data() ?? [:]) : nil

            if let t = SyncLedger.tombstones(side.kind)[id] {
                let deletedAt = Date(timeIntervalSinceReferenceDate: t)
                if let remote, !remote.deleted, remote.modified > deletedAt {

                    SyncLedger.removeTombstone(id, side.kind)
                    SyncLedger.clearPending(id, side.kind)
                    apply([remote], side, full: false, gen: gen)
                    continue
                }
                do {
                    let body: [String: Any] = ["id": id, "modified": t, "deleted": true, "json": ""]
                    try await FB.run(timeout: Self.waitLimit) { ref.setData(body, merge: true, completion: $0) }
                    SyncLedger.removeTombstone(id, side.kind)
                    SyncLedger.clearPending(id, side.kind)
                } catch {}
                continue
            }

            guard let item = side.load().first(where: { $0.id.uuidString == id }) else {
                SyncLedger.clearPending(id, side.kind)
                continue
            }
            let mine = item.modifiedAt ?? Self.zero
            if let remote, remote.modified > mine {

                apply([remote], side, full: false, gen: gen)
                continue
            }
            let body = Self.encode(item)
            guard !body.isEmpty else { continue }
            do {
                try await FB.run(timeout: Self.waitLimit) { done in

                    if SyncProbe.takeHang() {
                        SyncClock.note("送信 わざと返事を止めた")
                        return
                    }
                    ref.setData(body, merge: true, completion: done)
                }
                SyncClock.note(String(format: "送信 %@ 直した=%@ 直した→書けた=%.1fs", String(id.prefix(8)),
                                      SyncClock.stamp(mine), Date().timeIntervalSince(mine)))
            } catch {
                SyncClock.note("送信 \(id.prefix(8)) 失敗 \(error.localizedDescription)")
                continue
            }
            guard gen == generation else { return }

            var list = side.load()
            if let i = list.firstIndex(where: { $0.id.uuidString == id }) {
                if list[i].modifiedAt == item.modifiedAt { SyncLedger.clearPending(id, side.kind) }
                if list[i].syncedAt != mine {
                    list[i].syncedAt = mine
                    side.replace(list)
                }
            }
        }
    }

    func deleteAllUserData(uid: String) async -> Bool {
        for k in SyncKind.allCases {
            let ref = collection(uid, k)
            guard let snap: QuerySnapshot = try? await FB.value(timeout: Self.waitLimit, {
                ref.getDocuments(source: .server, completion: $0)
            }) else { return false }
            for doc in snap.documents {
                let r = doc.reference
                do { try await FB.run(timeout: Self.waitLimit) { r.delete(completion: $0) } } catch { return false }
            }
        }
        return true
    }

    func forgetCloud() {
        if let calendar {
            calendar.applySynced(calendar.events.map { var e = $0; e.syncedAt = nil; return e })
            SyncLedger.markPending(calendar.events.map(\.id.uuidString), .events)
        }
        if let tagStore {
            tagStore.applySynced(tagStore.tags.map { var t = $0; t.syncedAt = nil; return t })
            SyncLedger.markPending(tagStore.tags.map(\.id.uuidString), .tags)
        }
        SyncLedger.clearAllTombstones()
    }

    private static let zero = SyncMerge.zero

    private static func encode<T: Syncable>(_ item: T) -> [String: Any] {
        var clean = item
        clean.syncedAt = nil
        guard let data = try? JSONEncoder().encode(clean), let json = String(data: data, encoding: .utf8) else { return [:] }
        return ["id": item.id.uuidString,
                "modified": (item.modifiedAt ?? zero).timeIntervalSinceReferenceDate,
                "deleted": false,
                "json": json]
    }

    private static func decode<T: Syncable>(_ dict: [String: Any]) -> Remote<T>? { SyncMerge.decode(dict) }
}

enum SyncProbe {
    nonisolated(unsafe) private static var hangUsed = false
    nonisolated(unsafe) private static var killUsed = false

    static func takeHang() -> Bool {
        #if DEBUG
        guard !hangUsed, UserDefaults.standard.bool(forKey: "SpiderSyncProbeHang") else { return false }
        hangUsed = true
        return true
        #else
        return false
        #endif
    }

    static func takeKillUid() -> Bool {
        #if DEBUG
        guard !killUsed, UserDefaults.standard.bool(forKey: "SpiderSyncProbeKillUid") else { return false }
        killUsed = true
        return true
        #else
        return false
        #endif
    }

    static var noSend: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "SpiderSyncProbeNoSend")
        #else
        false
        #endif
    }

    static var noListen: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "SpiderSyncProbeNoListen")
        #else
        false
        #endif
    }
}

enum FB {
    static func run(timeout: TimeInterval? = nil,
                    _ work: (@escaping @Sendable (Error?) -> Void) -> Void) async throws {
        let once = Once()
        try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
            if let timeout {
                DispatchQueue.global().asyncAfter(deadline: .now() + timeout) {
                    if once.take() { c.resume(throwing: Failure.timedOut) }
                }
            }
            work { error in
                guard once.take() else { return }
                if let error { c.resume(throwing: error) } else { c.resume() }
            }
        }
    }

    static func value<T>(timeout: TimeInterval? = nil,
                         _ work: (@escaping @Sendable (T?, Error?) -> Void) -> Void) async throws -> T {
        let once = Once()
        return try await withCheckedThrowingContinuation { (c: CheckedContinuation<T, Error>) in
            if let timeout {
                DispatchQueue.global().asyncAfter(deadline: .now() + timeout) {
                    if once.take() { c.resume(throwing: Failure.timedOut) }
                }
            }
            work { value, error in
                guard once.take() else { return }
                if let value { c.resume(returning: value) } else { c.resume(throwing: error ?? Failure.empty) }
            }
        }
    }

    enum Failure: Error { case empty, timedOut }

    private final class Once: @unchecked Sendable {
        private let lock = NSLock()
        private var used = false
        func take() -> Bool {
            lock.lock(); defer { lock.unlock() }
            if used { return false }
            used = true
            return true
        }
    }
}

@MainActor
final class BackgroundHold {
    private var id: UIBackgroundTaskIdentifier = .invalid

    func begin() {
        id = UIApplication.shared.beginBackgroundTask(withName: "spider.push") { [weak self] in
            self?.end()
        }
    }

    func end() {
        guard id != .invalid else { return }
        UIApplication.shared.endBackgroundTask(id)
        id = .invalid
    }
}
