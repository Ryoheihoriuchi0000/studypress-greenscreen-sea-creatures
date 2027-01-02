import SwiftUI

/// One run of questions: today's new words, then the words to review, once each. A missed word comes back at the end.
@MainActor @Observable
final class Session: Identifiable {
    let id = UUID()
    let study: Study
    let reviewed: [String]
    private(set) var queue: [String] = []
    private(set) var total = 0
    private(set) var done = 0
    private(set) var choices: [Word] = []
    private(set) var picked: String?  // the answer; the four drawings stay, with their words, until the user goes on
    private(set) var turn = 0  // every question is a new page, also when the same word comes twice
    private(set) var faded: Set<String> = []
    private var missed: Set<String> = []

    init(study: Study) {
        self.study = study
        reviewed = study.reviews
        queue = study.newLeft + reviewed; total = queue.count
        if total > 0 { study.startRun() }
        #if DEBUG  // the test asks for this word first
        if let f = ProcessInfo.processInfo.environment["FIRST"], Library.shared.word(f) != nil, !queue.isEmpty { queue[0] = f }
        #endif
        prepare()
        #if DEBUG  // the picture on the App Store shows only drawings the owner has approved: "word,choice,choice,choice,choice"
        if let f = ProcessInfo.processInfo.environment["QUIZ"]?.split(separator: ",").map({ Library.shared.word(String($0)) }), f.count == 5, !f.contains(where: { $0 == nil }) {
            queue[0] = f[0]!.id; choices = f.dropFirst().compactMap { $0 }
        }
        #endif
    }
    var word: Word? { queue.first.flatMap { Library.shared.word($0) } }

    private func prepare() {
        picked = nil; faded = []; turn += 1
        guard let w = word else { choices = []; return }
        var o = [w]
        let l = Library.shared, near = l.index[w.id].map(l.confusing) ?? [], pool = study.book.words.shuffled()
        // Never offer a word that can be taken for the right one, nor a second picture that looks the same or means the same.
        func add(_ fits: (Int) -> Bool) {
            for i in pool where o.count < 4 && fits(i) {
                let c = l.words[i]
                if !o.contains(where: { Pictures.shared.key($0) == Pictures.shared.key(c) || $0.w == c.w || !Self.meanings($0).isDisjoint(with: Self.meanings(c)) }) { o.append(c) }
            }
        }
        add { !near.contains($0) }
        add { _ in true }
        choices = o.shuffled()
    }
    private static func meanings(_ w: Word) -> Set<Substring> { Set(w.ja.split(separator: "、")) }
    func pick(_ c: Word) {
        guard picked == nil, let w = word else { return }
        study.answer(w.id, right: c.id == w.id, firstTry: !missed.contains(w.id))
        picked = c.id
        if c.id != w.id { missed.insert(w.id) }
    }
    /// From the answer to the next question.
    func next() {
        guard let p = picked, let w = word else { return }
        queue.removeFirst()
        if p == w.id { done += 1 } else { queue.append(w.id) }
        if queue.isEmpty { study.endRun() }
        prepare()
    }
    func skip() {
        guard picked == nil, let w = word else { return }
        study.skip(w.id)
        let n = queue.count
        queue.removeAll { $0 == w.id }; done += n - queue.count
        if queue.isEmpty { study.endRun() }
        prepare()
    }
    func hint() {
        guard let w = word, faded.isEmpty else { return }
        faded = Set(choices.filter { $0.id != w.id }.shuffled().prefix(2).map(\.id))
    }
}

struct SessionView: View {
    let session: Session
    @Environment(\.dismiss) private var dismiss
    @Environment(Study.self) private var study
    @State private var edge: CGFloat = 20  // how far the choices stand from the sides: the top line ends where they end

    /// Close, the same raised round key before and after the answer.
    private var closeKey: some View {
        Button { dismiss() } label: {
            Image(systemName: "xmark").font(.system(size: 21, weight: .heavy)).foregroundStyle(Color.ink)
                .frame(width: 48, height: 48).background { Disc(side: 48) }.contentShape(Circle())
        }
        .buttonStyle(Touch(feel: .back)).accessibilityLabel("閉じる").accessibilityIdentifier("close")
    }

    /// After the answer: the line of the question with the sound of the word put into it, the words under the bar.
    private func answeredHead(_ word: Word) -> some View {
        let hint = "画面をタップして次へ"
        return HStack(spacing: 10) {
            closeKey
            Bar(value: Double(session.done) / Double(session.total))
                .overlay(alignment: .top) {
                    Text(hint).font(.system(size: 14, weight: .bold)).foregroundStyle(Color.sub).fixedSize()  // under the bar, out of its height
                        .contentShape(Rectangle()).onTapGesture { Haptic.main.play(); session.next() }
                        .accessibilityAddTraits(.isButton).accessibilityIdentifier("next")
                        .alignmentGuide(.top) { _ in -16 }
                }
                .padding(.trailing, -1)  // the round button casts less to its left than the card does: the same room to the eye
            Button { Speech.shared.say(word.w) } label: {
                ZStack { Image(systemName: "speaker.wave.2.fill").foregroundStyle(Color.sun); Image(systemName: "speaker.wave.2").foregroundStyle(Color.ink) }
                    .font(.system(size: 19, weight: .bold)).frame(width: 48, height: 48).background { Disc(side: 48) }.contentShape(Circle())
            }
            .buttonStyle(Touch(feel: .sound)).accessibilityLabel("音声").accessibilityIdentifier("sound")
            CountKey(now: session.done + 1, total: session.total)
        }
        .padding(.horizontal, edge).frame(height: 56)
    }

    var body: some View {
        Group {
            if let w = session.word {
                VStack(spacing: 0) {
                    let after = session.picked != nil
                    if after { answeredHead(w) }
                    else {
                        HStack(spacing: 10) {
                            closeKey
                            Bar(value: Double(session.done) / Double(session.total))
                            CountKey(now: session.done + 1, total: session.total)
                        }
                        .padding(.horizontal, edge).frame(height: 56)
                    }
                    QuizView(session: session, word: w, edge: $edge).id(session.turn)
                }
                .coordinateSpace(.named("quiz"))
            } else { FinishedView(session: session) }
        }
        .background(Color.paper).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .overlay { TipsView(on: .questions) }
        .onDisappear { Speech.shared.stop() }
    }
}

/// A question, and in the same place its answer: the translation under the sentence, the word and its meaning under every drawing.
struct QuizView: View {
    let session: Session, word: Word
    @Binding var edge: CGFloat
    @State private var grid: CGFloat = 364  // the height of the drawings before the answer, never more than the width
    @State private var ready = false  // a finger that is still on the screen after the answer must not turn the page
    @State private var head: CGFloat = 0  // the bottom of the word
    @State private var choicesTop: CGFloat = 0
    @Environment(Study.self) private var study
    private var answered: Bool { session.picked != nil }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 4) {
                WordTitle(word: word, size: 42, one: true).multilineTextAlignment(.center).accessibilityIdentifier("word")
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named("page")).maxY } action: { head = $0 }
                // These only keep the room for the drawings; what is read stands in the overlay below.
                if !answered { Pron(word: word, side: .center, single: true).hidden() }
                sentence.padding(.top, 10).environment(\.locale, Locale(identifier: "en")).frame(maxWidth: .infinity).hidden()
                if answered { translation.hidden() }
            }
            .multilineTextAlignment(.center).layoutPriority(1).padding(.top, 6)
            // Before the answer the choices and the three buttons stand together, as far from the sentence as from the bottom.
            Spacer(minLength: answered ? 6 : 22)
            pictures.layoutPriority(answered ? 0 : 0.5)
            if answered { Spacer(minLength: 6) }
            if !answered {
                HStack {
                    tool("check", "習得済み", .learned) { session.skip() }.accessibilityIdentifier("skip")
                    tool("bulb", "ヒント", .hint) { withAnimation { session.hint() } }.accessibilityIdentifier("hint")
                    tool("sound", "音声", .sound) { Speech.shared.say(word.w) }.accessibilityIdentifier("sound")
                }
                .tip(.tools).transition(.opacity)
                .padding(.top, 16)
                Spacer(minLength: 22)
            }
        }
        .coordinateSpace(.named("page"))
        // Pronunciation, sentence, translation: from the word to the choices, one distance above, between and under them.
        .overlay(alignment: .top) {
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                Pron(word: word, side: .center, single: true)
                Spacer(minLength: 0)
                sentence.environment(\.locale, Locale(identifier: "en")).accessibilityIdentifier("example").frame(maxWidth: .infinity)
                Spacer(minLength: 0)
                if answered {
                    translation.accessibilityIdentifier("translation").transition(.opacity)
                    Spacer(minLength: 0)
                }
                Color.clear.frame(height: 2)  // letters have more room of their own above than under them: the gaps are even to the eye
            }
            .multilineTextAlignment(.center)
            .frame(height: max(0, choicesTop - head)).offset(y: head)
            .opacity(choicesTop > head ? 1 : 0).allowsHitTesting(false)
        }
        .padding(.horizontal, answered ? 12 : 20).contentShape(Rectangle())
        .ignoresSafeArea(.container, edges: .bottom)  // the middle is the one between the text and the edge of the screen
        .onTapGesture { if answered, ready { Haptic.main.play(); session.next() } }
        .allowsHitTesting(!answered || ready)
        .onAppear { if study.s.sound { Speech.shared.say(word.w) } }
    }

    /// One line down to 16 points; a sentence that needs smaller type than that goes on two lines.
    private var sentence: some View {
        ViewThatFits(in: .horizontal) {
            ForEach([20, 19, 18, 17, 16], id: \.self) { s in marked(word.en, underline: true).font(.system(size: CGFloat(s))).lineLimit(1).fixedSize() }
            marked(word.en, underline: true).font(.system(size: 16)).lineLimit(2).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, answered ? 8 : 0)  // as wide as before the answer, so it breaks where it broke
        .accessibilityElement(children: .ignore).accessibilityLabel(word.en.replacingOccurrences(of: "*", with: "")).accessibilityAddTraits(.isStaticText)
    }

    /// One line down to 14 points; under that, two lines of about one length, broken between words.
    private var translation: some View {
        ViewThatFits(in: .horizontal) {
            ForEach([16, 15, 14], id: \.self) { s in Text(word.tr).font(.system(size: CGFloat(s), weight: .medium)).lineLimit(1).fixedSize() }
            Text(verbatim: balanced(Self.phrases(word.tr), "", .systemFont(ofSize: 14, weight: .medium))).font(.system(size: 14, weight: .medium)).lineLimit(2).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Color.sub)
        .accessibilityElement(children: .ignore).accessibilityLabel(word.tr).accessibilityAddTraits(.isStaticText)
    }

    /// Before the answer the tiles are as large as they can be and the two rows stand close together.
    /// After the answer the words under them come first: the largest size at which all of them are there, whole; the tiles take what is left.
    private var pictures: some View {
        GeometryReader { g in
            let half = (g.size.width - 14) / 2
            // The words under the four drawings have one size for the English and one for the Japanese: that of the one that needs the smallest.
            let each = answered ? session.choices.map { label($0, half + 4) } : []
            let l = answered ? session.choices.map { label($0, half + 4, each.map(\.a).min() ?? 30, each.map(\.b).min() ?? 24) } : []
            let under = [0, 1].map { r in l.dropFirst(r * 2).prefix(2).map(\.height).max() ?? 0 }
            let z = answered ? min(half, (g.size.height - 14 - under[0] - under[1]) / 2, 175) : min(half, (g.size.height - 14) / 2, 175)
            VStack(spacing: 14) {
                ForEach(0..<2) { r in HStack(alignment: .top, spacing: 14) { ForEach(0..<2) { c in tile(r * 2 + c, z, answered ? half : z, l.indices.contains(r * 2 + c) ? l[r * 2 + c] : Label(), under[r]) } } }
            }
            .tip(.pictures)
            .frame(width: g.size.width, height: g.size.height)  // what two rows leave over is above and below them alike
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { grid = min($0, 2 * 175 + 14) }
        .frame(minHeight: 280, maxHeight: answered ? .infinity : grid)  // no taller than its two rows
    }
    /// The largest size at which a text is there whole: on one line, a very long one on two lines of about one length.
    private static func size(_ pieces: [String], _ separator: String, _ weight: UIFont.Weight, _ largest: CGFloat, _ w: CGFloat) -> (text: String, size: CGFloat, height: CGFloat) {
        let one = pieces.joined(separator: separator)
        var size = largest
        while size >= 16 {  // one line first; two only where one would be too small to read
            let f = UIFont.systemFont(ofSize: size, weight: weight)
            if (one as NSString).size(withAttributes: [.font: f]).width <= w - 6 { return (one, size, ceil(f.lineHeight)) }
            size -= 0.5
        }
        size = largest
        while true {
            let f = UIFont.systemFont(ofSize: size, weight: weight)
            func fits(_ s: Substring) -> Bool { (String(s) as NSString).size(withAttributes: [.font: f]).width <= w - 6 }
            let text = fits(one[...]) ? one : balanced(pieces, separator, f)
            let lines = text.split(separator: "\n")
            if lines.allSatisfy(fits) || size <= 11 { return (text, size, ceil(f.lineHeight * CGFloat(lines.count))) }
            size -= 0.5
        }
    }
    private struct Label { var en = "", ja = "", a: CGFloat = 0, b: CGFloat = 0, height: CGFloat = 0 }
    private func label(_ c: Word, _ w: CGFloat, _ en: CGFloat = 30, _ ja: CGFloat = 24) -> Label {
        let e = Self.size(c.w.split(separator: " ").map(String.init), " ", .heavy, en, w)
        let j = Self.size(Self.phrases(c.ja), "", .bold, ja, w)
        return Label(en: e.text, ja: j.text, a: e.size, b: j.size, height: e.height + j.height + 4)
    }
    /// The pieces a line may be broken between.
    private static func phrases(_ s: String) -> [String] {
        var o = [""], joined = true
        for ch in phrased(s, loose: true) {
            if ch == "\u{2060}" { joined = true; continue }
            if !joined { o.append("") }
            o[o.count - 1].append(ch); joined = false
        }
        return o
    }
    @ViewBuilder private func tile(_ i: Int, _ z: CGFloat, _ w: CGFloat, _ l: Label, _ under: CGFloat) -> some View {
        if i < session.choices.count {
            let c = session.choices[i], off = session.faded.contains(c.id) && !answered, right = c.id == word.id
            Button { pick(c) } label: {
                VStack(spacing: 0) {
                    PictureView(word: c, side: z - 12, clear: true).padding(6).tile(on: .art)
                        .onGeometryChange(for: CGFloat.self) { [answered] in i == 0 && !answered ? $0.frame(in: .named("quiz")).minX : -1 } action: { if $0 >= 0 { edge = $0 } }
                        .onGeometryChange(for: CGFloat.self) { i == 0 ? $0.frame(in: .named("page")).minY : -1 } action: { if $0 >= 0 { choicesTop = $0 } }
                        .overlay {
                            if answered, right { Circle().stroke(Color.right.opacity(0.62), lineWidth: z * 0.1).padding(z * 0.165) } else if c.id == session.picked {
                                Cross().stroke(Color.wrong.opacity(0.66), style: StrokeStyle(lineWidth: z * 0.1, lineCap: .round)).padding(z * 0.207)
                            }
                        }
                    if answered {
                        VStack(spacing: 1) {
                            Text(verbatim: l.en).font(.system(size: l.a, weight: .heavy))
                            Text(verbatim: l.ja).font(.system(size: l.b, weight: .bold))
                        }
                        .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
                        .foregroundStyle(right ? Color.ink : Color.sub).padding(.top, 2).frame(width: w + 4, height: under, alignment: .top)
                    }
                }
                .frame(width: w)
            }
            .buttonStyle(Touch(feel: nil)).disabled(off).allowsHitTesting(!answered).opacity(off ? 0.15 : 1)
            .accessibilityLabel(answered ? said(c) : "絵 \(i + 1)").accessibilityIdentifier("pic-\(c.id)")
        } else { Color.clear.frame(width: w, height: z) }
    }
    private func said(_ c: Word) -> String { (c.id == word.id ? "正解、" : c.id == session.picked ? "不正解、" : "") + "\(c.w)、\(c.ja)" }
    private func pick(_ c: Word) {
        guard !answered else { return }
        let right = c.id == word.id
        Ding.play(right)
        withAnimation(.snappy(duration: 0.25)) { session.pick(c) }
        let said: String = right ? "正解" : "不正解"
        AccessibilityNotification.Announcement(said).post()
        Task { try? await Task.sleep(for: .seconds(0.4)); ready = true }
    }
    private func tool(_ icon: String, _ t: String, _ feel: Haptic, _ go: @escaping () -> Void) -> some View {
        Button(action: go) {
            VStack(spacing: 3) {
                Pin(name: icon, size: 40).frame(width: 54, height: 54).background { Disc(side: 54) }.padding(.bottom, 6)
                Text(t).font(.system(size: 13)).foregroundStyle(Color.sub)
            }
            .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: feel))
    }
}

/// The large picture with everything about the word; used after a question and from the word list.
struct WordCard: View {
    let word: Word
    @Environment(Study.self) private var study

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            GeometryReader { g in
                let z = min(290, g.size.width, g.size.height)
                PictureView(word: word, side: z - 6, clear: true).padding(3).tile(18, on: .art)
                    .frame(width: g.size.width, height: g.size.height)
            }
            .frame(minHeight: 150, maxHeight: 300).padding(.vertical, 12).accessibilityHidden(true)
            if let n = Pictures.shared.note(word) {
                Text(n.split(separator: "|").map { $0.map(String.init).joined(separator: "\u{2060}") }.joined(separator: "　")).accessibilityLabel(n.replacingOccurrences(of: "|", with: "、"))
                    .font(.system(size: 14, weight: .bold)).foregroundStyle(Color.sub).multilineTextAlignment(.center)
                    .lineLimit(2).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity).padding(.top, -4).padding(.bottom, 10).accessibilityIdentifier("note")
            }
            HStack(alignment: .center, spacing: 2) {
                VStack(alignment: .leading, spacing: 2) {
                    WordTitle(word: word, size: 40)
                    Pron(word: word)
                }
                Spacer(minLength: 4)
                IconButton(name: "speaker.wave.2.fill", label: "音声", size: 24, feel: .sound) { Speech.shared.say(word.w) }
                IconButton(name: study.mark(word.id).star ? "star.fill" : "star", label: study.mark(word.id).star ? "星を外す" : "星を付ける", size: 24, feel: study.mark(word.id).star ? .back : .star) { study.toggleStar(word.id) }
                    .padding(.trailing, -8).accessibilityIdentifier("star")
            }
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(word.pos).font(.system(size: 14, weight: .bold)).padding(.horizontal, 6).padding(.vertical, 1)
                    .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Color.ink, lineWidth: 2) }
                Text(word.ja).font(.system(size: 22, weight: .heavy)).minimumScaleFactor(0.7)
            }
            .padding(.top, 10).padding(.bottom, 9)
            Rectangle().fill(Color.line).frame(height: 2)
            Button { Speech.shared.say(word.en) } label: {
                VStack(alignment: .leading, spacing: 5) {
                    marked(word.en, underline: true).font(.system(size: 18))
                    Text(word.tr).font(.system(size: 15)).foregroundStyle(Color.sub)
                }
                .multilineTextAlignment(.leading).padding(.top, 10).frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }
            .buttonStyle(Touch(feel: .sound)).accessibilityHint("例文を読み上げる")
            Spacer(minLength: 16)
        }
    }
}
