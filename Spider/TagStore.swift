import CryptoKit
import Foundation
import Observation

struct Tag: Codable, Identifiable, Hashable {
    var id = UUID()
    var scale: Scale
    var name: String

    var minutes: Int
    var allDay: Bool
    var colorHex: String

    var repeatRule: RepeatRule = .none
    var repeatEnd: Date?

    var repeatCount: Int? = nil

    var custom: CustomRepeat? = nil

    var modifiedAt: Date? = nil
    var syncedAt: Date? = nil

    var yearOn: Bool? = nil
    var monthOn: Bool? = nil
    var weekOn: Bool? = nil
    var dayOn: Bool? = nil

    var orders: [String: Int]? = nil

    var alerts: [Int]? = nil

    var countdown: Bool? = nil
    var url: String? = nil
    var note: String? = nil

    func listed(in s: Scale) -> Bool {
        let inMonthGroup = !(scale == .day || scale == .week)
        switch s {
        case .year: return yearOn ?? inMonthGroup
        case .month: return monthOn ?? inMonthGroup
        case .week: return weekOn ?? !inMonthGroup
        case .day: return dayOn ?? !inMonthGroup
        }
    }

    mutating func settleListing() {
        yearOn = listed(in: .year)
        monthOn = listed(in: .month)
        weekOn = listed(in: .week)
        dayOn = listed(in: .day)
    }

    @discardableResult
    mutating func setListed(_ s: Scale, _ on: Bool) -> Bool {
        settleListing()
        if !on, Scale.allCases.filter({ listed(in: $0) }).count <= 1, listed(in: s) { return false }
        switch s {
        case .year: yearOn = on
        case .month: monthOn = on
        case .week: weekOn = on
        case .day: dayOn = on
        }
        scale = (listed(in: .year) || listed(in: .month)) ? .month : .day
        return true
    }

    var durationText: String {
        allDay ? Fmt.duration(TimeInterval(minutes * 60), allDay: true) : Fmt.statDuration(TimeInterval(minutes * 60))
    }
}

extension SpiderEvent {

    mutating func applyTagOptions(_ tag: Tag) {
        if let v = tag.yearOn { year = v }
        if let v = tag.monthOn { monthYear = v }
        if let v = tag.weekOn { week = v }
        if let v = tag.dayOn { day = v }
        if let v = tag.alerts, !v.isEmpty { alerts = v }
        if tag.countdown == true { countdown = true }
        if let v = tag.url, !v.isEmpty { url = v }
        if let v = tag.note, !v.isEmpty { note = v }
    }
}

@MainActor
@Observable
final class TagStore {
    private(set) var tags: [Tag] = []

    private var saved: [Tag] = []

    init() {
        if let data = SharedStore.tagsData, let stored = try? JSONDecoder().decode([Tag].self, from: data) {
            tags = Self.adoptSeedIDs(stored)
            if tags != stored { SharedStore.tagsData = try? JSONEncoder().encode(tags) }
        } else {
            tags = Self.seed()
            SharedStore.tagsData = try? JSONEncoder().encode(tags)
        }
        #if DEBUG

        if UserDefaults.standard.bool(forKey: "SpiderDemoReset") {
            tags = Self.seed()
            SharedStore.tagsData = try? JSONEncoder().encode(tags)
        }

        if UserDefaults.standard.bool(forKey: "SpiderManyTags") {
            tags += (1...12).map { Tag(id: UUID(), scale: .month, name: "Tag \($0)", minutes: 1440, allDay: true, colorHex: "#30B0C7") }
        }

        if UserDefaults.standard.bool(forKey: "SpiderRepeatTag") {
            tags = tags.map { var t = $0; t.repeatRule = .weekly; return t }
        }
        #endif
        saved = tags
    }

    func tags(for scale: Scale) -> [Tag] {
        tags.enumerated()
            .filter { $0.element.listed(in: scale) }
            .sorted { a, b in
                let ra = a.element.orders?[scale.rawValue] ?? a.offset
                let rb = b.element.orders?[scale.rawValue] ?? b.offset
                return ra != rb ? ra < rb : a.offset < b.offset
            }
            .map(\.element)
    }

    func move(_ id: UUID, to target: UUID, in scale: Scale) {
        var order = tags(for: scale)
        guard id != target,
              let from = order.firstIndex(where: { $0.id == id }),
              let to = order.firstIndex(where: { $0.id == target }) else { return }
        let moved = order.remove(at: from)
        order.insert(moved, at: to)
        var all = tags
        for (rank, t) in order.enumerated() {
            guard let i = all.firstIndex(where: { $0.id == t.id }) else { continue }
            var o = all[i].orders ?? [:]
            o[scale.rawValue] = rank
            all[i].orders = o
        }
        tags = all
        save()
    }

    @discardableResult
    func setListed(_ id: UUID, _ scale: Scale, _ on: Bool) -> Bool {
        guard let i = tags.firstIndex(where: { $0.id == id }) else { return false }
        var t = tags[i]
        guard t.setListed(scale, on) else { return false }
        if on {

            let others = tags.enumerated().filter { $0.element.id != id && $0.element.listed(in: scale) }
            let lastRank = (others.map { $0.element.orders?[scale.rawValue] ?? $0.offset }.max() ?? -1) + 1
            var o = t.orders ?? [:]
            o[scale.rawValue] = lastRank
            t.orders = o
        }
        tags[i] = t
        save()
        return true
    }

    static func group(_ scale: Scale) -> Scale { scale == .day || scale == .week ? .day : .month }

    func tag(id: String) -> Tag? {
        tags.first { $0.id.uuidString == id }
    }

    func upsert(_ tag: Tag) {
        if let i = tags.firstIndex(where: { $0.id == tag.id }) {
            tags[i] = tag
        } else {
            tags.append(tag)
        }
        save()
    }

    func delete(_ tag: Tag) {
        tags.removeAll { $0.id == tag.id }
        save()
    }

    private func save() {
        let now = Date()
        let before = Dictionary(saved.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var changed: [String] = []
        for i in tags.indices where before[tags[i].id] != tags[i] {
            tags[i].modifiedAt = now
            changed.append(tags[i].id.uuidString)
        }
        let alive = Set(tags.map(\.id))
        let removed = before.keys.filter { !alive.contains($0) }.map(\.uuidString)
        SyncLedger.noteLocal(.tags, changed: changed, removed: removed, at: now)
        write()
        SyncKick.push()
    }

    private func write() {
        SharedStore.tagsData = try? JSONEncoder().encode(tags)
        saved = tags
    }

    func applySynced(_ new: [Tag]) {
        tags = new
        write()
    }

    func resetToSeed() {
        tags = Self.seed()
        write()
    }

    static func seedID(_ key: String) -> UUID {
        let d = Array(Insecure.MD5.hash(data: Data("timespinner.seed.\(key)".utf8)))
        return UUID(uuid: (d[0], d[1], d[2], d[3], d[4], d[5], d[6], d[7], d[8], d[9], d[10], d[11], d[12], d[13], d[14], d[15]))
    }

    private static func adoptSeedIDs(_ stored: [Tag]) -> [Tag] {
        let seeds = seed()
        return stored.map { tag in
            guard tag.modifiedAt == nil, !seeds.contains(where: { $0.id == tag.id }),
                  let match = seeds.first(where: { $0.scale == tag.scale && $0.name == tag.name && $0.minutes == tag.minutes
                      && $0.allDay == tag.allDay && $0.colorHex == tag.colorHex && $0.repeatRule == tag.repeatRule }),
                  !stored.contains(where: { $0.id == match.id }) else { return tag }
            var t = tag
            t.id = match.id
            return t
        }
    }

    private static func seed() -> [Tag] {
        let blue = "#007AFF", green = "#34C759", orange = "#FF9500", purple = "#AF52DE", red = "#FF3B30", teal = "#30B0C7"
        return [
            Tag(id: seedID("day.Sleep"), scale: .day, name: String(localized: "Sleep", bundle: .localized), minutes: 420, allDay: false, colorHex: purple),
            Tag(id: seedID("day.Meal"), scale: .day, name: String(localized: "Meal", bundle: .localized), minutes: 60, allDay: false, colorHex: orange),
            Tag(id: seedID("day.Work"), scale: .day, name: String(localized: "Work", bundle: .localized), minutes: 180, allDay: false, colorHex: blue),
            Tag(id: seedID("day.Meeting"), scale: .day, name: String(localized: "Meeting", bundle: .localized), minutes: 60, allDay: false, colorHex: blue),
            Tag(id: seedID("day.Study"), scale: .day, name: String(localized: "Study", bundle: .localized), minutes: 90, allDay: false, colorHex: teal),
            Tag(id: seedID("day.Workout"), scale: .day, name: String(localized: "Workout", bundle: .localized), minutes: 60, allDay: false, colorHex: green),
            Tag(id: seedID("month.Trip"), scale: .month, name: String(localized: "Trip", bundle: .localized), minutes: 3 * 1440, allDay: true, colorHex: green),
            Tag(id: seedID("month.Business Trip"), scale: .month, name: String(localized: "Business Trip", bundle: .localized), minutes: 2 * 1440, allDay: true, colorHex: blue),
            Tag(id: seedID("month.Deadline"), scale: .month, name: String(localized: "Deadline", bundle: .localized), minutes: 1440, allDay: true, colorHex: red),
            Tag(id: seedID("month.Event"), scale: .month, name: String(localized: "Event", bundle: .localized), minutes: 1440, allDay: true, colorHex: orange),
            Tag(id: seedID("year.Vacation"), scale: .year, name: String(localized: "Vacation", bundle: .localized), minutes: 7 * 1440, allDay: true, colorHex: green),
            Tag(id: seedID("year.Project"), scale: .year, name: String(localized: "Project", bundle: .localized), minutes: 30 * 1440, allDay: true, colorHex: blue),
            Tag(id: seedID("year.Exam Prep"), scale: .year, name: String(localized: "Exam Prep", bundle: .localized), minutes: 14 * 1440, allDay: true, colorHex: purple),
        ]
    }
}
