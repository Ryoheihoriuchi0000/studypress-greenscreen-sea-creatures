import SwiftUI

/// Chooses the accent color: the one tapped is taken at once. Another one than yellow needs Plus.
struct AccentView: View {
    @Environment(Study.self) private var study
    @Environment(\.dismiss) private var dismiss
    @State private var pick = Theme.shared.tone
    @State private var own = Tone("FFFFFF")  // the color from Apple's picker
    @State private var hasOwn = false
    @State private var picking = false
    @State private var buy = false
    @State private var ownNext = false  // bought to choose a color of one's own

    var body: some View {
        VStack(spacing: 0) {
            PageHead(title: "アクセントカラー") { IconButton(name: "chevron.left", label: "戻る") { dismiss() }.padding(.leading, -14).accessibilityIdentifier("back") } right: { EmptyView() }
            ScrollView {
                VStack(spacing: 24) {
                    ToneSample(tone: pick, words: ["old", "help", "job", "young"]).padding(16).tile(18).accessibilityHidden(true)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 4), spacing: 18) {
                        ForEach(Tone.presets, id: \.hex) { p in
                            let t = Tone(p.hex)
                            cell(p.name, on: pick == t, lock: p.hex != Tone.first) { Circle().fill(t.color) } mark: { t.text } go: { choose(t) }
                                .accessibilityIdentifier("tone-\(p.hex)")
                        }
                        cell("自分で選ぶ", on: hasOwn && pick == own, lock: true) {
                            if hasOwn { Circle().fill(own.color) } else { Wheel() }
                        } mark: { hasOwn ? own.text : .ink } go: { if study.plus { picking = true } else { ownNext = true; buy = true } }
                            .accessibilityIdentifier("tone-own")
                    }
                }
                .padding(.horizontal, 20).padding(.top, 4).padding(.bottom, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(Color.paper).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .onAppear { if !Tone.presets.contains(where: { $0.hex == pick.hex }) { own = pick; hasOwn = true } }
        .sheet(isPresented: $picking, onDismiss: { choose(pick) }) {
            Palette(start: pick) { own = $0; hasOwn = true; pick = $0 } close: { picking = false }.ignoresSafeArea().presentationDetents([.medium, .large])
        }
        .fullScreenCover(isPresented: $buy, onDismiss: bought) { PlusView() }
    }

    private func choose(_ t: Tone) {
        pick = t
        guard t != Theme.shared.tone else { return }
        if study.plus { study.setAccent(t.hex) } else { buy = true }
    }
    /// Back from the page about Plus: the color that was tapped, or the one from before.
    private func bought() {
        let next = ownNext
        ownNext = false
        if !study.plus { pick = Theme.shared.tone } else if next { picking = true } else { choose(pick) }
    }

    private func cell<C: View>(_ name: String, on: Bool, lock: Bool, @ViewBuilder _ fill: () -> C, mark: () -> Color, go: @escaping () -> Void) -> some View {
        Button(action: go) {
            VStack(spacing: 10) {
                fill().overlay { Circle().strokeBorder(Color.ink, lineWidth: 3) }
                    .overlay {
                        if on { Image(systemName: "checkmark").font(.system(size: 24, weight: .heavy)).foregroundStyle(mark()) }
                        else if lock, !study.plus { Image(systemName: "lock.fill").font(.system(size: 18, weight: .bold)).foregroundStyle(mark()) }
                    }
                    .frame(width: 58, height: 58)
                    .overlay { if on { Circle().strokeBorder(Color.ink, lineWidth: 3.5).padding(-7) } }
                Text(name).font(.system(size: 13, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity).padding(.top, 7).contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: .pick)).accessibilityElement(children: .ignore)
        .accessibilityLabel(name + (lock && !study.plus ? "、Plus" : "")).accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton).accessibilityAction { go() }
    }
}

/// Every color in a circle, for "a color of your own".
struct Wheel: View {
    var body: some View { Circle().fill(AngularGradient(colors: [.red, .yellow, .green, .cyan, .blue, .purple, .red], center: .center)) }
}

/// Learned pictures and the large button, as they look in a color.
struct ToneSample: View {
    let tone: Tone, words: [String]
    var height: CGFloat = 54
    var body: some View {
        VStack(spacing: height / 4) {
            HStack(spacing: 8) {
                ForEach(words.compactMap { Library.shared.word($0) }) { w in
                    GeometryReader { g in PictureView(word: w, side: g.size.width, learned: true, tone: tone) }
                        .aspectRatio(1, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Color.ink, lineWidth: 2.5) }
                }
            }
            Text("学習開始").font(.system(size: height * 0.36, weight: .heavy)).foregroundStyle(tone.text).lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity).frame(height: height).background(tone.color, in: RoundedRectangle(cornerRadius: height * 0.28))
                .overlay { RoundedRectangle(cornerRadius: height * 0.28).strokeBorder(Color.ink, lineWidth: height > 40 ? 3 : 2.5) }
        }
    }
}

/// Apple's own color picker.
private struct Palette: UIViewControllerRepresentable {
    let start: Tone, picked: (Tone) -> Void, close: () -> Void
    func makeCoordinator() -> Coordinator { Coordinator(picked, close) }
    func makeUIViewController(context: Context) -> UIColorPickerViewController {
        let v = UIColorPickerViewController()
        v.supportsAlpha = false; v.selectedColor = UIColor(start.color); v.title = "アクセントカラー"; v.delegate = context.coordinator
        return v
    }
    func updateUIViewController(_ v: UIColorPickerViewController, context: Context) {}
    final class Coordinator: NSObject, UIColorPickerViewControllerDelegate {
        let picked: (Tone) -> Void, close: () -> Void
        init(_ p: @escaping (Tone) -> Void, _ c: @escaping () -> Void) { picked = p; close = c }
        func colorPickerViewController(_ v: UIColorPickerViewController, didSelect c: UIColor, continuously: Bool) { picked(Tone(c)) }
        func colorPickerViewControllerDidFinish(_ v: UIColorPickerViewController) { close() }
    }
}
