import Foundation
import Observation

/// What the user has learned. A new word is asked once on its first day; after the right answer it is "覚えた" and comes back after 1, 3, 7, 14, 30 and 60 days;
/// a wrong answer sends it back to the start.
@Observable
final class Study {
    struct Mark: Codable {
        var step = 0, due = 0, ok = false, star = false, seen = false
        var at: Int?  // when it changed last; the newer one counts when two devices are put together
    }
    struct Today: Codable {
        var day: Int; var ids: [String]; var done: [String] = []
        var stage: [String: Int]?  // of an older version, which asked a new word three times
        var plus: Bool?  // chosen while Plus was on: this list stays whole until the day ends
        var at: Int?  // when the user last did something with it; nil for a list the app has only made
    }
    /// The words of one run of questions, in the order they were answered. A run that was left before its end goes on with the next start, on the same day and in the same book.
    struct Run: Codable { var day: Int; var ids: [String] = []; var wrong: [String: Int] = [:]; var over = false; var new: [String]? }
    /// A book that was begun anew: when, and the words learned in it since. The marks belong to all books, so the other ones keep theirs.
    struct Start: Codable { var at: Int; var done: Set<String> = [] }
    struct Saved: Codable {
        var marks: [String: Mark] = [:]
        var book = "toeic/500"
        var perDay = 10
        var days: [Int] = []
        var today: [String: Today] = [:]
        var sound = true
        var core: [String: Int]?  // right answers for the drawings of "コア"; three make it "覚えた"
        var accent: String?  // the color chosen with Plus; it stays here while Plus is off
        var counts: [String: [Int]]?  // for each day: new words learned, words reviewed
        var runs: [String: Run]?  // the last run of each book; stays on this device
        var times: [String: Int]?  // in how many runs each word was answered; stays on this device
        var starts: [String: Start]?  // the books that were begun anew
        var coreAt: [String: Int]?, setAt: Int?, erasedAt: Int?  // when a drawing of "コア" was answered, the settings were changed, the record was erased
    }
    static let coreRounds = 3  // right answers a drawing of "コア" needs
    static let freeLimit = 10  // new words a day without Plus, all books together
    static let gaps = [1, 3, 7, 14, 30, 60], over = gaps.count + 1  // a word at "over" does not come back

    private(set) var s: Saved
    private(set) var day: Int
    private(set) var plus = PlusStore.saved
    private let file: URL
    /// Something the account has to know about has changed.
    @ObservationIgnored var changed: () -> Void = {}
    private let lib = Library.shared
    @ObservationIgnored private var inside: [String: Set<String>] = [:]  // the words of the books that were begun anew
    /// The file is there but cannot be read yet, as before the iPhone is unlocked for the first time after a restart. Nothing is written over it.
    @ObservationIgnored private var locked = false

    static let folder = URL.applicationSupportDirectory
    init() {
        let dir = Self.folder
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        file = dir.appending(path: "progress.json")
        day = Self.now
        if let d = try? Data(contentsOf: file) {
            if let v = try? JSONDecoder().decode(Saved.self, from: d) { s = v } else {
                // Never write over a file that could not be read: keep it beside the new one.
                try? FileManager.default.moveItem(at: file, to: dir.appending(path: "progress-\(Int(Date.now.timeIntervalSince1970)).json"))
                s = Saved()
            }
        } else { s = Saved(); locked = FileManager.default.fileExists(atPath: file.path) }
        #if DEBUG
        if let n = ProcessInfo.processInfo.environment["SEED"].flatMap(Int.init) { s = Saved(); for i in book.words.prefix(n) { s.marks[lib.words[i].id] = Mark(step: 1, due: day + 1, ok: true, seen: true) }; if let k = ProcessInfo.processInfo.environment["PER"].flatMap(Int.init) { s.perDay = k } }
        // What an older version has left: ten words of yesterday, nine of them reviewed today, five new ones today, and no numbers of the days.
        if ProcessInfo.processInfo.environment["OLD"] != nil {
            s = Saved(); s.days = [day - 1, day]
            for (n, i) in book.words.prefix(15).enumerated() { s.marks[lib.words[i].id] = n < 9 ? Mark(step: 2, due: day + 3, ok: true, seen: true) : Mark(step: 1, due: n == 9 ? day : day + 1, ok: true, seen: true) }
        }
        // Seven days in the chart, for the picture on the App Store.
        if ProcessInfo.processInfo.environment["BARS"] != nil { for (i, c) in [[10, 0], [10, 6], [0, 0], [10, 14], [6, 21], [10, 18], [4, 9]].enumerated() where c != [0, 0] { s.counts = (s.counts ?? [:]).merging([String(day - 6 + i): c]) { $1 }; s.days.append(day - 6 + i) } }
        #endif
        fillOld(); prepareToday(); paint()
    }

    /// The record that could not be read at the start, as soon as it can be.
    private func unlock() {
        guard locked, let d = try? Data(contentsOf: file) else { return }
        locked = false
        if let v = try? JSONDecoder().decode(Saved.self, from: d) { s = v } else { try? FileManager.default.moveItem(at: file, to: Self.folder.appending(path: "progress-\(Int(Date.now.timeIntervalSince1970)).json")) }
        fillOld(); prepareToday(); paint()
    }
    func save() { unlock(); guard !locked else { return }; if let d = try? JSONEncoder().encode(s) { try? d.write(to: file, options: .atomic) }; changed() }
    static var stamp: Int { Int(Date.now.timeIntervalSinceReferenceDate * 1000) }
    /// Always later than what it takes the place of, also when the clock of the iPhone was set back: the newer one wins between two devices.
    private func after(_ old: Int?) -> Int { max(Self.stamp, (old ?? 0) + 1, (s.erasedAt ?? 0) + 1) }
    /// The same for today's words of a book: later than its new beginning too, or they would be taken for those of before.
    private func after(_ old: Int?, _ book: String) -> Int { after(max(old ?? 0, s.starts?[book]?.at ?? 0)) }
    private func put(_ id: String, _ m: Mark) { var m = m; m.at = after(s.marks[id]?.at); s.marks[id] = m }

    // MARK: days
    private static let first = DateComponents(year: 2001, month: 1, day: 1)
    static var calendar: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = .current; return c }
    static func dayNumber(_ d: Date) -> Int {
        let c = calendar
        return c.dateComponents([.day], from: c.date(from: first)!, to: c.startOfDay(for: d)).day!
    }
    static var now: Int {
        #if DEBUG  // the UI test goes to the next day with this
        if let n = ProcessInfo.processInfo.environment["DAYS"].flatMap(Int.init) { return dayNumber(.now) + n }
        #endif
        return dayNumber(.now)
    }
    func refreshDay() {
        unlock()
        let n = Self.now
        if n != day { day = n; prepareToday() }
    }
    var streak: Int {
        let d = Set(s.days)
        var n = d.contains(day) ? day : day - 1, c = 0
        while d.contains(n) { c += 1; n -= 1 }
        return c
    }

    /// Monday to Sunday of this week: was there a day of study? (Day 0 was a Monday.)
    var week: [Bool] { let d = Set(s.days), monday = day - (day % 7 + 7) % 7; return (0..<7).map { d.contains(monday + $0) } }

    // MARK: book and today's words
    var book: Book { lib.book(s.book) }
    func setBook(_ id: String) { s.book = id; s.setAt = after(s.setAt); prepareToday(); save() }
    func setPerDay(_ n: Int) { s.perDay = n; s.setAt = after(s.setAt); prepareToday(resize: true); let book = s.book; let at = after(s.today[book]?.at, book); s.today[book]?.at = at; save() }
    /// What counts today. The number the user chose stays in the file, and comes back with Plus.
    var perDay: Int { plus ? s.perDay : min(s.perDay, Self.freeLimit) }
    /// Plus was bought, or ended on the day "ended".
    func setPlus(_ on: Bool, ended: Int? = nil) {
        guard on != plus else { return }
        plus = on
        if on { prepareToday() } else if let ended, ended < day {
            // It ended before today, so the words chosen for today go back to the free number.
            for k in s.today.keys { s.today[k]?.plus = nil }
        }
        paint(); save()
    }
    func setAccent(_ hex: String) { s.accent = hex; s.setAt = after(s.setAt); paint(); save() }
    private func paint() { let t = Tone(plus ? s.accent ?? Tone.first : Tone.first); if Theme.shared.tone != t { Theme.shared.tone = t } }
    func setSound(_ on: Bool) { s.sound = on; s.setAt = after(s.setAt); save() }

    /// The book was begun anew, and this word of it has not been learned in it since.
    private func anew(_ id: String, in k: String) -> Bool {
        guard let d = s.starts?[k], !d.done.contains(id) else { return false }
        if inside[k] == nil { inside[k] = Set(lib.words(of: lib.book(k)).map(\.id)) }
        return inside[k]!.contains(id)
    }
    /// A word as a book sees it (nil: the book that is learned now): after a new beginning it is as good as new there. Only the star stays.
    func mark(_ id: String, in k: String? = nil) -> Mark {
        let m = s.marks[id] ?? Mark()
        return anew(id, in: k ?? s.book) ? Mark(star: m.star) : m
    }
    func isOK(_ id: String) -> Bool { mark(id).ok }
    func learned(in b: Book) -> Int { b.words.reduce(0) { $0 + (mark(lib.words[$1].id, in: b.id).ok ? 1 : 0) } }
    /// Every word that is learned. One of a book that was begun anew only when another book the user learns with still has it.
    var learnedAll: Int {
        var gone = Set<String>()
        for k in (s.starts ?? [:]).keys { for w in lib.words(of: lib.book(k)) where s.marks[w.id]?.ok ?? false && anew(w.id, in: k) { gone.insert(w.id) } }
        if !gone.isEmpty { for b in studied { for i in b.words where gone.contains(lib.words[i].id) && !anew(lib.words[i].id, in: b.id) { gone.remove(lib.words[i].id) } } }
        return s.marks.values.reduce(0) { $0 + ($1.ok ? 1 : 0) } - gone.count
    }
    /// The books the user has learned with. A word that is learned counts in every book it stands in, so that alone does not tell; but a book is learned from its first word on.
    var studied: [Book] {
        lib.books.filter { b in
            guard b.id == s.book || s.today[b.id]?.at != nil || b.words.prefix(10).allSatisfy({ mark(lib.words[$0].id, in: b.id).seen }) else { return false }
            return learned(in: b) > 0
        }
    }
    /// Begins these books anew: nothing is learned in them any more. The other books, the stars and the calendar stay.
    func startOver(_ books: [String]) {
        var all = s.starts ?? [:]
        for k in books { all[k] = Start(at: after(max(all[k]?.at ?? 0, s.today[k]?.at ?? 0))); s.today[k] = nil; s.runs?[k] = nil }
        s.starts = all; prepareToday(); save()
    }

    /// New words the user has met today, in every book.
    private var met: Int { s.today.reduce(into: Set<String>()) { o, t in if t.value.day == day { o.formUnion(t.value.ids.filter { mark($0, in: t.key).seen }) } }.count }
    var today: Today {
        guard var t = s.today[s.book] else { return Today(day: day, ids: []) }
        if plus || t.plus == true { return t }
        var spare = max(0, Self.freeLimit - met)
        t.ids = t.ids.filter { if mark($0).seen { return true }; spare -= 1; return spare >= 0 }
        return t
    }
    /// Today's free words are used up; the next ones need Plus.
    var needsPlus: Bool { !plus && met >= Self.freeLimit && hasMore }
    var newLeft: [String] { let t = today, d = Set(t.done); return t.ids.filter { !d.contains($0) } }
    var reviews: [String] {
        let t = Set(today.ids)
        return book.words.compactMap { i in
            let id = lib.words[i].id
            let m = mark(id)
            guard m.seen, m.due <= day, m.step < Self.over, !t.contains(id) else { return nil }
            return id
        }
    }
    /// The drawings on both sides of the ring: today's new words and all of today's reviews. Free places get the words of the next day (pale), and in a finished book the last ones learned.
    struct Side { var ids: [String], done: Set<String>, next: Set<String> = [] }
    var side: Side {
        let t = today, new = Set(t.ids)
        var o = Side(ids: t.ids, done: Set(t.done))
        for i in book.words where o.ids.count < 40 {
            let id = lib.words[i].id
            let m = mark(id)
            guard m.seen, m.step < Self.over, !new.contains(id) else { continue }
            // Right today: the next time is exactly one gap away.
            let right = m.ok && m.step > 0 && m.due == day + Self.gaps[min(m.step, Self.gaps.count) - 1]
            if right { o.done.insert(id) }
            if right || m.due <= day { o.ids.append(id) }
        }
        let next = fresh(10 - o.ids.count, except: Set(o.ids))
        o.ids += next; o.next = Set(next)
        if o.ids.count < 10 {
            let have = Set(o.ids), last = book.words.map { lib.words[$0].id }.filter { isOK($0) && !have.contains($0) }.suffix(10 - o.ids.count)
            o.ids += last; o.done.formUnion(last)
        }
        // More than 100 would be too small to see: the hundred the user is at.
        if o.ids.count > 100 {
            let at = min((o.ids.firstIndex { !o.done.contains($0) } ?? o.ids.count - 1) / 100 * 100, o.ids.count - 100)
            o.ids = Array(o.ids[at..<at + 100])
        }
        return o
    }
    /// Words of the book that have not been shown yet.
    private func fresh(_ n: Int, except: Set<String>, in b: Book? = nil) -> [String] {
        guard n > 0 else { return [] }
        var o: [String] = []
        let b = b ?? book
        for i in b.words {
            let id = lib.words[i].id
            if !mark(id, in: b.id).seen, !except.contains(id) { o.append(id); if o.count == n { break } }
        }
        return o
    }
    private func prepareToday(resize: Bool = false) {
        // New words that were begun on another day and are not learned yet go on where they were, also when midnight comes during the questions.
        let old = s.today[s.book].flatMap { $0.day == day ? nil : $0 }
        let begun = (old?.ids ?? []).filter { mark($0).seen && !mark($0).ok }
        s.today = s.today.filter { $0.value.day == day }
        if var t = s.today[s.book] {
            if !resize {
                guard plus, t.plus != true else { return }
                t.plus = true  // chosen before Plus: grows to the user's own number
                t.ids += fresh(perDay - t.ids.count, except: Set(t.ids))
                s.today[s.book] = t; return
            }
            if plus { t.plus = true }
            let keep = max(perDay, t.done.count)
            if t.ids.count > keep {
                let d = Set(t.done); var spare = keep - t.done.count
                t.ids = t.ids.filter { id in if d.contains(id) { return true }; spare -= 1; return spare >= 0 }
            } else { t.ids += fresh(keep - t.ids.count, except: Set(t.ids)) }
            s.today[s.book] = t
        } else { s.today[s.book] = Today(day: day, ids: begun + fresh(perDay - begun.count, except: Set(begun)), stage: old?.stage?.filter { begun.contains($0.key) }, plus: plus ? true : nil) }
    }
    /// Adds another day's worth of words after today's are finished.
    func addMore() {
        guard var t = s.today[s.book], !needsPlus else { return }
        if plus { t.plus = true }
        t.ids += fresh(plus ? s.perDay : min(perDay, Self.freeLimit - met), except: Set(t.ids))
        t.at = after(t.at, s.book)
        s.today[s.book] = t
        var r = run; r.over = true; keep(r)  // also when the app was closed on the last answer
        save()
    }
    var hasMore: Bool { !fresh(1, except: Set(today.ids)).isEmpty }

    // MARK: answers
    /// One of today's new words that is not learned yet.
    func isNew(_ id: String) -> Bool { s.today[s.book].map { $0.ids.contains(id) && !$0.done.contains(id) } ?? false }
    func answer(_ id: String, right: Bool, firstTry: Bool) {
        var m = mark(id)
        let new = isNew(id)
        meet(id, new: new)
        m.seen = true
        if right {
            m.ok = true
            m.step = firstTry ? min(m.step + 1, Self.over) : 1
            m.due = day + Self.gaps[min(m.step, Self.gaps.count) - 1]
            relearned(id); finishToday(id); count(new)
        } else {
            m.ok = false; m.step = 0; m.due = day
        }
        // Missed after a new beginning: what the other books know of the word stays.
        if right || !(anew(id, in: s.book) && s.marks[id]?.ok ?? false) { put(id, m) }
        if !right { miss(id) }
        touchDay(); save()
    }
    // MARK: one run of questions
    /// The run the user is in, or the one that has just ended. It can have begun before midnight.
    var run: Run { s.runs?[s.book] ?? Run(day: day) }
    /// The questions begin: a run that was left goes on, any other is a new one.
    func startRun() { if run.over || run.day != day || s.runs?[s.book] == nil { keep(Run(day: day)) } }
    /// Every question has been answered.
    func endRun() { var r = run; r.over = true; keep(r); save() }
    private func keep(_ r: Run) { var all = s.runs ?? [:]; all[s.book] = r; s.runs = all }
    /// The first time a word comes in this run, before its mark changes. Older versions did not count: a word was there at least as often as its step says.
    private func meet(_ id: String, new: Bool) {
        var r = run, all = s.times ?? [:]
        guard !r.ids.contains(id) else { return }
        let m = mark(id)
        all[id] = new ? 1 : max(all[id] ?? 0, m.step < Self.over ? m.step : 1, 1) + 1
        r.ids.append(id)
        if new { r.new = (r.new ?? []) + [id] }
        s.times = all; keep(r)
    }
    private func miss(_ id: String) { var r = run; r.wrong[id, default: 0] += 1; keep(r) }
    /// 1 for a word that was new in this run, otherwise which time it was.
    func time(_ id: String) -> Int { run.new?.contains(id) ?? false ? 1 : max(2, s.times?[id] ?? 2) }
    private func count(_ new: Bool) {
        var all = s.counts ?? [:], c = counted(day)
        c[new ? 0 : 1] += 1; all[String(day)] = c; s.counts = all
    }
    /// New words learned and words reviewed on a day.
    func counted(_ d: Int) -> [Int] { let c = s.counts?[String(d)] ?? []; return c.count == 2 ? c : [0, 0] }
    /// Older versions did not keep the numbers of a day. Up to the first day that has them, they are read from the words: when one comes back tells when it was answered last.
    private func fillOld() {
        let first = s.counts?.keys.compactMap(Int.init).min() ?? day
        let days = Set(s.days).filter { $0 <= first && $0 > day - 7 }
        guard !days.isEmpty else { return }
        var found: [Int: [Int]] = [:]
        for m in s.marks.values where m.ok && m.step > 0 {
            guard m.step < Self.over else {  // "習得済み"
                if let at = m.at { let d = Self.dayNumber(Date(timeIntervalSinceReferenceDate: Double(at) / 1000)); if s.counts?[String(d)] == nil { found[d, default: [0, 0]][0] += 1 } }  // a day with numbers has it already
                continue
            }
            var d = m.due - Self.gaps[m.step - 1]
            for k in stride(from: m.step, through: 1, by: -1) {
                found[d, default: [0, 0]][k == 1 ? 0 : 1] += 1
                if k > 1 { d -= Self.gaps[k - 2] }
            }
        }
        var all = s.counts ?? [:]
        for d in days { if let n = found[d] { let c = counted(d); all[String(d)] = [max(c[0], n[0]), max(c[1], n[1])] } }
        if !all.isEmpty { s.counts = all }
    }
    /// "習得済み": the word is learned and does not come back.
    func skip(_ id: String) {
        var m = mark(id)
        let new = isNew(id)
        meet(id, new: new); count(new)
        m.seen = true; m.ok = true; m.step = Self.over
        put(id, m)
        relearned(id); finishToday(id); touchDay(); save()
    }
    // MARK: "コア"
    func coreCount(_ w: String) -> Int { s.core?[w] ?? 0 }
    func answerCore(_ w: String, right: Bool, firstTry: Bool) {
        var c = s.core ?? [:]
        if !right { c[w] = 0 } else if firstTry { c[w] = min((c[w] ?? 0) + 1, Self.coreRounds) }
        s.core = c
        var at = s.coreAt ?? [:]
        at[w] = after(at[w])
        s.coreAt = at; touchDay(); save()
    }
    func toggleStar(_ id: String) { var m = s.marks[id] ?? Mark(); m.star.toggle(); put(id, m); save() }
    func toggleOK(_ id: String) {
        var m = mark(id)
        if m.ok { m.ok = false; m.step = 0; m.due = day } else { m.ok = true; m.step = Self.over; if isNew(id) { count(true) }; relearned(id); finishToday(id) }
        m.seen = true
        put(id, m); save()
    }
    private func relearned(_ id: String) { let k = s.book; if anew(id, in: k) { s.starts?[k]?.done.insert(id) } }  // "s" must not be read while it is changed
    private func finishToday(_ id: String) {
        for (k, var t) in s.today where t.ids.contains(id) && !t.done.contains(id) && !anew(id, in: k) { t.done.append(id); t.at = after(t.at, k); s.today[k] = t }
    }
    // MARK: the account
    /// Takes in what another device has done. The words of today are looked at again, as some of them may be learned now.
    func take(_ v: Saved) {
        s = v
        // A word that was learned on the other device is not new here. First every list, as "met" counts them all; then the free places.
        let now = s.today.filter { $0.value.day == day }
        for (k, var t) in now {
            t.ids = t.ids.filter { id in t.done.contains(id) || t.stage?[id] != nil || !mark(id, in: k).seen || mark(id, in: k).step == 0 }
            s.today[k] = t
        }
        let free = plus ? Int.max : Self.freeLimit - met
        for k in now.keys {
            guard var t = s.today[k], t.ids.count < perDay, free > 0 else { continue }
            t.ids += fresh(min(perDay - t.ids.count, free), except: Set(t.ids), in: lib.book(k))
            s.today[k] = t
        }
        fillOld(); prepareToday(); paint()
        if let d = try? JSONEncoder().encode(s) { try? d.write(to: file, options: .atomic) }
    }
    /// Another person's account: what is on the device belongs to the one before.
    func empty() { let keep = s; s = Saved(); s.sound = keep.sound; prepareToday(); paint(); save() }

    private func touchDay() { if !s.days.contains(day) { s.days.append(day) } }
    /// With an account the record is erased on every device. Without one only here: the cloud must not lose its record at the next sign-in.
    func eraseAll(everywhere: Bool) { let keep = s; s = Saved(); s.book = keep.book; s.perDay = keep.perDay; s.sound = keep.sound; s.accent = keep.accent; s.setAt = keep.setAt; s.erasedAt = everywhere ? max(Self.stamp, (keep.erasedAt ?? 0) + 1, (keep.marks.values.compactMap(\.at).max() ?? 0) + 1, (keep.starts?.values.map(\.at).max() ?? 0) + 1) : keep.erasedAt; prepareToday(); save() }
}
