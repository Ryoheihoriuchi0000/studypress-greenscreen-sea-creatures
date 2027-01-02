import SwiftUI
import UIKit

/// White for everybody; the others, and what the iPhone is set to, with Plus.
enum Look: Int, CaseIterable {
    case system, light, dark, cream, navy, gray, forest  // the numbers are kept on the device: new ones only at the end
    static let key = "look"
    /// The look in use. What was chosen stays on the device while Plus is off, and comes back with it.
    static func now(_ plus: Bool) -> Look { plus && UserDefaults.standard.object(forKey: key) != nil ? Look(rawValue: UserDefaults.standard.integer(forKey: key)) ?? .light : .light }
    static let allCases: [Look] = [.system, .light, .cream, .gray, .navy, .forest, .dark]
    var name: String { ["自動", "ライト", "ダーク", "クリーム", "ネイビー", "グレー", "フォレスト"][rawValue] }
    var style: UIUserInterfaceStyle { switch self { case .system: .unspecified; case .light, .cream: .light; default: .dark } }
    /// What the pages stand on, where it is neither white nor black.
    private var ground: (Double, Double, Double)? {
        switch self {
        case .cream: (0.98, 0.945, 0.865)
        case .navy: (0.055, 0.095, 0.205)
        case .gray: (0.165, 0.17, 0.18)
        case .forest: (0.05, 0.15, 0.115)
        default: nil
        }
    }
    /// A gray of the plain look, between its text and its page, in the colors of this one.
    func shade(_ v: Double, night: Bool) -> UIColor {
        guard let g = ground else { return UIColor(white: v, alpha: 1) }
        let ink = night ? 0.95 : 17 / 255, page = night ? 0.07 : 1.0, t = (v - ink) / (page - ink)
        return UIColor(red: ink + (g.0 - ink) * t, green: ink + (g.1 - ink) * t, blue: ink + (g.2 - ink) * t, alpha: 1)
    }
    /// The color of the page.
    var page: UIColor { let n = style == .dark; return shade(n ? 0.07 : 1, night: n) }
    /// The color in the circle: brighter than the page, so that the dark ones can be told apart.
    private var sample: UIColor {
        switch self {
        case .cream: UIColor(red: 1, green: 0.91, blue: 0.70, alpha: 1)
        case .gray: UIColor(red: 0.55, green: 0.56, blue: 0.58, alpha: 1)
        case .navy: UIColor(red: 0.17, green: 0.32, blue: 0.66, alpha: 1)
        case .forest: UIColor(red: 0.17, green: 0.50, blue: 0.35, alpha: 1)
        case .dark: UIColor(white: 0.20, alpha: 1)
        default: .white
        }
    }
    /// A framed circle in this color for the menu, which takes pictures only. "自動" is half light and half dark.
    @MainActor func dot(dark: Bool) -> UIImage {
        let r = CGRect(x: 0, y: 0, width: 24, height: 24)
        let f = UIGraphicsImageRendererFormat(); f.scale = 4
        return UIGraphicsImageRenderer(size: r.size, format: f).image { c in
            let line = UIBezierPath(ovalIn: r.insetBy(dx: 1.5, dy: 1.5))
            c.cgContext.saveGState(); line.addClip()
            if self == .system { Look.light.sample.setFill(); UIRectFill(CGRect(x: 0, y: 0, width: 12, height: 24)); Look.dark.sample.setFill(); UIRectFill(CGRect(x: 12, y: 0, width: 12, height: 24)) } else { sample.setFill(); UIRectFill(r) }
            c.cgContext.restoreGState()
            line.lineWidth = 2.5; UIColor(white: dark ? 0.95 : 17 / 255, alpha: 1).setStroke(); line.stroke()
        }.withRenderingMode(.alwaysOriginal)
    }
    /// Set on the windows, so that every page above the first one follows at once.
    @MainActor func apply() {
        if Theme.shared.look != self { Theme.shared.look = self }
        let s = style
        for w in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).flatMap(\.windows) where w.overrideUserInterfaceStyle != s { w.overrideUserInterfaceStyle = s }
        TabLook.apply()
    }
}
