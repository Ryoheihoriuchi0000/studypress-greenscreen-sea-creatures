import Foundation
import Observation
import os
import StoreKit

/// Plus: what can be bought, and whether it is on. The App Store decides; the last answer is kept on the device,
/// so Plus is there from the first frame and without a connection.
@MainActor @Observable
final class PlusStore {
    static let monthly = "com.artemis.illustan.plus.monthly", yearly = "com.artemis.illustan.plus.yearly", lifetime = "com.artemis.illustan.plus.lifetime"
    private static let ids = [yearly, monthly, lifetime]
    /// Plus for good without buying: the app was got while "gift" was on (Pictures.gift). It is no product of the App Store.
    static let gift = "com.artemis.illustan.plus.gift"
    static func forGood(_ id: String?) -> Bool { id == lifetime || id == gift }
    private static let keep = UserDefaults.standard
    nonisolated static var saved: Bool {
        if let t = UserDefaults.standard.object(forKey: "plus.test") as? Bool { return t }
        return UserDefaults.standard.bool(forKey: "plus.on") || PlusCloud.grant != nil
    }
    /// "Plus の状態" in the settings, for the owner only: Plus on or off without buying; nil is what the App Store says. A purchase or "restore" takes its place. Always nil for everybody else.
    private(set) var test: Bool?
    func setTest(_ on: Bool?) {
        guard let on else { dropTest(); return }
        test = on; Self.keep.set(on, forKey: "plus.test"); study.setPlus(on)
    }
    /// The owner has signed out: back to what the App Store says.
    func dropTest() { if test != nil { endTest(); study.setPlus(Self.saved); Task { await refresh() } } }
    private func endTest() { test = nil; Self.keep.removeObject(forKey: "plus.test") }

    enum Bought { case done, cancelled, waiting, failed }

    private(set) var products: [String: Product] = [:]
    private(set) var loading = false
    /// The free days of the yearly plan, as set in App Store Connect ("3日間"). nil: there are none, or this user has had them.
    private(set) var trial: String?
    private(set) var busy = false
    private(set) var owned = keep.string(forKey: "plus.id")
    private var end = keep.object(forKey: "plus.end") as? Date
    private var renewing = true  // false: ended by the user, on until "end"

    private var remote = PlusCloud.grant  // bought on another device with the same account

    /// Plus was given just now and the user has not been told yet: kept until the "OK", also when the app is closed before it.
    private(set) var news = UserDefaults.standard.bool(forKey: "plus.gift.news")
    func told() { news = false; Self.keep.removeObject(forKey: "plus.gift.news") }

    @ObservationIgnored private let study: Study
    @ObservationIgnored private var turn = 0
    @ObservationIgnored private var updates: Task<Void, Never>?

    init(study: Study) {
        self.study = study
        test = Self.keep.object(forKey: "plus.test") as? Bool
        PlusCloud.shared.store = self
        // Renewals, refunds, purchases approved by a parent and purchases made on another device.
        updates = Task { [weak self] in
            for await r in Transaction.updates {
                if case .verified(let t) = r { await t.finish() }
                await self?.refresh()
            }
        }
    }

    /// Plus is on, but nothing was bought on this device: it cannot be changed or ended here.
    var elsewhere: Bool { test == nil && owned == nil && remote != nil }
    /// The plan that is on, for the page about Plus. "Plus の状態" shows it as with the yearly plan, so the owner sees the whole page.
    var plan: (id: String, name: String, end: Date?, renews: Bool)? {
        guard let id = test == true ? Self.yearly : owned ?? remote?.id else { return nil }
        let name = switch id { case Self.monthly: "月額プラン"; case Self.yearly: "年額プラン"; case Self.gift: "永久Plus"; default: "買い切り" }
        return (id, name, test == true ? Calendar.current.date(byAdding: .year, value: 1, to: .now) : owned == nil ? remote?.until : end, test == true || renewing)
    }

    func load() async {
        guard !loading else { return }
        if products.count < Self.ids.count {
            loading = true
            defer { loading = false }
            if let p = try? await Product.products(for: Self.ids) { for x in p { products[x.id] = x } }
        }
        await findTrial()
    }
    /// The same way as in TimeSpinner: nothing about the days is written in the app.
    private func findTrial() async {
        var t: String?
        if let sub = products[Self.yearly]?.subscription, let o = sub.introductoryOffer, o.paymentMode == .freeTrial, await sub.isEligibleForIntroOffer {
            let n = o.period.value * o.periodCount
            t = switch o.period.unit { case .day: "\(n)日間"; case .week: "\(n)週間"; case .month: "\(n)か月"; case .year: "\(n)年間"; @unknown default: nil }
        }
        if trial != t { trial = t }
    }

    /// The price as a number, to divide or multiply. On iOS 27 StoreKit gave 3 for "¥3,600" (seen in the simulator),
    /// so the number counts only when it reads like the price that is shown; otherwise the shown price is read. nil: neither fits.
    func amount(_ id: String) -> Decimal? {
        guard let p = products[id] else { return nil }
        func digits(_ s: String) -> String { s.filter(\.isNumber) }
        let f = p.priceFormatStyle, shown = digits(p.displayPrice)
        return [p.price, try? Decimal(p.displayPrice, format: f)].compactMap { $0 }.first { digits(f.format($0)) == shown }
    }

    func buy(_ id: String) async -> Bought {
        guard let p = products[id], !busy else { return .failed }
        busy = true
        defer { busy = false }
        do {
            switch try await p.purchase() {
            case .success(let r):
                guard case .verified(let t) = r else { return .failed }
                endTest()
                use(t)
                await t.finish()
                await refresh()
                await findTrial()
                return .done
            case .userCancelled: return .cancelled
            case .pending: return .waiting
            @unknown default: return .failed
            }
        } catch StoreKitError.userCancelled { return .cancelled } catch {
            Logger(subsystem: "com.artemis.illustan", category: "plus").error("buy \(id, privacy: .public): \(String(reflecting: error), privacy: .public)")
            return .failed
        }
    }

    enum Restored {
        case on, none, closed, failed
        /// What the user is told; nothing when the sign-in was closed.
        var text: String? {
            switch self {
            case .on: "購入を復元しました。"
            case .none: "購入の記録が見つかりませんでした。"
            case .failed: "購入を復元できませんでした。通信状況を確認して、もう一度お試しください。"
            case .closed: nil
            }
        }
    }
    func restore() async -> Restored {
        guard !busy else { return .closed }
        busy = true
        defer { busy = false }
        var reached = true
        do { try await AppStore.sync() } catch StoreKitError.userCancelled { return .closed } catch { reached = false }
        if test != nil { endTest(); study.setPlus(Self.saved) }
        await refresh()
        return study.plus ? .on : reached ? .none : .failed
    }

    /// Asks which purchases count now. An older question never overwrites the answer to a newer one.
    func refresh() async {
        guard test == nil else { return }
        turn += 1
        let mine = turn
        var best: Transaction?
        for await r in Transaction.currentEntitlements {
            guard case .verified(let t) = r, Self.ids.contains(t.productID), t.revocationDate == nil else { continue }
            if let b = best, b.productID == Self.lifetime || (t.productID != Self.lifetime && (b.expirationDate ?? .distantPast) >= (t.expirationDate ?? .distantPast)) { continue }
            best = t
        }
        for id in PlusCloud.shared.given where id != best?.productID {
            if case .verified(let t)? = await Transaction.latest(for: id), t.revocationDate != nil, mine == turn { PlusCloud.shared.takeBack(id, t.expirationDate) }
        }
        guard mine == turn else { return }
        if let best {
            use(best)
            PlusCloud.shared.give(best.productID, best.expirationDate)
            if best.productID != Self.lifetime, case .verified(let i)? = await best.subscriptionStatus?.renewalInfo, mine == turn, renewing != i.willAutoRenew { renewing = i.willAutoRenew }
            // Somebody who pays by the month or year gets the gift too: told now, and it goes on when the paid time is over.
            if best.productID != Self.lifetime { _ = await gifted() }
            return
        }
        let given = await gifted()
        guard mine == turn else { return }
        if given {
            hold(Self.gift, until: nil)
            PlusCloud.shared.give(Self.gift, nil)
            return
        }
        guard Self.keep.bool(forKey: "plus.on") else { share(PlusCloud.ended); return }
        if let owned, case .verified(let t)? = await Transaction.latest(for: owned) {
            guard mine == turn else { return }
            if let gone = [t.revocationDate, t.expirationDate].compactMap({ $0 }).filter({ $0 <= .now }).min() { finish(gone) }
            return
        }
        guard mine == turn else { return }
        // The App Store gave no record at all, as it can without a connection: Plus stays until the paid time is over, or 30 days.
        let limit = Self.keep.object(forKey: "plus.end") as? Date ?? (Self.keep.object(forKey: "plus.seen") as? Date ?? .distantPast).addingTimeInterval(30 * 86400)
        if limit <= .now { finish(limit) }
    }

    /// Once given, it stays on this device, also when the switch is off again. A new device finds the same day at the App Store.
    private func gifted() async -> Bool {
        if Self.keep.bool(forKey: "plus.gift") { return true }
        let spans = Pictures.shared.gift
        guard !spans.isEmpty, let day = await Self.got()?.timeIntervalSince1970, spans.contains(where: { $0.from <= day && day < $0.to ?? .infinity }) else { return false }
        Self.keep.set(true, forKey: "plus.gift"); Self.keep.set(true, forKey: "plus.gift.news"); news = true
        return true
    }
    /// When this Apple Account got the app for the first time, signed by the App Store. nil: not known, or a test version.
    private static func got() async -> Date? {
        #if DEBUG
        if let t = ProcessInfo.processInfo.environment["GOT"].flatMap(Double.init) { return Date(timeIntervalSince1970: t) }
        #endif
        guard case .verified(let t)? = try? await AppTransaction.shared, t.environment == .production else { return nil }
        return t.originalPurchaseDate
    }

    private func use(_ t: Transaction) { hold(t.productID, until: t.expirationDate) }
    private func hold(_ id: String, until: Date?) {
        Self.keep.set(true, forKey: "plus.on"); Self.keep.set(id, forKey: "plus.id"); Self.keep.set(Date.now, forKey: "plus.seen")
        if let until { Self.keep.set(until, forKey: "plus.end") } else { Self.keep.removeObject(forKey: "plus.end") }
        if owned != id { owned = id }
        if end != until { end = until }
        study.setPlus(true)
    }
    private func finish(_ d: Date) {
        for k in ["plus.on", "plus.id", "plus.end", "plus.seen"] { Self.keep.removeObject(forKey: k) }
        owned = nil; end = nil; renewing = true
        share(d)
    }
    /// Nothing was bought here, or it is over: Plus is on only when the account has it from another device.
    private func share(_ d: Date?) {
        let g = PlusCloud.grant
        if remote != g { remote = g }
        if g != nil { study.setPlus(true) } else if study.plus { study.setPlus(false, ended: Study.dayNumber(min(d ?? .now, .now))) }
    }
}
