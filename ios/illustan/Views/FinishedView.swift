import StoreKit
import SwiftUI

/// After the last question: the words of this run, then the days in a row with all of today's words.
struct FinishedView: View {
    let session: Session
    @State private var streak = false
    @State private var open: Word?
    @Environment(Study.self) private var study
    @Environment(\.dismiss) private var dismiss
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        ZStack { if streak { StreakView(ids: today) } else { list } }
            .task {  // on whichever of the two pages is open by then
                guard RatingAsk.due(study) else { return }
                try? await Task.sleep(for: .seconds(2))
                if !Task.isCancelled { RatingAsk.asked(study); requestReview() }
            }
    }
    /// Today's words, then the ones that were reviewed.
    private var today: [String] { let t = study.today.ids, d = Set(t); return t + session.reviewed.filter { !d.contains($0) } }

    /// The words of this run: the new ones, then those of the second time, the third and so on. Within the same time the most often missed one comes first, then the order of the questions.
    private var words: [String] {
        let r = study.run
        return r.ids.enumerated().map { (id: $1, by: (study.time($1), -(r.wrong[$1] ?? 0), $0)) }.sorted { $0.by < $1.by }.map(\.id)
    }
    private func head(_ t: String) -> some View {
        Text(t).font(.system(size: 16, weight: .bold)).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 16).padding(.bottom, 10)
            .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 2) }.accessibilityAddTraits(.isHeader)
    }

    private var list: some View {
        VStack(spacing: 0) {
            Text("学習完了").font(.system(size: 26, weight: .heavy)).padding(.top, 26)
            HStack(spacing: 18) {
                let new = study.run.new?.count ?? 0, again = study.run.ids.count - new
                if new > 0 { Text("新しい単語 \(new)") }
                if again > 0 { Text("復習した単語 \(again)") }
            }
            .font(.system(size: 16, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7).padding(.top, 4).padding(.bottom, 14)
            Rectangle().fill(Color.line).frame(height: 2)
            ScrollView {
                let n = study.run.wrong, all = words, bad = all.filter { n[$0] != nil }, rest = all.filter { n[$0] == nil }
                LazyVStack(spacing: 0) {
                    if !bad.isEmpty { head("間違えた単語 \(bad.count)").accessibilityIdentifier("missed") }
                    ForEach(bad.compactMap { Library.shared.word($0) }) { row($0, n[$0.id]) }
                    if !bad.isEmpty, !rest.isEmpty { head("正解した単語 \(rest.count)") }
                    ForEach(rest.compactMap { Library.shared.word($0) }) { row($0) }
                }
                .padding(.horizontal, 20)
            }
            .padding(.horizontal, -20)  // the plates stand out at the left and must not be cut
            // Days in a row begin with the second day; a broken row is not mentioned.
            Button(study.streak > 1 ? "次へ" : "ホームに戻る") { if study.streak > 1 { streak = true } else { dismiss() } }
                .buttonStyle(BigButton()).padding(.vertical, 12).accessibilityIdentifier(study.streak > 1 ? "to-streak" : "finish")
        }
        .padding(.horizontal, 20)
        .sheet(item: $open) { WordSheet(word: $0) }
        .task { try? await Task.sleep(for: .seconds(0.25)); if !Task.isCancelled { Haptic.done.play() } }  // after the button that led here
    }
    private func row(_ w: Word, _ wrong: Int? = nil) -> some View {
        let m = study.mark(w.id), wait = m.due - study.day
        return HStack(spacing: 0) {
            Button { open = w } label: {
                HStack(spacing: 12) {
                    PictureView(word: w, side: 56, learned: true, clear: true).padding(3).tile(12, on: .sunPaper)
                        .overlay(alignment: .topLeading) { TimeChip(n: study.time(w.id)).offset(x: -15, y: -25) }
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(alignment: .firstTextBaseline, spacing: 9) {
                            Text(verbatim: w.w).font(.system(size: 19, weight: .heavy)).minimumScaleFactor(0.6).layoutPriority(1)
                            Text(w.ja).font(.system(size: 14))
                        }
                        .lineLimit(1)
                        HStack(spacing: 12) {
                            Text(m.step >= Study.over ? "習得済み" : "次の復習：" + (wait <= 1 ? "明日" : "\(wait)日後")).font(.system(size: 14, weight: .bold)).foregroundStyle(Color.sub).lineLimit(1).fixedSize()
                            if let wrong {
                                HStack(spacing: 5) {
                                    Cross().stroke(Color.wrong, style: StrokeStyle(lineWidth: 3.5, lineCap: .round)).frame(width: 11, height: 11)
                                    Text("\(wrong)回").font(.system(size: 15, weight: .heavy)).fixedSize()
                                }
                                .accessibilityElement(children: .ignore).accessibilityLabel("間違えた回数 \(wrong)")
                            }
                        }
                    }
                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(Touch()).accessibilityIdentifier("done-\(w.id)")
            MarkButtons(word: w).padding(.trailing, -8)
        }
        .frame(height: 86).overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 2) }
    }
}

/// On the corner of a drawing: new, or which time the word was there. Every number keeps its color; after the seventh time they begin again.
private struct TimeChip: View {
    let n: Int
    private static let colors: [(Double, Double, Double)] = [(31, 111, 235), (24, 128, 56), (142, 63, 209), (196, 78, 0), (11, 122, 138), (200, 36, 120)]
    private var color: Color {
        guard n > 1 else { return Color(red: 224 / 255, green: 32 / 255, blue: 43 / 255) }
        let c = Self.colors[(n - 2) % Self.colors.count]
        return Color(red: c.0 / 255, green: c.1 / 255, blue: c.2 / 255)
    }
    var body: some View {
        Pin(name: "chip", enamel: color, size: 54).overlay {
            Text(n > 1 ? "\(n)回目" : "NEW").font(.system(size: 10.5, weight: .heavy)).foregroundStyle(.white).shadow(color: .black.opacity(0.4), radius: 0.5, y: 0.5)
                .lineLimit(1).minimumScaleFactor(0.7).frame(width: 42)
        }
    }
}

struct StreakView: View {
    let ids: [String]
    @State private var picture: Image?
    @Environment(Study.self) private var study
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            StreakHead().padding(.top, 60)
            GeometryReader { g in TodayPictures(ids: ids, size: g.size) }.padding(.top, 26).padding(.bottom, 16)
            VStack(spacing: 14) {
                if let picture {
                    ShareLink(item: picture, preview: SharePreview("\(study.streak)日連続", image: picture)) { Label("シェアする", systemImage: "square.and.arrow.up") }
                        .buttonStyle(BigButton(fill: .paper)).accessibilityIdentifier("share")
                }
                Button("ホームに戻る") { dismiss() }.buttonStyle(BigButton()).accessibilityIdentifier("finish")
            }
            .padding(.bottom, 12)
        }
        .padding(.horizontal, 20)
        .onAppear {
            Haptic.learned.play()
            let r = ImageRenderer(content: ShareCard(ids: ids).environment(study))
            r.scale = 3
            picture = r.uiImage.map { Image(uiImage: $0) }
        }
    }
}

/// The question for a rating: once a day, after the questions. iOS shows it at most three times a year, and no more to who has rated.
@MainActor enum RatingAsk {
    private static let key = "review.day"
    static func due(_ s: Study) -> Bool {
        #if DEBUG
        let e = ProcessInfo.processInfo.environment
        if e["STAY"] != nil, e["RATE"] == nil { return false }  // it would lie over the buttons of the test
        #endif
        return UserDefaults.standard.object(forKey: key) as? Int != s.day
    }
    static func asked(_ s: Study) { UserDefaults.standard.set(s.day, forKey: key) }
}

private struct StreakHead: View {
    @Environment(Study.self) private var study
    var body: some View {
        VStack(spacing: 0) {
            Text("\(study.streak)日連続").font(.system(size: 34, weight: .heavy)).accessibilityIdentifier("streak")
            Text("今日で合計 \(study.learnedAll.formatted())語").font(.system(size: 16, weight: .bold)).padding(.top, 4)
            HStack {
                ForEach(Array(zip("月火水木金土日", study.week).enumerated()), id: \.offset) { i, x in
                    if i > 0 { Spacer(minLength: 0) }
                    VStack(spacing: 6) {
                        Text(String(x.0)).font(.system(size: 14, weight: .bold))
                        Circle().fill(x.1 ? Color.sun : .paper).overlay { Circle().strokeBorder(x.1 ? Color.ink : Color.pale, lineWidth: 3) }
                            .overlay { if x.1 { Image(systemName: "checkmark").font(.system(size: 17, weight: .heavy)).foregroundStyle(Color.onSun) } }
                            .frame(width: 42, height: 42)
                    }
                    .accessibilityElement(children: .ignore).accessibilityLabel("\(String(x.0))曜日" + (x.1 ? "、学習した" : ""))
                }
            }
            .frame(maxWidth: 400).padding(.top, 26)
        }
    }
}

/// Today's pictures on yellow, five in a row; more in a row when there are many.
private struct TodayPictures: View {
    let ids: [String], size: CGSize
    private let gap: CGFloat = 8
    private func side(_ cols: Int) -> CGFloat {
        let free = size.width - gap * CGFloat(cols - 1)
        return max(8, min(62, free / CGFloat(cols)).rounded(.down))
    }
    private func height(_ cols: Int) -> CGFloat {
        let rows = CGFloat((max(ids.count, 1) + cols - 1) / cols)
        return rows * (side(cols) + gap) - gap
    }
    var body: some View {
        let cols = (5...16).first(where: { height($0) <= size.height }) ?? 16, z = side(cols)
        let fit = max(1, Int((size.height + gap) / (z + gap))) * cols
        VStack(spacing: gap) {
            ForEach(Array(stride(from: 0, to: min(ids.count, fit), by: cols)), id: \.self) { r in
                HStack(spacing: gap) {
                    ForEach(ids[r..<min(r + cols, ids.count)], id: \.self) { id in
                        if let w = Library.shared.word(id) {
                            PictureView(word: w, side: z - 6, learned: true).padding(3).background(Color.sunPaper)
                                .clipShape(RoundedRectangle(cornerRadius: z / 5)).overlay { RoundedRectangle(cornerRadius: z / 5).strokeBorder(Color.ink, lineWidth: z > 40 ? 2.5 : 1.5) }
                        }
                    }
                }
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top).accessibilityHidden(true)
    }
}

/// The picture that is shared.
private struct ShareCard: View {
    let ids: [String]
    var body: some View {
        VStack(spacing: 26) {
            StreakHead()
            TodayPictures(ids: ids, size: CGSize(width: 342, height: ids.count > 10 ? 272 : ids.count > 5 ? 132 : 62))
            Text(AppInfo.name).font(.system(size: 23, weight: .heavy))
        }
        .padding(24).frame(width: 390).background(Color.paper).foregroundStyle(Color.ink).environment(\.colorScheme, .light)
    }
}
