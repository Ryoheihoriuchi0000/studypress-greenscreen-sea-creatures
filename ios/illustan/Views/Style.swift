import SwiftUI

extension Color {
    /// One gray by day, another one in the dark.
    private static func gray(_ day: Double, _ night: Double) -> Color { let k = Theme.shared.look; return Color(UIColor { let n = $0.userInterfaceStyle == .dark; return k.shade(n ? night : day, night: n) }) }
    /// Text and frames, and what they stand on. "night" is the black that stays black, on the accent color and on the books.
    static var ink: Color { gray(17 / 255, 0.95) }
    static var paper: Color { gray(1, 0.07) }
    static let night = Color(white: 17 / 255)
    /// The page about Plus: cards on gray.
    static var desk: Color { gray(0.955, 0.07) }
    static var sheet: Color { gray(1, 0.14) }
    /// The accent color: yellow, or the one chosen with Plus. "onSun" is the text on it, "sunPaper" what lies behind a drawing.
    static var sun: Color { Theme.shared.tone.color }
    static var onSun: Color { Theme.shared.tone.text }
    /// The accent color where nothing black stands on it: a dark one gets lighter in the dark.
    static var glow: Color { let day = UIColor(sun), night = UIColor(sunPaper); return Color(UIColor { $0.userInterfaceStyle == .dark ? night : day }) }
    /// Reviewed words in the chart: orange, or yellow where the accent color is close to orange itself.
    static var again: Color {
        var h: CGFloat = 0; UIColor(sun).getHue(&h, saturation: nil, brightness: nil, alpha: nil)
        return Tone(abs(h * 360 - 28) < 18 ? Tone.first : "FF8A1F").color
    }
    static var sunPaper: Color { Theme.shared.tone.ground }
    /// Behind words. In the dark the words are white, so it lets the page through.
    static var marker: Color { let t = Theme.shared.tone, day = UIColor(t.ground), night = UIColor(t.ground).withAlphaComponent(0.38); return Color(UIColor { $0.userInterfaceStyle == .dark ? night : day }) }
    /// The levels of an exam from easy to hard: green, blue, purple, pink, red. They do not follow the accent color.
    static func level(_ b: Book) -> Color { level(Library.shared.level(b)) }
    static func level(_ i: Int) -> Color {
        let c: [(Double, Double, Double)] = [(111, 220, 140), (134, 182, 255), (198, 166, 255), (255, 156, 203), (255, 130, 114)]
        let v = c[min(i, c.count - 1)]
        return Color(red: v.0 / 255, green: v.1 / 255, blue: v.2 / 255)
    }
    /// The circle on the right answer and the cross on a wrong one.
    static let right = Color(red: 230 / 255, green: 26 / 255, blue: 38 / 255), wrong = Color(red: 22 / 255, green: 104 / 255, blue: 232 / 255)
    static var line: Color { gray(0.87, 0.26) }
    static var track: Color { gray(0.9, 0.24) }
    static var sub: Color { gray(0.33, 0.72) }
    static var hint: Color { gray(0.45, 0.6) }
    /// The half of a switch that is chosen, on "track", and what erases.
    static var thumb: Color { gray(1, 0.42) }
    static let danger = Color(red: 215 / 255, green: 20 / 255, blue: 31 / 255)
    static var pale: Color { gray(0.82, 0.36) }
    static var off: Color { gray(0.7, 0.3) }
    static var far: Color { gray(0.72, 0.4) }
    static var knob: Color { gray(17 / 255, 0.55) }
    /// The plate, the buttons and the card of the first page. Not quite white, so that the light on an edge can be seen.
    static var ware: Color { gray(0.965, 0.19) }
    /// A card on a white page; in the dark it is lighter than the page, so that its edge can be seen.
    static var slab: Color { gray(1, 0.19) }
    /// Behind a drawing.
    static let art = Color(UIColor { $0.userInterfaceStyle == .dark ? Art.dimmed.ground : .white })
}

/// The light and shade of a form, rendered in Blender (ios/tools/bake): black or white with an alpha, to lay over any color.
struct Baked: View {
    let name: String
    var out: CGFloat = 1  // how much larger the picture is than the form
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        GeometryReader { g in
            Image("bake_" + name).resizable().interpolation(.high).frame(width: g.size.width * out, height: g.size.height * out).position(x: g.size.width / 2, y: g.size.height / 2)
        }
        .opacity(scheme == .dark ? 0.8 : 1).allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// The same kind of rendering for a form that is stretched (ios/tools/bake/solid.py). "cap" and "out" are its margin and what it takes around the form; "zoom" is for a corner that is not 16.
struct Form: View {
    let name: String, cap: CGSize, out: CGSize
    var zoom: CGFloat = 1
    var body: some View {
        GeometryReader { g in
            Image("bake_" + name).resizable(capInsets: EdgeInsets(top: cap.height, leading: cap.width, bottom: cap.height, trailing: cap.width))
                .frame(width: g.size.width / zoom + 2 * out.width, height: g.size.height / zoom + 2 * out.height).scaleEffect(zoom).position(x: g.size.width / 2, y: g.size.height / 2)
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
    static func box(_ n: String, _ r: CGFloat = 16) -> Form { Form(name: n, cap: CGSize(width: 46, height: 46), out: CGSize(width: 24, height: 24), zoom: r / 16) }
    static func tube(_ n: String) -> Form { Form(name: n, cap: CGSize(width: 24, height: 0), out: CGSize(width: 12, height: 12)) }
}

/// How high everything solid stands: its wall is seen below it.
let wall: CGFloat = 5
/// A flat round form with a wall below it. "side" is the frame it stands in; the rendering is for 50 pt.
struct Disc: View {
    var side: CGFloat = 50, ground: Color = .ware, glossy = false
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let k = side / 50
        Color.clear.background {
            ZStack {
                Capsule().fill(ground).overlay { Capsule().fill(Color.black.opacity(scheme == .dark ? 0.35 : 0)) }.frame(width: 48 * k, height: (48 + wall) * k).offset(y: (wall / 2 - 0.75) * k)
                Circle().fill(ground).frame(width: 47.4 * k, height: 47.4 * k).offset(y: -0.75 * k)
            }
        }
        .overlay { Baked(name: glossy ? "dot" : "disc", out: 1.7) }
    }
}
/// The same for a card or a button with corners of "r".
struct Slab: View {
    var r: CGFloat = 16, ground: Color = .ware, glossy = false
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        GeometryReader { g in
            let z = min(r / 16, g.size.height / 50), form = RoundedRectangle(cornerRadius: 16 * z)
            form.fill(ground).overlay { form.fill(Color.black.opacity(scheme == .dark ? 0.35 : 0)) }.frame(height: g.size.height + wall * z)
                .overlay(alignment: .top) { form.fill(ground).overlay { Form.box(glossy ? "gel" : "slab", 16 * z) }.frame(height: g.size.height) }
        }
    }
}

/// A bar of a chart: a beam with sharp edges, rendered in Blender (ios/tools/bake/beam.py). 26 pt high. The red one is lit; its light goes 16 pt around it.
struct Beam: View {
    let lit: Bool
    var body: some View {
        GeometryReader { g in
            Image("bake_beam_" + (lit ? "red\(g.size.width < 40 ? 22 : g.size.width < 90 ? 44 : 120)" : "gray"))
                .resizable(capInsets: EdgeInsets(top: 0, leading: 24, bottom: 0, trailing: 26)).frame(width: g.size.width + 32, height: 58).position(x: g.size.width / 2, y: g.size.height / 2)
        }
        .allowsHitTesting(false)
    }
}

/// An enamel pin with a metal edge, rendered in Blender (ios/tools/bake/pins.py). The enamel has the accent color.
struct Pin: View {
    let name: String
    /// nil: only the metal, with nothing in it.
    var enamel: Color? = .sun
    var size: CGFloat = 42
    var body: some View {
        ZStack {
            if let enamel {
                Image("pin_\(name)_fill").resizable().foregroundStyle(enamel)
                Image("pin_\(name)_glaze").resizable().interpolation(.high)
            }
            Image("pin_\(name)_metal").resizable().interpolation(.high)
        }
        .frame(width: size, height: size).accessibilityHidden(true)
    }
}

/// The head of a tab: its name, and at the right a smiling face that says two lines.
struct SayTitle: View {
    let name: String, first: String, second: String, id: String
    var by = false  // the second line is who said it
    var body: some View {
        HStack(spacing: 3) {
            Text(name).font(.system(size: 24, weight: .bold)).fixedSize().accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            VStack(alignment: by ? .trailing : .leading, spacing: 2) {
                Text(verbatim: first).font(.system(size: 12, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                Text(verbatim: second).font(.system(size: by ? 11 : 12, weight: by ? .medium : .bold)).foregroundStyle(by ? Color.sub : .ink).lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(.leading, 10).padding(.trailing, 17).padding(.vertical, 7).background { Bubble().fill(Color.slab).stroke(Color.ink, style: StrokeStyle(lineWidth: 2, lineJoin: .round)) }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
            Smile().frame(width: 40, height: 40).accessibilityHidden(true)
        }
        .frame(height: 58).padding(.horizontal, 20)
    }
}
/// A bubble whose tail points to the right, 7 wide.
struct Bubble: Shape {
    func path(in r: CGRect) -> Path {
        let x = r.maxX - 7, y = r.midY, q: CGFloat = 11
        return Path { p in
            p.move(to: CGPoint(x: x, y: y - 6)); p.addLine(to: CGPoint(x: r.maxX, y: y)); p.addLine(to: CGPoint(x: x, y: y + 6))
            p.addArc(tangent1End: CGPoint(x: x, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.maxY), radius: q)
            p.addArc(tangent1End: CGPoint(x: r.minX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.minY), radius: q)
            p.addArc(tangent1End: CGPoint(x: r.minX, y: r.minY), tangent2End: CGPoint(x: x, y: r.minY), radius: q)
            p.addArc(tangent1End: CGPoint(x: x, y: r.minY), tangent2End: CGPoint(x: x, y: r.maxY), radius: q)
            p.closeSubpath()
        }
    }
}
/// A smiling face, drawn like the faces of the drawings.
struct Smile: View {
    var body: some View {
        Canvas { g, z in
            let k = z.width / 40, line = GraphicsContext.Shading.color(.night)
            let face = Path(ellipseIn: CGRect(x: 2 * k, y: 2 * k, width: 36 * k, height: 36 * k))
            g.fill(face, with: .color(.sun)); g.stroke(face, with: line, lineWidth: 3 * k)
            for x in [14.0, 26] { g.fill(Path(ellipseIn: CGRect(x: (x - 2.2) * k, y: 13 * k, width: 4.4 * k, height: 5.4 * k)), with: line) }
            g.stroke(Path { p in p.move(to: CGPoint(x: 11.5 * k, y: 23 * k)); p.addQuadCurve(to: CGPoint(x: 28.5 * k, y: 23 * k), control: CGPoint(x: 20 * k, y: 34 * k)) }, with: line, style: StrokeStyle(lineWidth: 3 * k, lineCap: .round))
        }
    }
}

struct Cross: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
            p.move(to: CGPoint(x: r.maxX, y: r.minY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        }
    }
}

extension View {
    /// Takes its place either way.
    func shown(_ on: Bool, id: String) -> some View {
        ZStack {
            hidden().accessibilityHidden(true)
            if on { accessibilityIdentifier(id).transition(.opacity) }
        }
    }
    /// A tile that stands out from the page, without a frame. What lies on it must be clear: a ground of its own would cover the light on the edges.
    func tile(_ r: CGFloat = 16, on ground: Color = .slab, glossy: Bool = false) -> some View {
        background { Slab(r: r, ground: ground, glossy: glossy) }
    }
}

/// After an answer: the words that say how to go on. The page turns only on a tap.
struct TapOn: View {
    let id: String
    var body: some View {
        Text("画面をタップして次へ").font(.system(size: 16, weight: .bold)).foregroundStyle(Color.sub)
            .accessibilityAddTraits(.isButton).accessibilityIdentifier(id).frame(maxWidth: .infinity)
    }
}

struct BigButton: PrimitiveButtonStyle {
    var fill: Color?  // nil: the accent color
    var text: Color?  // on a color of its own
    var tone = Theme.shared.tone
    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role) { Haptic.main.play(); configuration.trigger() } label: { configuration.label }.buttonStyle(BigLook(fill: fill ?? tone.color, text: text ?? (fill == nil ? tone.text : .ink)))
    }
}
private struct BigLook: ButtonStyle {
    let fill: Color, text: Color
    @Environment(\.isEnabled) private var on
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 20, weight: .heavy)).foregroundStyle(on ? text : .white)
            .frame(maxWidth: .infinity).frame(height: 58)
            .background { if on { Slab(ground: fill, glossy: true) } else { RoundedRectangle(cornerRadius: 16).fill(Color.off) } }
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct Pill: PrimitiveButtonStyle {
    var filled = false
    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role) { Haptic.tap.play(); configuration.trigger() } label: { configuration.label }.buttonStyle(PillLook(filled: filled))
    }
}
private struct PillLook: ButtonStyle {
    let filled: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 14, weight: .bold)).foregroundStyle(filled ? Color.paper : .ink)
            .padding(.horizontal, 13).padding(.vertical, 6)
            .background(filled ? Color.ink : .paper, in: Capsule())
            .overlay { Capsule().strokeBorder(Color.ink, lineWidth: 2) }
            .contentShape(Capsule())
    }
}

struct Bar: View {
    var value: Double
    var tint: Color?  // with a black frame; nil: a tube in a groove, in the accent color
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                if let tint {
                    Capsule().fill(Color.track)
                    if value > 0 { Capsule().fill(tint).overlay { Capsule().strokeBorder(Color.ink, lineWidth: 2) }.frame(width: max(g.size.height, g.size.width * min(1, value))) }
                } else {
                    Capsule().fill(Color.ware).overlay { Form.tube("groove") }
                    if value > 0 { Capsule().fill(Color.sun).overlay { Form.tube("pipe") }.frame(width: max(24, (g.size.width - 4) * min(1, value)), height: 10).padding(.leading, 2) }
                }
            }
        }
        .frame(height: tint == nil ? 14 : 12).accessibilityHidden(true)
    }
}

/// A book in leather, rendered in Blender (ios/tools/bake/book.py) in gray and colored here. What it shows stands inside the pressed line on its front.
/// The numbers are in units of the rendering, where the front is 5 wide.
struct LeatherBook<Content: View>: View {
    let color: Color
    var tall = false, picked = false
    @ViewBuilder let content: Content
    var body: some View {
        GeometryReader { g in
            let u = g.size.width * 0.93 / 5, h: CGFloat = tall ? 6.92 : 6, name = tall ? "book_tall" : "book", x = g.size.width / 2, y = g.size.height / 2
            ZStack {
                ZStack {
                    Image(name + "_pages").resizable().interpolation(.high)
                    Image(name + "_fill").resizable().foregroundStyle(.white)
                    Image(name + "_fill").resizable().foregroundStyle(color)
                    Image(name + "_glaze").resizable().interpolation(.high)
                }
                .frame(width: 6.3 * u, height: (tall ? 8.302 : 7.35) * u).position(x: x + 0.168 * u, y: y + 0.168 * u).accessibilityHidden(true)
                if picked { RoundedRectangle(cornerRadius: 0.3 * u).strokeBorder(Color.ink, lineWidth: 2.5).frame(width: 5 * u + 5, height: h * u + 5).position(x: x - 0.168 * u, y: y - 0.168 * u) }
                content.frame(width: 3.1 * u, height: (h - 1.1) * u).position(x: x + 0.302 * u, y: y - 0.168 * u)
            }
        }
        .environment(\.colorScheme, .light)
    }
}

/// The small one with its number.
struct BookCover: View {
    let book: Book
    /// The name of a university gets just its own lines: with one to spare, 早稲田 would break in two instead of getting smaller.
    /// So does a name of three letters, as 難関大.
    private var whole: Bool { book.folder != nil || book.cover.count <= 3 }
    private var lines: Int { whole ? book.cover.split(separator: "\n").count : 2 }
    var body: some View {
        LeatherBook(color: .level(book)) { Text(book.cover).font(.system(size: 16, weight: .heavy)).foregroundStyle(Color.night).lineLimit(lines).minimumScaleFactor(0.45).multilineTextAlignment(.center).padding(.horizontal, whole ? -3 : 0) }
            .frame(width: 54, height: 64).accessibilityHidden(true)
    }
}

/// Text in the data marks the important part with * *.
func marked(_ s: String, underline: Bool) -> Text {
    s.split(separator: "*", omittingEmptySubsequences: false).enumerated().reduce(Text(verbatim: "")) { t, p in
        let x = Text(verbatim: String(p.element))
        return t + (p.offset % 2 == 1 ? (underline ? x.bold().underline() : x.fontWeight(.heavy)) : x)
    }
}

/// The word itself, as large as it can be; a long idiom takes two lines.
struct WordTitle: View {
    let word: Word, size: CGFloat
    var one = false  // always one line, however long (the question)
    var body: some View {
        if one {
            Text(verbatim: word.w).font(.system(size: size, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.4).fixedSize(horizontal: false, vertical: true)
        } else {
            let long = word.w.count > 22
            Text(verbatim: word.w).font(.system(size: long ? 27 : size, weight: .heavy)).lineLimit(long ? 2 : 1).minimumScaleFactor(0.45)
        }
    }
}

/// How far the questions are, on a square card divided by a slanting line. The same before and after the answer.
struct CountKey: View {
    let now: Int, total: Int
    var body: some View {
        ZStack {
            Slab(r: 12)
            Path { p in p.move(to: CGPoint(x: 39, y: 9)); p.addLine(to: CGPoint(x: 9, y: 39)) }.stroke(Color.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round))
            Text(verbatim: "\(now)").font(.system(size: 16, weight: .heavy)).offset(x: -10, y: -10)
            Text(verbatim: "\(total)").font(.system(size: 15, weight: .heavy)).offset(x: 9, y: 10)
        }
        .monospacedDigit().minimumScaleFactor(0.6).frame(width: 48, height: 48)
        .accessibilityElement(children: .ignore).accessibilityLabel("\(now) / \(total)").accessibilityAddTraits(.isStaticText).accessibilityIdentifier("count")
    }
}

/// The text in two lines of about one length: no word is left alone on the second line, nothing is broken in the middle.
func balanced(_ pieces: [String], _ separator: String, _ font: UIFont) -> String {
    func width(_ s: String) -> CGFloat { (s as NSString).size(withAttributes: [.font: font]).width }
    let two = (1..<max(1, pieces.count)).map { (pieces[..<$0].joined(separator: separator), pieces[$0...].joined(separator: separator)) }
    guard let best = two.min(by: { max(width($0.0), width($0.1)) < max(width($1.0), width($1.1)) }) else { return pieces.joined(separator: separator) }
    return best.0 + "\n" + best.1
}

struct Pron: View {
    let word: Word
    var side: HorizontalAlignment = .leading
    var single = false  // always one line: a long one gets smaller
    /// On one line when it fits, otherwise one under the other.
    var body: some View {
        Group {
            if single {  // one text, so that both get smaller together and nothing is cut off
                (Text(verbatim: word.ip + "\u{2002}\u{2002}") + marked(whole, underline: false)).lineLimit(1).minimumScaleFactor(0.45).fixedSize(horizontal: false, vertical: true)  // small only for width, never because the screen is full
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 14) { both }.lineLimit(1).fixedSize()
                    VStack(alignment: side, spacing: 2) { both }.multilineTextAlignment(side == .center ? .center : .leading)
                }
            }
        }
        .font(.system(size: 16))
    }
    @ViewBuilder private var both: some View {
        Text(verbatim: word.ip)
        marked(whole, underline: false)
    }
    /// An idiom goes to the next line between its words, never inside one (U+2060 holds the letters together).
    private var whole: String {
        word.kn.split(separator: " ").map { $0.map(String.init).joined(separator: "\u{2060}") }.joined(separator: " ")
    }
}

struct PageHead<L: View, R: View>: View {
    let title: String
    @ViewBuilder var left: L
    @ViewBuilder var right: R
    var body: some View {
        ZStack {
            Text(title).font(.system(size: 18, weight: .bold)).accessibilityAddTraits(.isHeader)
            HStack { left; Spacer(); right }
        }
        .padding(.horizontal, 20).frame(height: 52)
    }
}

struct IconButton: View {
    let name: String, label: String
    var size: CGFloat = 22
    var feel: Haptic?  // nil: "back" for close and back, "tap" for the rest
    var ink = Color.ink
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            ZStack {
                if name.hasSuffix(".fill") { Image(systemName: name).foregroundStyle(Color.sun); Image(systemName: String(name.dropLast(5))) } else { Image(systemName: name) }
            }
            .font(.system(size: size, weight: .bold)).foregroundStyle(ink)
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: feel ?? (label == "閉じる" || label == "戻る" ? .back : .tap))).accessibilityLabel(label)
    }
}

/// Letters that stay in one line.
func held(_ s: String) -> String { s.map(String.init).joined(separator: "\u{2060}") }
/// Japanese in a narrow place: a second line starts at the next phrase, never inside a word (U+2060 holds the letters together).
/// `loose`: also inside brackets and before them, for large words in half a screen.
func phrased(_ s: String, loose: Bool = false) -> String {
    let c = Array(s)
    var o = "", inside = false
    for i in c.indices {
        o.append(c[i])
        if c[i] == "（" { inside = true } else if c[i] == "）" { inside = false }
        guard i + 1 < c.count else { break }
        let head = String(c[...i]), rest = c.count - i - 1
        let open = loose && c[i + 1] == "（"
        let end = open || "）、をに".contains(c[i]) || head.hasSuffix("から") || head.hasSuffix("ければ")
        if (inside && !loose) || (i < 2 && !open) || rest < 2 || !end || "）、も".contains(c[i + 1]) { o.append("\u{2060}") }
    }
    return o
}
/// A longer text, in lines that end between two words: never inside one, and never before what belongs to the word in front of it.
func worded(_ s: String) -> String {
    let n = s as NSString, t = CFStringTokenizerCreate(nil, n, CFRange(location: 0, length: n.length), kCFStringTokenizerUnitWord, Locale(identifier: "ja") as CFLocale)
    var starts: Set<Int> = []
    while !CFStringTokenizerAdvanceToNextToken(t).isEmpty { starts.insert(CFStringTokenizerGetCurrentTokenRange(t).location) }
    func kind(_ c: Character) -> Int { ("ぁ"..."ん").contains(c) ? 1 : ("ァ"..."ヶ").contains(c) || c == "ー" ? 2 : ("一"..."龥").contains(c) ? 3 : c.isNumber ? 4 : 0 }
    var o = "", at = 0, last: Character = " ", inside = false
    for c in s {
        let a = kind(last), b = kind(c), word = starts.contains(at) && b != 1 && (a != b || b == 0) && !(a == 4 && b == 3) && !"「（".contains(last)
        let free = !inside && !"、。」）・ ".contains(c) && ("、。・）".contains(last) || "「（".contains(c) || word)
        if at > 0, !free, c != " ", last != " " { o.append("\u{2060}") }
        if c == "「" { inside = true } else if c == "」" { inside = false }
        o.append(c); last = c; at += c.utf16.count
    }
    return o
}
