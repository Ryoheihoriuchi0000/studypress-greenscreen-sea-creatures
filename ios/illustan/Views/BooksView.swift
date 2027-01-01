import SwiftUI

/// Two pages: the books on their shelf, and the plan for the one picked. Nothing changes before "決定".
struct BooksView: View {
    var plan = false  // opens at the plan
    @Environment(Study.self) private var study
    @Environment(\.dismiss) private var dismiss
    @State private var page: Int?
    @State private var picked: Book?
    @State private var n: Int?
    @State private var buy = false
    @State private var folder = false  // the page of the universities
    @State private var over = false  // the question before a book is begun anew
    @Environment(Account.self) private var account

    var body: some View {
        let now = page ?? (plan ? 1 : 0), book = picked ?? study.book, words = n ?? study.perDay
        ZStack {
        VStack(spacing: 0) {
            PageHead(title: "単語帳") { IconButton(name: "chevron.left", label: "戻る") { dismiss() }.padding(.leading, -14).accessibilityIdentifier("back") } right: { EmptyView() }
            HStack(spacing: 0) { tab("単語帳選択", 0, now); tab("単語学習計画", 1, now) }
                .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 2).zIndex(-1) }.padding(.horizontal, 20)
            if now == 0 {
                VStack(spacing: 0) {
                    Current { take(study.book) }.padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 10)
                    Shelf(now: book, open: { withAnimation(.snappy(duration: 0.25)) { folder = true } }, pick: take)
                }
                .transition(.move(edge: .leading))
            } else {
                VStack(spacing: 16) {
                    card(book)
                    Wheels(left: book.words.count - study.learned(in: book), n: Binding(get: { words }, set: { n = $0 })).id("\(book.id) \(study.learned(in: book))").tip(.plan)
                    Spacer(minLength: 0)
                    Button("決定") { if !study.plus, words > Study.freeLimit, words != study.perDay { buy = true } else { set() } }
                        .buttonStyle(BigButton()).accessibilityIdentifier("set")
                }
                .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 12).transition(.move(edge: .trailing))
            }
        }
        .accessibilityHidden(folder)
        if folder {
            Universities(now: book, back: { withAnimation(.snappy(duration: 0.25)) { folder = false } }, pick: take).background(Color.paper).transition(.move(edge: .trailing)).zIndex(1)
        }
        }
        .background(Color.paper).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .overlay { TipsView(on: .plan) }
        .fullScreenCover(isPresented: $buy, onDismiss: { if study.plus { set() } }) { PlusView() }
    }
    private func take(_ b: Book) { picked = b; withAnimation(.snappy(duration: 0.25)) { page = 1; folder = false } }
    private func set() {
        if let picked, picked.id != study.s.book { study.setBook(picked.id) }
        if let n, n != study.perDay { study.setPerDay(n) }
        dismiss()
    }
    private func tab(_ t: String, _ i: Int, _ now: Int) -> some View {
        Button { withAnimation(.snappy(duration: 0.25)) { page = i } } label: {
            Text(t).font(.system(size: 16, weight: .bold)).foregroundStyle(i == now ? Color.ink : Color.sub).frame(maxWidth: .infinity).frame(height: 44)
                .overlay(alignment: .bottom) { if i == now { Rectangle().fill(Color.glow).frame(height: 4) } }.contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: .pick)).accessibilityAddTraits(i == now ? .isSelected : []).accessibilityIdentifier("books-\(i)")
    }
    private func card(_ b: Book) -> some View {
        let ok = study.learned(in: b), all = b.words.count
        return HStack(spacing: 16) {
            BigCover(book: b, count: false).frame(width: 104)
            VStack(alignment: .leading, spacing: 6) {
                Text("単語数 \(all.formatted())")
                Bar(value: Double(ok) / Double(all), tint: .level(b)).padding(.top, 3)
                HStack { Text("覚えた"); Spacer(minLength: 4); Text("\(ok.formatted()) / \(all.formatted())") }.font(.system(size: 13)).foregroundStyle(Color.sub)
                if ok > 0 {
                    Button { over = true } label: {
                        HStack(spacing: 7) { Image(systemName: "arrow.counterclockwise").font(.system(size: 15, weight: .heavy)); Text("はじめからやり直す").font(.system(size: 15, weight: .bold)) }
                            .padding(.horizontal, 8).frame(maxWidth: .infinity).frame(height: 48).tile(14, on: .ware).contentShape(Rectangle())
                    }
                    .buttonStyle(Touch(feel: .warn)).accessibilityIdentifier("start-over").padding(.top, 8)
                }
            }
            .font(.system(size: 16, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8)
        }
        .padding(14).tile(18)
        // It hangs on the card: the button is gone as soon as nothing is learned.
        .confirmationDialog(b.title + "をはじめからやり直しますか？", isPresented: $over, titleVisibility: .visible) {
            Button("はじめからやり直す", role: .destructive) { study.startOver([b.id]); Haptic.erase.play() }
            Button("キャンセル", role: .cancel) { Haptic.back.play() }
        } message: { Text(Study.overText(account.uid != nil)) }
    }
}

extension Study {
    /// What happens to a book that is begun anew.
    static func overText(_ signedIn: Bool) -> String {
        "覚えた単語が0語に戻ります。元に戻せません。ほかの単語帳・星・カレンダーの記録は残ります。" + (signedIn ? "同じアカウントのほかの端末でも0語に戻ります。" : "")
    }
}

/// The book that is learned now, on the same card as on the first page. A tap opens its plan.
private struct Current: View {
    let go: () -> Void
    @Environment(Study.self) private var study
    var body: some View {
        let b = study.book, ok = study.learned(in: b)
        Button(action: go) {
            HStack(spacing: 14) {
                BookCover(book: b)
                VStack(alignment: .leading, spacing: 1) {
                    Text("学習中").font(.system(size: 13)).foregroundStyle(Color.sub)
                    Text(b.title).font(.system(size: 18, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 1) {
                    Text("覚えた").font(.system(size: 13)).foregroundStyle(Color.sub)
                    Text(verbatim: "\(ok.formatted()) / \(b.words.count.formatted())").font(.system(size: 15, weight: .bold)).lineLimit(1)
                }
                .fixedSize()
            }
            .padding(.horizontal, 14).padding(.vertical, 8).background { Slab() }.contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: .tap)).accessibilityIdentifier("now")
    }
}

private struct ShelfHead: View {
    let text: String, says: String
    var body: some View {
        HStack(spacing: 8) {
            Capsule().fill(Color.sun).overlay { Capsule().strokeBorder(Color.ink, lineWidth: 1.5) }.frame(width: 7, height: 22)
            Text(verbatim: text).font(.system(size: 18, weight: .heavy)).accessibilityLabel(says).accessibilityAddTraits(.isHeader)
        }
        .padding(.top, 24).padding(.bottom, 14)
    }
}

/// Three beside each other.
private struct ShelfGrid<C: View>: View {
    @ViewBuilder let content: C
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96, maximum: 124), spacing: 12, alignment: .top)], alignment: .leading, spacing: 16) { content }
    }
}

/// The books beside each other; behind them, where there is one, the folder.
private struct ShelfBooks: View {
    let books: [Book], now: Book, pick: (Book) -> Void
    var inFolder = 0, open: () -> Void = {}
    @Environment(Study.self) private var study
    var body: some View {
        ShelfGrid {
            ForEach(books) { b in
                Button { pick(b) } label: { BigCover(book: b, count: true, now: b.id == now.id, current: b.id == study.s.book, ok: study.learned(in: b)) }
                    .buttonStyle(Touch(feel: .pick)).accessibilityIdentifier("book-\(b.id)").accessibilityAddTraits(b.id == now.id ? .isSelected : []).id(b.id)
            }
            if inFolder > 0 {
                Button(action: open) { FolderCover(count: inFolder, current: study.book.folder != nil) }
                    .buttonStyle(Touch(feel: .pick)).accessibilityIdentifier("folder")
            }
        }
    }
}

/// All books, exam after exam. The universities are too many for one page: they stand in a folder.
private struct Shelf: View {
    let now: Book, open: () -> Void, pick: (Book) -> Void
    var body: some View {
        ScrollViewReader { p in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(Library.shared.exams.enumerated()), id: \.element) { i, e in
                        let all = Library.shared.books.filter { $0.exam == e }, free = all.filter { $0.folder == nil }
                        ShelfHead(text: "\(i + 1). \(e)", says: e)
                        ShelfBooks(books: free, now: now, pick: pick, inFolder: all.count - free.count, open: open)
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
            }
            .onAppear {
                let all = Library.shared.books, at = now.folder == nil ? now : all.last { $0.exam == now.exam && $0.folder == nil }  // the folder stands beside the last book
                if let at, at.id != all.first?.id { p.scrollTo(at.id, anchor: .center) }
            }
        }
    }
}

/// What is in the folder: the universities, the hardest first, on two pages. It opens at the one with the user's book.
private struct Universities: View {
    let now: Book, back: () -> Void, pick: (Book) -> Void
    @State private var side: String?
    private static let sides = ["国公立大学", "私立大学"]
    var body: some View {
        let side = side ?? now.folder ?? Self.sides[0]
        VStack(spacing: 0) {
            PageHead(title: "大学別") { IconButton(name: "chevron.left", label: "戻る", action: back).padding(.leading, -14).accessibilityIdentifier("folder-back") } right: { EmptyView() }
            HStack(spacing: 0) { ForEach(Self.sides, id: \.self) { half($0, $0 == side) } }
                .padding(3).background(Color.track, in: RoundedRectangle(cornerRadius: 12)).padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 6)
            ScrollViewReader { p in
                ScrollView {
                    ShelfBooks(books: Library.shared.books.filter { $0.folder == side }, now: now, pick: pick).padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 24)
                }
                .onAppear { if now.folder == side { p.scrollTo(now.id, anchor: .center) } }
            }
            .id(side)
        }
    }
    private func half(_ t: String, _ on: Bool) -> some View {
        Button { side = t } label: {
            Text(verbatim: t).font(.system(size: 15, weight: .heavy)).foregroundStyle(on ? Color.ink : .sub).frame(maxWidth: .infinity).frame(height: 36)
                .background { if on { RoundedRectangle(cornerRadius: 10).fill(Color.thumb).shadow(color: .black.opacity(0.2), radius: 2, y: 1) } }.contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: .pick)).accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("side-" + t)
    }
}

/// A book as large as the others, with three more that look out behind it like a fan.
private struct FolderCover: View {
    let count: Int, current: Bool
    private static let fan: [(level: Int, turn: Double)] = [(2, -4), (1, 6.5), (3, 3.2)]
    var body: some View {
        ZStack {
            ForEach(Self.fan, id: \.level) { f in
                LeatherBook(color: .level(f.level), tall: true) { EmptyView() }.scaleEffect(0.96, anchor: .bottom).rotationEffect(.degrees(f.turn), anchor: .bottom)
            }
            LeatherBook(color: .level(4), tall: true) {
                VStack(spacing: 0) {
                    FaceLine(line: .init(text: Book.second, size: 11.5, high: 19))
                    FaceLine(line: .init(text: "大学別", size: 17, high: 28))
                    Spacer(minLength: 0)
                    Text(verbatim: "\(count)校").font(.system(size: 12, weight: .bold)).frame(height: 15)
                }
                .frame(maxWidth: .infinity)  // as wide as a book with a bar, so the chip has its place at the right
                .foregroundStyle(Color.ink).padding(.top, 18).padding(.bottom, 5).overlay(alignment: .topTrailing) { if current { NowChip() } }
            }
        }
        .aspectRatio(104 / 144, contentMode: .fit).contentShape(Rectangle())
        .accessibilityElement(children: .ignore).accessibilityLabel("\(Book.second)、大学別、\(count)校" + (current ? "、学習中" : ""))
    }
}
private struct NowChip: View {
    var body: some View {
        Text("学習中").font(.system(size: 10, weight: .heavy)).fixedSize().foregroundStyle(Color.onSun).padding(.horizontal, 6).frame(height: 17).background(Color.sun, in: RoundedRectangle(cornerRadius: 5)).offset(x: 3, y: -1)
    }
}
/// One line on a front. A long one may go a little over the pressed line before it gets smaller.
private struct FaceLine: View {
    let line: Book.Line
    var body: some View {
        Text(verbatim: line.text).font(.system(size: line.size, weight: line.bold)).lineLimit(line.rows).multilineTextAlignment(.center).minimumScaleFactor(0.55)
            .frame(height: line.high).padding(.horizontal, -6)
    }
}

/// The front of a book: its exam, its level, and how far the user is. Books nobody has opened yet are paler.
struct BigCover: View {
    let book: Book, count: Bool
    var now = false, current = false, ok = 0
    var body: some View {
        let open = !count || current || ok > 0, face = book.face(large: !count, tight: count && open)
        LeatherBook(color: Color.level(book).opacity(open ? 1 : 0.45), tall: true, picked: now && count && !current) {
            VStack(spacing: 0) {
                ForEach(Array(face.enumerated()), id: \.offset) { _, l in FaceLine(line: l) }
                Spacer(minLength: 0)
                if count {
                    if open { Bar(value: Double(ok) / Double(book.words.count), tint: .white).padding(.horizontal, 3).padding(.bottom, 2) }
                    Text(verbatim: open ? "\(ok.formatted()) / \(book.words.count.formatted())" : "\(book.words.count.formatted())語").font(.system(size: 12, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7).frame(height: 15)
                }
            }
            .foregroundStyle(Color.ink).padding(.top, !count ? 26 : open && book.exam == "TOEFL" ? 14 : 18).padding(.bottom, 5)
            .overlay(alignment: .topTrailing) { if current, count { NowChip() } }
        }
            .aspectRatio(104 / 144, contentMode: .fit).contentShape(Rectangle())
            .accessibilityElement(children: .ignore).accessibilityLabel(book.said + (current ? "、学習中" : "")).accessibilityValue("覚えた \(ok) / \(book.words.count)")
    }
}

extension Book {
    struct Line { let text: String, size: CGFloat, high: CGFloat; var bold = Font.Weight.heavy, rows = 1 }
    /// The second exam of a university, which all books of 大学受験 but the first are for.
    static let second = "大学2次"
    /// The front, read aloud.
    var said: String {
        if let band { return "\(name)、偏差値\(band)" }
        return id == "daigaku/2" ? "\(exam)、\(name)" : face().map { $0.text.replacingOccurrences(of: "\n", with: "") }.joined(separator: "、")
    }
    /// What stands on the front: the exam in small letters, then the name. TOEFL has had a new scale since 2026, so the points of the old one (0–120, the table of ETS) stand under it.
    /// "large": on the page of the plan, where there is no number below. "tight": there is a bar too.
    func face(large: Bool = false, tight: Bool = false) -> [Line] {
        if let band {
            let n = name.count - 2, size: CGFloat = n > 5 ? 11.5 : n == 5 ? 13 : 15
            return (n > 2 ? [String(name.dropLast(2)), String(name.suffix(2))] : [name]).map { Line(text: $0, size: size, high: 20) } + [Line(text: "偏差値\(band)", size: 11, high: 18, bold: .bold)]
        }
        if id == "daigaku/2" { return ["共通", "テスト"].map { Line(text: $0, size: 17, high: 23) } }
        let old = ["toefl/3": "(旧45〜60点\n目安)", "toefl/4": "(旧70〜85点\n目安)", "toefl/5": "(旧95〜110点\n目安)", "toefl/6": "(旧114点以上\n目安)"][id], close = tight && old != nil
        return [Line(text: exam == "大学受験" ? Self.second : exam, size: large ? 15 : 11.5, high: large ? 20 : close ? 17 : 19), Line(text: name, size: large ? 15 : name.count > 4 ? 14 : 17, high: large ? 20 : close ? 22 : 28)]
            + (old.map { [Line(text: $0, size: 10, high: close ? 24 : 26, bold: .bold, rows: 2)] } ?? [])
    }
}

/// New words a day and the days until all are learned. Both numbers grow downwards, so turning one turns the other the opposite way.
private struct Wheels: View {
    let left: Int
    @Binding var n: Int
    @Environment(Study.self) private var study
    @State private var words: Int?
    @State private var days: Int?
    @State private var hand = 0  // 1 or 2: the wheel the user turns
    private let row: CGFloat = 60
    private func time(_ n: Int) -> Int { (left + n - 1) / n }
    /// By fives up to 100 words, then one number for every day less, down to a single day. The user's own number is always there.
    private var steps: [Int] {
        let last = time(100), more = last > 1 ? (1..<last).map { (left + $0 * 5 - 1) / ($0 * 5) * 5 } : []
        return Set(Array(stride(from: 5, through: 100, by: 5)) + more + [study.perDay]).sorted()
    }

    var body: some View {
        // Only days that one of the numbers of words really takes, so both wheels always tell the truth.
        let w = words ?? n, d = days ?? time(n), steps = steps, spans = Set(steps.map(time)).sorted()
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Text("1日の単語数").frame(maxWidth: .infinity)
                Text("完了までの日数").frame(maxWidth: .infinity)
            }
            .font(.system(size: 14, weight: .bold)).frame(height: 44)
            .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 2) }
            GeometryReader { g in
                ZStack {
                    Rectangle().fill(Color.ink).overlay { Image("bake_drum").resizable() }.accessibilityHidden(true).frame(height: row + 6)
                    HStack(spacing: 0) {
                        wheel(1, steps, $words, w, g.size.height) { x, far in
                            Text("\(x.formatted())語").overlay {
                                if !study.plus, x > Study.freeLimit {
                                    Image(systemName: "lock.fill").font(.system(size: far == 0 ? 19 : 15, weight: .bold)).offset(x: (far == 0 ? 52 : 42) + (x > 999 ? 16 : 0)).accessibilityLabel("Plus")
                                }
                            }
                        }
                        wheel(2, spans, $days, d, g.size.height) { x, _ in Text("\(x.formatted())日") }
                    }
                }
            }
            .frame(minHeight: row * 3, maxHeight: row * 5).padding(.vertical, 8)
        }
        .clipShape(RoundedRectangle(cornerRadius: 18)).tile(18)
        .onAppear { words = n; days = time(n) }
        .onChange(of: words) { old, new in
            guard hand == 1, let new, old != nil else { return }
            Haptic.wheel.play(); n = new; withAnimation(.snappy(duration: 0.2)) { days = time(new) }
        }
        .onChange(of: days) { old, new in
            guard hand == 2, let new, old != nil else { return }
            Haptic.wheel.play()
            let fit = steps.first { time($0) <= new } ?? 100
            if fit != n { n = fit; withAnimation(.snappy(duration: 0.2)) { words = fit } }
        }
    }
    private func wheel<T: View>(_ side: Int, _ all: [Int], _ at: Binding<Int?>, _ now: Int, _ h: CGFloat, @ViewBuilder _ text: @escaping (Int, Int) -> T) -> some View {
        let here = all.firstIndex(of: now) ?? 0
        return ScrollView {
            VStack(spacing: 0) {  // at most some forty lines: with all of them there, a far one is found at once
                ForEach(Array(all.enumerated()), id: \.element) { i, x in
                    let far = abs(i - here)
                    text(x, far).frame(maxWidth: .infinity)
                        .font(.system(size: far == 0 ? 28 : far == 1 ? 21 : 18, weight: far == 0 ? .heavy : .bold)).lineLimit(1).minimumScaleFactor(0.7)
                        .foregroundStyle(far == 0 ? Color.paper : far == 1 ? .hint : .far)
                        .frame(height: row).contentShape(Rectangle())
                        .onTapGesture { hand = side; withAnimation { at.wrappedValue = x } }
                        .accessibilityElement(children: .combine).accessibilityAddTraits(.isButton).accessibilityIdentifier((side == 1 ? "n-" : "d-") + "\(x)")
                }
            }
            .scrollTargetLayout()
        }
        .scrollPosition(id: at, anchor: .center).scrollTargetBehavior(.viewAligned)
        .contentMargins(.vertical, max(0, (h - row) / 2), for: .scrollContent).scrollIndicators(.hidden)
        .onScrollPhaseChange { _, p in
            if p == .tracking || p == .interacting { hand = side }
            guard p == .idle else { return }
            if hand == side { hand = 0 }
            // A wheel that follows can be held up on its way, for example by a second turn of the other one: both end on the same line.
            if hand == 0, words != n || days != time(n) { withAnimation(.snappy(duration: 0.2)) { words = n; days = time(n) } }
        }
    }
}
