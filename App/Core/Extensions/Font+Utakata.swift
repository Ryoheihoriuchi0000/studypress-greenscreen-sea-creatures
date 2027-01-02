import SwiftUI

extension Font {
    static func utaTitle(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold)
    }

    static func utaBody(_ size: CGFloat) -> Font {
        .system(size: size)
    }

    static func utaCaption(_ size: CGFloat) -> Font {
        .system(size: size, weight: .medium)
    }
}
