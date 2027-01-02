import Foundation

struct FriendRequest: Identifiable, Codable, Equatable {
    enum Status: String, Codable {
        case pending
        case accepted
        case declined
    }

    var id: String
    var from: String
    var to: String
    var status: Status
    var createdAt: Date

    static func makeID(from: String, to: String) -> String { "\(from)_\(to)" }

    var dictionary: [String: Any] {
        ["from": from, "to": to, "status": status.rawValue,
         "createdAt": createdAt.timeIntervalSince1970]
    }

    init(from: String, to: String, status: Status = .pending, createdAt: Date = Date()) {
        self.id = Self.makeID(from: from, to: to)
        self.from = from
        self.to = to
        self.status = status
        self.createdAt = createdAt
    }

    init?(id: String, dictionary d: [String: Any]) {
        guard let from = d["from"] as? String, let to = d["to"] as? String else { return nil }
        self.id = id
        self.from = from
        self.to = to
        self.status = Status(rawValue: d["status"] as? String ?? "") ?? .pending
        self.createdAt = Date(timeIntervalSince1970: d["createdAt"] as? Double ?? 0)
    }
}

struct Friend: Identifiable, Equatable {
    var id: String
    var since: Date
}

struct TalkedPeer: Identifiable, Equatable {
    var id: String
    var name: String?
    var avatarSymbol: String?
    var lastTalkedAt: Date

    static let lifetime: TimeInterval = 30 * 24 * 60 * 60

    var isExpired: Bool { Date().timeIntervalSince(lastTalkedAt) > Self.lifetime }

    init(id: String, name: String?, avatarSymbol: String?, lastTalkedAt: Date = Date()) {
        self.id = id
        self.name = name
        self.avatarSymbol = avatarSymbol
        self.lastTalkedAt = lastTalkedAt
    }

    init(id: String, dictionary d: [String: Any]) {
        self.id = id
        self.name = d["name"] as? String
        self.avatarSymbol = d["avatar"] as? String
        self.lastTalkedAt = Date(timeIntervalSince1970: d["at"] as? Double ?? 0)
    }
}
