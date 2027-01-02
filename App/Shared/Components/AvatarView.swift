import SwiftUI

struct AvatarView: View {
    let symbol: String?
    let name: String
    let seed: String
    var size: CGFloat = 44

    private var deco: DecoAvatar? { DecoAvatar(symbol: symbol) }

    var body: some View {
        if let deco { limited(deco) } else { plain }
    }

    private func limited(_ deco: DecoAvatar) -> some View {
        let line: CGFloat = size >= 50 ? 2 : 1
        return LinearGradient(colors: deco.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            .overlay { PhIcon(deco.icon, size * 0.5).foregroundStyle(Color.utaTextPrimary) }
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay(Circle().stroke(Color.utaGold, lineWidth: line).padding(-line * 1.5))
    }

    private var plain: some View {
        ZStack {
            LinearGradient(colors: Self.colors(for: seed),
                           startPoint: .topLeading, endPoint: .bottomTrailing)

            if let symbol, !symbol.isEmpty {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.44, weight: .medium))
                    .foregroundStyle(Color.utaTextPrimary)
            } else {
                Text(initial)
                    .font(.system(size: size * 0.42, weight: .bold))
                    .foregroundStyle(Color.utaTextPrimary)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(Color.utaTextMuted.opacity(0.3), lineWidth: 1))
    }

    private var initial: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "…" : String(trimmed.prefix(1))
    }

    private static func colors(for seed: String) -> [Color] {
        let palette: [(String, String)] = [
            ("6D5CF0", "4A3EA8"), ("8B73B8", "5B4A85"), ("5BA3C9", "3A6E8A"),
            ("C97BB0", "8A4E79"), ("6BAF8E", "417059"), ("C9A15B", "8A6C3A"),
        ]
        let sum = seed.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        let pair = palette[sum % palette.count]
        return [Color(hex: pair.0), Color(hex: pair.1)]
    }
}
