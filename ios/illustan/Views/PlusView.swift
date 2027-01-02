import SwiftUI
import StoreKit

/// The page about Plus is always red: it does not take the accent color.
private let plusRed = Tone("E61A26")

/// Told once to whoever was given Plus for good (PlusStore.gift).
struct GiftView: View {
    /// A plan is being paid for: it does not end by itself.
    var paying = false
    let close: () -> Void
    private static let parts = [("infinity", "1日の単語数の上限なし"), ("paintpalette", "カラーのピクトグラム"), ("paintbrush.pointed", "アクセントカラーの変更"), ("circle.lefthalf.filled", "外観モードの変更"), ("rectangle.slash", "広告なし")]  // the names on the page about Plus
    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 4) {
                Pin(name: "crown", enamel: Tone(Tone.first).color, size: 76)
                Text("アプリ公開記念").font(.system(size: 28, weight: .heavy)).foregroundStyle(plusRed.text).lineLimit(1).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
            }
            .padding(.top, 20).padding(.bottom, 18).frame(maxWidth: .infinity).background { Confetti() }.background(plusRed.color)
            VStack(spacing: 18) {
                Text("Plusプランを\n永久無料でプレゼント").font(.system(size: 20, weight: .heavy)).multilineTextAlignment(.center).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 11) {
                    ForEach(Self.parts, id: \.0) { p in
                        HStack(spacing: 10) {
                            Image(systemName: p.0).font(.system(size: 16, weight: .bold)).foregroundStyle(plusRed.color).frame(width: 26).accessibilityHidden(true)
                            Text(p.1).font(.system(size: 15, weight: .bold))
                        }
                    }
                }
                if paying { Text("契約中のプランは、\nApp Store でいつでも解約できます。").font(.system(size: 14)).foregroundStyle(Color.sub).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("gift-paying") }
                Button("OK", action: close).buttonStyle(BigButton(tone: plusRed)).accessibilityIdentifier("gift-ok")
            }
            .padding(20)
        }
        .foregroundStyle(Color.ink).background(Color.sheet).clipShape(RoundedRectangle(cornerRadius: 24))
        .frame(maxWidth: 330).padding(.horizontal, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.black.opacity(0.6).ignoresSafeArea())
        .contentShape(Rectangle()).dynamicTypeSize(.large).accessibilityElement(children: .contain).accessibilityAddTraits(.isModal)
        .onAppear { Haptic.main.play() }
    }
}
/// Small pieces of paper, always in the same places, and none behind the crown and the name.
private struct Confetti: View {
    private static let bits: [(x: CGFloat, y: CGFloat, turn: Double, tint: Int)] = [(0.06, 0.16, 20, 0), (0.15, 0.42, -35, 1), (0.24, 0.13, 60, 2), (0.05, 0.63, 75, 3), (0.28, 0.47, 10, 0), (0.34, 0.22, -20, 3), (0.11, 0.85, 40, 2), (0.66, 0.2, 35, 1), (0.73, 0.46, -60, 2), (0.79, 0.12, 15, 3), (0.86, 0.38, 50, 0), (0.95, 0.18, -25, 2), (0.94, 0.62, 30, 1), (0.89, 0.86, -70, 3)]
    private static let tints = [Tone.first, "FFFFFF", "5AC8FA", "FF9EC4"].map { Tone($0).color }
    var body: some View {
        Canvas { c, z in
            for b in Self.bits {
                var c = c
                c.translateBy(x: b.x * z.width, y: b.y * z.height); c.rotate(by: .degrees(b.turn))
                c.fill(Path(roundedRect: CGRect(x: -6, y: -3.5, width: 12, height: 7), cornerRadius: 1.5), with: .color(Self.tints[b.tint]))
            }
        }
        .accessibilityHidden(true)
    }
}

/// What Plus does, then the yearly price beside the free plan, then every plan.
struct PlusView: View {
    @Environment(Study.self) private var study
    @Environment(PlusStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var step = 1
    @State private var pick = PlusStore.yearly
    @State private var note: String?
    @State private var manage = false
    @State private var late = false
    @State private var room: CGFloat = 0  // between the title and the price
    @Environment(\.colorScheme) private var scheme

    var body: some View { Small { page } }
    private var page: some View {
        VStack(spacing: 0) {
            // The title stays: scrolled up, the page would lie under the clock.
            PageHead(title: "Plusプラン") {
                IconButton(name: "chevron.left", label: "戻る", ink: plusRed.text) { if step > 1 { step -= 1 } else { dismiss() } }.padding(.leading, -14).accessibilityIdentifier("plus-back")
            } right: { EmptyView() }
            .foregroundStyle(plusRed.text).frame(maxWidth: 560).frame(maxWidth: .infinity).environment(\.colorScheme, .light).background(plusRed.color.ignoresSafeArea(edges: scheme == .dark ? [] : .top))  // in the dark the clock is white
            ScrollView {
                VStack(spacing: 0) {
                    if step == 2 { Color.clear.frame(height: 4) } else { headline.foregroundStyle(plusRed.text).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7).frame(minHeight: 34).padding(.horizontal, 20).padding(.bottom, 12) }
                    Group { switch step { case 1: if study.plus { VStack(spacing: 14) { status; what; if store.plan.map({ !PlusStore.forGood($0.id) }) ?? false { terms.padding(.top, 4) }; links(restore: false); if !store.elsewhere, store.plan.map({ !PlusStore.forGood($0.id) }) ?? false { Button("サブスクリプションを管理・解約") { manage = true }.buttonStyle(BigButton(fill: .paper)).accessibilityIdentifier("plus-manage") } } } else { what }; case 2: compare; default: plans } }.padding(.horizontal, 20)
                }
                .frame(maxWidth: 560).frame(maxWidth: .infinity)
                .background(alignment: .top) {
                    UnevenRoundedRectangle(bottomLeadingRadius: 40, bottomTrailingRadius: 40).fill(plusRed.color).frame(height: 1000 + 88).offset(y: -1000)
                }
                .padding(.bottom, step == 2 ? 10 : 16)
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { room = $0 }
            .id(step).scrollBounceBehavior(.basedOnSize)
            if !study.plus { bottom.padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 12).frame(maxWidth: 560) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.desk).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .manageSubscriptionsSheet(isPresented: $manage)
        .onChange(of: study.plus) { step = 1 }
        // The App Store may never answer: after 30 seconds the page can be closed again.
        .task(id: store.busy) { late = false; if store.busy { try? await Task.sleep(for: .seconds(30)); if !Task.isCancelled { late = true } } }
        .overlay { if store.busy, !late { ProgressView().controlSize(.large).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.paper.opacity(0.6)) } }
        .task { await store.load() }
        .alert(note ?? "", isPresented: Binding(get: { note != nil }, set: { if !$0 { note = nil } })) { Button("OK") { Haptic.tap.play() } }
        .onChange(of: note) { _, n in if n != nil { Haptic.warn.play() } }
    }

    // MARK: bought
    /// The plan that is on, until when, and the way to change or end it. The same lines as in the sister apps.
    private var status: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("有効", systemImage: "checkmark.seal.fill").font(.system(size: 17, weight: .heavy)).accessibilityIdentifier("plus-active")
            if let p = store.plan {
                HStack { Text("契約中のプラン"); Spacer(minLength: 12); Text(p.name).fontWeight(.heavy) }.font(.system(size: 16, weight: .bold))
                if PlusStore.forGood(p.id) { Text(p.id == PlusStore.gift ? "無期限" : "無期限（買い切り）").font(.system(size: 14)).foregroundStyle(Color.sub) }
                else {
                    if let d = p.end {
                        let day = d.formatted(.dateTime.year().month().day().locale(Locale(identifier: "ja_JP")))
                        Text(store.elsewhere ? "期限：\(day)" : p.renews ? "次回更新日：\(day)" : "\(day)まで使えます（解約済み）").font(.system(size: 14)).foregroundStyle(Color.sub)
                    }
                }
            }
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.sheet, in: RoundedRectangle(cornerRadius: 18))
    }

    // MARK: 1
    /// The example is the same for everybody: the whole book of TOEIC 860.
    private static let example = Library.shared.books.first { $0.id == "toeic/860" }!
    private func days(_ n: Int) -> Int { (Self.example.words.count + n - 1) / n }
    private var headline: Text {
        if step == 3 { return Text("App Store でいつでも解約できます").font(.system(size: 17, weight: .bold)) }
        // When it does not fit in one line, the second one starts at the name of the book, never inside it.
        let n = "\(days(50))日", book = "（\(Self.example.title)）"
        let line = Text(held("1日50語なら") + "\u{2060}").font(.system(size: 17, weight: .bold)) + Text(held(n) + "\u{2060}").font(.system(size: 24, weight: .heavy)) + Text(held("で完了") + held(book)).font(.system(size: 17, weight: .bold))
        return line.accessibilityLabel(Text("1日50語なら\(n)で完了\(book)"))
    }
    /// The heading of one part, on a small red block like the button below.
    private func title(_ text: String, _ icon: String, _ size: CGFloat) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: size, weight: .bold))
            Text(text).font(.system(size: 18, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .foregroundStyle(plusRed.text).padding(.horizontal, 14).frame(height: 36)
        .background { Slab(r: 10, ground: plusRed.color, glossy: true) }.padding(.bottom, 3).frame(maxWidth: .infinity)
    }
    private var what: some View {
        VStack(alignment: .leading, spacing: 18) {
        VStack(alignment: .leading, spacing: 14) {
            title("1日の単語数の上限なし", "infinity", 26)
            ForEach([10, 30, 50], id: \.self) { n in
                HStack(spacing: 12) {
                    Text("\(n)語").font(.system(size: 15, weight: .bold)).frame(width: 48, alignment: .leading)
                    GeometryReader { g in
                        HStack(spacing: 8) {
                            Beam(lit: n > 10).frame(width: max(20, (g.size.width - 76) * CGFloat(days(n)) / CGFloat(days(10))))
                            Text("\(days(n))日").font(.system(size: n > 10 ? 22 : 16, weight: n > 10 ? .heavy : .bold)).fixedSize()
                        }
                        .frame(height: g.size.height)
                    }
                    .frame(height: 26)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        Rectangle().fill(Color.line).frame(height: 2)
        colors
        Rectangle().fill(Color.line).frame(height: 2)
        accents
        Rectangle().fill(Color.line).frame(height: 2)
        looks
        Rectangle().fill(Color.line).frame(height: 2)
        // Always here, whatever the switch on the website says, and without the places of the advertisements: they can change.
        VStack(alignment: .leading, spacing: 14) {
            title("広告なし", "rectangle.slash", 24)
            HStack(spacing: 28) { page("start", 20).overlay { cross.padding(.horizontal, 24).padding(.vertical, 70) }; page("strip", 20).overlay(alignment: .bottom) { cross.padding(.horizontal, 24).frame(height: 24).padding(.bottom, 24) } }.frame(maxWidth: 300).frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore).accessibilityLabel("起動広告とバナー広告なし")
        }
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.sheet, in: RoundedRectangle(cornerRadius: 18))
    }

    private var colors: some View {
        VStack(alignment: .leading, spacing: 10) {
            title("カラーのピクトグラム", "paintpalette", 26)
            ForEach([false, true], id: \.self) { c in
                HStack(spacing: 8) {
                    ForEach(["wound", "stroke", "die", "success", "field"].compactMap { Library.shared.word($0) }) { w in
                        GeometryReader { g in PictureView(word: w, side: g.size.width, color: c) }
                            .aspectRatio(1, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Color.ink, lineWidth: 2) }
                    }
                }
                .accessibilityElement().accessibilityLabel(c ? "カラーのピクトグラム" : "白黒のピクトグラム")
            }
            (Text("思い出せた画像の数が").font(.system(size: 15, weight: .bold)) + Text("1.4倍").font(.system(size: 22, weight: .heavy))).padding(.top, 4)
            ForEach([(name: "白黒", n: 6.15), (name: "カラー", n: 8.71)], id: \.name) { r in
                HStack(spacing: 12) {
                    Text(r.name).font(.system(size: 15, weight: .bold)).frame(width: 52, alignment: .leading)
                    GeometryReader { g in
                        HStack(spacing: 8) {
                            Beam(lit: r.n > 7).frame(width: max(20, (g.size.width - 88) * r.n / 8.71))
                            Text("\(r.n, format: .number.precision(.fractionLength(2)))枚").font(.system(size: r.n > 7 ? 19 : 15, weight: r.n > 7 ? .heavy : .bold)).fixedSize()
                        }
                        .frame(height: g.size.height)
                    }
                    .frame(height: 22)
                }
                .accessibilityElement(children: .combine)
            }
            Text("大学生34人が、カラーと白黒の画像を15枚ずつ見た後に思い出せた平均。出典：Duman, Aytulum (2026), Faculty of Letters Journal of Social Sciences 50(2)")
                .font(.system(size: 11)).foregroundStyle(Color.sub).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var accents: some View {
        VStack(alignment: .leading, spacing: 14) {
            title("アクセントカラーの変更", "paintbrush.pointed", 24)
            HStack(spacing: 0) {
                ForEach(Array(Tone.presets.enumerated()), id: \.offset) { i, p in
                    if i > 0 { Spacer(minLength: 2) }
                    Circle().fill(Tone(p.hex).color).overlay { Circle().strokeBorder(Color.ink, lineWidth: 2) }.frame(maxWidth: 24).aspectRatio(1, contentMode: .fit)
                }
                Spacer(minLength: 2)
                Wheel().overlay { Circle().strokeBorder(Color.ink, lineWidth: 2) }.frame(maxWidth: 24).aspectRatio(1, contentMode: .fit)
            }
            pages(["aqua", "blue", "orange", "pink"])
        }
        .frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .ignore).accessibilityLabel("アクセントカラーの変更")
    }

    private var looks: some View {
        VStack(alignment: .leading, spacing: 14) {
            title("外観モードの変更", "circle.lefthalf.filled", 24)
            HStack(spacing: 2) {
                ForEach(Look.allCases, id: \.self) { l in
                    VStack(spacing: 5) {
                        Image(uiImage: l.dot(dark: scheme == .dark)).resizable().frame(width: 28, height: 28)
                        Text(l.name).font(.system(size: 10, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            pages(["light", "cream", "navy", "forest"])
        }
        .frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .ignore).accessibilityLabel("外観モードの変更")
    }

    /// The first page of the app as it is, in an iPhone. ios/tools/homes.py makes the pictures.
    private func page(_ name: String, _ round: CGFloat) -> some View {
        Image("page_" + name).resizable().aspectRatio(contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: round, style: .continuous))
            .padding(3).background(Color.night, in: RoundedRectangle(cornerRadius: round + 3, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: round + 3, style: .continuous).strokeBorder(Color.track, lineWidth: 1) }
    }
    private func pages(_ names: [String]) -> some View {
        HStack(spacing: 8) { ForEach(names, id: \.self) { page($0, 10) } }.frame(maxWidth: 380).frame(maxWidth: .infinity)
    }
    private var cross: some View {
        Cross().stroke(.white, style: StrokeStyle(lineWidth: 11, lineCap: .round)).overlay { Cross().stroke(plusRed.color, style: StrokeStyle(lineWidth: 7, lineCap: .round)) }
    }

    // MARK: 2
    /// The lines of the table share the height that is left on this iPhone, all the same: nothing is empty above the price, and all of them are seen at once on the smallest one too.
    private var row: CGFloat { max(26, ((room - 14) / 7).rounded(.down)) }
    private var compare: some View {
        VStack(spacing: 0) {
            line(top: true) { Text("") } _: { tag("無料", Color(white: 0.4), .white).scaleEffect(min(1, (row - 4) / 32)) } _: { tag("Plus", plusRed.color, plusRed.text).scaleEffect(min(1, (row - 4) / 32)) }
            line { Text("1日の単語数") } _: { Text("10語まで").foregroundStyle(Color.sub) } _: { cell("上限なし") { Image(systemName: "infinity").font(.system(size: 19, weight: .heavy)) } }
            line { Text("ピクトグラム") } _: { cell("白黒", false) { drawing(false) } } _: { cell("カラー") { drawing(true) } }
            line { Text("アクセントカラー") } _: { cell("黄色", false) { dot(Tone.presets[0].hex) } } _: { cell("選べる") { HStack(spacing: -7) { ForEach([4, 1, 2], id: \.self) { dot(Tone.presets[$0].hex) } } } }
            line { Text("外観モード") } _: { cell("白", false) { shade(.light) } } _: { cell("選べる") { HStack(spacing: -7) { ForEach([Look.cream, .navy, .forest], id: \.self) { shade($0) } } } }
            line { Text("広告") } _: { cell("あり", false) { phone(0.26) } } _: { cell("なし") { phone(0) } }
            line { Text("復習と記録") } _: { ring(Color.sub) } _: { ring(Color.ink) }
        }
        .font(.system(size: 16, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
        .background(alignment: .trailing) { plusRed.color.opacity(0.2).frame(width: 114) }
        .background(Color.sheet).clipShape(RoundedRectangle(cornerRadius: 18))
    }
    private func line<A: View, B: View, C: View>(top: Bool = false, @ViewBuilder _ a: () -> A, @ViewBuilder _ b: () -> B, @ViewBuilder _ c: () -> C) -> some View {
        HStack(spacing: 0) {
            a().frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 16)
            b().frame(width: 100)
            c().frame(width: 114)
        }
        .frame(height: row).accessibilityElement(children: .combine)
        .overlay(alignment: .top) { if !top { Rectangle().fill(Color.line).frame(height: 2) } }
    }
    private func tag(_ t: String, _ back: Color, _ front: Color) -> some View {
        Text(t).font(.system(size: 16, weight: .heavy)).foregroundStyle(front).frame(width: 76, height: 32).background(back, in: Capsule())
    }
    /// A small picture and its word.
    private func cell<P: View>(_ t: String, _ plus: Bool = true, @ViewBuilder _ picture: () -> P) -> some View {
        HStack(spacing: 5) { picture().accessibilityHidden(true); Text(t).fontWeight(plus ? .heavy : .bold).foregroundStyle(plus ? Color.ink : Color.sub).fixedSize() }
    }
    @ViewBuilder private func drawing(_ color: Bool) -> some View {
        let z = min(34, row - 7)
        if let w = Library.shared.word("die") {
            PictureView(word: w, side: z, color: color).clipShape(RoundedRectangle(cornerRadius: 7)).overlay { RoundedRectangle(cornerRadius: 7).strokeBorder(Color.ink, lineWidth: 1.5) }
        }
    }
    private func dot(_ hex: String) -> some View { Circle().fill(Tone(hex).color).overlay { Circle().strokeBorder(Color.ink, lineWidth: 1.5) }.frame(width: 18, height: 18) }
    private func shade(_ l: Look) -> some View { Image(uiImage: l.dot(dark: scheme == .dark)).resizable().frame(width: 18, height: 18) }
    /// A phone; the gray part of its screen is the advertisement.
    private func phone(_ ad: CGFloat) -> some View {
        let h = min(30, row - 8)
        return RoundedRectangle(cornerRadius: 4).fill(Color.paper)
            .overlay(alignment: .bottom) { Rectangle().fill(Color.hint).frame(height: h * ad) }
            .clipShape(RoundedRectangle(cornerRadius: 4)).overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(Color.ink, lineWidth: 2) }.frame(width: h * 0.56, height: h)
    }
    private func ring(_ c: Color) -> some View { Circle().strokeBorder(c, lineWidth: 3).frame(width: 19, height: 19).accessibilityLabel("あり") }

    // MARK: 3
    private var plans: some View {
        VStack(spacing: 14) {
            plan(PlusStore.yearly) {
                VStack(alignment: .leading, spacing: 4) { Text("年額プラン").font(.system(size: 19, weight: .heavy)); Text("12か月 \(price(PlusStore.yearly))").font(.system(size: 17, weight: .bold)) }
                Spacer()
                if let m = perMonth { Text("1か月あたり\(m)").font(.system(size: 13)).foregroundStyle(Color.sub) }  // what is really paid stands out
            }
            plan(PlusStore.monthly) {
                Text("月額プラン").font(.system(size: 19, weight: .heavy)); Spacer(); Text("\(price(PlusStore.monthly))/月").font(.system(size: 17, weight: .bold))
            }
            plan(PlusStore.lifetime) {
                Text("買い切り").font(.system(size: 19, weight: .heavy)); Text("支払いは1回だけ").font(.system(size: 13)).foregroundStyle(Color.sub); Spacer(); Text(price(PlusStore.lifetime)).font(.system(size: 17, weight: .bold))
            }
        }
    }
    /// The three plans share the height that is left, all the same: nothing is empty under them. 90: the line above them, the gaps and the margin below.
    private var card: CGFloat { max(0, ((room - 90) / 3).rounded(.down)) }
    private func plan<V: View>(_ id: String, @ViewBuilder _ v: () -> V) -> some View {
        let on = pick == id, best = id == PlusStore.yearly
        return Button { pick = id } label: {
            HStack(spacing: 10) { v() }.lineLimit(1).minimumScaleFactor(0.7)
                .padding(.horizontal, 22).padding(.top, best ? 34 : 24).padding(.bottom, best ? 18 : 24).frame(minHeight: card)
                .background(Color.sheet)
                .overlay(alignment: .topLeading) {
                    if best {
                        Text("お買い得").font(.system(size: 14, weight: .heavy)).foregroundStyle(plusRed.text).padding(.horizontal, 14).frame(height: 30)
                            .background(plusRed.color, in: UnevenRoundedRectangle(bottomTrailingRadius: 12))
                    }
                }
                .overlay(alignment: .topTrailing) {
                    if best, let t = store.trial { Text("\(t)無料").font(.system(size: 14, weight: .heavy)).foregroundStyle(plusRed.color).padding(.trailing, 22).frame(height: 34) }
                }
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(on ? Color.ink : Color.pale, lineWidth: on ? 3 : 2) }
                .contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: .pick)).accessibilityIdentifier(id).accessibilityAddTraits(on ? .isSelected : [])
    }
    private func price(_ id: String) -> String { store.products[id]?.displayPrice ?? "—" }
    private var perMonth: String? { sum(PlusStore.yearly) { $0 / 12 } }
    private var whole: String? { sum(PlusStore.monthly) { $0 * 12 } }
    private func sum(_ id: String, _ f: (Decimal) -> Decimal) -> String? {
        guard let p = store.products[id], let a = store.amount(id) else { return nil }
        return p.priceFormatStyle.format(f(a))
    }

    // MARK: bottom
    private var ready: Bool { store.products[step == 3 ? pick : PlusStore.yearly] != nil }
    private var bottom: some View {
        // Without the frame of the free days the lines stand further apart, so that the plans above do not move when another one is chosen.
        VStack(spacing: step == 3 && store.trial != nil && ready && free == nil ? 37.5 : 12) {
            if step == 1 {
                Text("App Store でいつでも解約できます").font(.system(size: 14)).foregroundStyle(Color.sub)
                Button("プランを選択する") { step = 2 }.buttonStyle(BigButton(tone: plusRed)).accessibilityIdentifier("plus-next")
            } else {
                if step == 2, ready {
                    VStack(spacing: 4) {
                        if let whole { (Text("月額プランの12か月分 ") + Text(whole).strikethrough().bold()).font(.system(size: 15)).foregroundStyle(Color.sub) }
                        (Text("12か月 ").font(.system(size: 18, weight: .bold)) + Text(price(PlusStore.yearly)).font(.system(size: 32, weight: .heavy)))
                        if let perMonth { Text("1か月あたり\(perMonth)").font(.system(size: 16, weight: .bold)).foregroundStyle(Color.sub) }
                        terms.padding(.top, 4)
                    }
                }
                if !ready {
                    if store.loading { ProgressView().frame(height: 44) } else {
                        Text("価格を読み込めませんでした。").font(.system(size: 14))
                        Button("再読み込み") { Task { await store.load() } }.buttonStyle(Pill())
                    }
                }
                if step == 3 { links() }
                if let free { offer(free) } else { buyButton(step == 3 && pick == PlusStore.lifetime ? "購入する" : "購読する") }
                if step == 2 {
                    Button("全てのプランを見る") { step = 3 }.buttonStyle(BigButton(fill: .paper)).accessibilityIdentifier("plus-all")
                    links()
                } else {
                    terms.opacity(pick == PlusStore.lifetime ? 0 : 1).accessibilityHidden(pick == PlusStore.lifetime)
                }
            }
        }
    }
    private func buyButton(_ t: String) -> some View {
        Button(t) { buy(step == 3 ? pick : PlusStore.yearly) }.buttonStyle(BigButton(tone: plusRed)).disabled(!ready || store.busy).accessibilityIdentifier("plus-buy")
    }
    /// The free days, where the yearly plan is the one to be bought.
    private var free: String? { ready && (step == 2 || pick == PlusStore.yearly) ? store.trial : nil }
    /// The button in a frame that says how long it is free and what is paid after that.
    private func offer(_ days: String) -> some View {
        VStack(spacing: 8) {
            (Text("\(days)無料").font(.system(size: 18, weight: .heavy)).foregroundStyle(plusRed.color) + Text("、その後\(price(PlusStore.yearly))/年").font(.system(size: 14, weight: .bold)))
                .lineLimit(1).minimumScaleFactor(0.7).frame(height: 22).layoutPriority(1).accessibilityIdentifier("plus-trial")
            buyButton("無料で試す")
        }
        .padding(.top, 9).padding(.horizontal, 9).padding(.bottom, 12)
        .background(Color.sheet, in: RoundedRectangle(cornerRadius: 24)).overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(plusRed.color, lineWidth: 3) }
    }
    /// Stands on both pages where something can be bought, and under a subscription that is on.
    private var terms: some View {
        Text(verbatim: phrased(Self.terms[0]) + "\n" + phrased(Self.terms[1])).accessibilityLabel(Self.terms.joined())
            .font(.system(size: 12)).foregroundStyle(Color.sub).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
    }
    private static let terms = ["購読は、期間が終わる24時間前までに解約しない限り、同じ期間・同じ価格で自動的に更新されます。", "解約は App Store からいつでもできます。"]
    private func links(restore again: Bool = true) -> some View {
        HStack {
            if again { Button("購入を復元") { restore() }.accessibilityIdentifier("plus-restore") }
            Spacer()
            Link("利用規約", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
            Spacer()
            Link("プライバシーポリシー", destination: URL(string: "https://ryoheihoriuchi0000.github.io/roze-privacy.html")!)
            if !again { Spacer() }
        }
        .buttonStyle(Touch()).font(.system(size: 13)).underline().foregroundStyle(Color.sub).frame(minHeight: 32).padding(.horizontal, 12)
    }
    private func buy(_ id: String) {
        Task {
            switch await store.buy(id) {
            case .done: Haptic.done.play(); dismiss()
            case .cancelled: Haptic.slack.play()
            case .waiting: note = "承認を待っています。承認されるとPlusになります。"
            case .failed: note = "購入できませんでした。もう一度お試しください。"
            }
        }
    }
    private func restore() {
        Task {
            let r = await store.restore()
            if r == .on { Haptic.done.play(); dismiss() } else if let t = r.text { note = t }
        }
    }
}
