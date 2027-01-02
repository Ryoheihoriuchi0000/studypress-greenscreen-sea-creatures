import Foundation

enum Gender: String, Codable, CaseIterable, Identifiable, Equatable {
    case female
    case male
    case other
    case undisclosed

    var id: String { rawValue }

    var label: String {
        switch self {
        case .female: return "女性"
        case .male: return "男性"
        case .other: return "その他"
        case .undisclosed: return "未回答"
        }
    }
}

struct UserProfile: Codable, Equatable, Identifiable {
    var id: String
    var displayName: String
    var avatarSymbol: String?
    var birthYear: Int?
    var gender: Gender
    var ageVerifiedAt: Date?
    var createdAt: Date
    var updatedAt: Date

    init(id: String,
         displayName: String = "",
         avatarSymbol: String? = nil,
         birthYear: Int? = nil,
         gender: Gender = .undisclosed,
         ageVerifiedAt: Date? = nil,
         createdAt: Date = Date(),
         updatedAt: Date = Date()) {
        self.id = id
        self.displayName = displayName
        self.avatarSymbol = avatarSymbol
        self.birthYear = birthYear
        self.gender = gender
        self.ageVerifiedAt = ageVerifiedAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var isAgeVerified: Bool { ageVerifiedAt != nil && birthYear != nil }

    var isAdult: Bool { (age ?? 0) >= Self.minimumAge }

    static let minimumAge = 18

    static let avatarSymbols = [
        "moon.stars.fill", "cloud.fill", "sparkles", "leaf.fill",
        "drop.fill", "flame.fill", "snowflake", "bird.fill",
        "pawprint.fill", "cup.and.saucer.fill", "headphones", "book.fill",
        "guitars.fill", "mountain.2.fill", "sailboat.fill", "star.fill",
    ]

    var age: Int? {
        guard let birthYear else { return nil }
        let thisYear = Calendar.current.component(.year, from: Date())
        let a = thisYear - birthYear
        return (0...120).contains(a) ? a : nil
    }

    var ageBand: String {
        guard let age else { return "非公開" }
        if age < 20 { return "10代" }
        if age >= 70 { return "70代以上" }
        return "\(age / 10 * 10)代"
    }

    var isComplete: Bool {
        !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && isAgeVerified
    }

    var dictionary: [String: Any] {
        var d: [String: Any] = [
            "displayName": displayName,
            "gender": gender.rawValue,
            "createdAt": createdAt.timeIntervalSince1970,
            "updatedAt": Date().timeIntervalSince1970,
        ]
        if let avatarSymbol { d["avatarSymbol"] = avatarSymbol }
        if let birthYear { d["birthYear"] = birthYear }
        if let ageVerifiedAt { d["ageVerifiedAt"] = ageVerifiedAt.timeIntervalSince1970 }
        return d
    }

    init?(id: String, dictionary d: [String: Any]) {
        self.init(
            id: id,
            displayName: d["displayName"] as? String ?? "",
            avatarSymbol: d["avatarSymbol"] as? String,
            birthYear: d["birthYear"] as? Int,
            gender: Gender(rawValue: d["gender"] as? String ?? "") ?? .undisclosed,
            ageVerifiedAt: (d["ageVerifiedAt"] as? Double).map { Date(timeIntervalSince1970: $0) },
            createdAt: Date(timeIntervalSince1970: d["createdAt"] as? Double ?? 0),
            updatedAt: Date(timeIntervalSince1970: d["updatedAt"] as? Double ?? 0)
        )
    }
}

struct PeerGlimpse: Equatable {
    let uid: String
    let ageBand: String
    let gender: Gender
    let displayName: String
    let avatarSymbol: String?
    var deco = Deco()
    var acceptsTips = false

    var attributes: String {
        gender == .undisclosed ? ageBand : "\(ageBand)・\(gender.label)"
    }

    var label: String {
        displayName.isEmpty ? attributes : displayName
    }
}
