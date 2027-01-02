import SwiftUI

/// The colors behind the drawing of the icon. Each has a file of its own, made with ios/tools/bake/icons.py; the yellow one is the icon of the app.
struct IconColor: Equatable {
    let name: String, hex: String, file: String?
    static let all: [IconColor] = [
        .init(name: "黄色", hex: Tone.first, file: nil), .init(name: "白", hex: "FFFFFF", file: "IconWhite"), .init(name: "アクア", hex: "85CED1", file: "IconAqua"), .init(name: "オレンジ", hex: "FF5C34", file: "IconOrange"),
        .init(name: "ピンク", hex: "DFA0BE", file: "IconPink"), .init(name: "オリーブ", hex: "A2A052", file: "IconOlive"), .init(name: "黄緑", hex: "E9F056", file: "IconLime"), .init(name: "セージ", hex: "AEB8A0", file: "IconSage"),
        .init(name: "ラベンダー", hex: "C7BCDC", file: "IconLavender"), .init(name: "ブラック", hex: "1E1E20", file: "IconBlack"),
    ]
    static let key = "icon.file"
    static func of(_ file: String) -> IconColor { all.first { $0.file == file } ?? all[0] }
    /// What iOS shows on the home screen.
    @MainActor static var now: IconColor { of(UIApplication.shared.alternateIconName ?? "") }
    /// Changes the icon on the home screen; iOS tells the user so itself. The first page shows the same one.
    @MainActor func use(_ done: @escaping @MainActor (Bool) -> Void = { _ in }) {
        let changes = self != .now
        UserDefaults.standard.set(file ?? "", forKey: Self.key)  // at once: iOS answers only after its own message is closed
        guard changes else { return done(true) }
        UIApplication.shared.setAlternateIconName(file) { e in
            Task { @MainActor in if e != nil { Self.look() }; done(e == nil) }
        }
    }
    /// Takes over what iOS shows, at the start and when a change has failed.
    @MainActor static func look() { UserDefaults.standard.set(now.file ?? "", forKey: key) }
}

/// The icon as it looks on the home screen.
struct IconTile: View {
    let side: CGFloat
    var color: IconColor?
    @AppStorage(IconColor.key) private var file = ""
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: side * 0.225, style: .continuous)
        let c = color ?? .of(file)
        Image(c.file == "IconBlack" ? "icon_silver" : "icon_lines").resizable().interpolation(.high).background(Tone(c.hex).color).frame(width: side, height: side).clipShape(shape)
            .overlay { shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.7), .black.opacity(0.14)], startPoint: .top, endPoint: .bottom), lineWidth: 0.8) }
            .shadow(color: .black.opacity(0.28), radius: 2.5, x: 1, y: 2).accessibilityHidden(true)
    }
}

/// Chooses the color of the icon on the home screen: the one tapped is taken at once.
struct IconView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var pick = IconColor.now

    var body: some View {
        VStack(spacing: 0) {
            PageHead(title: "アプリのアイコン") { IconButton(name: "chevron.left", label: "戻る") { dismiss() }.padding(.leading, -14).accessibilityIdentifier("back") } right: { EmptyView() }
            ScrollView {
                VStack(spacing: 30) {
                    IconTile(side: 116, color: pick).padding(.top, 16)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 5), spacing: 20) { ForEach(IconColor.all, id: \.hex) { cell($0) } }
                }
                .padding(.horizontal, 20).padding(.bottom, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(Color.paper).foregroundStyle(Color.ink).dynamicTypeSize(.large)
    }
    private func choose(_ c: IconColor) {
        pick = c
        c.use { ok in if !ok { pick = .now } }
    }
    private func cell(_ c: IconColor) -> some View {
        let on = pick == c
        return Button { choose(c) } label: {
            VStack(spacing: 10) {
                IconTile(side: 46, color: c)
                    .overlay { if on { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.ink, lineWidth: 3).padding(-6) } }
                Text(c.name).font(.system(size: 12, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity).padding(.top, 7).contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: .pick)).accessibilityElement(children: .ignore).accessibilityLabel(c.name).accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton).accessibilityAction { choose(c) }
        .accessibilityIdentifier("icon-" + c.hex)
    }
}
