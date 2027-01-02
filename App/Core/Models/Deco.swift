import SwiftUI


enum ProfileTag: String, CaseIterable, Identifiable {
    case sleepless, movies, music, games, books, work
    case study, listen, trivial, firsttime, cats, night

    var id: String { rawValue }
    static let limit = 2

    var label: String {
        switch self {
        case .sleepless: return "眠れない"
        case .movies: return "映画好き"
        case .music: return "音楽好き"
        case .games: return "ゲーム好き"
        case .books: return "本が好き"
        case .work: return "仕事終わり"
        case .study: return "勉強中"
        case .listen: return "聞き役です"
        case .trivial: return "雑談したい"
        case .firsttime: return "はじめてです"
        case .cats: return "猫派"
        case .night: return "夜ふかし"
        }
    }

    var icon: String {
        switch self {
        case .sleepless: return "ph-moon-stars"
        case .movies: return "ph-film-slate"
        case .music: return "ph-music-notes"
        case .games: return "ph-game-controller"
        case .books: return "ph-book-open"
        case .work: return "ph-briefcase"
        case .study: return "ph-student"
        case .listen: return "ph-ear"
        case .trivial: return "ph-chat-teardrop-dots"
        case .firsttime: return "ph-hand-waving"
        case .cats: return "ph-cat"
        case .night: return "ph-moon"
        }
    }
}

enum Tip: String, CaseIterable, Identifiable {
    case thanks, fun, again, special

    var id: String { rawValue }

    var label: String {
        switch self {
        case .thanks: return "ありがとう"
        case .fun: return "楽しかった"
        case .again: return "また話そう"
        case .special: return "とっておき"
        }
    }

    var icon: String {
        switch self {
        case .thanks: return "ph-hands-clapping"
        case .fun: return "ph-smiley"
        case .again: return "ph-heart"
        case .special: return "ph-gift"
        }
    }
}

struct Deco: Codable, Equatable {
    var tags: [String] = []

    var tagKinds: [ProfileTag] { Array(tags.compactMap(ProfileTag.init).prefix(ProfileTag.limit)) }

    init() {}
    init(wire: [String: Any]?) { tags = wire?["tags"] as? [String] ?? [] }
}

struct MatchFilter: Equatable {
    enum Age: String, CaseIterable, Identifiable {
        case twenties = "20", thirties = "30", over40 = "40"
        var id: String { rawValue }
        var label: String { self == .over40 ? "40代〜" : "\(rawValue)代" }
    }
    static let genders: [Gender] = [.female, .male]

    var gender: Gender?
    var age: Age?
    var tag: ProfileTag?

    var isEmpty: Bool { gender == nil && age == nil && tag == nil }
    var label: String {
        [age?.label, gender?.label, tag?.label].compactMap { $0 }.joined(separator: "・")
    }
    var json: [String: Any] {
        ["gender": gender?.rawValue ?? "", "age": age?.rawValue ?? "", "tag": tag?.rawValue ?? ""]
    }
}

struct PhIcon: View {
    let name: String
    let size: CGFloat

    init(_ name: String, _ size: CGFloat) { self.name = name; self.size = size }

    var body: some View {
        Image(name)
            .resizable()
            .renderingMode(.template)
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct PointCoin: View {
    var size: CGFloat = 16

    var body: some View {
        Circle()
            .fill(LinearGradient(colors: [Color(hex: "C9FFF9"), Color(hex: "5FD6CC")],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: size, height: size)
            .overlay { PhIcon("ph-drop", size * 0.66).foregroundStyle(Color.utaBgDeep) }
            .accessibilityHidden(true)
    }
}

extension Color {
    static let utaGold = Color(hex: "FFD98A")
}
