import EventKit
import Observation
import UIKit
import UserNotifications

@MainActor
@Observable
final class CalendarStore {
    private(set) var events: [SpiderEvent] = [] { didSet { refreshShownExternal() } }

    private var saved: [SpiderEvent] = []

    private(set) var external: [SpiderEvent] = [] { didSet { refreshShownExternal() } }

    private(set) var shownExternal: [SpiderEvent] = []

    private func refreshShownExternal() {
        shownExternal = PhoneCalendar.withoutDuplicates(external, of: events)
    }

    private(set) var externalSource: [UUID: EKEvent] = [:]
    private var externalWindow: DateInterval?

    var allEvents: [SpiderEvent] { events + shownExternal }

    private(set) var revision = 0

    enum Scope { case thisOnly, all, future }

    init() {
        events = SharedStore.loadEvents()
        #if DEBUG
        seedDemoIfRequested()

        if UserDefaults.standard.bool(forKey: "SpiderNoEvents") { events = [] }
        #endif
        saved = events
        EventAlerts.schedule(events)

        NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: PhoneCalendar.store, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.reloadExternal()
                CalendarWriter.schedule(self)
            }
        }
        CalendarWriter.schedule(self)
    }

    func loadExternal(around date: Date) {

        let window = PhoneCalendar.window(around: date)
        if let current = externalWindow, current.start <= window.start, current.end >= window.end { return }
        externalWindow = externalWindow.map { DateInterval(start: min($0.start, window.start), end: max($0.end, window.end)) } ?? window
        reloadExternal()
    }

    func ensureExternal(covering interval: DateInterval) {
        let window = externalWindow ?? PhoneCalendar.window(around: Date())
        guard interval.start < window.start || interval.end > window.end else { return }
        externalWindow = DateInterval(start: min(window.start, interval.start), end: max(window.end, interval.end))
        reloadExternal()
    }

    func reloadExternal() {
        let window = externalWindow ?? PhoneCalendar.window(around: Date())
        externalWindow = window
        let ek = PhoneCalendar.ekEvents(in: window)
        var source: [UUID: EKEvent] = [:]
        external = ek.map { e in
            let event = PhoneCalendar.event(from: e)
            source[event.id] = e
            return event
        }
        externalSource = source
        revision &+= 1
    }

    func occurrences(in interval: DateInterval) -> [Occurrence] {
        allEvents.occurrences(in: interval)
    }

    func upcoming(from now: Date, limit: Int, scale: Scale) -> [Occurrence] {
        allEvents.upcoming(from: now, scale: scale, limit: limit)
    }

    func event(id: UUID) -> SpiderEvent? {
        events.first { $0.id == id }
    }

    func upsert(_ event: SpiderEvent) {
        if let i = events.firstIndex(where: { $0.id == event.id }) {
            events[i] = event
        } else {
            events.append(event)
        }
        persist()
    }

    func followTag(from old: Tag, to new: Tag) {
        guard old.name != new.name || old.colorHex.caseInsensitiveCompare(new.colorHex) != .orderedSame else { return }
        var changed = false
        for i in events.indices where !events[i].isExternal {
            let e = events[i]
            let mine = e.tagID == old.id || (e.tagID == nil && e.allDay == old.allDay)
            guard mine, e.title == old.name, e.colorHex.caseInsensitiveCompare(old.colorHex) == .orderedSame else { continue }
            events[i].title = new.name
            events[i].colorHex = new.colorHex
            events[i].tagID = new.id
            changed = true
        }
        if changed { persist() }
    }

    func detachTag(_ id: UUID) {
        var changed = false
        for i in events.indices where events[i].tagID == id {
            events[i].tagID = nil
            changed = true
        }
        if changed { persist() }
    }

    func taggedCounts(_ tagID: UUID, now: Date = Date()) -> (future: Int, past: Int) {
        let cut = Calendar.spider.startOfDay(for: now)
        var future = 0, past = 0
        for e in events where e.tagID == tagID && !e.isExternal {
            let side = Self.sides(e, cut: cut)
            if side.future { future += 1 }
            if side.past { past += 1 }
        }
        return (future, past)
    }

    func deleteTagged(_ tagID: UUID, future: Bool, past: Bool, now: Date = Date()) {
        guard future || past else { return }
        let cal = Calendar.spider
        let cut = cal.startOfDay(for: now)
        var changed = false
        var removed: Set<UUID> = []
        for i in events.indices where events[i].tagID == tagID && !events[i].isExternal {
            var e = events[i]
            let side = Self.sides(e, cut: cut)
            let goesFuture = future || !side.future
            let goesPast = past || !side.past
            if goesFuture && goesPast {
                removed.insert(e.id)
                continue
            }
            guard e.repeatRule != .none else { continue }
            if future && side.future {

                e.repeatEnd = cal.date(byAdding: .day, value: -1, to: cut)!
                e.repeatCount = nil
                e.skipped = e.skipped.filter { $0 < cut }
            } else if past && side.past {

                guard let first = Self.firstOccurrence(e, from: cut) else { continue }
                if let count = e.repeatCount {
                    var plain = e
                    plain.skipped = []
                    let before = plain.occurrences(in: DateInterval(start: e.start, end: cut)).filter { $0.start < cut }.count
                    e.repeatCount = max(1, count - before)
                }
                e.start = first.start
                e.end = first.end
                e.skipped = e.skipped.filter { $0 >= cut }
            }
            events[i] = e
            changed = true
        }
        if !removed.isEmpty {
            events.removeAll { removed.contains($0.id) }
            changed = true
        }
        if changed { persist() }
    }

    private static func sides(_ e: SpiderEvent, cut: Date) -> (future: Bool, past: Bool) {
        guard e.repeatRule != .none else { return (e.start >= cut, e.start < cut) }
        let past = e.start < cut && e.occurrences(in: DateInterval(start: e.start, end: cut)).contains { $0.start < cut }
        return (firstOccurrence(e, from: cut) != nil, past)
    }

    private static func firstOccurrence(_ e: SpiderEvent, from cut: Date) -> Occurrence? {
        guard e.repeatRule != .none else { return e.start >= cut ? Occurrence(event: e, start: e.start, end: e.end) : nil }
        let cal = Calendar.spider
        var years = 1
        while years <= 64 {
            var end = cal.date(byAdding: .year, value: years, to: cut)!
            if let last = e.repeatEnd { end = min(end, cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: last))!) }
            guard end > cut else { return nil }
            if let hit = e.occurrences(in: DateInterval(start: cut, end: end)).first(where: { $0.start >= cut }) { return hit }
            if let last = e.repeatEnd, end >= cal.startOfDay(for: last) { return nil }
            years *= 4
        }
        return nil
    }

    @discardableResult
    func save(_ draft: SpiderEvent, editing occurrence: Occurrence?, scope: Scope, overwrite scale: Scale?) -> UUID {
        guard let scale, Self.asksOverlap(draft, editing: occurrence, scope: scope) else {
            return save(draft, editing: occurrence, scope: scope)
        }
        if Self.savesSingle(draft, editing: occurrence, scope: scope) {
            trim(overlapping(draft, editing: occurrence, scale: scale), by: draft)
            return save(draft, editing: occurrence, scope: scope)
        }
        var family = familyIDs(of: draft, editing: occurrence)
        let id = save(draft, editing: occurrence, scope: scope)
        family.insert(id)
        guard let saved = event(id: id) else { return id }
        for piece in Self.pieces(of: saved) {
            trim(overlapping(piece, scale: scale).filter { !Self.inFamily($0.event, family) }, by: piece)
        }
        persist()
        return id
    }

    @discardableResult
    func save(_ draft: SpiderEvent, editing occurrence: Occurrence?, scope: Scope) -> UUID {
        guard let occurrence, var series = event(id: occurrence.event.id), series.repeatRule != .none else {
            upsert(draft)
            return draft.id
        }
        switch scope {
        case .thisOnly:
            series.skipped.append(occurrence.start)
            var single = draft
            single.id = UUID()
            single.repeatRule = .none
            single.repeatEnd = nil
            single.repeatCount = nil
            single.skipped = []
            single.seriesID = series.id
            if let i = events.firstIndex(where: { $0.id == series.id }) { events[i] = series }
            events.append(single)
            persist()
            return single.id
        case .future:

            guard abs(occurrence.start.timeIntervalSince(series.start)) >= 1 else {
                return save(draft, editing: occurrence, scope: .all)
            }
            let cut = occurrence.start
            let (head, tail) = Self.split(series, at: cut, into: draft)
            for i in events.indices where events[i].seriesID == series.id && events[i].start >= cut { events[i].seriesID = tail.id }
            if let i = events.firstIndex(where: { $0.id == series.id }) { events[i] = head }
            events.append(tail)
            persist()
            return tail.id
        case .all:

            var updated = draft
            updated.id = series.id
            updated.start = series.start.addingTimeInterval(draft.start.timeIntervalSince(occurrence.start))
            updated.end = updated.start.addingTimeInterval(draft.end.timeIntervalSince(draft.start))

            if let n = updated.repeatCount { updated.repeatEnd = updated.lastDay(count: n) }
            updated.skipped = draft.repeatRule == series.repeatRule ? series.skipped : []
            upsert(updated)
            return updated.id
        }
    }

    static func split(_ series: SpiderEvent, at cut: Date, into draft: SpiderEvent) -> (SpiderEvent, SpiderEvent) {
        let cal = Calendar.spider
        var head = series
        head.repeatEnd = cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: cut))!
        head.repeatCount = nil
        head.skipped = series.skipped.filter { $0 < cut }
        var tail = draft
        tail.id = UUID()
        tail.seriesID = nil
        tail.calendarLink = nil
        tail.modifiedAt = nil
        tail.syncedAt = nil
        let delta = draft.start.timeIntervalSince(cut)
        tail.skipped = draft.repeatRule == series.repeatRule ? series.skipped.filter { $0 >= cut }.map { $0.addingTimeInterval(delta) } : []
        return (head, tail)
    }

    func delete(_ occurrence: Occurrence, scope: Scope) {
        guard var series = event(id: occurrence.event.id) else { return }
        if series.repeatRule != .none && scope == .future && abs(occurrence.start.timeIntervalSince(series.start)) >= 1 {

            let cut = occurrence.start
            let cal = Calendar.spider
            series.repeatEnd = cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: cut))!
            series.repeatCount = nil
            series.skipped = series.skipped.filter { $0 < cut }
            events.removeAll { $0.seriesID == series.id && $0.start >= cut }
            upsert(series)
            return
        }
        if series.repeatRule != .none && scope == .thisOnly {
            series.skipped.append(occurrence.start)
            upsert(series)
        } else {

            events.removeAll { $0.id == series.id || (series.repeatRule != .none && $0.seriesID == series.id) }
            persist()
        }
    }

    func overlapping(_ new: SpiderEvent, scale: Scale) -> [Occurrence] {
        candidates(for: new, scale: scale)
            .occurrences(in: DateInterval(start: new.start, end: max(new.end, new.start.addingTimeInterval(1))))
            .filter { $0.start < new.end && $0.end > new.start }
    }

    private func candidates(for new: SpiderEvent, scale: Scale) -> [SpiderEvent] {
        events.filter { !$0.isExternal && $0.allDay == new.allDay && $0.shows(in: scale) }
    }

    func overlapping(_ draft: SpiderEvent, editing occurrence: Occurrence?, scale: Scale) -> [Occurrence] {
        overlapping(draft, scale: scale).filter { oc in
            guard let occurrence, oc.event.id == occurrence.event.id else { return true }
            return oc.event.repeatRule != .none && abs(oc.start.timeIntervalSince(occurrence.start)) >= 1
        }
    }

    static func asksOverlap(_ draft: SpiderEvent, editing occurrence: Occurrence?, scope: Scope) -> Bool {
        guard !draft.isExternal, draft.end > draft.start else { return false }
        guard let occurrence else { return true }
        let o = occurrence.event
        let cal = Calendar.spider
        let timeChanged = draft.allDay != occurrence.allDay
            || abs(draft.start.timeIntervalSince(occurrence.start)) >= 1
            || abs(draft.end.timeIntervalSince(occurrence.end)) >= 1
        let repeatChanged = scope != .thisOnly && (draft.repeatRule != o.repeatRule || draft.repeatCount != o.repeatCount
            || draft.custom != o.custom
            || draft.repeatEnd.map { cal.startOfDay(for: $0) } != o.repeatEnd.map { cal.startOfDay(for: $0) })
        return timeChanged || repeatChanged
    }

    static func savesSingle(_ draft: SpiderEvent, editing occurrence: Occurrence?, scope: Scope) -> Bool {
        guard let occurrence else { return draft.repeatRule == .none }
        return occurrence.event.repeatRule != .none ? scope == .thisOnly : draft.repeatRule == .none
    }

    func overlapping(_ draft: SpiderEvent, editing occurrence: Occurrence?, scope: Scope, scale: Scale) -> [Occurrence] {
        if Self.savesSingle(draft, editing: occurrence, scope: scope) { return overlapping(draft, editing: occurrence, scale: scale) }
        let family = familyIDs(of: draft, editing: occurrence)
        let preview = seriesPreview(draft, editing: occurrence, scope: scope)
        for piece in Self.pieces(of: preview) {
            let hits = overlapping(piece, scale: scale).filter { !Self.inFamily($0.event, family) }
            if !hits.isEmpty { return hits }
        }
        return []
    }

    private func seriesPreview(_ draft: SpiderEvent, editing occurrence: Occurrence?, scope: Scope) -> SpiderEvent {
        guard let occurrence, let series = event(id: occurrence.event.id), series.repeatRule != .none else { return draft }
        if scope == .future && abs(occurrence.start.timeIntervalSince(series.start)) >= 1 { return draft }
        var updated = draft
        updated.id = series.id
        updated.start = series.start.addingTimeInterval(draft.start.timeIntervalSince(occurrence.start))
        updated.end = updated.start.addingTimeInterval(draft.end.timeIntervalSince(draft.start))
        if let n = updated.repeatCount { updated.repeatEnd = updated.lastDay(count: n) }
        updated.skipped = draft.repeatRule == series.repeatRule ? series.skipped : []
        return updated
    }

    private func familyIDs(of draft: SpiderEvent, editing occurrence: Occurrence?) -> Set<UUID> {
        Set([draft.id, occurrence?.event.id, occurrence?.event.seriesID].compactMap { $0 })
    }

    private static func inFamily(_ e: SpiderEvent, _ ids: Set<UUID>) -> Bool {
        ids.contains(e.id) || e.seriesID.map(ids.contains) == true
    }

    static func pieces(of series: SpiderEvent) -> [SpiderEvent] {
        let cal = Calendar.spider
        let from = max(series.start, cal.startOfDay(for: Date()))
        let until = cal.date(byAdding: .year, value: 1, to: from)!
        return series.occurrences(in: DateInterval(start: from, end: until)).map { oc in
            var piece = series
            piece.repeatRule = .none
            piece.start = oc.start
            piece.end = oc.end
            return piece
        }
    }

    func cutIn(_ new: SpiderEvent, scale: Scale) {
        guard new.end > new.start else { upsert(new); return }
        trim(overlapping(new, scale: scale), by: new)
        events.append(new)
        persist()
    }

    private func trim(_ hits: [Occurrence], by new: SpiderEvent) {
        for oc in hits {
            switch (oc.start < new.start, oc.end > new.end) {
            case (true, true):

                place(oc, start: oc.start, end: new.start)
                var rest = Self.detached(oc)
                rest.start = new.end
                rest.end = oc.end
                events.append(rest)
            case (true, false):
                place(oc, start: oc.start, end: new.start)
            case (false, true):
                place(oc, start: new.end, end: oc.end)
            case (false, false):
                drop(oc)
            }
        }
    }

    private func drop(_ oc: Occurrence) {
        guard let i = events.firstIndex(where: { $0.id == oc.event.id }) else { return }
        if events[i].repeatRule == .none {
            events.remove(at: i)
        } else {
            events[i].skipped.append(oc.start)
        }
    }

    private func place(_ oc: Occurrence, start: Date, end: Date) {
        guard let i = events.firstIndex(where: { $0.id == oc.event.id }) else { return }
        if events[i].repeatRule == .none {
            events[i].start = start
            events[i].end = end
            return
        }
        events[i].skipped.append(oc.start)
        var single = Self.detached(oc)
        single.start = start
        single.end = end
        events.append(single)
    }

    private static func detached(_ oc: Occurrence) -> SpiderEvent {
        var e = oc.event
        e.id = UUID()
        e.seriesID = oc.event.repeatRule != .none ? oc.event.id : oc.event.seriesID
        e.repeatRule = .none
        e.repeatEnd = nil
        e.repeatCount = nil
        e.skipped = []
        e.calendarLink = nil
        e.modifiedAt = nil
        e.syncedAt = nil
        e.start = oc.start
        e.end = oc.end
        return e
    }

    func move(_ occurrence: Occurrence, start: Date, end: Date, overwrite scale: Scale? = nil) {
        save(moved(occurrence, start: start, end: end), editing: occurrence, scope: .thisOnly, overwrite: scale)
    }

    func moved(_ occurrence: Occurrence, start: Date, end: Date) -> SpiderEvent {
        var draft = event(id: occurrence.event.id) ?? occurrence.event
        draft.start = start
        draft.end = end
        return draft
    }

    func create(from tag: Tag, at start: Date, scale: Scale) {
        var event = Self.draft(from: tag, at: start)
        event.applyVisibilityDefault(scale: scale)
        event.applyTagOptions(tag)
        upsert(event)
    }

    static func draft(from tag: Tag, at start: Date) -> SpiderEvent {
        let cal = Calendar.spider
        var event = newEvent(start: start)
        event.title = tag.name
        event.colorHex = tag.colorHex
        event.tagID = tag.id

        if tag.allDay {
            event.allDay = true
            event.start = cal.startOfDay(for: start)
            event.end = cal.date(byAdding: .day, value: max(1, tag.minutes / 1440), to: event.start)!
        } else {
            event.end = start.addingTimeInterval(TimeInterval(max(5, tag.minutes) * 60))
        }
        return event
    }

    static func newEvent(start: Date, scale: Scale? = nil) -> SpiderEvent {

        if let scale, scale == .year || scale == .month {
            let cal = Calendar.spider
            let day = cal.startOfDay(for: start)
            return SpiderEvent(title: "", start: day, end: cal.date(byAdding: .day, value: 1, to: day)!, allDay: true, colorHex: Palette.hexes[6])
        }
        return SpiderEvent(title: "", start: start, end: start.addingTimeInterval(3600), allDay: false, colorHex: Palette.hexes[6])
    }

    private func persist() {
        let now = Date()
        let before = Dictionary(saved.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var changed: [String] = []
        for i in events.indices where before[events[i].id] != events[i] {
            events[i].modifiedAt = now
            changed.append(events[i].id.uuidString)
        }
        let alive = Set(events.map(\.id))
        let removed = before.keys.filter { !alive.contains($0) }.map(\.uuidString)

        for id in before.keys where !alive.contains(id) { SharedStore.noteDeadLink(before[id]?.calendarLink) }
        SyncLedger.noteLocal(.events, changed: changed, removed: removed, at: now)
        write()
        SharedStore.reloadWidgets()
        SyncKick.push()
        EventAlerts.schedule(events)
        CalendarWriter.schedule(self)
    }

    private func write() {
        SharedStore.saveEvents(events)
        saved = events
        revision &+= 1
    }

    func applyFromCalendar(_ new: [SpiderEvent]) {
        guard new != events else { return }
        events = new
        persist()
        revision &+= 1
    }

    func reloadFromDisk() {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "SpiderNoEvents") { return }
        #endif
        let disk = SharedStore.loadEvents()

        EventAlerts.schedule(disk)
        guard disk != events else { return }
        events = disk
        saved = disk
        revision &+= 1
    }

    func applySynced(_ new: [SpiderEvent]) {
        func shown(_ list: [SpiderEvent]) -> [SpiderEvent] { list.map { var e = $0; e.syncedAt = nil; return e } }
        let visible = shown(new) != shown(events)
        events = new
        EventAlerts.schedule(new)
        CalendarWriter.schedule(self)
        write()
        if visible { SharedStore.reloadWidgets() }
    }

    #if DEBUG

    func testRename(to title: String) {
        guard let i = events.firstIndex(where: { !$0.isExternal }) else { return }
        events[i].title = title
        persist()
    }

    func seedDemoIfRequested() {
        guard UserDefaults.standard.bool(forKey: "SpiderDemo") else { return }

        if UserDefaults.standard.bool(forKey: "SpiderDemoReset") { events = [] }
        let cal = Calendar.spider
        let today = cal.startOfDay(for: Date())
        if events.isEmpty {
            events += Self.demoYear(now: Date())

            if UserDefaults.standard.bool(forKey: "SpiderDemoMore") { events += Self.demoMore(now: Date()) }
        }

        let todayTimed = occurrences(in: DateInterval(start: today, end: today.addingTimeInterval(24 * 3600))).filter { !$0.allDay }
        if todayTimed.isEmpty { events += Self.demoToday(now: Date()) }

        if UserDefaults.standard.bool(forKey: "SpiderDemoRich") { events += Self.demoPastDays(now: Date()) }

        if UserDefaults.standard.bool(forKey: "SpiderDemoWeek") { events = Self.demoWeek(now: Date()) }

        if UserDefaults.standard.bool(forKey: "SpiderDemoCountdown") {
            for i in events.indices where !events[i].isExternal { events[i].countdown = true }
        }
        SharedStore.saveEvents(events)

        SharedStore.reloadWidgets()
    }
    #endif

    private static let demoColors = ["#007AFF", "#34C759", "#FF9500", "#AF52DE"]

    static func demoYear(now: Date) -> [SpiderEvent] {
        let cal = Calendar.spider
        let y = cal.component(.year, from: now)
        var list: [SpiderEvent] = []
        func add(_ c: Int, _ title: String, _ s: Date, _ e: Date, allDay: Bool) {
            list.append(SpiderEvent(title: demoTitle(title), start: s, end: e, allDay: allDay, colorHex: demoColors[c]))
        }
        func day(_ m: Int, _ d: Int) -> Date { cal.date(from: DateComponents(year: y, month: m, day: d))! }
        let multi: [(Int, Int, Int, Int, Int, String)] = [
            (0,1,13,2,6,"期末決算"),(0,4,1,4,10,"新人研修"),(0,6,15,7,10,"新サービス開発"),(0,9,1,9,30,"下期計画"),(0,11,10,12,5,"年末商戦"),
            (1,3,20,3,23,"京都旅行"),(1,5,2,5,6,"連休"),(1,8,8,8,16,"夏休み"),(1,10,24,10,26,"箱根"),(1,12,28,12,31,"年末休み"),
            (2,2,14,2,14,"誕生日"),(2,4,29,5,1,"帰省"),(2,7,20,7,22,"海"),(2,12,24,12,25,"クリスマス"),
            (3,1,5,3,31,"英語講座"),(3,6,1,7,12,"資格試験対策"),(3,10,1,11,22,"基本情報技術者"),
            (0,10,5,10,9,"大阪出張"),(0,10,19,10,23,"リリース準備"),(1,10,10,10,12,"キャンプ"),(2,10,3,10,3,"運動会"),(2,10,18,10,18,"母の誕生日"),
        ]
        for (c, m1, d1, m2, d2, title) in multi {
            add(c, title, day(m1, d1), cal.date(byAdding: .day, value: 1, to: day(m2, d2))!, allDay: true)

            if m2 < cal.component(.month, from: now) {
                func next(_ m: Int, _ d: Int) -> Date { cal.date(from: DateComponents(year: y + 1, month: m, day: d))! }
                add(c, title, next(m1, d1), cal.date(byAdding: .day, value: 1, to: next(m2, d2))!, allDay: true)
            }
        }
        add(0, "定例会議", day(10, 14).addingTimeInterval(10 * 3600), day(10, 14).addingTimeInterval(11 * 3600), allDay: false)
        add(0, "評価面談", day(10, 28).addingTimeInterval(15 * 3600), day(10, 28).addingTimeInterval(16 * 3600), allDay: false)
        return list
    }

    static func demoMore(now: Date) -> [SpiderEvent] {
        let cal = Calendar.spider
        let y = cal.component(.year, from: now)
        func day(_ m: Int, _ d: Int) -> Date { cal.date(from: DateComponents(year: y, month: m, day: d))! }
        let items: [(Int, Int, Int, Int, Int, String)] = [
            (2,11,5,11,5,"健康診断"),(1,11,8,11,8,"ライブ"),(1,11,20,11,22,"社員旅行"),(2,11,28,11,29,"引っ越し"),
            (0,12,3,12,3,"社内発表"),(3,12,14,12,19,"冬期講習"),(0,12,22,12,22,"忘年会"),(2,12,27,12,27,"大掃除"),
            (3,11,12,11,12,"模試"),(0,11,16,11,16,"面談"),(2,11,24,11,24,"結婚式"),(1,12,6,12,7,"温泉"),
            (3,12,10,12,10,"検定試験"),(0,12,17,12,17,"納品"),
        ]
        return items.map { c, m1, d1, m2, d2, title in
            SpiderEvent(title: demoTitle(title), start: day(m1, d1), end: cal.date(byAdding: .day, value: 1, to: day(m2, d2))!,
                        allDay: true, colorHex: demoColors[c])
        }
    }

    static func demoToday(now: Date) -> [SpiderEvent] {
        let today = Calendar.spider.startOfDay(for: now)
        func at(_ h: Double) -> Date { today.addingTimeInterval(h * 3600) }
        let timed: [(Int, Double, Double, String)] = [
            (1,0,7,"睡眠"),(1,7,8,"朝食"),(0,9,12,"資料作成"),(2,12,13,"昼食"),(0,13.5,15,"定例会議"),
            (3,16,18,"買い物"),(2,18.5,19.5,"夕食"),(1,20,21,"ジム"),(3,21.5,22.5,"復習"),(1,23,24,"睡眠"),
        ]
        return timed.map { c, s, e, title in
            SpiderEvent(title: demoTitle(title), start: at(s), end: at(e), allDay: false, colorHex: demoColors[c])
        }
    }

    static func demoWeek(now: Date) -> [SpiderEvent] {
        let cal = Calendar.spider
        let range = cal.scaleInterval(.week, for: now)!
        var list: [SpiderEvent] = []
        for i in 0..<7 {
            let day = cal.date(byAdding: .day, value: i, to: range.start)!
            let weekend = [1, 7].contains(cal.component(.weekday, from: day))
            func add(_ c: Int, _ s: Double, _ e: Double, _ title: String) {
                list.append(SpiderEvent(title: demoTitle(title), start: day.addingTimeInterval(s * 3600), end: day.addingTimeInterval(e * 3600), allDay: false, colorHex: demoColors[c]))
            }
            add(1, 0, weekend ? 8 : 7, "睡眠")
            if weekend {
                add(3, 10, 12, "買い物")
                add(2, 12.5, 13.5, "昼食")
            } else {
                add(0, 9, 12, "資料作成")
                add(2, 12, 13, "昼食")
                add(3, 16, 17.5, "買い物")
            }
            add(2, 18.5, 19.5, "夕食")
            if i % 2 == 1 { add(1, 20, 21, "ジム") }
        }
        return list
    }

    static func demoPastDays(now: Date) -> [SpiderEvent] {
        let cal = Calendar.spider
        let today = cal.startOfDay(for: now)
        let first = cal.date(byAdding: .month, value: -1, to: cal.dateInterval(of: .month, for: now)!.start)!
        var list: [SpiderEvent] = []
        var day = first
        var i = 0
        while day < today {
            let wd = cal.component(.weekday, from: day)
            let weekday = (2...6).contains(wd)
            func at(_ h: Double) -> Date { day.addingTimeInterval(h * 3600) }
            func add(_ c: Int, _ s: Double, _ e: Double, _ title: String) {
                list.append(SpiderEvent(title: demoTitle(title), start: at(s), end: at(e), allDay: false, colorHex: demoColors[c]))
            }
            let v = Double(i % 5) * 0.5
            add(1, 0, 6.5 + v * 0.5, "睡眠")
            add(1, 7, 7.5, "朝食")
            if weekday {
                add(0, 9, 12 - (i % 3 == 0 ? 0.5 : 0), "資料作成")
                add(2, 12, 13, "昼食")
                if i % 2 == 0 { add(0, 13.5, 15 + v, "定例会議") }
                add(3, 16, 17 + v, "買い物")
            } else {
                add(3, 10, 12 + v, "買い物")
                add(2, 12.5, 13.5, "昼食")
            }
            add(2, 18.5, 19.5, "夕食")
            if i % 3 != 1 { add(1, 20, 21, "ジム") }
            if i % 2 == 1 || !weekday { add(3, 21.5, 22.5 + v * 0.5, "復習") }
            add(1, 23, 24, "睡眠")
            day = cal.date(byAdding: .day, value: 1, to: day)!
            i += 1
        }
        return list
    }

    private static func demoTitle(_ ja: String) -> String {
        let table: [String: [String]] = [
            "期末決算": ["Year-End Closing", "결산", "期末结算", "期末結算",
                 "Årsbokslut", "Årsavslutning", "Årsafslutning", "Tilinpäätös", "Ársuppgjör"],
            "新人研修": ["New Hire Training", "신입 연수", "新人培训", "新人培訓",
                 "Introutbildning", "Nyansattkurs", "Oplæring af nye", "Perehdytys", "Nýliðaþjálfun"],
            "新サービス開発": ["New Service", "신규 서비스 개발", "新服务开发", "新服務開發",
                 "Ny tjänst", "Ny tjeneste", "Ny tjeneste", "Uusi palvelu", "Ný þjónusta"],
            "下期計画": ["H2 Planning", "하반기 계획", "下半年计划", "下半年計畫",
                 "Planering H2", "Plan for 2. halvår", "Plan for 2. halvår", "Syyssuunnittelu", "Áætlun H2"],
            "年末商戦": ["Holiday Sale", "연말 세일", "年末促销", "年末促銷",
                 "Julhandel", "Julesalg", "Julesalg", "Joulumyynti", "Jólaútsala"],
            "京都旅行": ["Kyoto Trip", "교토 여행", "京都旅行", "京都旅行",
                 "Resa till Kyoto", "Tur til Kyoto", "Rejse til Kyoto", "Kioton matka", "Kyoto-ferð"],
            "連休": ["Long Weekend", "연휴", "连休", "連假",
                 "Långhelg", "Langhelg", "Lang weekend", "Pitkä viikonloppu", "Löng helgi"],
            "夏休み": ["Summer Break", "여름휴가", "暑假", "暑假",
                 "Sommarledigt", "Sommerferie", "Sommerferie", "Kesäloma", "Sumarfrí"],
            "箱根": ["Hakone", "하코네", "箱根", "箱根",
                 "Hakone", "Hakone", "Hakone", "Hakone", "Hakone"],
            "年末休み": ["Year-End Break", "연말 휴가", "年末假期", "年末假期",
                 "Julledigt", "Juleferie", "Juleferie", "Vuodenvaihdeloma", "Áramótafrí"],
            "誕生日": ["Birthday", "생일", "生日", "生日",
                 "Födelsedag", "Bursdag", "Fødselsdag", "Syntymäpäivä", "Afmæli"],
            "帰省": ["Visit Family", "귀성", "回老家", "回老家",
                 "Besöka familjen", "Familiebesøk", "Besøg hos familien", "Käynti kotona", "Heimsókn heim"],
            "海": ["Beach", "바다", "海边", "海邊",
                 "Stranden", "Stranden", "Strandtur", "Ranta", "Strönd"],
            "クリスマス": ["Christmas", "크리스마스", "圣诞节", "聖誕節",
                 "Jul", "Jul", "Jul", "Joulu", "Jólin"],
            "英語講座": ["English Class", "영어 강좌", "英语课", "英語課",
                 "Engelskakurs", "Engelskkurs", "Engelskkursus", "Englannin kurssi", "Enskutími"],
            "資格試験対策": ["Exam Prep", "자격증 준비", "备考", "備考",
                 "Provplugg", "Eksamenslesing", "Eksamenslæsning", "Kokeisiin luku", "Prófalestur"],
            "基本情報技術者": ["IT Certification", "정보처리기사", "软考", "資訊證照",
                 "IT-certifiering", "IT-sertifisering", "It-certificering", "IT-sertifikaatti", "Tölvupróf"],
            "大阪出張": ["Osaka Trip", "오사카 출장", "大阪出差", "大阪出差",
                 "Jobbresa Osaka", "Jobbtur til Osaka", "Arbejdsrejse Osaka", "Osakan työmatka", "Osaka-ferð"],
            "リリース準備": ["Release Prep", "출시 준비", "发布准备", "發布準備",
                 "Inför release", "Lansering", "Klar til udgivelse", "Julkaisuvalmistelu", "Útgáfuvinna"],
            "キャンプ": ["Camping", "캠핑", "露营", "露營",
                 "Camping", "Camping", "Camping", "Telttaretki", "Útilega"],
            "運動会": ["Sports Day", "운동회", "运动会", "運動會",
                 "Idrottsdag", "Idrettsdag", "Idrætsdag", "Liikuntapäivä", "Íþróttadagur"],
            "母の誕生日": ["Mom's Birthday", "엄마 생신", "妈妈生日", "媽媽生日",
                 "Mammas födelsedag", "Mammas bursdag", "Mors fødselsdag", "Äidin syntymäpäivä", "Afmæli mömmu"],
            "定例会議": ["Team Meeting", "정기 회의", "例会", "例會",
                 "Teammöte", "Teammøte", "Teammøde", "Tiimipalaveri", "Teymisfundur"],
            "評価面談": ["1:1 Review", "평가 면담", "绩效面谈", "績效面談",
                 "Utvecklingssamtal", "Medarbeidersamtale", "MUS-samtale", "Kehityskeskustelu", "Starfsviðtal"],
            "健康診断": ["Health Checkup", "건강검진", "体检", "健康檢查",
                 "Hälsokontroll", "Helsesjekk", "Helbredstjek", "Terveystarkastus", "Læknisskoðun"],
            "ライブ": ["Concert", "콘서트", "演唱会", "演唱會",
                 "Konsert", "Konsert", "Koncert", "Keikka", "Tónleikar"],
            "社員旅行": ["Company Trip", "사원 여행", "员工旅行", "員工旅遊",
                 "Företagsresa", "Firmatur", "Firmatur", "Firman matka", "Starfsmannaferð"],
            "引っ越し": ["Moving", "이사", "搬家", "搬家",
                 "Flytt", "Flytting", "Flytning", "Muutto", "Flutningar"],
            "社内発表": ["Presentation", "사내 발표", "内部发表", "內部發表",
                 "Presentation", "Presentasjon", "Præsentation", "Esitys", "Kynning"],
            "冬期講習": ["Winter Course", "겨울 강습", "冬季讲习", "冬季講習",
                 "Vinterkurs", "Vinterkurs", "Vinterkursus", "Talvikurssi", "Vetrarnámskeið"],
            "忘年会": ["Year-End Party", "송년회", "年终聚会", "尾牙",
                 "Julfest", "Julebord", "Julefrokost", "Pikkujoulut", "Árslokahóf"],
            "大掃除": ["Big Cleanup", "대청소", "大扫除", "大掃除",
                 "Storstädning", "Storrengjøring", "Hovedrengøring", "Suursiivous", "Stórþrif"],
            "模試": ["Mock Exam", "모의고사", "模拟考", "模擬考",
                 "Övningsprov", "Prøveeksamen", "Prøveeksamen", "Harjoituskoe", "Æfingapróf"],
            "面談": ["Meeting", "면담", "面谈", "面談",
                 "Samtal", "Samtale", "Samtale", "Tapaaminen", "Viðtal"],
            "結婚式": ["Wedding", "결혼식", "婚礼", "婚禮",
                 "Bröllop", "Bryllup", "Bryllup", "Häät", "Brúðkaup"],
            "温泉": ["Hot Springs", "온천", "温泉", "溫泉",
                 "Varma källor", "Varme kilder", "Varme kilder", "Kuumat lähteet", "Heit böð"],
            "検定試験": ["Exam", "검정 시험", "考试", "檢定考試",
                 "Prov", "Eksamen", "Eksamen", "Tutkintokoe", "Próf"],
            "納品": ["Delivery", "납품", "交付", "交貨",
                 "Leverans", "Levering", "Levering", "Toimitus", "Afhending"],
            "睡眠": ["Sleep", "수면", "睡眠", "睡眠",
                 "Sömn", "Søvn", "Søvn", "Uni", "Svefn"],
            "朝食": ["Breakfast", "아침 식사", "早餐", "早餐",
                 "Frukost", "Frokost", "Morgenmad", "Aamiainen", "Morgunmatur"],
            "資料作成": ["Slides", "자료 작성", "写资料", "製作資料",
                 "Bildspel", "Lysbilder", "Slides", "Kalvojen teko", "Glærugerð"],
            "昼食": ["Lunch", "점심 식사", "午餐", "午餐",
                 "Lunch", "Lunsj", "Frokost", "Lounas", "Hádegismatur"],
            "買い物": ["Shopping", "쇼핑", "购物", "購物",
                 "Handla", "Handling", "Indkøb", "Ostokset", "Innkaup"],
            "夕食": ["Dinner", "저녁 식사", "晚餐", "晚餐",
                 "Middag", "Middag", "Aftensmad", "Päivällinen", "Kvöldmatur"],
            "ジム": ["Gym", "헬스", "健身", "健身",
                 "Gym", "Trening", "Fitness", "Kuntosali", "Ræktin"],
            "復習": ["Review", "복습", "复习", "複習",
                 "Repetition", "Repetisjon", "Repetition", "Kertaus", "Upprifjun"],
        ]
        let index = ["en": 0, "ko": 1, "zh-Hans": 2, "zh-Hant": 3, "sv": 4, "nb": 5, "da": 6, "fi": 7, "is": 8][Localizer.code()]
        guard let index, let row = table[ja] else { return ja }
        return row[index]
    }
}

@MainActor
enum EventAlerts {
    private static let prefix = "event."
    private static var pending: Task<Void, Never>?

    static let timedChoices = [0, 5, 10, 15, 30, 60, 120, 1440, 2880, 10080]

    static let allDayChoices = [-540, 900, 2340, 9540]

    static func choices(allDay: Bool) -> [Int] { allDay ? allDayChoices : timedChoices }

    static func label(_ minutes: Int, allDay: Bool) -> String {
        func t(_ key: String.LocalizationValue) -> String { String(localized: key, bundle: .localized) }
        if allDay {
            switch minutes {
            case -540: return t("On day of event (9:00)")
            case 900: return t("1 day before (9:00)")
            case 2340: return t("2 days before (9:00)")
            default: return t("1 week before (9:00)")
            }
        }
        switch minutes {
        case 0: return t("At time of event")
        case 5: return t("5 minutes before")
        case 10: return t("10 minutes before")
        case 15: return t("15 minutes before")
        case 30: return t("30 minutes before")
        case 60: return t("1 hour before")
        case 120: return t("2 hours before")
        case 1440: return t("1 day before")
        case 2880: return t("2 days before")
        default: return t("1 week before")
        }
    }

    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func isDenied() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    static func schedule(_ events: [SpiderEvent]) {

        guard !SharedStore.isUITest else { return }
        pending?.cancel()
        let list = events.filter { !($0.alerts ?? []).isEmpty && !$0.isExternal }
        pending = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            await apply(list)
        }
    }

    private static func apply(_ events: [SpiderEvent]) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }
        let now = Date()

        let window = DateInterval(start: now, end: now.addingTimeInterval(52 * 86_400))
        var fires: [(date: Date, occurrence: Occurrence, minutes: Int)] = []
        for event in events {
            for oc in event.occurrences(in: window) {
                for m in Set(event.alerts ?? []) {
                    let date = oc.start.addingTimeInterval(-Double(m) * 60)
                    if date > now { fires.append((date, oc, m)) }
                }
            }
        }
        let cal = Calendar.current
        for fire in fires.sorted(by: { $0.date < $1.date }).prefix(60) {
            let content = UNMutableNotificationContent()
            content.title = fire.occurrence.title
            content.body = Fmt.short(fire.occurrence, now: fire.date)
            content.sound = .default
            let when = cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: fire.date)
            let request = UNNotificationRequest(identifier: "\(prefix)\(fire.occurrence.id).\(fire.minutes)", content: content,
                                                trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false))
            try? await center.add(request)
        }
    }
}

final class AlertPresenter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = AlertPresenter()

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions { [.banner, .list, .sound] }
}

@MainActor
enum CalendarWriter {
    private static var pending: Task<Void, Never>?
    private static var ek: EKEventStore { PhoneCalendar.store }

    static var active: Bool { SharedStore.calendarWrite && SharedStore.plusEffective && PhoneCalendar.authorized }

    static var takesBack: Bool { PhoneCalendar.enabled }

    static func schedule(_ store: CalendarStore) {
        guard active else { return }
        pending?.cancel()
        pending = Task {
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled, active else { return }
            run(store)
        }
    }

    static func stop(_ store: CalendarStore) {
        pending?.cancel()
        if let id = SharedStore.writeCalendarID, let cal = ek.calendar(withIdentifier: id) {
            try? ek.removeCalendar(cal, commit: true)
        }
        SharedStore.writeCalendarID = nil
        SharedStore.calendarLinks = [:]
        SharedStore.calendarSeen = [:]
        SharedStore.deadLinks = [:]
        SharedStore.calendarRebuild = false
        let cleared = store.events.map { e -> SpiderEvent in var e = e; e.calendarLink = nil; return e }
        store.applyFromCalendar(cleared)
    }

    private static func calendar(_ events: inout [SpiderEvent]) -> EKCalendar? {
        if let id = SharedStore.writeCalendarID, let cal = ek.calendar(withIdentifier: id) { return cal }
        let existing = ek.calendars(for: .event).filter { $0.title == CalendarWriterName.title && $0.allowsContentModifications }
        if let cal = existing.first(where: { $0.source == ek.defaultCalendarForNewEvents?.source }) ?? existing.first {
            SharedStore.writeCalendarID = cal.calendarIdentifier
            return cal
        }
        let cal = EKCalendar(for: .event, eventStore: ek)
        cal.title = CalendarWriterName.title
        cal.cgColor = UIColor.systemRed.cgColor
        let sources = ek.sources
        cal.source = ek.defaultCalendarForNewEvents?.source
            ?? sources.first { $0.sourceType == .calDAV && $0.title == "iCloud" }
            ?? sources.first { $0.sourceType == .local }
        guard cal.source != nil, (try? ek.saveCalendar(cal, commit: true)) != nil else { return nil }
        SharedStore.writeCalendarID = cal.calendarIdentifier
        SharedStore.calendarLinks = [:]
        SharedStore.calendarSeen = [:]
        for i in events.indices { events[i].calendarLink = nil }
        return cal
    }

    #if DEBUG

    static func testCalendarSide(_ op: String) -> String {
        guard let id = SharedStore.writeCalendarID, let cal = ek.calendar(withIdentifier: id) else { return "カレンダーなし" }
        let now = Date()
        let all = ek.events(matching: ek.predicateForEvents(withStart: now.addingTimeInterval(-86400 * 30), end: now.addingTimeInterval(86400 * 30), calendars: [cal]))
        let parts = op.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { return "形が違う" }
        switch parts[0] {
        case "edit":
            let p = parts[1].split(separator: "=").map(String.init)
            guard p.count == 2, let e = all.first(where: { $0.title == p[0] }) else { return "予定なし" }
            e.title = p[1]
            try? ek.save(e, span: .thisEvent, commit: true)
        case "delete":
            guard let e = all.first(where: { $0.title == parts[1] }) else { return "予定なし" }
            try? ek.remove(e, span: .thisEvent, commit: true)
        case "add":
            let e = EKEvent(eventStore: ek)
            e.calendar = cal
            e.title = parts[1]
            e.startDate = now.addingTimeInterval(3600)
            e.endDate = now.addingTimeInterval(7200)
            try? ek.save(e, span: .thisEvent, commit: true)
        default: return "形が違う"
        }
        return "済み"
    }

    static var testCalendarTitles: [String] {
        guard let id = SharedStore.writeCalendarID, let cal = ek.calendar(withIdentifier: id) else { return [] }
        let now = Date()
        return ek.events(matching: ek.predicateForEvents(withStart: now.addingTimeInterval(-86400 * 30), end: now.addingTimeInterval(86400 * 30), calendars: [cal]))
            .compactMap(\.title).sorted()
    }
    #endif

    private static func windows(_ now: Date) -> [DateInterval] {
        let cal = Calendar.spider
        let a = cal.date(byAdding: .year, value: -4, to: now)!
        return (0..<3).map { k in
            DateInterval(start: cal.date(byAdding: .year, value: 4 * k, to: a)!, end: cal.date(byAdding: .year, value: 4 * (k + 1), to: a)!)
        }
    }

    private static func run(_ store: CalendarStore) {
        let original = store.events
        var events = original
        guard let cal = calendar(&events) else { return }
        let back = takesBack
        let now = Date()
        let spans = windows(now)
        let whole = DateInterval(start: spans.first!.start, end: spans.last!.end)

        var occurrences: [String: [EKEvent]] = [:]
        for w in spans {
            for e in ek.events(matching: ek.predicateForEvents(withStart: w.start, end: w.end, calendars: [cal])) {
                guard let x = e.calendarItemExternalIdentifier else { continue }
                occurrences[x, default: []].append(e)
            }
        }
        var masters: [String: EKEvent] = [:]
        for (x, list) in occurrences {
            if let first = list.first, let id = first.eventIdentifier, let m = ek.event(withIdentifier: id) { masters[x] = m }
        }

        if SharedStore.calendarRebuild {
            for m in masters.values { try? ek.remove(m, span: .futureEvents, commit: false) }
            try? ek.commit()
            masters = [:]
            occurrences = [:]
            SharedStore.calendarLinks = [:]
            SharedStore.calendarSeen = [:]
            SharedStore.deadLinks = [:]
            for i in events.indices { events[i].calendarLink = nil }
            SharedStore.calendarRebuild = false
        }
        var links = SharedStore.calendarLinks
        var seen = SharedStore.calendarSeen
        let dead = SharedStore.deadLinks

        var imported: Set<UUID> = []
        func t(_ d: Date?) -> Double { (d ?? SyncMerge.zero).timeIntervalSinceReferenceDate }
        var gone: [Int] = []
        var wrote = false

        for i in events.indices where !events[i].isExternal {
            let e = events[i]
            if let x = e.calendarLink, let m = masters[x] {
                links[e.id.uuidString] = x
                let theirs = Self.read(m, occurrences: occurrences[x] ?? [], into: e, within: whole)
                let calMod = t(m.lastModifiedDate), appMod = t(e.modifiedAt)
                guard !Self.same(theirs, e) else {
                    seen[e.id.uuidString] = [calMod, appMod]
                    continue
                }

                let last = seen[e.id.uuidString]
                let calChanged = last.map { calMod > $0[0] } ?? true
                let appChanged = last.map { appMod > $0[1] } ?? false

                let takeCalendar = back && calChanged && (!appChanged || calMod > appMod)
                if takeCalendar {
                    events[i] = theirs
                    imported.insert(e.id)
                } else {
                    Self.write(e, into: m, occurrences: occurrences[x] ?? [])
                    wrote = true
                    seen[e.id.uuidString] = [t(m.lastModifiedDate ?? Date()), appMod]
                }
            } else if let x = e.calendarLink {

                if links[e.id.uuidString] == x, whole.intersects(DateInterval(start: e.start, end: max(e.end, e.start))) {
                    gone.append(i)
                }
            } else {
                let new = EKEvent(eventStore: ek)
                new.calendar = cal
                Self.write(e, into: new, occurrences: [])
                if let x = new.calendarItemExternalIdentifier {
                    events[i].calendarLink = x
                    links[e.id.uuidString] = x
                    seen[e.id.uuidString] = [t(new.lastModifiedDate ?? Date()), t(e.modifiedAt)]
                }
                wrote = true
            }
        }

        let linked = events.filter { $0.calendarLink != nil && links[$0.id.uuidString] != nil }.count
        if !gone.isEmpty, gone.count <= max(3, linked / 2) {
            if back {
                let ids = Set(gone.map { events[$0].id })
                for id in ids { links.removeValue(forKey: id.uuidString); seen.removeValue(forKey: id.uuidString) }
                events.removeAll { ids.contains($0.id) }
            } else {

                for i in gone {
                    let e = events[i]
                    let new = EKEvent(eventStore: ek)
                    new.calendar = cal
                    Self.write(e, into: new, occurrences: [])
                    if let x = new.calendarItemExternalIdentifier {
                        events[i].calendarLink = x
                        links[e.id.uuidString] = x
                        seen[e.id.uuidString] = [t(new.lastModifiedDate ?? Date()), t(e.modifiedAt)]
                    }
                    wrote = true
                }
            }
        }

        let alive = Set(events.compactMap(\.calendarLink))

        func editedAfterDelete(_ x: String, _ m: EKEvent) -> Bool { back && (dead[x].map { t(m.lastModifiedDate) > $0 } ?? false) }
        var revived: Set<String> = []
        for (id, x) in links where !alive.contains(x) {
            links.removeValue(forKey: id)
            seen.removeValue(forKey: id)
            guard let m = masters[x] else { continue }
            if editedAfterDelete(x, m) {

                revived.insert(x)
                continue
            }
            try? ek.remove(m, span: .futureEvents, commit: false)
            wrote = true
            masters.removeValue(forKey: x)
        }

        let linkedEvents = events.filter { $0.calendarLink != nil }
        for (x, m) in masters where !alive.contains(x) {
            var e = SpiderEvent(title: m.title ?? "", start: now, end: now, allDay: m.isAllDay, colorHex: Palette.hexes[6])
            e.calendarLink = x
            e = Self.read(m, occurrences: occurrences[x] ?? [], into: e, within: whole)
            let killed = dead[x] != nil && !revived.contains(x) && !editedAfterDelete(x, m)

            let twin = linkedEvents.contains { Self.same($0, e) }
            if killed || twin {
                try? ek.remove(m, span: .futureEvents, commit: false)
                wrote = true
                continue
            }

            guard back else { continue }
            if dead[x] != nil { revived.insert(x) }
            e.monthYear = m.isAllDay
            events.append(e)
            links[e.id.uuidString] = x
            imported.insert(e.id)
        }
        if wrote { try? ek.commit() }

        if !revived.isEmpty { SharedStore.deadLinks = dead.filter { !revived.contains($0.key) } }
        SharedStore.calendarLinks = links
        if events != original { store.applyFromCalendar(events) }

        for e in store.events where imported.contains(e.id) {
            if let x = e.calendarLink, let m = masters[x] { seen[e.id.uuidString] = [t(m.lastModifiedDate), t(e.modifiedAt)] }
        }
        SharedStore.calendarSeen = seen
    }

    private static func start(of m: EKEvent) -> Date {
        m.isAllDay ? Calendar.spider.startOfDay(for: m.startDate) : m.startDate
    }

    private static func same(_ a: SpiderEvent, _ b: SpiderEvent) -> Bool {
        let cal = Calendar.spider
        func days(_ list: [Date]) -> Set<Date> { Set(list.map { cal.startOfDay(for: $0) }) }
        return a.title == b.title && a.allDay == b.allDay && a.start == b.start && a.end == b.end
            && (a.note ?? "") == (b.note ?? "") && (a.url ?? "") == (b.url ?? "")
            && a.repeatRule == b.repeatRule
            && a.repeatEnd.map { cal.startOfDay(for: $0) } == b.repeatEnd.map { cal.startOfDay(for: $0) }
            && a.repeatCount == b.repeatCount
            && a.custom == b.custom
            && days(a.skipped) == days(b.skipped)
    }

    private static func read(_ m: EKEvent, occurrences: [EKEvent], into e: SpiderEvent, within whole: DateInterval) -> SpiderEvent {
        let cal = Calendar.spider
        var r = e
        r.title = m.title ?? ""
        r.allDay = m.isAllDay
        r.start = start(of: m)
        r.end = m.isAllDay ? cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: m.endDate))! : max(m.endDate, m.startDate)
        r.note = (m.notes ?? "").isEmpty ? nil : m.notes

        let calendarURL = m.url?.absoluteString
        r.url = e.url.flatMap { EventEditor.link($0)?.absoluteString } == calendarURL ? e.url : calendarURL

        let custom = Self.rule(from: m.recurrenceRules?.first) == nil ? Self.customRule(from: m.recurrenceRules?.first) : nil
        if let rule = Self.rule(from: m.recurrenceRules?.first) ?? (custom != nil ? .custom : nil) {
            r.repeatRule = rule
            r.custom = rule == .custom ? custom : nil

            if let n = m.recurrenceRules?.first?.recurrenceEnd?.occurrenceCount, n > 0 {
                r.repeatCount = n
                r.repeatEnd = r.lastDay(count: n)
            } else {
                r.repeatCount = nil
                r.repeatEnd = m.recurrenceRules?.first?.recurrenceEnd?.endDate.map { cal.startOfDay(for: $0) }
            }
        } else if m.recurrenceRules?.isEmpty ?? true {
            r.repeatRule = .none
            r.repeatEnd = nil
            r.repeatCount = nil
        }

        if r.repeatRule != .none {
            var plain = r
            plain.skipped = []
            let have = Set(occurrences.map { cal.startOfDay(for: $0.occurrenceDate ?? $0.startDate) })
            let horizon = DateInterval(start: whole.start, end: min(whole.end, r.repeatEnd.map { cal.date(byAdding: .day, value: 1, to: $0)! } ?? whole.end))
            r.skipped = plain.occurrences(in: horizon).map(\.start).filter { !have.contains(cal.startOfDay(for: $0)) }
        } else {
            r.skipped = []
        }
        return r
    }

    private static func write(_ e: SpiderEvent, into m: EKEvent, occurrences: [EKEvent]) {
        let cal = Calendar.spider
        m.title = e.title
        m.isAllDay = e.allDay
        m.startDate = e.start

        m.endDate = e.allDay ? e.end.addingTimeInterval(-1) : e.end
        m.notes = e.note
        m.url = e.url.flatMap { EventEditor.link($0) }
        m.recurrenceRules = Self.rules(for: e)
        try? ek.save(m, span: .futureEvents, commit: false)

        let skipped = Set(e.skipped.map { cal.startOfDay(for: $0) })
        for o in occurrences where skipped.contains(cal.startOfDay(for: o.occurrenceDate ?? o.startDate)) {
            try? ek.remove(o, span: .thisEvent, commit: false)
        }
        try? ek.commit()
    }

    private static func rules(for e: SpiderEvent) -> [EKRecurrenceRule]? {
        let end = e.repeatCount.map { EKRecurrenceEnd(occurrenceCount: $0) }
            ?? e.repeatEnd.map { EKRecurrenceEnd(end: Calendar.spider.date(bySettingHour: 23, minute: 59, second: 0, of: $0)!) }
        func make(_ f: EKRecurrenceFrequency, _ n: Int, days: [EKRecurrenceDayOfWeek]? = nil) -> [EKRecurrenceRule] {
            [EKRecurrenceRule(recurrenceWith: f, interval: n, daysOfTheWeek: days, daysOfTheMonth: nil, monthsOfTheYear: nil,
                              weeksOfTheYear: nil, daysOfTheYear: nil, setPositions: nil, end: end)]
        }
        switch e.repeatRule {
        case .none: return nil
        case .daily: return make(.daily, 1)
        case .weekdays: return make(.weekly, 1, days: [.monday, .tuesday, .wednesday, .thursday, .friday].map { EKRecurrenceDayOfWeek($0) })
        case .weekly: return make(.weekly, 1)
        case .biweekly: return make(.weekly, 2)
        case .monthly: return make(.monthly, 1)
        case .yearly: return make(.yearly, 1)
        case .custom:
            let c = e.custom ?? CustomRepeat()
            let freq: EKRecurrenceFrequency = switch c.frequency { case .daily: .daily; case .weekly: .weekly; case .monthly: .monthly; case .yearly: .yearly }
            func weekday(_ n: Int) -> EKWeekday { EKWeekday(rawValue: n) ?? .sunday }
            var days: [EKRecurrenceDayOfWeek]?
            var monthDays: [NSNumber]?
            var positions: [NSNumber]?
            if c.frequency == .weekly, !c.weekdays.isEmpty {
                days = c.weekdays.sorted().map { EKRecurrenceDayOfWeek(weekday($0)) }
            }
            if c.frequency == .monthly || c.frequency == .yearly, let o = c.ordinal {
                switch c.ordinalDay {
                case 1...7: days = [EKRecurrenceDayOfWeek(weekday(c.ordinalDay), weekNumber: o)]
                default:

                    let set = c.ordinalDay == 9 ? [2, 3, 4, 5, 6] : c.ordinalDay == 10 ? [1, 7] : Array(1...7)
                    days = set.map { EKRecurrenceDayOfWeek(weekday($0)) }
                    positions = [NSNumber(value: o)]
                }
            } else if c.frequency == .monthly, !c.monthDays.isEmpty {
                monthDays = c.monthDays.sorted().map { NSNumber(value: $0) }
            }
            let months = c.frequency == .yearly && !c.months.isEmpty ? c.months.sorted().map { NSNumber(value: $0) } : nil
            return [EKRecurrenceRule(recurrenceWith: freq, interval: max(1, c.interval), daysOfTheWeek: days, daysOfTheMonth: monthDays,
                                     monthsOfTheYear: months, weeksOfTheYear: nil, daysOfTheYear: nil, setPositions: positions, end: end)]
        }
    }

    private static func customRule(from r: EKRecurrenceRule?) -> CustomRepeat? {
        guard let r else { return nil }
        var c = CustomRepeat()
        c.frequency = switch r.frequency { case .daily: .daily; case .weekly: .weekly; case .monthly: .monthly; case .yearly: .yearly; @unknown default: .daily }
        c.interval = max(1, r.interval)
        let days = r.daysOfTheWeek ?? []
        if c.frequency == .weekly {
            c.weekdays = days.map(\.dayOfTheWeek.rawValue)
        } else if let first = days.first, first.weekNumber != 0 {
            c.ordinal = first.weekNumber
            c.ordinalDay = first.dayOfTheWeek.rawValue
        } else if let pos = r.setPositions?.first?.intValue, !days.isEmpty {
            c.ordinal = pos
            let set = Set(days.map(\.dayOfTheWeek.rawValue))
            c.ordinalDay = set == [2, 3, 4, 5, 6] ? 9 : set == [1, 7] ? 10 : set.count == 1 ? set.first! : 8
        }
        c.monthDays = (r.daysOfTheMonth ?? []).map(\.intValue).filter { $0 > 0 }
        c.months = (r.monthsOfTheYear ?? []).map(\.intValue)
        return c
    }

    private static func rule(from r: EKRecurrenceRule?) -> RepeatRule? {
        guard let r else { return nil }
        let days = Set((r.daysOfTheWeek ?? []).map(\.dayOfTheWeek.rawValue))
        let simple = r.daysOfTheMonth == nil && r.monthsOfTheYear == nil && r.setPositions == nil
        guard simple else { return nil }
        switch (r.frequency, r.interval) {
        case (.daily, 1) where days.isEmpty: return .daily
        case (.weekly, 1) where days == [2, 3, 4, 5, 6]: return .weekdays
        case (.weekly, 1) where days.count <= 1: return .weekly
        case (.weekly, 2) where days.count <= 1: return .biweekly
        case (.monthly, 1) where days.isEmpty: return .monthly
        case (.yearly, 1) where days.isEmpty: return .yearly
        default: return nil
        }
    }
}

#if DEBUG

extension CalendarWriter {

    static func selfCheckRoundTrip(_ e: SpiderEvent) -> SpiderEvent {
        let m = EKEvent(eventStore: ek)
        m.title = e.title
        m.isAllDay = e.allDay
        m.startDate = e.start
        m.endDate = e.allDay ? e.end.addingTimeInterval(-1) : e.end
        m.notes = e.note
        m.url = e.url.flatMap { EventEditor.link($0) }
        m.recurrenceRules = rules(for: e)
        var r = read(m, occurrences: [], into: e, within: DateInterval(start: e.start, duration: 1))
        r.skipped = e.skipped
        return r
    }
}

enum SyncMergeCheck {
    nonisolated(unsafe) static var results: [String] = []

    static func run() {
        let id = UUID()
        let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
        func at(_ s: TimeInterval) -> Date { t0.addingTimeInterval(s) }
        func event(_ title: String, _ modified: TimeInterval, synced: TimeInterval?) -> SpiderEvent {
            var e = SpiderEvent(title: title, start: t0, end: at(3600), allDay: false, colorHex: Palette.hexes[0])
            e.id = id
            e.modifiedAt = at(modified)
            e.syncedAt = synced.map(at)
            return e
        }
        func remote(_ e: SpiderEvent) -> SyncMerge.Remote<SpiderEvent> {
            SyncMerge.Remote(id: e.id.uuidString, modified: e.modifiedAt ?? t0, deleted: false, item: e)
        }
        func reset(pending: Bool) {
            SyncLedger.clearAllPending()
            SyncLedger.clearAllTombstones()
            if pending { SyncLedger.markPending([id.uuidString], .events) }
        }
        func check(_ name: String, _ ok: Bool) { if !ok { results.append(name) } }
        func titles(_ list: [SpiderEvent]?) -> [String]? { list?.map(\.title).sorted() }
        func apply(_ r: [SyncMerge.Remote<SpiderEvent>], _ local: [SpiderEvent], full: Bool = false, _ losers: SyncMerge.Losers) -> [SpiderEvent]? {
            SyncMerge.apply(r, to: local, kind: .events, full: full, losers: losers)
        }
        let cloudNewer = event("クラウド", 200, synced: nil)
        let cloudOlder = event("クラウド", 100, synced: nil)

        reset(pending: true)
        check("ウィジェット：送信待ちが新しい版で変わった", apply([remote(cloudNewer)], [event("手元", 100, synced: 50)], .leaveForApp) == nil)
        check("ウィジェット：送信待ちから外れた", SyncLedger.pending(.events).contains(id.uuidString))
        reset(pending: false)
        check("ウィジェット：送信待ちでない予定に新しい版が入らない", titles(apply([remote(cloudNewer)], [event("手元", 100, synced: 50)], .leaveForApp)) == ["クラウド"])
        reset(pending: true)
        check("ウィジェット：全件の取り込みで送信待ちを消した", apply([], [event("手元", 100, synced: 50)], full: true, .leaveForApp) == nil)
        reset(pending: false)
        check("ウィジェット：全件の取り込みで消された予定が残った", apply([], [event("手元", 100, synced: 50)], full: true, .leaveForApp)?.isEmpty == true)
        reset(pending: false)
        SyncLedger.setTombstones([id.uuidString: at(100).timeIntervalSinceReferenceDate], .events)
        check("ウィジェット：消した印のある予定が戻った", apply([remote(cloudNewer)], [], .leaveForApp) == nil)
        check("ウィジェット：消した印を外した", SyncLedger.tombstones(.events)[id.uuidString] != nil)

        reset(pending: true)
        var local = event("手元", 100, synced: 50)
        local.calendarLink = "link"
        local.seriesID = UUID()
        let lost = apply([remote(cloudNewer)], [local], .newerWins)

        check("負けた：競合コピーを作った", titles(lost) == ["クラウド"])
        check("負けた：1件にならない", lost?.count == 1)
        check("負けた：新しい版の id が変わった", lost?.first?.id == id)
        check("負けた：元の予定が送信待ちのまま", !SyncLedger.pending(.events).contains(id.uuidString))
        check("負けた：ほかの予定が送信待ちに積まれた", SyncLedger.pending(.events).isEmpty)

        reset(pending: true)
        check("負けた：同じ中身で控えを作った", titles(apply([remote(event("同じ", 200, synced: nil))], [event("同じ", 100, synced: 50)], .newerWins)) == ["同じ"])
        reset(pending: true)
        var otherLink = event("同じ", 100, synced: 50)
        otherLink.calendarLink = "別の端末の番号"
        check("負けた：カレンダーの番号だけの差で控えを作った", titles(apply([remote(event("同じ", 200, synced: nil))], [otherLink], .newerWins)) == ["同じ"])
        reset(pending: false)
        check("送信待ちでないのに控えを作った", titles(apply([remote(cloudNewer)], [event("手元", 100, synced: 50)], .newerWins)) == ["クラウド"])
        reset(pending: true)
        var external = event("手元", 100, synced: 50)
        external.externalID = "iphone"
        check("カレンダーの予定の控えを作った", titles(apply([remote(cloudNewer)], [external], .newerWins)) == ["クラウド"])
        reset(pending: true)
        let gone = SyncMerge.Remote<SpiderEvent>(id: id.uuidString, modified: at(200), deleted: true, item: nil)
        check("消された予定の控えを作った", apply([gone], [event("手元", 100, synced: 50)], .newerWins)?.isEmpty == true)

        reset(pending: true)
        check("勝った：競合コピーを作った", titles(apply([remote(cloudOlder)], [event("手元", 200, synced: 50)], .newerWins)) == ["手元"])
        check("勝った：ほかの予定が送信待ちに積まれた", SyncLedger.pending(.events) == [id.uuidString])
        reset(pending: true)
        check("勝った：見た版で控えを作った", titles(apply([remote(cloudOlder)], [event("手元", 200, synced: 100)], .newerWins)) == nil)
        reset(pending: true)
        check("勝った：一度も見ていないのに控えを作った", titles(apply([remote(cloudOlder)], [event("手元", 200, synced: nil)], .newerWins)) == ["手元"])

        SyncLedger.clearAllPending()
        var tag = Tag(scale: .day, name: "手元", minutes: 60, allDay: false, colorHex: Palette.hexes[0])
        tag.modifiedAt = at(100)
        tag.syncedAt = at(50)
        var cloudTag = tag
        cloudTag.name = "クラウド"
        cloudTag.modifiedAt = at(200)
        SyncLedger.markPending([tag.id.uuidString], .tags)
        let tags = SyncMerge.apply([SyncMerge.Remote(id: tag.id.uuidString, modified: at(200), deleted: false, item: cloudTag)], to: [tag], kind: .tags, full: false, losers: .newerWins)
        check("タグの控えを作った", tags?.map(\.name) == ["クラウド"])

        SyncLedger.clearAllPending()
        SyncLedger.clearAllTombstones()
    }
}

@MainActor
enum SelfCheck {
    struct Field {
        let name: String
        let repeatField: Bool
        let apply: (inout SpiderEvent) -> Void
        let read: (Occurrence) -> String
    }

    static func run() {
        let cal = Calendar.spider
        let today = cal.startOfDay(for: Date())
        func day(_ n: Int, _ h: Int = 10) -> Date { cal.date(byAdding: .hour, value: h, to: cal.date(byAdding: .day, value: n, to: today)!)! }
        func base(_ title: String, _ s: Date, _ e: Date, allDay: Bool = false, rule: RepeatRule = .none, end: Date? = nil) -> SpiderEvent {
            var x = SpiderEvent(title: title, start: s, end: e, allDay: allDay, colorHex: "#007AFF")
            x.repeatRule = rule; x.repeatEnd = end; x.monthYear = true; x.alerts = [5]; x.note = "メモ"; x.url = "example.com"
            return x
        }

        let weekly = base("毎週", day(-14), day(-14, 11), rule: .weekly)
        var detachedBase = base("毎週", day(-14), day(-14, 11), rule: .weekly)
        detachedBase.skipped = [day(-7)]
        var detached = base("毎週", day(-7, 15), day(-7, 16)); detached.seriesID = detachedBase.id
        let bases: [(String, [SpiderEvent], Date)] = [
            ("単発", [base("単発", day(1), day(1, 11))], day(1)),
            ("終日3日", [base("終日", day(2, 0), day(5, 0), allDay: true)], day(2, 0)),
            ("毎週の途中の回", [weekly], day(7)),
            ("毎週の最初の回", [base("毎週", day(1), day(1, 11), rule: .weekly)], day(1)),
            ("終了日がある毎週", [base("毎週", day(-14), day(-14, 11), rule: .weekly, end: day(60, 0))], day(7)),
            ("この回だけ分けた回がある毎週", [detachedBase, detached], day(7)),
        ]
        func f(_ d: Date?) -> String { d.map { ISO8601DateFormatter().string(from: $0) } ?? "nil" }
        let fields: [Field] = [
            Field(name: "名前", repeatField: false, apply: { $0.title = "変えた" }, read: { $0.event.title }),
            Field(name: "終日", repeatField: false, apply: { e in
                let c = Calendar.spider
                if e.allDay { e.allDay = false; e.start = c.date(bySettingHour: 9, minute: 0, second: 0, of: e.start)!; e.end = e.start.addingTimeInterval(3600) }
                else { e.allDay = true; e.start = c.startOfDay(for: e.start); e.end = c.date(byAdding: .day, value: 1, to: e.start)! }
            }, read: { "\($0.event.allDay)" }),
            Field(name: "開始（1時間後へ）", repeatField: false, apply: { $0.start += 3600; $0.end += 3600 }, read: { f($0.start) }),
            Field(name: "終了（30分延ばす）", repeatField: false, apply: { $0.end += 1800 }, read: { f($0.end) }),
            Field(name: "色", repeatField: false, apply: { $0.colorHex = "#FF3B30" }, read: { $0.event.colorHex }),
            Field(name: "通知", repeatField: false, apply: { $0.alerts = [30, 60] }, read: { "\($0.event.alerts ?? [])" }),
            Field(name: "日間に表示", repeatField: false, apply: { $0.monthYear = true; $0.year = $0.showsInYear; $0.day = !$0.showsInDay }, read: { "\($0.event.showsInDay)" }),
            Field(name: "週間に表示", repeatField: false, apply: { $0.day = $0.showsInDay; $0.monthYear = $0.showsInMonth; $0.year = $0.showsInYear; $0.week = !$0.showsInWeek }, read: { "\($0.event.showsInWeek)" }),
            Field(name: "月間に表示", repeatField: false, apply: { $0.year = $0.showsInYear; $0.monthYear = !$0.showsInMonth }, read: { "\($0.event.showsInMonth)" }),
            Field(name: "年間に表示", repeatField: false, apply: { $0.monthYear = $0.showsInMonth; $0.year = !$0.showsInYear }, read: { "\($0.event.showsInYear)" }),
            Field(name: "URL", repeatField: false, apply: { $0.url = "changed.example" }, read: { $0.event.url ?? "nil" }),
            Field(name: "メモ", repeatField: false, apply: { $0.note = "変えたメモ" }, read: { $0.event.note ?? "nil" }),
            Field(name: "繰り返し（頻度）", repeatField: true, apply: { $0.repeatRule = $0.repeatRule == .daily ? .weekly : .daily; $0.repeatEnd = $0.repeatEnd }, read: { $0.event.repeatRule.rawValue }),
            Field(name: "終了日を付ける・変える", repeatField: true, apply: { $0.repeatEnd = Calendar.spider.date(byAdding: .day, value: 30, to: Calendar.spider.startOfDay(for: Date()))!; $0.repeatCount = nil; if $0.repeatRule == .none { $0.repeatRule = .weekly } }, read: { f($0.event.repeatEnd) }),
            Field(name: "終了日を外す", repeatField: true, apply: { $0.repeatEnd = nil; $0.repeatCount = nil; if $0.repeatRule == .none { $0.repeatRule = .weekly } }, read: { f($0.event.repeatEnd) }),
            Field(name: "回数で終える", repeatField: true, apply: { e in if e.repeatRule == .none { e.repeatRule = .weekly }; e.repeatCount = 10; e.repeatEnd = e.lastDay(count: 10) }, read: { "\($0.event.repeatCount ?? 0)" }),
            Field(name: "カスタム（2週ごと月水）", repeatField: true, apply: { e in var c = CustomRepeat(); c.frequency = .weekly; c.interval = 2; c.weekdays = [2, 4]; e.repeatRule = .custom; e.custom = c }, read: { $0.event.repeatRule.rawValue + "\($0.event.custom?.interval ?? 0)" }),
        ]
        var total = 0, bad = 0, urlChanged = 0
        func fail(_ s: String) { bad += 1; print("SELFCHECK NG " + s) }
        for (bname, seed, target) in bases {
            for field in fields {
                let repeating = seed[0].repeatRule != .none
                let scopes: [CalendarStore.Scope] = !repeating ? [.all] : field.repeatField ? [.all, .future] : [.all, .thisOnly, .future]

                if seed[0].allDay, field.name.hasPrefix("開始") || field.name.hasPrefix("終了（") { continue }
                for scope in scopes {
                    total += 1
                    let label = "\(bname)・\(field.name)・\(scope)"
                    SharedStore.saveEvents(seed)
                    let store = CalendarStore()
                    let window = DateInterval(start: cal.date(byAdding: .day, value: -60, to: today)!, end: cal.date(byAdding: .day, value: 120, to: today)!)
                    func near(_ d: Date) -> Occurrence? {
                        store.occurrences(in: window).filter { $0.event.isExternal == false && cal.isDate($0.start, inSameDayAs: d) }
                            .min { abs($0.start.timeIntervalSince(d)) < abs($1.start.timeIntervalSince(d)) }
                    }
                    guard let oc = near(target) else { fail("\(label)：直す回が無い"); continue }
                    let prior = near(cal.date(byAdding: .day, value: -7, to: target)!), next = near(cal.date(byAdding: .day, value: 7, to: target)!)
                    var draft = oc.event
                    draft.start = oc.start; draft.end = oc.end
                    field.apply(&draft)

                    store.save(draft, editing: oc, scope: scope)
                    let expected = field.read(Occurrence(event: draft, start: draft.start, end: draft.end))

                    var edited = near(draft.start)

                    if draft.repeatRule == .custom, let c = draft.custom {
                        let day0 = cal.startOfDay(for: draft.start)
                        let mine = store.occurrences(in: window).filter { !$0.event.isExternal && $0.event.repeatRule == .custom }
                        let offWeekday = !c.weekdays.isEmpty && !c.weekdays.contains(cal.component(.weekday, from: day0))
                        let noneThatDay = !mine.contains(where: { cal.isDate($0.start, inSameDayAs: day0) })
                        if offWeekday, !noneThatDay { fail("\(label)：決まりに当たらない直した日に回が残った") }
                        if offWeekday || noneThatDay {
                            edited = mine.filter { $0.start >= day0 }.min { $0.start < $1.start }
                            if let e = edited, !c.weekdays.isEmpty, !c.weekdays.contains(cal.component(.weekday, from: e.start)) { fail("\(label)：決まりに当たらない曜日に回がある") }
                        }
                    }
                    if edited.map(field.read) != expected { fail("\(label)：直した回が \(edited.map(field.read) ?? "無い")（期待 \(expected)）") }

                    if let p = prior, let p2 = near(p.start) {
                        let changed = field.read(p2) != field.read(p)
                        let shouldChange = scope == .all && field.name != "開始（1時間後へ）" ? true : false

                        if scope != .all && changed && !(scope == .future && field.repeatField) { fail("\(label)：前の回まで変わった（\(field.read(p)) → \(field.read(p2))）") }
                        if shouldChange && !changed && field.read(p) != expected { fail("\(label)：全部なのに前の回が元のまま（\(field.read(p2))）") }
                    }
                    if let n = next, scope == .thisOnly, let n2 = near(n.start), field.read(n2) != field.read(n) {
                        fail("\(label)：この回だけなのに次の回まで変わった")
                    }

                    let all = store.occurrences(in: window)
                    let keys = all.map { "\($0.event.title)|\($0.start.timeIntervalSince1970)|\($0.end.timeIntervalSince1970)" }
                    if Set(keys).count != keys.count { fail("\(label)：同じ回が2件") }

                    let reloaded = SharedStore.loadEvents()
                    if reloaded.map(\.id) != store.events.map(\.id) || zip(reloaded, store.events).contains(where: { a, b in var x = a, y = b; x.modifiedAt = nil; y.modifiedAt = nil; return x != y }) {
                        fail("\(label)：読み直すと違う")
                    }

                    for e in store.events {
                        var clean = e; clean.syncedAt = nil
                        let back = try? JSONDecoder().decode(SpiderEvent.self, from: JSONEncoder().encode(clean))
                        if back != clean { fail("\(label)：同期の往復で \(e.title) が変わる") }
                    }

                    for e in store.events {
                        let back = CalendarWriter.selfCheckRoundTrip(e)
                        var a = e, b = back
                        a.modifiedAt = nil; b.modifiedAt = nil
                        if a.url != b.url, let u = a.url, b.url == EventEditor.link(u)?.absoluteString { urlChanged += 1; b.url = a.url }
                        if a.repeatEnd.map({ cal.startOfDay(for: $0) }) == b.repeatEnd.map({ cal.startOfDay(for: $0) }) { b.repeatEnd = a.repeatEnd }
                        if a != b {
                            let diff = Mirror(reflecting: a).children.compactMap { c -> String? in
                                let v1 = "\(c.value)", v2 = Mirror(reflecting: b).children.first { $0.label == c.label }.map { "\($0.value)" } ?? ""
                                return v1 == v2 ? nil : "\(c.label ?? "?"): \(v1) → \(v2)"
                            }
                            fail("\(label)：カレンダーの往復で \(e.title) が変わる \(diff.joined(separator: " / "))")
                        }
                    }
                }
            }
        }

        for (bname, seed, target) in bases {
            for field in fields where !field.repeatField {
                if seed[0].allDay, field.name.hasPrefix("開始") || field.name.hasPrefix("終了（") { continue }
                total += 1
                let label = "\(bname)・古い写しで引く・\(field.name)"
                SharedStore.saveEvents(seed)
                let store = CalendarStore()
                let win = DateInterval(start: cal.date(byAdding: .day, value: -60, to: today)!, end: cal.date(byAdding: .day, value: 120, to: today)!)
                guard let stale = store.occurrences(in: win).first(where: { !$0.event.isExternal && cal.isDate($0.start, inSameDayAs: target) }) else { fail("\(label)：回が無い"); continue }

                var draft = stale.event
                draft.start = stale.start; draft.end = stale.end
                field.apply(&draft)
                store.save(draft, editing: stale, scope: .all)
                let want = field.read(Occurrence(event: draft, start: draft.start, end: draft.end))

                guard let fresh = store.occurrences(in: win).first(where: { cal.isDate($0.start, inSameDayAs: draft.start) }) else { fail("\(label)：直した回が無い"); continue }
                store.move(stale, start: fresh.start + 1800, end: fresh.end + 1800)
                let moved = store.occurrences(in: win).first { cal.isDate($0.start, inSameDayAs: draft.start) && abs($0.start.timeIntervalSince(fresh.start + 1800)) < 1 }

                if field.name.hasPrefix("開始") || field.name.hasPrefix("終了（") || field.name == "終日" { continue }
                if moved.map(field.read) != want { fail("\(label)：引いたら \(moved.map(field.read) ?? "無い")（期待 \(want)）") }
            }
        }

        let window = DateInterval(start: cal.date(byAdding: .day, value: -60, to: today)!, end: cal.date(byAdding: .day, value: 120, to: today)!)
        func dup(_ store: CalendarStore) -> Bool {
            let keys = store.occurrences(in: window).map { "\($0.event.title)|\($0.start.timeIntervalSince1970)|\($0.end.timeIntervalSince1970)" }
            return Set(keys).count != keys.count
        }
        func reloadOK(_ store: CalendarStore) -> Bool {
            let r = SharedStore.loadEvents()
            return r.map(\.id) == store.events.map(\.id) && !zip(r, store.events).contains { a, b in var x = a, y = b; x.modifiedAt = nil; y.modifiedAt = nil; return x != y }
        }
        func count(_ store: CalendarStore, _ title: String) -> Int { store.occurrences(in: window).filter { $0.event.title == title }.count }
        for (bname, seed, target) in bases where seed[0].repeatRule != .none {
            for scope in [CalendarStore.Scope.thisOnly, .future, .all] {
                total += 1
                let label = "\(bname)・削除・\(scope)"
                SharedStore.saveEvents(seed)
                let store = CalendarStore()
                let occ = store.occurrences(in: window).filter { $0.event.title == "毎週" }
                guard let oc = occ.first(where: { cal.isDate($0.start, inSameDayAs: target) }) else { fail("\(label)：回が無い"); continue }
                let before = occ.filter { $0.start < oc.start }.count, after = occ.filter { $0.start > oc.start }.count
                store.delete(oc, scope: scope)
                let left = store.occurrences(in: window).filter { $0.event.title == "毎週" }
                let want = scope == .thisOnly ? before + after : scope == .future ? before : 0

                let wantFixed = scope == .future && before == 0 ? 0 : want
                if left.count != wantFixed { fail("\(label)：残りが \(left.count) 件（期待 \(wantFixed) 件）") }
                if left.contains(where: { $0.start == oc.start }) { fail("\(label)：消した回が残っている") }
                if dup(store) { fail("\(label)：同じ回が2件") }
                if !reloadOK(store) { fail("\(label)：読み直すと違う") }
            }
            total += 1
            let label = "\(bname)・円の上で動かす"
            SharedStore.saveEvents(seed)
            let store = CalendarStore()
            guard let oc = store.occurrences(in: window).first(where: { $0.event.title == "毎週" && cal.isDate($0.start, inSameDayAs: target) }) else { continue }
            let n0 = count(store, "毎週")
            store.move(oc, start: oc.start + 7200, end: oc.end + 7200)
            if count(store, "毎週") != n0 { fail("\(label)：回の数が \(n0) → \(count(store, "毎週"))") }
            if !store.occurrences(in: window).contains(where: { $0.start == oc.start + 7200 }) { fail("\(label)：動かした先に無い") }
            if store.occurrences(in: window).contains(where: { $0.event.title == "毎週" && $0.start == oc.start }) { fail("\(label)：元の位置に残っている") }
            if dup(store) { fail("\(label)：同じ回が2件") }
            if !reloadOK(store) { fail("\(label)：読み直すと違う") }
        }

        func clock(_ d: Date) -> String { "\(cal.component(.hour, from: d)):\(String(format: "%02d", cal.component(.minute, from: d)))" }
        for (label, startOff, endOff, want) in [
            ("真ん中", 1800.0, 3600.0, ["仕事10:00-10:30", "割り込み10:30-11:00", "仕事11:00-12:00", "昼13:00-14:00"]),
            ("前に掛かる", -1800.0, 1800.0, ["割り込み9:30-10:30", "仕事10:30-12:00", "昼13:00-14:00"]),
            ("後ろに掛かる", 5400.0, 9000.0, ["仕事10:00-11:30", "割り込み11:30-12:30", "昼13:00-14:00"]),
            ("すっぽり", 9000.0, 16200.0, ["仕事10:00-12:00", "割り込み12:30-14:30"]),
        ] {
            total += 1
            SharedStore.saveEvents([base("仕事", day(1), day(1, 12)), base("昼", day(1, 13), day(1, 14))])
            let store = CalendarStore()
            store.cutIn(base("割り込み", day(1) + startOff, day(1) + endOff), scale: .day)
            let got = store.occurrences(in: window).filter { cal.isDate($0.start, inSameDayAs: day(1)) }
                .sorted { $0.start < $1.start }.map { "\($0.event.title)\(clock($0.start))-\(clock($0.end))" }
            if got != want { fail("割り込み（\(label)）：\(got)（期待 \(want)）") }
            if !reloadOK(store) { fail("割り込み（\(label)）：読み直すと違う") }
        }
        do {
            total += 1
            SharedStore.saveEvents([base("毎日", day(1), day(1, 12), rule: .daily)])
            let store = CalendarStore()
            store.cutIn(base("割り込み", day(1) + 1800, day(1, 11)), scale: .day)
            let one = store.occurrences(in: window).filter { cal.isDate($0.start, inSameDayAs: day(1)) }
                .sorted { $0.start < $1.start }.map { "\($0.event.title)\(clock($0.start))-\(clock($0.end))" }
            let two = store.occurrences(in: window).filter { cal.isDate($0.start, inSameDayAs: day(2)) }.map { "\($0.event.title)\(clock($0.start))-\(clock($0.end))" }
            let want = ["毎日10:00-10:30", "割り込み10:30-11:00", "毎日11:00-12:00"]
            if one != want || two != ["毎日10:00-12:00"] { fail("割り込み（繰り返し）：今日 \(one) 明日 \(two)（期待 \(want) と 毎日10:00-12:00）") }
            if dup(store) { fail("割り込み（繰り返し）：同じ回が2件") }
            if !reloadOK(store) { fail("割り込み（繰り返し）：読み直すと違う") }
        }

        func dayList(_ store: CalendarStore, _ n: Int) -> [String] {
            store.occurrences(in: window).filter { cal.isDate($0.start, inSameDayAs: day(n)) }
                .sorted { $0.start < $1.start || ($0.start == $1.start && $0.event.title < $1.event.title) }
                .map { "\($0.event.title)\(clock($0.start))-\(clock($0.end))" }
        }
        for (label, who, startOff, endOff, overwrite, want) in [
            ("動かす・後ろへ重ねる・上書き", "昼", 5400.0, 9000.0, true, ["仕事10:00-11:30", "昼11:30-12:30"]),
            ("動かす・後ろへ重ねる・並列", "昼", 5400.0, 9000.0, false, ["仕事10:00-12:00", "昼11:30-12:30"]),
            ("動かす・すっぽり・上書き", "仕事", 9000.0, 16200.0, true, ["仕事12:30-14:30"]),
        ] {
            total += 1
            SharedStore.saveEvents([base("仕事", day(1), day(1, 12)), base("昼", day(1, 13), day(1, 14))])
            let store = CalendarStore()
            guard let oc = store.occurrences(in: window).first(where: { $0.event.title == who }) else { fail("\(label)：\(who) が無い"); continue }
            let draft = store.moved(oc, start: day(1) + startOff, end: day(1) + endOff)
            if !CalendarStore.asksOverlap(draft, editing: oc, scope: .thisOnly) { fail("\(label)：2択を出す物と数えない") }
            if store.overlapping(draft, editing: oc, scale: .day).isEmpty { fail("\(label)：重なりを数えない") }
            store.move(oc, start: day(1) + startOff, end: day(1) + endOff, overwrite: overwrite ? .day : nil)
            if dayList(store, 1) != want { fail("\(label)：\(dayList(store, 1))（期待 \(want)）") }
            if dup(store) { fail("\(label)：同じ回が2件") }
            if !reloadOK(store) { fail("\(label)：読み直すと違う") }
        }
        do {
            total += 1
            SharedStore.saveEvents([base("仕事", day(1), day(1, 12)), base("昼", day(1, 13), day(1, 14))])
            let store = CalendarStore()
            if let oc = store.occurrences(in: window).first(where: { $0.event.title == "仕事" }) {
                let draft = store.moved(oc, start: day(1) + 1800, end: day(1) + 9000)
                let hits = store.overlapping(draft, editing: oc, scale: .day)
                if !hits.isEmpty { fail("自分とだけ重なる：\(hits.map(\.event.title)) を重なりに数えた") }
            } else { fail("自分とだけ重なる：仕事が無い") }
        }

        do {
            total += 1
            SharedStore.saveEvents([base("毎日", day(1), day(1, 12), rule: .daily), base("昼", day(1, 13), day(1, 14))])
            let store = CalendarStore()
            if let oc = store.occurrences(in: window).first(where: { $0.event.title == "毎日" && cal.isDate($0.start, inSameDayAs: day(1)) }) {
                store.move(oc, start: day(1) + 9000, end: day(1) + 16200, overwrite: .day)
                let one = dayList(store, 1), two = dayList(store, 2)
                if one != ["毎日12:30-14:30"] || two != ["毎日10:00-12:00"] { fail("繰り返しの回を動かして上書き：今日 \(one) 明日 \(two)") }
                if dup(store) { fail("繰り返しの回を動かして上書き：同じ回が2件") }
                if !reloadOK(store) { fail("繰り返しの回を動かして上書き：読み直すと違う") }
            } else { fail("繰り返しの回を動かして上書き：今日の回が無い") }
        }

        do {
            total += 1
            SharedStore.saveEvents([base("仕事", day(1), day(1, 12)), base("昼", day(1, 13), day(1, 14))])
            let store = CalendarStore()
            if let oc = store.occurrences(in: window).first(where: { $0.event.title == "昼" }) {
                var draft = oc.event; draft.start = day(1) + 5400; draft.end = day(1) + 9000
                store.save(draft, editing: oc, scope: .all, overwrite: .day)
                if dayList(store, 1) != ["仕事10:00-11:30", "昼11:30-12:30"] { fail("編集で上書き：\(dayList(store, 1))") }
            } else { fail("編集で上書き：昼が無い") }
            store.save(base("新しい", day(1) + 1800, day(1) + 3600), editing: nil, scope: .all, overwrite: .day)
            if dayList(store, 1) != ["仕事10:00-10:30", "新しい10:30-11:00", "仕事11:00-11:30", "昼11:30-12:30"] { fail("新しい予定を上書きで保存：\(dayList(store, 1))") }
            if !reloadOK(store) { fail("編集で上書き：読み直すと違う") }
        }

        do {
            let single = base("一回", day(1), day(1, 12))
            let daily = base("毎日", day(1), day(1, 12), rule: .daily)
            let oSingle = Occurrence(event: single, start: single.start, end: single.end)
            let oDaily = Occurrence(event: daily, start: daily.start, end: daily.end)
            var movedSingle = single; movedSingle.start += 3600; movedSingle.end += 3600
            var movedDaily = daily; movedDaily.start += 3600; movedDaily.end += 3600
            var repeated = movedSingle; repeated.repeatRule = .weekly
            var newRepeat = single; newRepeat.repeatRule = .daily
            for (label, draft, oc, scope, want) in [
                ("新しい1回の予定", single, Occurrence?.none, CalendarStore.Scope.all, true),
                ("新しい繰り返しの予定", newRepeat, nil, .all, true),
                ("1回の予定・日時を変えない", single, oSingle, .all, false),
                ("1回の予定・日時を変える", movedSingle, oSingle, .all, true),
                ("1回の予定に繰り返しを付ける", repeated, oSingle, .all, true),
                ("繰り返し・この予定のみ・日時を変える", movedDaily, oDaily, .thisOnly, true),
                ("繰り返し・この予定のみ・日時を変えない", daily, oDaily, .thisOnly, false),
                ("繰り返し・これ以降・日時を変える", movedDaily, oDaily, .future, true),
                ("繰り返し・すべて・日時を変える", movedDaily, oDaily, .all, true),
                ("繰り返し・すべて・名前だけ直す", { var x = daily; x.title = "別の名前"; return x }(), oDaily, .all, false),
            ] {
                total += 1
                if CalendarStore.asksOverlap(draft, editing: oc, scope: scope) != want { fail("2択を出すか（\(label)）：\(!want)（期待 \(want)）") }
            }
        }

        do {
            total += 1
            SharedStore.saveEvents([base("仕事", day(0), day(0, 12), rule: .daily)])
            let store = CalendarStore()
            let study = base("勉強", day(0, 11), day(0, 13), rule: .daily)
            if store.overlapping(study, editing: nil, scope: .all, scale: .day).isEmpty { fail("繰り返しの上書き：重なりを数えない") }
            store.save(study, editing: nil, scope: .all, overwrite: .day)
            let d1 = dayList(store, 1), d2 = dayList(store, 2), d30 = dayList(store, 30)
            if d1 != ["仕事10:00-11:00", "勉強11:00-13:00"] || d2 != d1 || d30 != d1 { fail("繰り返しの上書き：1日目 \(d1) 2日目 \(d2) 30日目 \(d30)") }
            let far = DateInterval(start: day(400, 0), end: day(401, 0))
            let farList = store.occurrences(in: far).sorted { $0.start < $1.start }.map { "\($0.event.title)\(clock($0.start))-\(clock($0.end))" }
            if farList != ["仕事10:00-12:00", "勉強11:00-13:00"] { fail("繰り返しの上書き：1年より先 \(farList)") }
            if dup(store) { fail("繰り返しの上書き：同じ回が2件") }
            if !reloadOK(store) { fail("繰り返しの上書き：読み直すと違う") }
        }

        do {
            total += 1
            SharedStore.saveEvents([base("仕事", day(0), day(0, 12), rule: .daily), base("勉強", day(0, 13), day(0, 15), rule: .daily)])
            let store = CalendarStore()
            if let oc = store.occurrences(in: window).first(where: { $0.event.title == "勉強" && cal.isDate($0.start, inSameDayAs: day(2)) }) {
                var draft = oc.event; draft.start = day(2, 9); draft.end = day(2, 11)
                store.save(draft, editing: oc, scope: .all, overwrite: .day)
                let d1 = dayList(store, 1), d5 = dayList(store, 5)
                if d1 != ["勉強9:00-11:00", "仕事11:00-12:00"] || d5 != d1 { fail("繰り返しのすべてで上書き：1日目 \(d1) 5日目 \(d5)") }
                if !reloadOK(store) { fail("繰り返しのすべてで上書き：読み直すと違う") }
            } else { fail("繰り返しのすべてで上書き：勉強が無い") }
        }

        do {
            total += 1
            let tag = Tag(scale: .month, name: "旅行", minutes: 1440, allDay: true, colorHex: "#34C759")
            var a = base("旅行", day(3, 0), day(4, 0), allDay: true); a.colorHex = "#34C759"; a.tagID = tag.id
            var b = base("旅行", day(8, 0), day(9, 0), allDay: true); b.colorHex = "#FF3B30"; b.tagID = tag.id
            let c = base("別", day(5, 0), day(6, 0), allDay: true)
            SharedStore.saveEvents([a, b, c])
            let store = CalendarStore()
            var renamed = tag; renamed.name = "出張"; renamed.colorHex = "#007AFF"
            store.followTag(from: tag, to: renamed)
            let names = store.events.map { "\($0.title)\($0.colorHex)" }.sorted()
            let want = ["出張#007AFF", "旅行#FF3B30", "別#007AFF"].sorted()
            if names != want { fail("タグの追従：\(names)（期待 \(want)）") }
            if !reloadOK(store) { fail("タグの追従：読み直すと違う") }

            for (fu, pa) in [(true, false), (false, true), (true, true)] {
                total += 1
                var p1 = base("旅行", day(-10, 0), day(-9, 0), allDay: true); p1.tagID = tag.id
                var f1 = base("旅行", day(10, 0), day(11, 0), allDay: true); f1.tagID = tag.id
                var r1 = base("旅行", day(-14, 0), day(-13, 0), allDay: true, rule: .weekly); r1.tagID = tag.id
                SharedStore.saveEvents([p1, f1, r1, c])
                let st = CalendarStore()
                let pastN = st.occurrences(in: window).filter { $0.event.tagID == tag.id && $0.start < today }.count
                let futureN = st.occurrences(in: window).filter { $0.event.tagID == tag.id && $0.start >= today }.count
                st.deleteTagged(tag.id, future: fu, past: pa)
                let leftPast = st.occurrences(in: window).filter { $0.event.title == "旅行" && $0.start < today }.count
                let leftFuture = st.occurrences(in: window).filter { $0.event.title == "旅行" && $0.start >= today }.count
                let label = "タグの削除（今後\(fu)・過去\(pa)）"
                if (pa && leftPast != 0) || (!pa && leftPast != pastN) { fail("\(label)：過去が \(leftPast) 件（元 \(pastN)）") }
                if (fu && leftFuture != 0) || (!fu && leftFuture != futureN) { fail("\(label)：今後が \(leftFuture) 件（元 \(futureN)）") }
                if !st.events.contains(where: { $0.title == "別" }) { fail("\(label)：別の予定まで消えた") }
                if dup(st) { fail("\(label)：同じ回が2件") }
                if !reloadOK(st) { fail("\(label)：読み直すと違う") }
            }
        }
        print("SELFCHECK 合計 \(total) 件・食い違い \(bad) 件・カレンダーの往復で URL に https:// が付く \(urlChanged) 件")
        exit(0)
    }
}
#endif
