import Foundation

@MainActor
final class BlockStore: ObservableObject {
    static let shared = BlockStore()

    private let key = "moshimoji.blocked"
    private let dateKey = "moshimoji.blocked.dates"

    @Published private(set) var ids: [String]
    @Published private(set) var dates: [String: Date]

    private init() {
        ids = UserDefaults.standard.stringArray(forKey: key) ?? []
        let raw = UserDefaults.standard.dictionary(forKey: dateKey) as? [String: Double] ?? [:]
        dates = raw.mapValues { Date(timeIntervalSince1970: $0) }
    }

    func block(_ peer: String) {
        guard !peer.isEmpty, !ids.contains(peer) else { return }
        ids.append(peer)
        dates[peer] = Date()
        persist()
    }

    func unblock(_ peer: String) {
        ids.removeAll { $0 == peer }
        dates[peer] = nil
        persist()
    }

    func unblockAll() {
        ids = []
        dates = [:]
        UserDefaults.standard.removeObject(forKey: key)
        UserDefaults.standard.removeObject(forKey: dateKey)
    }

    private func persist() {
        UserDefaults.standard.set(ids, forKey: key)
        UserDefaults.standard.set(dates.mapValues(\.timeIntervalSince1970), forKey: dateKey)
    }
}
