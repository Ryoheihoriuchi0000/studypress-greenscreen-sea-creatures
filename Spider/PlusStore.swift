import Combine
import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
import StoreKit
import SwiftUI
import UIKit

@MainActor
final class PlusStore: ObservableObject {
    static let shared = PlusStore()

    nonisolated static let monthlyID = PlusEntitlement.monthlyID
    nonisolated static let yearlyID = PlusEntitlement.yearlyID
    nonisolated static let lifetimeID = PlusEntitlement.lifetimeID
    static var allIDs: [String] { PlusEntitlement.allIDs }

    private static let offlineGraceDays: Double = 30

    private static let paidGraceDays: Double = 3
    private static let everKey = "plus.everPurchased"
    private static let lastKey = "plus.lastEntitled"

    private static let lastExpiryKey = "plus.lastExpiry"
    private static let lastTrialKey = "plus.lastTrial"
    private static let lastLifetimeKey = "plus.lastLifetime"

    private static let lastProductKey = "plus.lastProduct"

    @Published var products: [Product] = []

    @Published private(set) var storefrontJP = false
    @Published private(set) var isFull: Bool = SharedStore.plusEffective
    @Published var purchasing = false { didSet { updateLockClock() } }
    @Published var lastError: String?
    @Published var lastNotice: String?
    @Published private(set) var activePlan: ActivePlan?

    @Published private(set) var trialPeriod: String?

    @Published private(set) var isTrial: Bool = PlusTrial.activeAtLaunch
    @Published private(set) var trialEnd: Date? = PlusTrial.activeAtLaunch ? PlusTrial.until : nil
    private var trialClock: Task<Void, Never>?
    private var trialClockEnd: Date?

    struct ActivePlan {
        let productID: String
        let isLifetime: Bool
        let expiry: Date?
    }

    private var updates: Task<Void, Never>?

    private var refreshGen = 0
    @Published var restoring = false { didSet { updateLockClock() } }

    private static let lockLimit: TimeInterval = 30
    private static let lockCap: TimeInterval = 120

    @Published private(set) var lockExpired = false
    private var lockClock: Task<Void, Never>?

    private func updateLockClock() {
        guard purchasing || restoring else {
            lockClock?.cancel()
            lockClock = nil
            lockExpired = false
            return
        }
        guard lockClock == nil else { return }
        var limit = Self.lockLimit
        var cap = Self.lockCap
        #if DEBUG

        if let test = UserDefaults.standard.object(forKey: "SpiderTestLockLimit") as? String, let value = TimeInterval(test) { limit = value }
        if let test = UserDefaults.standard.object(forKey: "SpiderTestLockCap") as? String, let value = TimeInterval(test) { cap = value }
        #endif
        lockClock = Task { [weak self, limit, cap] in
            var active: TimeInterval = 0
            var total: TimeInterval = 0
            while active < limit, total < cap {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { return }
                let state = UIApplication.shared.applicationState
                if state == .active { active += 1 }
                if state != .background { total += 1 }
            }
            self?.lockExpired = true
        }
    }

    private static let overrideKey = "spider.ownerPlusOverride"

    @Published var ownerOverride: Bool? = SharedStore.appDefaults.object(forKey: "spider.ownerPlusOverride") as? Bool {
        didSet {
            if let ownerOverride {
                SharedStore.appDefaults.set(ownerOverride, forKey: Self.overrideKey)
            } else {
                SharedStore.appDefaults.removeObject(forKey: Self.overrideKey)
            }
            applyOwnerOverride()
        }
    }

    var ownerOverrideAllowed: Bool {
        #if DEBUG

        if !UserDefaults.standard.bool(forKey: "SpiderReleaseAdminGate") { return true }
        #endif
        return AdminStatus.shared.isAdmin
    }

    private var ownerOverridePending: Bool {
        guard ownerOverride != nil else { return false }
        #if DEBUG
        if !UserDefaults.standard.bool(forKey: "SpiderReleaseAdminGate") { return false }
        #endif
        return AuthService.isConfigured && !AdminStatus.shared.decided
    }

    func applyOwnerOverride() {
        if let o = ownerOverride, ownerOverrideAllowed, o != isFull {
            SharedStore.plusOverridden = true
            SharedStore.plusUntil = nil
            SharedStore.plusEffective = o
            isFull = o
            SharedStore.reloadWidgets()
        }
        Task { await refreshEntitlements() }
    }

    nonisolated static func decideDisplayLegacy() {
        let d = SharedStore.defaults
        #if DEBUG

        if UserDefaults.standard.bool(forKey: "SpiderSeedPaidInstall") {
            d.set(false, forKey: SharedStore.Key.displayLegacy)
            SharedStore.appDefaults.set("1.4.3", forKey: "update.notice.lastVersion")
            SharedStore.appDefaults.removeObject(forKey: "update.notice.seen")
        }
        #endif

        if !SharedStore.displayIsPaid, d.object(forKey: SharedStore.Key.displayLegacy) as? Bool == false,
           let last = SharedStore.appDefaults.string(forKey: "update.notice.lastVersion"), !last.isEmpty,
           last.compare("1.4.4", options: .numeric) == .orderedAscending {
            d.set(true, forKey: SharedStore.Key.displayLegacy)
            SharedStore.appDefaults.set(true, forKey: UpdateNotice.unlockKey)
            return
        }
        guard d.object(forKey: SharedStore.Key.displayLegacy) == nil else { return }
        let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        if let last = SharedStore.appDefaults.string(forKey: "update.notice.lastVersion"), !last.isEmpty, last != current {
            d.set(true, forKey: SharedStore.Key.displayLegacy)
            return
        }
        Task.detached {
            guard let result = try? await AppTransaction.shared, case .verified(let t) = result,
                  let build = Int(t.originalAppVersion) else { return }
            SharedStore.defaults.set(build < SharedStore.displayPaidFromBuild, forKey: SharedStore.Key.displayLegacy)
            SharedStore.reloadWidgets()
        }
    }

    private init() {
        Self.launchUptime = ProcessInfo.processInfo.systemUptime
        updates = Task.detached { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let txn) = result { await txn.finish() }
                await self?.refreshEntitlements()
            }
        }
        Task { await refreshEntitlements() }
    }

    func product(_ id: String) -> Product? { products.first { $0.id == id } }

    @discardableResult
    func load() async -> Bool {
        var country = await Storefront.current?.countryCode
        #if DEBUG

        if let code = UserDefaults.standard.string(forKey: "SpiderStorefront") { country = code }
        if UserDefaults.standard.bool(forKey: "SpiderNoProducts") {
            storefrontJP = country == "JPN"
            return false
        }
        #endif
        storefrontJP = country == "JPN"
        guard let ps = try? await Product.products(for: Self.allIDs), !ps.isEmpty else {
            await refreshTrialEligibility()
            return false
        }
        products = ps.sorted { $0.price < $1.price }
        await refreshTrialEligibility()
        return true
    }

    func refreshTrialEligibility() async {
        guard let sub = product(Self.yearlyID)?.subscription,
              let offer = sub.introductoryOffer,
              offer.paymentMode == .freeTrial,
              await sub.isEligibleForIntroOffer else {
            trialPeriod = nil
            return
        }
        trialPeriod = Self.periodText(offer.period)
    }

    static func periodText(_ p: Product.SubscriptionPeriod) -> String {
        let n = p.value
        switch p.unit {
        case .day: return String(localized: "\(n) days", bundle: .localized)
        case .week: return String(localized: "\(n) weeks", bundle: .localized)
        case .month: return String(localized: "\(n) months", bundle: .localized)
        case .year: return String(localized: "\(n) years", bundle: .localized)
        @unknown default: return ""
        }
    }

    func purchase(_ product: Product) async {
        purchasing = true
        defer { purchasing = false }
        lastError = nil
        lastNotice = nil
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let txn):
                    await txn.finish()
                    await refreshEntitlements()
                case .unverified(let txn, _):
                    await txn.finish()
                    lastError = String(localized: "Couldn’t verify the purchase. Please try again later.", bundle: .localized)
                }
            case .userCancelled:
                break
            case .pending:
                lastNotice = String(localized: "Waiting for approval. Plus unlocks automatically once approved.", bundle: .localized)
            @unknown default:
                lastError = String(localized: "The purchase couldn’t be completed.", bundle: .localized)
            }
        } catch {

            lastError = String(localized: "The purchase couldn’t be completed.", bundle: .localized)
        }
    }

    func restore() async {
        restoring = true
        defer { restoring = false }
        lastError = nil
        lastNotice = nil
        do {
            try await AppStore.sync()
        } catch StoreKitError.userCancelled {
            return
        } catch {
            lastError = String(localized: "Couldn’t restore purchases. Check your connection and try again.", bundle: .localized)
            return
        }
        await refreshEntitlements()

        if !isFull || isTrial {
            lastNotice = String(localized: "No purchases were found for this Apple Account.", bundle: .localized)
        }
    }

    func refreshEntitlements() async {
        refreshGen &+= 1
        let gen = refreshGen
        let fetchOK = await load()

        guard gen == refreshGen else { return }
        let found = await PlusEntitlement.current()
        guard gen == refreshGen else { return }
        let defaults = SharedStore.appDefaults
        let now = Date().timeIntervalSince1970
        var full = found != nil
        var until = found?.until

        var keep = false
        if found == nil, fetchOK, let last = defaults.string(forKey: Self.lastProductKey) {
            let revoked = await PlusEntitlement.revoked(last)
            guard gen == refreshGen else { return }
            keep = PlusRule.keepWhenMissing(storedPlus: SharedStore.storedPlus && !SharedStore.plusViaRemote, storedUntil: SharedStore.plusUntil,
                                            overridden: SharedStore.plusOverridden, revoked: revoked, now: Date())

            if revoked { PlusCloud.revoke(productID: last) }
        }

        if let found { PlusCloud.push(productID: found.productID, expiry: found.expiry) }
        if let found {
            defaults.set(true, forKey: Self.everKey)
            defaults.set(now, forKey: Self.lastKey)
            defaults.set(found.productID, forKey: Self.lastProductKey)
            if let expiry = found.expiry { defaults.set(expiry.timeIntervalSince1970, forKey: Self.lastExpiryKey) } else { defaults.removeObject(forKey: Self.lastExpiryKey) }
            defaults.set(found.isTrial, forKey: Self.lastTrialKey)
            defaults.set(found.isLifetime, forKey: Self.lastLifetimeKey)
        } else if !fetchOK, defaults.bool(forKey: Self.everKey) {

            if defaults.bool(forKey: Self.lastLifetimeKey) {
                full = true
                until = nil
            } else {
                let last = defaults.double(forKey: Self.lastKey)
                var end = last + Self.offlineGraceDays * 86_400
                if let expiry = defaults.object(forKey: Self.lastExpiryKey) as? Double {
                    end = min(end, expiry + (defaults.bool(forKey: Self.lastTrialKey) ? 0 : Self.paidGraceDays * 86_400))
                }
                full = now < end
                until = Date(timeIntervalSince1970: end)
            }
        } else if keep {
            full = true
            until = SharedStore.plusUntil
        }

        var viaRemote = false
        let ownExpiry = (defaults.object(forKey: Self.lastExpiryKey) as? Double).map { Date(timeIntervalSince1970: $0) }
        if let grant = PlusRule.remote(PlusCloud.entries(), ownPlatform: "ios", ownExpiry: ownExpiry, now: Date()) {
            if !full {
                full = true
                until = grant.until
                viaRemote = true
            } else if let mine = until, grant.until.map({ $0 > mine }) ?? true {
                until = grant.until
                viaRemote = true
            }
        }

        if PaidLaunch.granted {
            full = true
            until = nil
            viaRemote = false
        }

        if !full, let trialUntil = PlusTrial.until, trialUntil.timeIntervalSince1970 > now {
            full = true
            until = trialUntil
        }
        let viaTrial = found == nil && !viaRemote && full && (until.map { PlusTrial.isTrialEnd($0) } ?? false)
        #if DEBUG
        if defaults.object(forKey: "SpiderPlus") != nil { full = defaults.bool(forKey: "SpiderPlus"); until = nil }
        #endif
        if ownerOverridePending {

            Self.trace("書かない（自分用の上書きあり・管理者かどうかがまだ）判定は full=\(full)")
            return
        }
        let overridden = ownerOverride != nil && ownerOverrideAllowed
        if let o = ownerOverride, ownerOverrideAllowed { full = o; until = nil }
        activePlan = found.map { ActivePlan(productID: $0.productID, isLifetime: $0.isLifetime, expiry: $0.expiry) }
        let changed = full != isFull || SharedStore.storedPlus != full || SharedStore.plusUntil != until
            || SharedStore.plusOverridden != overridden
        SharedStore.plusOverridden = overridden
        SharedStore.plusViaRemote = full && viaRemote && !overridden
        SharedStore.plusUntil = full ? until : nil
        Self.trace("書いた full=\(full) keep=\(keep) overridden=\(overridden) changed=\(changed)")
        if changed {

            SharedStore.plusEffective = full
            isFull = full
            SharedStore.reloadWidgets()
        }

        let trialNow = viaTrial && full && !overridden
        if trialNow != isTrial { isTrial = trialNow }
        let end = trialNow ? until : nil
        if end != trialEnd { trialEnd = end }
        scheduleTrialEnd(end)
    }

    private func scheduleTrialEnd(_ end: Date?) {
        guard let end else {
            trialClock?.cancel()
            trialClock = nil
            trialClockEnd = nil
            return
        }
        if trialClock != nil, trialClockEnd == end { return }
        trialClock?.cancel()
        trialClockEnd = end
        trialClock = Task { [weak self] in
            while !Task.isCancelled, end.timeIntervalSinceNow > -1 {
                try? await Task.sleep(for: .seconds(max(1, end.timeIntervalSinceNow + 1)))
            }
            guard !Task.isCancelled, let self else { return }

            self.trialClock = nil
            self.trialClockEnd = nil
            await self.refreshEntitlements()
        }
    }

    func startTrial(days: Int) {
        guard PlusTrial.start(days: days) else { return }
        Task { await refreshEntitlements() }
    }

    static func trace(_ text: String) {
        #if DEBUG
        print(String(format: "PLUSTRACE %.3f ", ProcessInfo.processInfo.systemUptime - launchUptime) + text)
        #endif
    }
    static var launchUptime: TimeInterval = 0
}

@MainActor
enum PaidLaunch {
    private static let grantedKey = "paidLaunch.granted"
    private static let uidKey = "paidLaunch.uid"

    private static let noneKey = "paidLaunch.none"
    private static var busy = false

    static var granted: Bool {
        #if DEBUG

        if UserDefaults.standard.bool(forKey: "SpiderPaidLaunch") { return true }
        #endif
        return SharedStore.appDefaults.bool(forKey: grantedKey)
    }

    static func claim() async {
        guard !busy, !SharedStore.isUITest, AuthService.isConfigured, FirebaseApp.app() != nil,
              let user = Auth.auth().currentUser else { return }
        let d = SharedStore.appDefaults

        if d.bool(forKey: grantedKey) ? d.string(forKey: uidKey) == user.uid : d.bool(forKey: noneKey) { return }
        busy = true
        defer { busy = false }
        guard let result = try? await AppTransaction.shared,
              result.unsafePayloadValue.environment == .production,
              let token = try? await user.getIDToken(),
              let url = URL(string: "https://example.com/claimPaidLaunch") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["jws": result.jwsRepresentation])

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let granted = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["granted"] as? Bool else { return }
        if granted {
            d.set(true, forKey: grantedKey)
            d.set(user.uid, forKey: uidKey)
            await PlusStore.shared.refreshEntitlements()
        } else if Date().timeIntervalSince(result.unsafePayloadValue.originalPurchaseDate) > 2 * 86_400 {
            d.set(true, forKey: noneKey)
        }
    }
}

@MainActor
enum PlusCloud {
    private struct Cache: Codable {
        let uid: String
        let entries: [PlusRemoteEntry]
    }

    private static let cacheKey = "plus.remote"
    private static var listener: ListenerRegistration?

    private static var sent: Set<String> = []

    private static var uid: String? {
        guard AuthService.isConfigured, FirebaseApp.app() != nil, let user = Auth.auth().currentUser, !user.isAnonymous else { return nil }
        return user.uid
    }

    private static func document(_ uid: String) -> DocumentReference {

        _ = SpiderSync.shared
        return Firestore.firestore().document("entitlements/\(uid)")
    }

    private static func cached(_ uid: String) -> [PlusRemoteEntry] {
        guard let data = SharedStore.appDefaults.data(forKey: cacheKey),
              let cache = try? JSONDecoder().decode(Cache.self, from: data), cache.uid == uid else { return [] }
        return cache.entries
    }

    static func entries() -> [PlusRemoteEntry] {
        #if DEBUG

        if let raw = UserDefaults.standard.string(forKey: "SpiderRemote") {
            return raw.split(separator: ",").compactMap { item in
                let p = item.split(separator: ":").map(String.init)
                guard p.count == 2 else { return nil }
                return PlusRemoteEntry(platform: p[0], purchased: true,
                                       until: Double(p[1]).map { Date().addingTimeInterval($0) }, productID: "test")
            }
        }
        #endif
        guard let uid else { return [] }
        return cached(uid)
    }

    static func start(uid: String?) {
        listener?.remove()
        listener = nil
        if let uid, AuthService.isConfigured, FirebaseApp.app() != nil {
            listener = document(uid).addSnapshotListener { snapshot, _ in

                guard let snapshot, !(snapshot.metadata.isFromCache && !snapshot.exists) else { return }
                let entries = parse(snapshot.data() ?? [:])
                Task { @MainActor in
                    guard entries != cached(uid), let data = try? JSONEncoder().encode(Cache(uid: uid, entries: entries)) else { return }
                    SharedStore.appDefaults.set(data, forKey: cacheKey)
                    await PlusStore.shared.refreshEntitlements()
                }
            }
        }
        Task { await PlusStore.shared.refreshEntitlements() }
    }

    nonisolated private static func parse(_ data: [String: Any]) -> [PlusRemoteEntry] {
        ["ios", "android", "web"].compactMap { p in
            guard let purchased = data["\(p)Purchased"] as? Bool else { return nil }
            return PlusRemoteEntry(platform: p, purchased: purchased,
                                   until: (data["\(p)Until"] as? Timestamp)?.dateValue(),
                                   productID: (data[p == "web" ? "webPlan" : "\(p)ProductId"]) as? String)
        }
    }

    static func push(productID: String, expiry: Date?) {
        guard let uid else { return }

        if expiry != nil, PaidLaunch.granted { return }
        if let mine = cached(uid).first(where: { $0.platform == "ios" }), mine.purchased, mine.productID == productID,
           abs((mine.until?.timeIntervalSince1970 ?? 0) - (expiry?.timeIntervalSince1970 ?? 0)) < 2 { return }
        let signature = "\(uid)|\(productID)|\(Int(expiry?.timeIntervalSince1970 ?? 0))"
        guard sent.insert(signature).inserted else { return }
        var data: [String: Any] = ["iosPurchased": true, "iosProductId": productID]
        data["iosUntil"] = expiry.map { Timestamp(date: $0) as Any } ?? FieldValue.delete()

        document(uid).setData(data, merge: true)
    }

    static func revoke(productID: String) {
        guard let uid, let mine = cached(uid).first(where: { $0.platform == "ios" }), mine.purchased, mine.productID == productID,
              sent.insert("\(uid)|revoke|\(productID)").inserted else { return }
        document(uid).setData(["iosPurchased": false], merge: true)
    }

    static func delete(uid: String) async {
        listener?.remove()
        listener = nil
        SharedStore.appDefaults.removeObject(forKey: cacheKey)
        guard AuthService.isConfigured else { return }
        var data: [String: Any] = [:]
        for p in ["ios", "android"] {
            for field in ["Purchased", "Until", "ProductId"] { data[p + field] = FieldValue.delete() }
        }
        let ref = document(uid)
        let fields = data
        try? await FB.run(timeout: 15) { ref.updateData(fields, completion: $0) }
    }
}

enum PlusTrial {

    static let defaultDays = 0
    private static let remoteDaysKey = "trial.remoteDays"

    static func clampDays(_ value: Int?) -> Int {
        guard let value, (0...365).contains(value) else { return defaultDays }
        return value
    }

    static var days: Int {
        #if DEBUG

        if UserDefaults.standard.object(forKey: "SpiderDebugTrialDays") != nil {
            return clampDays(UserDefaults.standard.integer(forKey: "SpiderDebugTrialDays"))
        }
        #endif
        return clampDays(local.object(forKey: remoteDaysKey) as? Int)
    }

    @MainActor
    static func refreshRemoteDays() {
        guard AuthService.isConfigured else { return }
        Task {
            guard let snap = try? await Firestore.firestore().document("config/trial").getDocument(source: .server) else { return }
            local.set(clampDays((snap.get("days") as? NSNumber)?.intValue), forKey: remoteDaysKey)
        }
    }

    private static let usedKey = "trial.used"
    private static let untilKey = "trial.until"

    private static let offeredKey = "trial.offered"
    private static let offerPendingKey = "trial.offerPending"

    private static let audienceKey = "trial.audience"
    private static let seededKey = "defaults.seeded"

    private static let endShownKey = "trial.endShown"

    private static var group: UserDefaults { SharedStore.defaults }
    private static var local: UserDefaults { SharedStore.appDefaults }

    static var used: Bool { group.bool(forKey: usedKey) }
    static var until: Date? { group.object(forKey: untilKey) as? Date }
    static var offered: Bool { local.bool(forKey: offeredKey) }
    static var offerPending: Bool { local.bool(forKey: offerPendingKey) }
    static var isNewUser: Bool { local.string(forKey: audienceKey) == "new" }

    static func endDue(used: Bool, until: Date?, shown: Bool, now: Date) -> Bool {
        guard used, !shown, let until else { return false }
        return until <= now
    }
    static var endNoticeDue: Bool { endDue(used: used, until: until, shown: local.bool(forKey: endShownKey), now: Date()) }
    static func markEndShown() { local.set(true, forKey: endShownKey) }

    static func isTrialEnd(_ date: Date) -> Bool {
        guard let until else { return false }
        return abs(date.timeIntervalSince(until)) < 1
    }

    static var activeAtLaunch: Bool {
        guard let until, until > Date(), SharedStore.storedPlus, let stored = SharedStore.plusUntil else { return false }
        return abs(stored.timeIntervalSince(until)) < 1
    }

    static func daysLeft(until end: Date, now: Date = Date()) -> Int {
        max(1, Int((end.timeIntervalSince(now) / 86_400).rounded(.up)))
    }

    static func decideAudience() {
        guard local.string(forKey: audienceKey) == nil else { return }
        #if DEBUG

        if SharedStore.isUITest, ProcessInfo.processInfo.environment["SPIDER_UITEST_TRIAL"] != "1" { return }
        #endif
        let fresh = !local.bool(forKey: "tutorial.completed")
            && (local.string(forKey: "update.notice.lastVersion") ?? "").isEmpty
            && SharedStore.loadEvents().isEmpty
        local.set(fresh ? "new" : "existing", forKey: audienceKey)
        if fresh, local.object(forKey: seededKey) == nil, group.object(forKey: SharedStore.Key.handLabel) == nil {
            group.set(true, forKey: SharedStore.Key.handLabel)
        }
        local.set(true, forKey: seededKey)
    }

    static func markOfferPending() {
        guard !offered else { return }
        local.set(true, forKey: offerPendingKey)
    }

    static var offerDue: Bool {
        guard isNewUser, days > 0, !offered, !used, !SharedStore.storedPlus else { return false }
        return offerPending || local.bool(forKey: "tutorial.completed")
    }

    @MainActor
    static func acceptOffer(days: Int) {
        local.set(true, forKey: offeredKey)
        local.removeObject(forKey: offerPendingKey)
        PlusStore.shared.startTrial(days: days)
    }

    static func start(days: Int, now: Date = Date()) -> Bool {
        guard !used, days > 0 else { return false }
        group.set(true, forKey: usedKey)
        group.set(now.addingTimeInterval(Double(days) * 86_400), forKey: untilKey)
        return true
    }
}
