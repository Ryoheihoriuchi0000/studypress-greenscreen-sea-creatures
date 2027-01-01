import SwiftUI

/// The name, the book, the circle of today with a button in each corner, and the numbers.
struct HomeView: View {
    let record: () -> Void
    @Environment(Study.self) private var study
    @Environment(PlusStore.self) private var store
    @Environment(Ads.self) private var ads
    @State private var manage = false
    @State private var session: Session?
    /// The page of the books: at the shelf, or at the plan, where the first words open it.
    private enum Books: Identifiable { case shelf, plan; var id: Self { self } }
    @State private var books: Books?
    @State private var settings = false
    @State private var buy = false
    @AppStorage(Hello.key) private var name = ""
    @Environment(\.openURL) private var openURL

    // As in TimeSpinner: 8 pt beside the circle, buttons of 50 pt, 8.4 pt between a button and the edge of the circle.
    private let gap: CGFloat = 8.4, side: CGFloat = 50

    var body: some View {
        GeometryReader { g in
            // The circle has one size, with and without an advertisement on the page: the room for it is always kept.
            let strip = AdStrip.height(g.size.width), full = g.size.height + (ads.canShow && ads.filled ? strip : 0), low = full < 640
            // On the iPhone SE and anything as low as that, the name gives its room to the circle.
            let d = max(160, min(g.size.width - 16, full - strip - (low ? 70 + 62 : 36 + 84 + 80) - gap * (low ? 3 : 4)))
            // The buttons, the book and the numbers end on the same line.
            let edge = max(8, g.size.width / 2 - side / 2 - ((gap + side) * (d + gap)).squareRoot())
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                if !low { Hello(name: name).frame(height: 36).padding(.horizontal, edge); Spacer(minLength: gap) }
                Button { books = .shelf } label: { book(low) }.buttonStyle(Touch()).accessibilityIdentifier("book").tip(.book).padding(.horizontal, edge)
                Spacer(minLength: gap)
                dial(d).frame(width: g.size.width, height: d)
                    .overlay(alignment: .topLeading) { corner(streak).padding(.leading, edge) }
                    .overlay(alignment: .topTrailing) { corner(pin("gear", "設定") { settings = true }).tip(.gear).padding(.trailing, edge) }
                    .overlay(alignment: .bottomLeading) { corner(review).padding(.leading, edge) }
                    .overlay(alignment: .bottomTrailing) { corner(crown).padding(.trailing, edge) }
                Spacer(minLength: gap)
                numbers(low).padding(.horizontal, edge)
                Spacer(minLength: gap)
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .background { Color.desk.ignoresSafeArea() }
        .fullScreenCover(item: $session) { s in Small { SessionView(session: s) } }
        .fullScreenCover(isPresented: $buy) { PlusView() }
        .fullScreenCover(item: $books) { b in Small { BooksView(plan: b == .plan) } }
        .sheet(isPresented: $settings) { SettingsView() }
        .manageSubscriptionsSheet(isPresented: $manage)
        .onAppear { study.refreshDay() }
        .onChange(of: Tips.shared.step) {  // the words go on to other pages, and back from them
            let on = Tips.shared.now?.on
            if on == .plan { books = .plan } else if books == .plan { books = nil }
            if on == .questions { if session == nil { session = Session(study: study) } } else if on != nil { session = nil }
        }
    }

    private func dial(_ d: CGFloat) -> some View {
        let done = study.newLeft.isEmpty && study.reviews.isEmpty
        let share = study.book.words.isEmpty ? 0 : Double(study.learned(in: study.book)) / Double(study.book.words.count)
        let says = "今日の\(study.today.ids.count.formatted())語　覚えた \(study.today.done.count)", title = !done ? "学習開始" : study.hasMore ? "次の\(study.perDay.formatted())語" : "全部覚えた"
        let go = {
            if Tips.shared.now?.at == .start { Tips.shared.next() }
            study.refreshDay()  // midnight can have passed since the page was drawn
            let done = study.newLeft.isEmpty && study.reviews.isEmpty
            if done, study.needsPlus { buy = true; return }
            if done { study.addMore() }
            session = Session(study: study)
        }
        return Dial(d: d, side: study.side, share: share, tint: .sun, says: says, title: title, off: done && !study.hasMore, go: go)
    }

    // MARK: the corners
    private func corner(_ v: some View) -> some View {
        v.frame(width: side, height: side).background { Disc() }
    }
    /// A button of the first page: an enamel pin on a round key.
    private func pin(_ name: String, _ label: String, _ on: Bool = true, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Pin(name: name, enamel: on ? .sun : nil).frame(width: side, height: side).contentShape(Circle()) }.buttonStyle(Touch(feel: .tap)).accessibilityLabel(label)
    }
    private var streak: some View {
        let n = study.streak
        return Button(action: record) {
            Pin(name: "flame").overlay {
                Text("\(n)").font(.system(size: 14, weight: .heavy)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5).foregroundStyle(Color.onSun).frame(width: 19).offset(y: 6)
            }
            .frame(width: side, height: side).contentShape(Circle())
        }
        .buttonStyle(Touch()).accessibilityLabel("連続日数 \(n)日").accessibilityIdentifier("days")
    }
    private var review: some View {
        pin("bubble", "レビューを書く") { openURL(URL(string: "https://apps.apple.com/app/id6852232717?action=write-review")!) }.accessibilityIdentifier("review")
    }
    /// Only its gold edge without Plus, filled with the accent color with it.
    private var crown: some View {
        pin("crown", study.plus ? "Plusプラン、有効" : "Plusプラン", study.plus) { if !study.plus { buy = true } else if !store.elsewhere, store.plan?.id != PlusStore.lifetime { manage = true } else { settings = true } }.accessibilityIdentifier("crown")
    }

    // MARK: the book and the numbers
    private func book(_ low: Bool) -> some View {
        HStack(spacing: 14) {
            BookCover(book: study.book)
            VStack(alignment: .leading, spacing: 1) {
                Text("単語帳").font(.system(size: 13)).foregroundStyle(Color.sub)
                Text(study.book.title).font(.system(size: 18, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
            }
            Spacer(minLength: 4)
            Text("変更").font(.system(size: 14, weight: .bold)).padding(.horizontal, 13).padding(.vertical, 6)
                .overlay { Capsule().strokeBorder(Color.ink.opacity(0.55), lineWidth: 0.9) }
        }
        .padding(.horizontal, 14).padding(.vertical, low ? 5 : 12)
        .background { Slab() }.contentShape(Rectangle())
    }
    private func numbers(_ low: Bool) -> some View {
        HStack(spacing: 0) {
            count("覚えた単語", study.learned(in: study.book), of: study.book.words.count)
            Rectangle().fill(rule).frame(width: 0.8)
            count("新しい単語", study.newLeft.count)
            Rectangle().fill(rule).frame(width: 0.8)
            count("復習", study.reviews.count)
        }
        .frame(height: 62).padding(.vertical, low ? 0 : 9)
        .overlay(alignment: .top) { Rectangle().fill(rule).frame(height: 0.8) }
        .overlay(alignment: .bottom) { Rectangle().fill(rule).frame(height: 0.8) }
    }
    private var rule: Color { .ink.opacity(0.3) }
    private func count(_ t: String, _ n: Int, of all: Int? = nil) -> some View {
        VStack(spacing: 0) {
            Text(t).font(.system(size: 13)).foregroundStyle(Color.sub)
            (Text(n.formatted()).font(.system(size: 34, weight: .bold)) + Text(all.map { " / " + $0.formatted() } ?? "").font(.system(size: 14, weight: .bold)))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
        }
        .frame(maxWidth: .infinity).padding(.horizontal, 4).accessibilityElement(children: .combine)
    }
}

/// Today's pictures in a circle; those of the next day are pale. The edge is how far the book is, the middle starts.
private struct Dial: View {
    let d: CGFloat, side: Study.Side, share: Double, tint: Color, says: String, title: String, off: Bool, go: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        // The rim and the groove are where they are in the rendering (ios/tools/bake).
        let R = d / 2, inner = d * 0.19, places = Array(zip(side.ids, Self.cells(side.ids.count, inner, R * 11 / 12)))
        ZStack {
            ZStack {
                Capsule().fill(Color.ware).padding(.bottom, -wall * d / 360)
                Canvas { g, z in paint(g, CGPoint(x: z.width / 2, y: z.height / 2), R, places) }.padding(-d / 8)  // room for the shadow
                ForEach(places, id: \.0) { id, c in
                    let m = (c.a + c.b) / 2, r = (c.r0 + c.r1) / 2
                    if let w = Library.shared.word(id) {
                        PictureView(word: w, side: c.z * 0.94, learned: side.done.contains(id), clear: true).opacity(side.next.contains(id) ? 0.35 : 1).offset(x: r * CGFloat(cos(m)), y: r * CGFloat(sin(m)))
                    }
                }
            }
            .compositingGroup()
            .accessibilityElement(children: .ignore).accessibilityLabel(says).accessibilityAddTraits(.isStaticText).accessibilityIdentifier("today")
            Button(action: go) { start(inner * 2) }.buttonStyle(Touch()).disabled(off).accessibilityIdentifier("start").tip(.start)
        }
        .frame(width: d, height: d)
    }

    /// The picture of the word that is next, on a key: white, or in the dark the gray of the words to come.
    private func start(_ z: CGFloat) -> some View {
        VStack(spacing: 2) {
            if let id = side.ids.first(where: { !side.done.contains($0) }), let w = Library.shared.word(id) { PictureView(word: w, side: z * 0.46, clear: true) }
            Text(title).font(.system(size: 15, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.6).foregroundStyle(Color.night.opacity(off ? 0.5 : 1))
        }
        .padding(z * 0.1).frame(width: z, height: z).background { ZStack { Capsule().fill(Color.ware).padding(.bottom, -wall * z / 136); Circle().fill(scheme == .dark ? Color.art : .ware).padding(z * 0.0735) }.overlay { Baked(name: "key", out: 1.5) } }.contentShape(Circle())
    }

    private func paint(_ g: GraphicsContext, _ c: CGPoint, _ R: CGFloat, _ places: [(String, Place)]) {
        func circle(_ r: CGFloat) -> Path { Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)) }
        func cell(_ p: Place) -> Path { Path { $0.addArc(center: c, radius: p.r1, startAngle: .radians(p.a), endAngle: .radians(p.b), clockwise: false); $0.addArc(center: c, radius: p.r0, startAngle: .radians(p.b), endAngle: .radians(p.a), clockwise: true); $0.closeSubpath() } }
        let whole = CGRect(x: c.x - R * 1.25, y: c.y - R * 1.25, width: R * 2.5, height: R * 2.5)
        g.fill(circle(R * 11 / 12), with: .color(.art))
        // What has been learned: a glaze, a little deeper along the edge.
        for (id, p) in places where side.done.contains(id) {
            let q = cell(p)
            g.fill(q, with: .color(.sun.opacity(0.74)))
            var pool = g; pool.clip(to: q); pool.addFilter(.blur(radius: 3)); pool.stroke(q, with: .color(.sun), lineWidth: 6)
        }
        g.draw(Image("bake_plate"), in: whole)
        // Lines cut into the plate: the light on one side, the shade on the other.
        for (_, p) in places { var l = g; l.translateBy(x: 0.35, y: 0.8); l.stroke(cell(p), with: .color(.white.opacity(scheme == .dark ? 0.3 : 0.85)), lineWidth: 0.9) }
        for (_, p) in places { g.stroke(cell(p), with: .color(.black.opacity(0.3)), lineWidth: 0.9) }
        guard share > 0 else { return }
        // How far the book is, in the groove.
        let arc = Path { $0.addArc(center: c, radius: R * 23 / 24, startAngle: .radians(-.pi / 2), endAngle: .radians(-.pi / 2 + 2 * .pi * max(0.004, min(1, share))), clockwise: false) }, line = StrokeStyle(lineWidth: R * 0.036, lineCap: .round)
        // It is lit: its light falls on the plate and on the page around it, and its middle is the brightest.
        for (wide, soft, much) in [(0.12, 0.05, 0.3), (0.06, 0.02, 0.55)] { var l = g; l.opacity = much; l.addFilter(.blur(radius: R * soft)); l.stroke(arc, with: .color(tint), style: StrokeStyle(lineWidth: R * wide, lineCap: .round)) }
        g.stroke(arc, with: .color(tint), style: line)
        var core = g; core.addFilter(.blur(radius: R * 0.005)); core.stroke(arc, with: .color(.white.opacity(0.8)), style: StrokeStyle(lineWidth: R * 0.014, lineCap: .round))
        g.drawLayer { l in
            l.opacity = 0.25; l.draw(Image("bake_tube"), in: whole)
            l.opacity = 1; l.blendMode = .destinationIn; l.stroke(arc, with: .color(.black), style: line)
        }
    }

    private typealias Place = (a: Double, b: Double, r0: CGFloat, r1: CGFloat, z: CGFloat)
    /// As many rings as make the pictures largest. The outer rings get more of them.
    private static func cells(_ n: Int, _ inner: CGFloat, _ outer: CGFloat) -> [Place] {
        var best: [Place] = [], top: CGFloat = 0
        for k in 1...5 where n >= k {
            let t = (outer - inner) / CGFloat(k), mid = (0..<k).map { outer - t * (CGFloat($0) + 0.5) }, sum = mid.reduce(0, +)
            var m = mid.map { max(1, Int((CGFloat(n) * $0 / sum).rounded())) }; m[0] += n - m.reduce(0, +)
            guard m[0] > 0 else { continue }
            let z = zip(m, mid).map { min(t, 2 * .pi * $1 / CGFloat($0)) }.min()! * 0.8
            guard z > top else { continue }
            top = z
            best = m.enumerated().flatMap { j, c in (0..<c).map { i in
                let w = 2 * Double.pi / Double(c), a = -Double.pi / 2 + w * Double(i)
                return (a, a + w, outer - t * CGFloat(j + 1), outer - t * CGFloat(j), min(z * 1.1, t * 0.86))
            } }
        }
        return best
    }
}
