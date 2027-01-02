import SwiftUI


enum DecoAvatar: String, CaseIterable, Identifiable {
    case planet, butterfly, ghost, lotus
    case crown, shootingstar, rainbow, feather

    var id: String { rawValue }
    static let prefix = "deco."
    var symbol: String { Self.prefix + rawValue }

    init?(symbol: String?) {
        guard let symbol, symbol.hasPrefix(Self.prefix) else { return nil }
        self.init(rawValue: String(symbol.dropFirst(Self.prefix.count)))
    }

    var label: String {
        switch self {
        case .planet: return "惑星"
        case .butterfly: return "ちょう"
        case .ghost: return "おばけ"
        case .lotus: return "はす"
        case .crown: return "王冠"
        case .shootingstar: return "流れ星"
        case .rainbow: return "虹"
        case .feather: return "羽根"
        }
    }

    var icon: String {
        switch self {
        case .lotus: return "ph-flower-lotus"
        case .crown: return "ph-crown-simple"
        case .shootingstar: return "ph-shooting-star"
        default: return "ph-" + rawValue
        }
    }

    private var hex: (String, String) {
        switch self {
        case .planet: return ("F2A65A", "8C3B7A")
        case .butterfly: return ("67B7F0", "4B49B8")
        case .ghost: return ("F08FA8", "9C3F6E")
        case .lotus: return ("8FD694", "2D7D6B")
        case .crown: return ("FFD98A", "A8662B")
        case .shootingstar: return ("8EA2FF", "3A2F8C")
        case .rainbow: return ("FF9A8B", "6A5BD0")
        case .feather: return ("A8E6E0", "3B6F9E")
        }
    }

    var colors: [Color] { [Color(hex: hex.0), Color(hex: hex.1)] }

    var sky: [Color] {
        let top: (String, String)
        switch self {
        case .planet: top = ("2B1630", "4A2340")
        case .butterfly: top = ("161C3A", "26305C")
        case .ghost: top = ("301425", "552440")
        case .lotus: top = ("10291F", "1D4A3A")
        case .crown: top = ("2E2110", "4F3A1A")
        case .shootingstar: top = ("141A38", "2B2A5E")
        case .rainbow: top = ("2A1838", "3A2F5C")
        case .feather: top = ("14272E", "21454F")
        }
        return [Color(hex: top.0), Color(hex: top.1)]
    }
}

enum BubbleColor: String, CaseIterable, Identifiable {
    case sunset, violet, rose, forest

    var id: String { rawValue }

    var label: String {
        switch self {
        case .sunset: return "夕焼け"
        case .violet: return "すみれ"
        case .rose: return "ばら"
        case .forest: return "森"
        }
    }

    var gradient: LinearGradient {
        let c: (String, String)
        switch self {
        case .sunset: c = ("F2A65A", "D9657B")
        case .violet: c = ("6D8CF0", "7A55D6")
        case .rose: c = ("F08FA8", "C25A9B")
        case .forest: c = ("8FC96B", "2D9D7B")
        }
        return LinearGradient(colors: [Color(hex: c.0), Color(hex: c.1)],
                              startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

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
    var avatar = ""
    var bubble = ""
    var tags: [String] = []

    var avatarKind: DecoAvatar? { DecoAvatar(rawValue: avatar) }
    var bubbleColor: BubbleColor? { BubbleColor(rawValue: bubble) }
    var tagKinds: [ProfileTag] { Array(tags.compactMap(ProfileTag.init).prefix(ProfileTag.limit)) }

    init() {}
    init(wire: [String: Any]?) {
        avatar = wire?["avatar"] as? String ?? ""
        bubble = wire?["bubble"] as? String ?? ""
        tags = wire?["tags"] as? [String] ?? []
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
