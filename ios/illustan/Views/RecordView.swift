import SwiftUI

struct RecordView: View {
    @Environment(Study.self) private var study
    @State private var toss = Toss()
    @State private var open = false
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var back = 0  // months before this one
    @State private var plan = false

    var body: some View {
        VStack(spacing: 0) {
        // The title stays: scrolled up, the page would lie under the clock.
        SayTitle(name: "記録", first: Quote.of(day: study.day).text, second: Quote.of(day: study.day).by, id: "quote", by: true)
        ScrollView {
            VStack(spacing: 16) {
                HStack(spacing: 10) {
                    stat("連続日数", study.streak, "日", true)
                    stat("合計", study.s.days.count, "日", false)
                    stat("覚えた単語", study.learnedAll, "", false)
                }
                Button { plan = true } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "calendar").font(.system(size: 20, weight: .bold))
                        Text("1日の単語数")
                        Spacer()
                        Text("\(study.perDay.formatted())語")
                        Image(systemName: "chevron.right").font(.system(size: 15, weight: .bold))
                    }
                    .font(.system(size: 16, weight: .bold)).padding(.horizontal, 14).frame(height: 54).tile().contentShape(Rectangle())
                }
                .buttonStyle(Touch()).accessibilityIdentifier("plan")
                month.tip(.month)
                Chart(day: study.day, open: open)
            }
            .padding(.horizontal, 20).padding(.top, 4).padding(.bottom, 20)
        }
        .scrollBounceBehavior(.basedOnSize)
        }
        .fullScreenCover(isPresented: $plan) { BooksView(plan: true) }
        .onAppear { study.refreshDay(); open = true }
        .onDisappear { open = false; toss.step = .away }
        .task { await toss.play(still: calm) }
    }

    private func stat(_ t: String, _ n: Int, _ unit: String, _ main: Bool) -> some View {
        VStack(spacing: 2) {
            Text(t).font(.system(size: 13)).foregroundStyle(main ? Color.onSun : Color.sub)
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text("\(n)").font(.system(size: 31, weight: .bold)).monospacedDigit()
                if !unit.isEmpty { Text(unit).font(.system(size: 15, weight: .bold)) }
            }
        }
        .lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 4)
        .foregroundStyle(main ? Color.onSun : Color.ink).frame(maxWidth: .infinity).frame(height: 80)
        .tile(on: main ? .sun : .slab, glossy: true)
        .accessibilityElement(children: .combine)
    }

    private var month: some View {
        let c = Study.calendar, now = c.date(byAdding: .month, value: -back, to: c.dateInterval(of: .month, for: .now)!.start)!
        let n = c.range(of: .day, in: .month, for: now)!.count, pad = c.component(.weekday, from: now) - 1
        let first = Study.dayNumber(now), days = Set(study.s.days), v = c.dateComponents([.year, .month], from: now)
        return VStack(spacing: 6) {
            HStack {
                IconButton(name: "chevron.left", label: "前の月", size: 17, feel: .pick) { back += 1 }
                Spacer()
                Text(verbatim: "\(v.year!)年\(v.month!)月").font(.system(size: 18, weight: .bold))
                Spacer()
                IconButton(name: "chevron.right", label: "次の月", size: 17, feel: .pick) { back -= 1 }.disabled(back == 0).opacity(back == 0 ? 0.2 : 1)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 8) {
                ForEach(Array("日月火水木金土".enumerated()), id: \.offset) { Text(String($0.element)).font(.system(size: 13, weight: .bold)).foregroundStyle(Color.sub) }
                ForEach(0 ..< pad + n, id: \.self) { i in
                    if i < pad { Color.clear.frame(height: 36) } else {
                        let d = first + i - pad, on = days.contains(d)
                        Text("\(i - pad + 1)").font(.system(size: 16, weight: .bold)).foregroundStyle(on ? Color.onSun : Color.ink)
                            .frame(width: 36, height: 36).background { if on { Disc(side: 36, ground: .sun, glossy: true) } }
                            .anchorPreference(key: TodayPlace.self, value: .bounds) { d == study.day ? $0 : nil }
                            .accessibilityLabel("\(i - pad + 1)日" + (on ? "、学習した" : ""))
                    }
                }
            }
        }
        // Above all the dates, as it flies over them.
        .overlayPreferenceValue(TodayPlace.self) { a in
            GeometryReader { g in if let a { Ring.date(toss).position(x: g[a].midX, y: g[a].midY) } }
        }
        .padding(.horizontal, 10).padding(.top, 4).padding(.bottom, 14).tile(18)
    }
}
