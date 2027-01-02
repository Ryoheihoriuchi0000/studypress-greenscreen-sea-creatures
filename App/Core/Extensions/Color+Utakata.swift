import SwiftUI

extension Color {
    static let utaBgDeep = Color(hex: "0B2422")
    static let utaBg = Color(hex: "103331")
    static let utaBgCard = Color(hex: "19403E")
    static let utaSurface = Color(hex: "2A4443")

    static let utaAccent = Color(hex: "14A89E")
    static let utaAccentSoft = Color(hex: "7FE6DE")
    static let utaAccentDim = Color(hex: "0E6D66")
    static let utaRed = Color(hex: "E2555F")

    static let utaTextPrimary = Color(hex: "EEFFFE")
    static let utaTextSecondary = Color(hex: "9FC7C6")
    static let utaTextMuted = Color(hex: "66908F")

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = ((int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

struct UtaBackground: View {
    var body: some View {
        LinearGradient(
            colors: [Color.utaBgDeep, Color.utaBg, Color(hex: "1B4D4D")],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}
