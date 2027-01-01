import SwiftUI

/// The words of the last seven days: a pile of coins for each day, new words below and reviewed words on them.
struct Chart: View {
    @Environment(Study.self) private var study
    let day: Int, open: Bool
    @State private var toss = Toss()
    @State private var seen = false
    @State private var thrown = false
    @Environment(\.accessibilityReduceMotion) private var calm
    private let tall: CGFloat = 64
    var body: some View {
        let days = (day - 6 ... day).map { ($0, study.counted($0)) }, top = max(10, days.map { $0.1[0] + $0.1[1] }.max()!)
        let each = [1, 2, 5, 10, 20, 50].first { top <= $0 * 32 } ?? 100  // words for a coin: one, as long as the coins can be told apart
        VStack(spacing: 8) {
            HStack(spacing: 16) { key("新しい単語", 1); key("復習", 0); Spacer() }.padding(.horizontal, 6)
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(days, id: \.0) { d, n in
                    VStack(spacing: 2) {
                        let all = n[0] + n[1]
                        if all > 0 { Text("\(all)").font(.system(size: 13, weight: .bold)).monospacedDigit() }
                        Column(new: n[0], again: n[1], each: each, tall: all == 0 ? 0 : max(8, tall * CGFloat(all) / CGFloat(top)), toss: d == day ? toss : nil)
                        Text(name(d)).font(.system(size: 13, weight: .bold)).foregroundStyle(d == day ? Color.ink : .sub).padding(.top, 3)
                    }
                    .frame(maxWidth: .infinity).zIndex(d == day ? 1 : 0)
                    .accessibilityElement(children: .ignore).accessibilityLabel("\(name(d))曜日、新しい単語\(n[0])語、復習\(n[1])語")
                }
            }
            .frame(height: tall + 52, alignment: .bottom)
        }
        .padding(.horizontal, 10).padding(.top, 10).padding(.bottom, 8).tile(18).accessibilityElement(children: .contain).accessibilityIdentifier("chart")
        // On a small iPhone it is below the edge of the screen: its ring falls when it is seen, once for each time the page is opened.
        .onScrollVisibilityChange(threshold: 0.6) { seen = $0 }
        .task(id: open && seen) { if open, seen, !thrown { thrown = true; await toss.play(still: calm) } }
        .onChange(of: open) { if !open { thrown = false; toss.step = .away } }
    }
    private func key(_ t: String, _ c: Int) -> some View {
        HStack(spacing: 5) { Column(new: c, again: 1 - c, tall: 10).scaleEffect(0.55).frame(width: 16, height: 16); Text(t).font(.system(size: 13, weight: .bold)).foregroundStyle(Color.sub) }
    }
    /// Day 0 is January 1, 2001, a Monday.
    private func name(_ d: Int) -> String { ["月", "火", "水", "木", "金", "土", "日"][(d % 7 + 7) % 7] }
}

/// A pile of metal coins in two colors, seen a little from above (ios/tools/bake/bars.py). "tall" is its height without the round of its foot and its top.
private struct Column: View {
    let new: Int, again: Int
    var each = 1
    let tall: CGFloat
    var toss: Toss?  // the one of today: a ring around its foot, as around its date on the calendar
    private let wide: CGFloat = 26, e: CGFloat = 5.3  // half of the depth of its top on the screen
    var body: some View {
        let low = tall * CGFloat(new) / CGFloat(max(1, new + again)), box = CGSize(width: wide + 6, height: tall + 22)
        ZStack(alignment: .bottom) {
            Ellipse().fill(Color.black.opacity(0.16)).frame(width: wide + 8, height: 2 * e + 5).blur(radius: 3).offset(y: 3)
            hoop("back")
            if tall == 0 { Ellipse().fill(Color.pale).frame(width: wide, height: 2 * e) } else {
                ZStack {
                    piece("round_fill", again > 0 ? .again : .sun)
                    piece("metal_dark", Self.deep(again > 0 ? .again : .sun))
                    if new > 0 && again > 0 {
                        ZStack { piece("round_fill", .sun); piece("metal_dark", Self.deep(.sun)) }.mask(alignment: .bottom) { Front(e: e).frame(height: 5.7 + e + low + e) }
                        seam(low)
                    }
                    piece("metal", .clear)
                    let a = (new + each - 1) / each, b = (again + each - 1) / each
                    ForEach(Array(1 ..< max(2, a)), id: \.self) { i in if i < a { seam(low * CGFloat(i) / CGFloat(a)).opacity(0.5) } }
                    ForEach(Array(1 ..< max(2, b)), id: \.self) { i in if i < b { seam(low + (tall - low) * CGFloat(i) / CGFloat(b)).opacity(0.5) } }
                }
                .frame(width: box.width, height: box.height).padding(.horizontal, -3).padding(.bottom, -5.7).padding(.top, -5.7)
            }
            hoop("front")
        }
        .frame(width: wide, height: tall == 0 ? 2 * e : tall + 2 * e)
    }
    /// Half of the ring (ios/tools/bake/rings.py): what lies behind the column, or before it.
    @ViewBuilder private func hoop(_ half: String) -> some View {
        if let toss { Ring.foot(toss, half, tall: tall).frame(width: wide, height: 2 * e).offset(y: tall == 0 ? 0 : -3) }
    }
    private func seam(_ y: CGFloat) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            ZStack(alignment: .top) {
                Front(e: e, line: true).stroke(Color.white.opacity(0.5), lineWidth: 0.8).offset(y: 0.9)
                Front(e: e, line: true).stroke(Color.black.opacity(0.4), lineWidth: 0.8)
            }
            .frame(width: wide - 0.6, height: 5.7 + e + y + e)
        }
    }
    /// What metal of this color shows where it reflects the dark: yellow turns to brown, not to green.
    private static func deep(_ c: Color) -> Color {
        var h: CGFloat = 0, s: CGFloat = 0, v: CGFloat = 0
        UIColor(c).getHue(&h, saturation: &s, brightness: &v, alpha: nil)
        return Color(hue: h > 0.05 && h < 0.2 ? h - 0.045 : h, saturation: s < 0.1 ? s : min(1, s * 1.15), brightness: v * 0.42)
    }
    private func piece(_ kind: String, _ c: Color) -> some View {
        Image("bake_bar_" + kind).resizable(capInsets: EdgeInsets(top: 18, leading: 0, bottom: 12, trailing: 0)).foregroundStyle(c)
    }
}
/// What lies below the front edge of a level of the column; as a line only the edge.
private struct Front: Shape {
    let e: CGFloat
    var line = false
    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = line ? r.width / 2 : 13
        for i in 0 ... 32 {
            let x = -1 + CGFloat(i) / 16, q = CGPoint(x: r.midX + x * w, y: r.minY + e + e * (1 - x * x).squareRoot())
            if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
        if !line { p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY)); p.closeSubpath() }
        return p
    }
}
