import Foundation

final class ReportBuffer {
    private var lines: [ReportLine] = []
    private let window: TimeInterval
    private let lock = NSLock()

    init(window: TimeInterval = AppConfig.reportBufferWindow) {
        self.window = window
    }

    func append(mine: Bool, text: String, at: Date = Date()) {
        lock.lock()
        defer { lock.unlock() }
        lines.append(ReportLine(mine: mine, text: text, at: at))
        prune(now: at)
    }

    func drain() -> [ReportLine] {
        lock.lock()
        defer { lock.unlock() }
        prune(now: Date())
        return lines
    }

    func clear() {
        lock.lock()
        defer { lock.unlock() }
        lines.removeAll()
    }

    private func prune(now: Date) {
        let cutoff = now.addingTimeInterval(-window)
        if let idx = lines.firstIndex(where: { $0.at >= cutoff }) {
            if idx > 0 { lines.removeFirst(idx) }
        } else {
            lines.removeAll()
        }
    }
}
