import Foundation
import StoreKit

@MainActor
final class WalletService: ObservableObject {
    static let shared = WalletService()

    struct Snapshot: Codable, Equatable {
        struct Daily: Codable, Equatable {
            var rewards: [Int]
            var done: Int
            var claimed: Bool
        }
        struct Catalog: Codable, Equatable {
            var avatars: [String: Int]
            var plusAvatars: [String]
            var bubbles: [String: Int]
            var tips: [String: Int]
            var packs: [String: Int]
            var plus: [String: Int]
        }
        var points: Int
        var daily: Daily
        var owned: [String]
        var plus: Bool
        var plusUntil: Double
        var deco: Deco
        var catalog: Catalog
    }

    @Published private(set) var state: Snapshot?
    @Published private(set) var products: [String: Product] = [:]
    @Published private(set) var hasPlusEntitlement = false
    @Published private(set) var busy = false
    @Published var notice: String?

    var isPlus: Bool { hasPlusEntitlement || state?.plus == true }
    var points: Int { state?.points ?? 0 }
    var deco: Deco { state?.deco ?? Deco() }

    private var appProof: String?
    private var updates: Task<Void, Never>?
    private var loadedAt: Date?
    private var didSyncPurchases = false

    private init() {
        hasPlusEntitlement = UserDefaults.standard.bool(forKey: Self.plusKey)
    }
    private static let plusKey = "utakata.plusSeen"

    func avatarSymbol(or plain: String?) -> String? {
        deco.avatarKind?.symbol ?? plain
    }

    func owns(_ kind: String, _ id: String) -> Bool {
        state?.owned.contains("\(kind):\(id)") == true
    }

    // MARK: - 読み込み

    func start() async {
        if updates == nil {
            updates = Task { [weak self] in
                for await result in Transaction.updates {
                    await self?.deliver([result])
                    await self?.refreshEntitlement()
                }
            }
        }
        await refreshEntitlement()
        await refresh()
        await syncPurchases()
    }

    func refresh(force: Bool = false) async {
        if !force, let loadedAt, Date().timeIntervalSince(loadedAt) < 30 { return }
        loadedAt = Date()
        _ = await call("get")
    }

    func loadProducts() async {
        guard let catalog = state?.catalog else { return }
        let ids = Array(catalog.packs.keys) + Array(catalog.plus.keys)
        guard products.count < ids.count,
              let list = try? await Product.products(for: ids) else { return }
        products = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
    }

    private func refreshEntitlement() async {
        var plus = false
        for await result in Transaction.currentEntitlements {
            if case let .verified(t) = result, t.productType == .autoRenewable,
               t.revocationDate == nil { plus = true }
        }
        hasPlusEntitlement = plus
        UserDefaults.standard.set(plus, forKey: Self.plusKey)
    }

    // MARK: - 受け取る・使う

    @discardableResult
    func claimDaily() async -> Bool { await call("claim") }

    @discardableResult
    func buy(avatar: DecoAvatar) async -> Bool {
        await call("buy", ["kind": "avatar", "id": avatar.rawValue])
    }

    @discardableResult
    func buy(bubble: BubbleColor) async -> Bool {
        await call("buy", ["kind": "bubble", "id": bubble.rawValue])
    }

    @discardableResult
    func equip(avatar: DecoAvatar?) async -> Bool {
        await call("equip", ["avatar": avatar?.rawValue ?? ""])
    }

    @discardableResult
    func equip(bubble: BubbleColor?) async -> Bool {
        await call("equip", ["bubble": bubble?.rawValue ?? ""])
    }

    @discardableResult
    func equip(tags: [ProfileTag]) async -> Bool {
        await call("equip", ["tags": tags.map(\.rawValue)])
    }

    func applyPoints(_ n: Int) { state?.points = n }

    func deleteAll() async -> Bool {
        guard state != nil else { return true }
        guard let (code, _) = await post("wallet", ["op": "delete"]) else { return false }
        if code == 200 { state = nil }
        return code == 200
    }

    // MARK: - 買う

    func purchase(_ id: String) async {
        guard !busy, let product = products[id] else { return }
        busy = true
        defer { busy = false }
        guard await proof() != nil else {
            notice = "App Storeにつながりませんでした。時間をおいてお試しください。"
            return
        }
        do {
            switch try await product.purchase() {
            case let .success(result):
                if await !deliver([result]) {
                    notice = "購入は済んでいます。反映できなかった分は、次に開いた時に入ります。"
                }
                await refreshEntitlement()
            case .pending:
                notice = "承認されると反映されます。"
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            notice = "購入できませんでした。"
        }
    }

    func restore() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do { try await AppStore.sync() } catch { return }
        if let fresh = try? await AppTransaction.refresh(), case .verified = fresh {
            appProof = fresh.jwsRepresentation
        }
        didSyncPurchases = false
        await refreshEntitlement()
        await refresh(force: true)
        await syncPurchases()
        notice = isPlus ? "うたかたPlusを復元しました。" : "ポイントと買った物を読み直しました。"
    }

    private func syncPurchases() async {
        guard !didSyncPurchases, state != nil else { return }
        var list: [UInt64: VerificationResult<Transaction>] = [:]
        for await r in Transaction.unfinished { list[r.unsafePayloadValue.id] = r }
        for await r in Transaction.currentEntitlements { list[r.unsafePayloadValue.id] = r }
        guard !list.isEmpty else { didSyncPurchases = true; return }
        didSyncPurchases = await deliver(Array(list.values))
    }

    @discardableResult
    private func deliver(_ results: [VerificationResult<Transaction>]) async -> Bool {
        let good = results.filter { if case .verified = $0 { return true } else { return false } }
        guard !good.isEmpty else { return false }
        guard await call("redeem", ["transactions": good.map(\.jwsRepresentation)],
                         quiet: true) else { return false }
        for r in good { await r.unsafePayloadValue.finish() }
        return true
    }

    // MARK: - 通信

    private func proof() async -> String? {
        if let appProof { return appProof }
        guard let r = try? await AppTransaction.shared, case .verified = r else { return nil }
        appProof = r.jwsRepresentation
        return appProof
    }

    private func call(_ op: String, _ extra: [String: Any] = [:], quiet: Bool = false) async -> Bool {
        var body = extra
        body["op"] = op
        if let p = await proof() { body["app"] = p }
        guard let (code, data) = await post("wallet", body) else {
            if op != "get", !quiet { notice = "通信できませんでした。" }
            return false
        }
        guard code == 200, let next = try? JSONDecoder().decode(Snapshot.self, from: data) else {
            if op != "get", !quiet { notice = Self.message(data) }
            if code == 409 || code == 402 { await refresh(force: true) }
            return false
        }
        if state != next { state = next }
        return true
    }

    private func post(_ path: String, _ body: [String: Any]) async -> (Int, Data)? {
        guard let token = await AuthService.shared.idToken() else { return nil }
        var body = body
        body["idToken"] = token
        #if DEBUG
        body["uid"] = AuthService.shared.uid
        #endif
        var request = URLRequest(url: AppConfig.relayHTTPURL.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 15
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse else { return nil }
        return (http.statusCode, data)
    }

    private static func message(_ data: Data) -> String {
        let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        switch obj?["error"] as? String {
        case "not_enough": return "ポイントが足りません。"
        case "already_claimed": return "今日のポイントは受け取り済みです。"
        case "not_owned": return "まだ持っていません。"
        default: return "うまくいきませんでした。時間をおいてお試しください。"
        }
    }

    // MARK: - 待っている人の知らせ

    @Published private(set) var wantsWaitNotify =
        UserDefaults.standard.bool(forKey: "utakata.waitNotify")

    func setWaitNotify(_ on: Bool) async {
        guard let (code, _) = await post("wait-notify", ["on": on]), code == 200 else {
            notice = "変更できませんでした。時間をおいてお試しください。"
            return
        }
        wantsWaitNotify = on
        UserDefaults.standard.set(on, forKey: "utakata.waitNotify")
    }
}
