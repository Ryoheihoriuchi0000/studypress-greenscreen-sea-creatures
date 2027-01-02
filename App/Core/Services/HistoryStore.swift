import Foundation
import UIKit

@MainActor
final class HistoryStore: ObservableObject {
    static let shared = HistoryStore()

    @Published private(set) var records: [CallRecord] = []

    private let limit = 200

    private let fileURL: URL = {
        let base = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Utakata", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appendingPathComponent("history.json")
    }()

    private var isLoaded = false
    private var pending: [CallRecord] = []

    private init() {
        load()
        NotificationCenter.default.addObserver(
            forName: UIApplication.protectedDataDidBecomeAvailableNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.recoverAfterUnlock() }
        }
    }

    // MARK: - 読み書き

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            isLoaded = true
            return
        }
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let decoded = try? decoder.decode([CallRecord].self, from: data) else {
            return
        }
        records = decoded
        isLoaded = true
    }

    @discardableResult
    private func persist() -> Bool {
        guard isLoaded else { return false }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(records) else { return false }
        do {
            try data.write(to: fileURL, options: [.atomic, .completeFileProtection])
            return true
        } catch {
            return false
        }
    }

    private func recoverAfterUnlock() {
        if !isLoaded { load() }
        guard isLoaded else { return }
        guard !pending.isEmpty else { return }
        for record in pending.reversed() where !records.contains(where: { $0.id == record.id }) {
            records.insert(record, at: 0)
        }
        trim()
        if persist() { pending = [] }
    }

    private func trim() {
        if records.count > limit { records.removeLast(records.count - limit) }
    }

    // MARK: - 操作

    func save(_ record: CallRecord) {
        guard !record.lines.isEmpty else { return }
        if !isLoaded { load() }
        records.insert(record, at: 0)
        trim()
        if !persist() { pending.append(record) }
    }

    func delete(id: String) {
        records.removeAll { $0.id == id }
        persist()
    }

    func delete(at offsets: IndexSet) {
        records.remove(atOffsets: offsets)
        persist()
    }

    func deleteAll() {
        records = []
        pending = []
        isLoaded = true
        try? FileManager.default.removeItem(at: fileURL)
    }
}
