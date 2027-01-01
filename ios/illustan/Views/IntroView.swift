import SwiftUI

/// Shown once, before the first study: what the pictures are for, then why a word comes back.
struct IntroView: View {
    let go: () -> Void
    @State private var second = false
    var body: some View {
        if second { ForgetView(go: go).transition(.move(edge: .trailing)) } else { PictureIntro { withAnimation { second = true } } }
    }
}

/// An ordinary illustration (ios/tools/scene.svg) and the drawing of the app for the same word.
private struct PictureIntro: View {
    let go: () -> Void

    var body: some View {
        GeometryReader { g in
            let w = min(g.size.width, 420) - 48
            let side = max(110, min(206, w - 146, (g.size.height - 420) / 2))  // 420: everything but the two pictures
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                Say("このアプリの特徴は？")
                .padding(.bottom, 8)
                Text("イラストよりも直感的な\nピクトグラム！").font(.system(size: 27, weight: .heavy)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
                    .padding(.horizontal, 12).frame(maxWidth: .infinity).frame(height: 84)
                    .background { Answer().fill(Color.slab).stroke(Color.ink, style: StrokeStyle(lineWidth: 2.5, lineJoin: .round)) }.accessibilityAddTraits(.isHeader)
                    .padding(.trailing, 20)
                    .overlay(alignment: .bottomTrailing) { Smile().frame(width: 44, height: 44).offset(y: 34).accessibilityHidden(true) }
                    .padding(.bottom, 24)
                HStack(spacing: 14) {
                    Image("scene").resizable().interpolation(.high).frame(width: side, height: side).modifier(Frame())
                        .accessibilityLabel("夕方の街のバス停に、かばんを持った人と猫がいるイラスト")
                    VStack(alignment: .leading, spacing: side * 0.045) {
                        bubble("夕方？"); bubble("通勤？").padding(.leading, 16); bubble("街？")
                    }
                    Spacer(minLength: 0)
                }
                head("一般的なイラスト", "見る人で解釈が変わる")
                Image(systemName: "arrowtriangle.down.fill").font(.system(size: 22)).frame(height: 54).accessibilityHidden(true)
                if let word = Library.shared.word("wait") {
                    HStack(spacing: 0) {
                        PictureView(word: word, side: side - 16, color: false).padding(8).background(Color.art)
                        VStack(spacing: 2) {
                            Text(word.w).font(.system(size: 36, weight: .heavy))
                            Text("待つ").font(.system(size: 20, weight: .bold))
                        }
                        .foregroundStyle(Color.onSun).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.sun)
                    }
                    .frame(height: side).modifier(Frame()).accessibilityElement(children: .combine)
                    .overlay(alignment: .topLeading) {  // from the words below to the clock
                        Arrow(from: side + 11).stroke(Color(red: 0.91, green: 0.125, blue: 0.165), style: StrokeStyle(lineWidth: (side - 16) * 0.027, lineCap: .round, lineJoin: .round))
                            .frame(width: side - 16, height: side - 16).padding(8).accessibilityHidden(true)
                    }
                }
                head("ピクトグラム", "大事なものを目立たせ直感的に理解する").padding(.top, 18)
                Spacer(minLength: 0)
                Button("次へ", action: go).buttonStyle(BigButton()).padding(.vertical, 16).accessibilityIdentifier("intro-next")
            }
            .frame(width: w).frame(maxWidth: .infinity)
        }
        .background(Color.paper.ignoresSafeArea())
        .foregroundStyle(Color.ink)
    }

    private func head(_ a: String, _ b: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(a).font(.system(size: 19, weight: .heavy))
            Text(b).font(.system(size: 14, weight: .bold)).foregroundStyle(Color.sub)
            Spacer(minLength: 0)
        }
        .lineLimit(1).minimumScaleFactor(0.7).frame(height: 24).padding(.top, 10)
    }
    private func bubble(_ t: String) -> some View {
        Text(t).font(.system(size: 20, weight: .heavy)).lineLimit(1).padding(.horizontal, 14).frame(height: 42).tile()
    }
    /// A bubble whose tail points down to the right, to the face beside it.
    private struct Answer: Shape {
        func path(in r: CGRect) -> Path {
            let q: CGFloat = 20, a = CGPoint(x: r.maxX - 62, y: r.maxY), b = CGPoint(x: r.maxX - 36, y: r.maxY), tip = CGPoint(x: r.maxX - 27, y: r.maxY + 15)
            return Path { p in
                p.move(to: b); p.addLine(to: tip); p.addLine(to: a)
                p.addArc(tangent1End: CGPoint(x: r.minX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.minY), radius: q)
                p.addArc(tangent1End: CGPoint(x: r.minX, y: r.minY), tangent2End: CGPoint(x: r.maxX, y: r.minY), radius: q)
                p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.minY), tangent2End: CGPoint(x: r.maxX, y: r.maxY), radius: q)
                p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.maxY), radius: q)
                p.closeSubpath()
            }
        }
    }
    /// One arc from outside the frame, right above the words, to the clock in the drawing of "wait" (600 by 600). Inside the frame it would pass for a part of the drawing.
    private struct Arrow: Shape {
        let from: CGFloat  // in points, below the top of the drawing
        func path(in r: CGRect) -> Path {
            let z = r.width / 600, from = CGPoint(x: 392, y: from / z), to = CGPoint(x: 312, y: 314)
            let side = CGPoint(x: (from.x + to.x) / 2 - (to.y - from.y) * 0.2, y: (from.y + to.y) / 2 + (to.x - from.x) * 0.2)
            let g = atan2(to.y - side.y, to.x - side.x)
            func wing(_ d: CGFloat) -> CGPoint { CGPoint(x: to.x - 56 * cos(g + d), y: to.y - 56 * sin(g + d)) }
            return Path { p in
                p.move(to: from); p.addQuadCurve(to: to, control: side)
                p.move(to: wing(0.62)); p.addLine(to: to); p.addLine(to: wing(-0.62))
            }.applying(CGAffineTransform(scaleX: z, y: z))
        }
    }
    private struct Frame: ViewModifier {
        func body(content: Content) -> some View {
            content.clipShape(RoundedRectangle(cornerRadius: 16)).overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.ink, lineWidth: 3) }
        }
    }
}

/// One line of the talk: who asks stands at the left, who answers at the right.
private struct Say: View {
    let text: String, answer: Bool
    init(_ text: String, answer: Bool = false) { self.text = text; self.answer = answer }
    var body: some View {
        HStack(spacing: 3) {
            if answer { Spacer(minLength: 0) } else { face }
            Text(verbatim: text).font(.system(size: 16, weight: .bold)).multilineTextAlignment(.leading).lineLimit(2).minimumScaleFactor(0.7)
                .padding(.vertical, 9).padding(.leading, answer ? 13 : 20).padding(.trailing, answer ? 20 : 13)
                .background { Bubble().fill(Color.slab).stroke(Color.ink, style: StrokeStyle(lineWidth: 2.5, lineJoin: .round)).scaleEffect(x: answer ? 1 : -1) }
            if answer { face } else { Spacer(minLength: 0) }
        }
    }
    private var face: some View { Smile().frame(width: 38, height: 38).accessibilityHidden(true) }
}

/// A bubble that points up, at the line it names.
private struct TipBubble: Shape {
    let tip: CGFloat
    func path(in r: CGRect) -> Path {
        let y = r.minY + 11, c: CGFloat = 9
        return Path { p in
            p.move(to: CGPoint(x: tip, y: r.minY)); p.addLine(to: CGPoint(x: tip + 6, y: y))
            p.addArc(tangent1End: CGPoint(x: r.maxX, y: y), tangent2End: CGPoint(x: r.maxX, y: r.maxY), radius: c)
            p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.maxY), radius: c)
            p.addArc(tangent1End: CGPoint(x: r.minX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: y), radius: c)
            p.addArc(tangent1End: CGPoint(x: r.minX, y: y), tangent2End: CGPoint(x: tip - 6, y: y), radius: c)
            p.addLine(to: CGPoint(x: tip - 6, y: y)); p.closeSubpath()
        }
    }
}

/// The curve of forgetting, and the days on which a word comes back.
private struct ForgetView: View {
    let go: () -> Void

    var body: some View {
        GeometryReader { g in
            let w = min(g.size.width, 420) - 48
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                VStack(spacing: 7) {
                    Say("このアプリの使い方は？")
                    Say("毎日10問\nピクトグラムのクイズを出すよ〜", answer: true)
                    Say("でもそれじゃすぐ忘れちゃうなぁ...")
                    Say("忘れる頃にもう一度\n復習クイズを出すから大丈夫だよ！", answer: true)
                }
                .padding(.bottom, 16)
                chart(w, low: g.size.height - 330 < 36 + w * 350 / 354)
                    .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.ink, lineWidth: 3) }
                    .accessibilityElement(children: .ignore).accessibilityLabel("縦は記憶、横は日にち。復習なしは忘れたまま、復習ありはクイズのたびに思い出す図")
                Spacer(minLength: 0)
                Button("学習開始", action: go).buttonStyle(BigButton()).padding(.vertical, 16).accessibilityIdentifier("intro-go")
            }
            .frame(width: w).frame(maxWidth: .infinity)
        }
        .background(Color.paper.ignoresSafeArea())
        .foregroundStyle(Color.ink)
    }

    /// The days that are shown: today and the first reviews. More of them would only be smaller.
    private static let shown = 3
    /// The tubes and the balls are rendered in Blender (ios/tools/bake/curve.py), once for a small iPhone and once for the others. The words stand at the same places here.
    private func chart(_ w: CGFloat, low: Bool) -> some View {
        let size = low ? CGSize(width: 327, height: 278) : CGSize(width: 354, height: 350), z = w / size.width, tall = size.height * z
        let left = 40 * z, right = 34 * z, step = (w - left - right) / CGFloat(Self.shown), foot = tall + 2, x = 14 * z
        let top = 46 * z, deep = tall - top, tip = left + step * 2.5  // the numbers of the curve in curve.py, half way between the last two days
        func says(_ t: String, _ c: Color, _ y: CGFloat) -> some View {
            let width: CGFloat = low ? 87 : 93, x = w - right + 14 - width
            return Text(t).font(.system(size: low ? 17 : 18, weight: .heavy)).foregroundStyle(c).frame(width: width, height: 28).padding(.top, 11)
                .background { TipBubble(tip: tip - x).fill(Color.slab).stroke(Color.ink, style: StrokeStyle(lineWidth: 2.5, lineJoin: .round)) }.offset(x: x, y: y + 6 * z)
        }
        return ZStack(alignment: .topLeading) {
            Image(low ? "bake_curve_low" : "bake_curve_big").resizable().interpolation(.high).frame(width: w, height: tall)
            Path { p in
                p.move(to: CGPoint(x: x - 6, y: 25)); p.addLine(to: CGPoint(x: x, y: 16)); p.addLine(to: CGPoint(x: x + 6, y: 25))
                p.move(to: CGPoint(x: x, y: 16)); p.addLine(to: CGPoint(x: x, y: foot)); p.addLine(to: CGPoint(x: w - 12, y: foot))
            }
            .stroke(Color.ink, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            HStack(spacing: 5) { Image(systemName: "brain.fill").font(.system(size: 17)); Text("記憶").font(.system(size: 16, weight: .heavy)) }.frame(height: 22).offset(x: x + 13, y: 9)
            HStack(spacing: 7) { Image("bake_quiz").resizable().frame(width: 17, height: 17); Text("クイズ").font(.system(size: 16, weight: .heavy)) }.frame(height: 22).frame(width: w - 14, alignment: .trailing).offset(y: 9)
            says("復習あり", .ink, top + deep * 0.187)
            says("復習なし", .sub, top + deep * 0.746)
            ForEach(0...Self.shown, id: \.self) { k in
                Text(k == 0 ? "今日" : "\(Study.gaps[k - 1])日後").font(.system(size: 16, weight: .heavy)).fixedSize().position(x: left + step * CGFloat(k), y: foot + 18)
            }
        }
        .frame(width: w, height: foot + 36)
    }
}

enum AppInfo {
    /// The name under the icon on the Home Screen.
    static let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "ロゼ"
}

/// After the first start: a few words on what to press, on the pages themselves, one after the other as in TimeSpinner. Who had the app before sees them only from the settings.
@MainActor @Observable
final class Tips {
    static let shared = Tips()
    enum Spot: String { case book, plan, gear, core, hide, month, start, pictures, tools }
    enum Page: Equatable { case tab(Int), plan, questions }  // the plan of the book; the page of the questions
    struct Tip { let at: Spot, on: Page, text: String }
    static let all = [
        Tip(at: .book, on: .tab(0), text: "単語帳はここで変更できるよ！"),
        Tip(at: .plan, on: .plan, text: "1日の単語数は5語から選択できるよ！\n選択したら「決定」をタップしてね！"),
        Tip(at: .gear, on: .tab(0), text: "設定はここだよ！\nアプリの使い方を確認できるよ！"),
        Tip(at: .core, on: .tab(3), text: "コアのイメージを絵で覚えられるよ！\n「クイズ」で確認してね！"),
        Tip(at: .hide, on: .tab(1), text: "「絵」「意味」を非表示にして、\n覚えた単語を確認できるよ！"),
        Tip(at: .month, on: .tab(2), text: "学習した日に色が付くよ！"),
        Tip(at: .start, on: .tab(0), text: "「学習開始」をタップすると、\n今日の問題が始まるよ！"),
        Tip(at: .pictures, on: .questions, text: "単語に合う絵を選んでね！"),
        Tip(at: .tools, on: .questions, text: "「ヒント」で選択肢が2つ減るよ！\n覚えた単語は「習得済み」にしてね！"),
    ]
    /// Where the parts of the pages are on the screen.
    var spots: [Spot: CGRect] = [:]
    private(set) var step: Int?
    private(set) var count = all.count  // without the page of the questions when nothing is left to learn today
    private(set) var open = UserDefaults.standard.bool(forKey: "tips.open") { didSet { UserDefaults.standard.set(open, forKey: "tips.open") } }

    var now: Tip? { step.map { Self.all[$0] } }
    var last: Bool { step == count - 1 }
    func begin() {
        #if DEBUG  // the other UI tests look at the pages without them
        if ProcessInfo.processInfo.environment["STAY"] != nil, ProcessInfo.processInfo.environment["TIPS"] == nil { return }
        #endif
        open = true
    }
    func start(questions: Bool) { guard open, step == nil else { return }; count = questions ? Self.all.count : Self.all.count - 2; step = 0 }
    /// From the settings: the first pages, then the words on the pages once more.
    func again() { UserDefaults.standard.set(false, forKey: "intro.seen") }
    func next() { if last { end() } else if let n = step { step = n + 1 } }
    func back() { if let n = step, n > 0 { step = n - 1 } }
    func end() { step = nil; open = false }
}
extension View {
    func tip(_ s: Tips.Spot) -> some View { onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { Tips.shared.spots[s] = $0 } }
}

/// The page is dark except for what the words name. A tap on the dark goes on.
struct TipsView: View {
    var on: Tips.Page?  // nil: on the four tabs
    @Environment(\.colorScheme) private var scheme
    @State private var late = false  // what the words name did not come: they stand in the middle
    private let tips = Tips.shared
    private static let tall: CGFloat = 116
    var body: some View {
        GeometryReader { g in
            if let t = tips.now, here(t.on) {
                let o = g.frame(in: .global).origin, spot = tips.spots[t.at], round = t.at == .start || t.at == .gear
                let r = (spot ?? .zero).offsetBy(dx: -o.x, dy: -o.y).insetBy(dx: -6, dy: -6), hole = Hole(r: spot == nil ? .zero : r, round: round ? r.width / 2 : 20)
                let below = t.at != .plan && r.maxY + 14 + Self.tall < g.size.height - 16  // under the wheels is the button the words speak of
                ZStack(alignment: .top) {
                    hole.fill(Color.black.opacity(0.62), style: FillStyle(eoFill: true)).contentShape(Pass(hole: hole, open: t.at == .start), eoFill: true)
                        .onTapGesture { p in if spot == nil || !hole.edge.contains(p) { go() } }.accessibilityHidden(true)
                    if spot != nil { hole.edge.stroke(Color.sun, lineWidth: 4).allowsHitTesting(false) }
                    if spot != nil || late {
                        words(t).frame(height: Self.tall, alignment: spot == nil || below ? .top : .bottom)
                            .offset(y: spot == nil ? (g.size.height - Self.tall) / 2 : below ? r.maxY + 14 : max(60, r.minY - 14 - Self.tall))
                    }
                }
                .id(t.at).transition(.opacity)
            }
        }
        .ignoresSafeArea().animation(.easeInOut(duration: 0.22), value: tips.step)
        .task(id: tips.step) { late = false; try? await Task.sleep(for: .seconds(1.5)); if !Task.isCancelled { late = true } }
    }
    private func here(_ p: Tips.Page) -> Bool { if case .tab = p { on == nil } else { on == p } }
    private func go() { Haptic.tap.play(); tips.next() }
    private func words(_ t: Tips.Tip) -> some View {
        VStack(spacing: 8) {
            Say(phrased(t.text)).accessibilityElement(children: .combine).accessibilityIdentifier("tip-" + t.at.rawValue)
            HStack(spacing: 8) {
                Text(verbatim: "\((tips.step ?? 0) + 1) / \(tips.count)").monospacedDigit().padding(.leading, 14)
                Button { Haptic.back.play(); tips.end() } label: { Text("スキップ").foregroundStyle(.white.opacity(0.72)).padding(.horizontal, 8).frame(height: 44).contentShape(Rectangle()) }.accessibilityIdentifier("tip-skip")
                Spacer(minLength: 0)
                if (tips.step ?? 0) > 0 {
                    Button { Haptic.back.play(); tips.back() } label: {
                        Text("ひとつ戻る").padding(.horizontal, 12).frame(height: 32).overlay { Capsule().strokeBorder(.white.opacity(0.6), lineWidth: 1.5) }.frame(height: 44).contentShape(Rectangle())
                    }.accessibilityIdentifier("tip-back")
                }
                Button(action: go) { Text(tips.last ? "完了" : "次へ").foregroundStyle(Color.onSun).padding(.horizontal, 16).frame(height: 32).background(Color.sun, in: Capsule()).frame(height: 44).contentShape(Rectangle()) }
                    .padding(.trailing, 6).accessibilityIdentifier("tip-next")
            }
            .buttonStyle(.plain).font(.system(size: 13, weight: .bold)).lineLimit(1).foregroundStyle(.white)
            .background(Color(white: scheme == .dark ? 0.2 : 0.11), in: Capsule()).overlay { if scheme == .dark { Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 1.5).allowsHitTesting(false) } }  // black on black has no edge
        }
        .padding(.horizontal, 20)
    }
    private struct Hole: Shape {
        let r: CGRect, round: CGFloat
        func path(in all: CGRect) -> Path { Path { p in p.addRect(all); p.addPath(edge) } }
        var edge: Path { Path(roundedRect: r, cornerRadius: round) }
    }
    /// Only the button that starts the questions can be pressed through the dark.
    private struct Pass: Shape {
        let hole: Hole, open: Bool
        func path(in all: CGRect) -> Path { open ? hole.path(in: all) : Path(all) }
    }
}
