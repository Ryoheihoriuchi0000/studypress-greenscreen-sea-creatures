import Foundation

struct CallRecord: Identifiable, Codable, Equatable, Hashable {

    struct Line: Identifiable, Codable, Equatable, Hashable {
        let id: String
        let mine: Bool
        let text: String
        let at: Date
    }

    let id: String
    let startedAt: Date
    let endedAt: Date
    let peerId: String?
    var peerName: String?
    var peerAvatar: String?
    let lines: [Line]

    var duration: TimeInterval { endedAt.timeIntervalSince(startedAt) }

    var preview: String {
        lines.first?.text ?? ""
    }
}
