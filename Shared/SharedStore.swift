import AppIntents
import CryptoKit
import EventKit
import Foundation
import NaturalLanguage
import StoreKit
import SwiftUI
import UIKit
import WidgetKit
import os

enum SharedStore {
    static let groupID = "group.com.artemis.spider"

    static let isUITest: Bool = {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "SpiderUITest")
        #else
        false
        #endif
    }()
    static let uiTestSuite = "com.artemis.spider.uitest"

    static let uiTestAds: Bool = {
        #if DEBUG
        isUITest && ProcessInfo.processInfo.environment["SPIDER_UITEST_ADS"] == "1"
        #else
        false
        #endif
    }()
    static let defaults = UserDefaults(suiteName: isUITest ? uiTestSuite : groupID) ?? .standard

    static var appDefaults: UserDefaults { isUITest ? defaults : .standard }

    static var container: URL? {
        isUITest ? FileManager.default.temporaryDirectory.appendingPathComponent("uitest", isDirectory: true)
            : FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)
    }

    enum Key {
        static let plus = "plus.fullEff"
        static let plusUntil = "plus.until"
        static let plusOverridden = "plus.overridden"
        static let plusViaRemote = "plus.viaRemote"
        static let dimPast = "display.dimPast"

        static let askOverlap = "add.askOverlap"
        static let overlapDrop = "add.overlapDrop"
        static let fastDrag = "add.fastDrag"
        static let handLabel = "display.handLabel"
        static let yearGrid = "display.yearGrid"
        static let yearGridMonday = "display.yearGridMonday"
        static let rollPast = "display.rollPast"
        static let widgetScale = "widget.scale"
        static let hiddenScales = "display.hiddenScales"

        static let displayLegacy = "display.legacyFree"
        static let widgetSwitchedAt = "widget.switchedAt"
        static let rollTo = "display.rollTo."
        static let rollOn = "display.rollOn."
        static let phoneCalendar = "calendar.phone"
        static let hiddenCalendars = "calendar.hidden"
        static let calendarAllDayOnly = "calendar.allDayOnly"
        static let calendarWrite = "calendar.write"
        static let writeCalendarID = "calendar.writeID"
        static let calendarLinks = "calendar.links"
        static let deadLinks = "calendar.deadAt"
        static let calendarRebuild = "calendar.rebuild"
        static let calendarSeen = "calendar.seen"

        static let widgetBackground = "widget.background"
        static let widgetDial = "widget.dial"

        static let photoRGB = "photo.rgb"
        static let photoDark = "photo.dark"
        static let photoRevision = "photo.revision"
        static let tags = "tags.v1"
    }

    #if DEBUG

    static var bench: [String: Any]? {
        guard !isUITest, let url = container?.appendingPathComponent("bench.json"),
              let data = try? Data(contentsOf: url),
              let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return nil }
        if !benchNoted { benchNoted = true; WidgetTrace.note("bench plus=\(obj["plus"] ?? "-") grid=\(obj["grid"] ?? "-")") }
        return obj
    }
    nonisolated(unsafe) private static var benchNoted = false
    #endif

    static var plusEffective: Bool {
        get {
            #if DEBUG

            if UserDefaults.standard.object(forKey: "SpiderPlus") != nil { return UserDefaults.standard.bool(forKey: "SpiderPlus") }
            if let b = bench?["plus"] as? Bool { return b }
            #endif
            guard defaults.bool(forKey: Key.plus) else { return false }
            if let until = plusUntil { return until > Date() }
            return true
        }
        set { defaults.set(newValue, forKey: Key.plus) }
    }

    static let displayPaidFromBuild = 11

    static let displayIsPaid = false

    static var displayLegacy: Bool? {
        get {
            #if DEBUG

            if UserDefaults.standard.object(forKey: "SpiderDisplayLegacy") != nil { return UserDefaults.standard.bool(forKey: "SpiderDisplayLegacy") }
            if isUITest { return true }
            #endif
            if !displayIsPaid { return true }
            return defaults.object(forKey: Key.displayLegacy) as? Bool
        }
        set { defaults.set(newValue, forKey: Key.displayLegacy) }
    }

    static func displayFree(at date: Date = Date()) -> Bool {
        if displayLegacy == true { return true }
        #if DEBUG
        if UserDefaults.standard.object(forKey: "SpiderPlus") != nil { return UserDefaults.standard.bool(forKey: "SpiderPlus") }
        if let b = bench?["plus"] as? Bool { return b }
        #endif
        guard defaults.bool(forKey: Key.plus) else { return false }
        if let until = plusUntil { return until > date }
        return true
    }

    static var plusUntil: Date? {
        get {
            #if DEBUG
            if let b = bench?["plus"] as? Bool { return b ? nil : Date(timeIntervalSince1970: 0) }
            #endif
            return defaults.object(forKey: Key.plusUntil) as? Date
        }
        set {
            if let newValue { defaults.set(newValue, forKey: Key.plusUntil) } else { defaults.removeObject(forKey: Key.plusUntil) }
        }
    }

    static var plusOverridden: Bool {
        get { defaults.bool(forKey: Key.plusOverridden) }
        set { defaults.set(newValue, forKey: Key.plusOverridden) }
    }

    static var storedPlus: Bool { defaults.bool(forKey: Key.plus) }

    static var plusViaRemote: Bool {
        get { defaults.bool(forKey: Key.plusViaRemote) }
        set { defaults.set(newValue, forKey: Key.plusViaRemote) }
    }

    static var handLabel: Bool {
        get { handLabelStored && displayFree() }
        set { defaults.set(newValue, forKey: Key.handLabel) }
    }

    static var handLabelStored: Bool { defaults.bool(forKey: Key.handLabel) }

    enum OverlapDrop: String, CaseIterable, Identifiable {
        case ask, sideBySide, cutIn
        var id: String { rawValue }
    }

    static var overlapDrop: OverlapDrop {
        get {
            if let raw = defaults.string(forKey: Key.overlapDrop), let mode = OverlapDrop(rawValue: raw) { return mode }

            if let ask = defaults.object(forKey: Key.askOverlap) as? Bool { return ask ? .ask : .sideBySide }
            return .ask
        }
        set { defaults.set(newValue.rawValue, forKey: Key.overlapDrop) }
    }

    static var fastDrag: Bool {
        get {
            #if DEBUG

            if UserDefaults.standard.object(forKey: "SpiderFastDrag") != nil { return UserDefaults.standard.bool(forKey: "SpiderFastDrag") }
            #endif
            return defaults.bool(forKey: Key.fastDrag)
        }
        set { defaults.set(newValue, forKey: Key.fastDrag) }
    }

    static var dimPast: Bool {
        get { dimPastStored && displayFree() }
        set { defaults.set(newValue, forKey: Key.dimPast) }
    }

    static var dimPastStored: Bool {
        #if DEBUG

        if UserDefaults.standard.object(forKey: "SpiderDim") != nil { return UserDefaults.standard.bool(forKey: "SpiderDim") }
        #endif
        return defaults.object(forKey: Key.dimPast) as? Bool ?? true
    }

    static func rolling(_ scale: Scale) -> Bool { rollingStored(scale) && displayFree() }

    static func rollingStored(_ scale: Scale) -> Bool {
        #if DEBUG
        if UserDefaults.standard.object(forKey: "SpiderRoll") != nil { return UserDefaults.standard.bool(forKey: "SpiderRoll") }
        #endif
        return defaults.object(forKey: Key.rollOn + scale.rawValue) as? Bool ?? defaults.bool(forKey: Key.rollPast)
    }
    static func setRolling(_ on: Bool, for scale: Scale) { defaults.set(on, forKey: Key.rollOn + scale.rawValue) }

    static var rollKey: String {
        Scale.allCases.map { "\($0.rawValue)\(rolling($0) ? rollTo($0) : -1)" }.joined(separator: ",")
    }

    static var rollPast: Bool {
        get {
            #if DEBUG

            if UserDefaults.standard.object(forKey: "SpiderRoll") != nil { return UserDefaults.standard.bool(forKey: "SpiderRoll") }
            #endif
            return defaults.bool(forKey: Key.rollPast)
        }
        set { defaults.set(newValue, forKey: Key.rollPast) }
    }

    static func rollTo(_ scale: Scale) -> Int { defaults.integer(forKey: Key.rollTo + scale.rawValue) }
    static func setRollTo(_ value: Int, for scale: Scale) { defaults.set(value, forKey: Key.rollTo + scale.rawValue) }

    static var yearGrid: Bool {
        get { yearGridStored && displayFree() }
        set { defaults.set(newValue, forKey: Key.yearGrid) }
    }

    static var yearGridStored: Bool {
        #if DEBUG

        if UserDefaults.standard.object(forKey: "SpiderGrid") != nil { return UserDefaults.standard.bool(forKey: "SpiderGrid") }
        if let b = bench?["grid"] as? Bool { return b }
        #endif
        return defaults.bool(forKey: Key.yearGrid)
    }

    static var yearGridMonday: Bool {
        get { defaults.bool(forKey: Key.yearGridMonday) }
        set { defaults.set(newValue, forKey: Key.yearGridMonday) }
    }

    static var widgetSwitchedAt: Date? {
        get { defaults.object(forKey: Key.widgetSwitchedAt) as? Date }
        set { defaults.set(newValue, forKey: Key.widgetSwitchedAt) }
    }

    static var widgetScale: Scale {
        get {
            let s = defaults.string(forKey: Key.widgetScale).flatMap(Scale.init(rawValue:)) ?? .month

            return visibleScales.contains(s) ? s : s.next
        }
        set { defaults.set(newValue.rawValue, forKey: Key.widgetScale) }
    }

    static func widgetScale(at date: Date) -> Scale {
        let s = defaults.string(forKey: Key.widgetScale).flatMap(Scale.init(rawValue:)) ?? .month
        let hidden = displayFree(at: date) ? hiddenScalesStored : []
        let order = Scale.allCases
        let shown = order.filter { !hidden.contains($0) }
        let visible = shown.isEmpty ? order : shown
        if visible.contains(s) { return s }

        let i = order.firstIndex(of: s) ?? 0
        for k in 1...order.count where visible.contains(order[(i + k) % order.count]) { return order[(i + k) % order.count] }
        return s
    }

    static var hiddenScales: Set<Scale> {
        get { displayFree() ? hiddenScalesStored : [] }
        set { defaults.set(newValue.map(\.rawValue).sorted(), forKey: Key.hiddenScales) }
    }

    static var hiddenScalesStored: Set<Scale> { Set((defaults.stringArray(forKey: Key.hiddenScales) ?? []).compactMap(Scale.init(rawValue:))) }

    static var visibleScales: [Scale] {
        let shown = Scale.allCases.filter { !hiddenScales.contains($0) }
        return shown.isEmpty ? Scale.allCases : shown
    }

    static let backgroundKey = Key.widgetBackground
    static let dialKey = Key.widgetDial

    static var widgetBackground: WidgetBackground {
        get { WidgetBackground(stored: defaults.string(forKey: Key.widgetBackground)) }
        set { defaults.set(newValue.rawValue, forKey: Key.widgetBackground) }
    }

    static var widgetDial: WidgetBackground {
        get { WidgetBackground(stored: defaults.string(forKey: Key.widgetDial)) }
        set { defaults.set(newValue.rawValue, forKey: Key.widgetDial) }
    }

    static func shownColor(_ picked: WidgetBackground, plus: Bool = plusEffective) -> WidgetBackground {
        plus ? picked : .automatic
    }

    static var phoneCalendar: Bool {
        get { defaults.bool(forKey: Key.phoneCalendar) }
        set { defaults.set(newValue, forKey: Key.phoneCalendar) }
    }

    static var calendarWrite: Bool {
        get { defaults.bool(forKey: Key.calendarWrite) }
        set { defaults.set(newValue, forKey: Key.calendarWrite) }
    }

    static var writeCalendarID: String? {
        get { defaults.string(forKey: Key.writeCalendarID) }
        set { defaults.set(newValue, forKey: Key.writeCalendarID) }
    }

    static var calendarLinks: [String: String] {
        get { defaults.dictionary(forKey: Key.calendarLinks) as? [String: String] ?? [:] }
        set { defaults.set(newValue, forKey: Key.calendarLinks) }
    }

    static var calendarSeen: [String: [Double]] {
        get { defaults.dictionary(forKey: Key.calendarSeen) as? [String: [Double]] ?? [:] }
        set { defaults.set(newValue, forKey: Key.calendarSeen) }
    }

    static var deadLinks: [String: Double] {
        get { defaults.dictionary(forKey: Key.deadLinks) as? [String: Double] ?? [:] }
        set {

            let kept = newValue.count > 500 ? Dictionary(uniqueKeysWithValues: newValue.sorted { $0.value > $1.value }.prefix(500).map { ($0.key, $0.value) }) : newValue
            defaults.set(kept, forKey: Key.deadLinks)
        }
    }

    static func noteDeadLink(_ link: String?, at date: Date = Date()) {
        guard let link else { return }
        var all = deadLinks
        all[link] = max(all[link] ?? 0, date.timeIntervalSinceReferenceDate)
        deadLinks = all
    }

    static var calendarRebuild: Bool {
        get { defaults.bool(forKey: Key.calendarRebuild) }
        set { defaults.set(newValue, forKey: Key.calendarRebuild) }
    }

    static var calendarAllDayOnly: Bool {
        get { defaults.object(forKey: Key.calendarAllDayOnly) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.calendarAllDayOnly) }
    }

    static var hiddenCalendars: Set<String> {
        get { Set(defaults.stringArray(forKey: Key.hiddenCalendars) ?? []) }
        set { defaults.set(Array(newValue), forKey: Key.hiddenCalendars) }
    }

    private static var eventsURL: URL? {
        container?.appendingPathComponent("events.json")
    }

    static func loadEvents() -> [SpiderEvent] {
        guard let url = eventsURL, let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([SpiderEvent].self, from: data)) ?? []
    }

    static func saveEvents(_ events: [SpiderEvent]) {
        guard let url = eventsURL, let data = try? JSONEncoder().encode(events) else { return }
        try? data.write(to: url, options: .atomic)
    }

    static var tagsData: Data? {
        get { defaults.data(forKey: Key.tags) }
        set { defaults.set(newValue, forKey: Key.tags) }
    }

    static func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()

        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 4) { PatternImages.processRequests() }
    }
}

extension Color {

    init?(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, var v = UInt32(s, radix: 16) else { return nil }

        if v == 0xFF3B30 { v = 0xFF6961 }
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

enum NameLimit {
    static let count = 20

    static func units(_ s: String) -> Int { s.reduce(0) { $0 + width($1) } }

    private static func width(_ ch: Character) -> Int {
        guard let v = ch.unicodeScalars.first?.value else { return 1 }
        switch v {
        case 0x1100...0x115F, 0x2E80...0x303F, 0x3040...0x30FF, 0x3130...0x318F, 0x3400...0x4DBF, 0x4E00...0x9FFF,
             0xAC00...0xD7AF, 0xF900...0xFAFF, 0xFE30...0xFE4F, 0xFF00...0xFF60, 0xFFE0...0xFFE6, 0x1F300...0x1FAFF:
            return 2
        default:
            return 1
        }
    }

    static func clamp(_ s: String) -> String {
        var used = 0
        var out = ""
        for ch in s {
            used += width(ch)
            if used > count { break }
            out.append(ch)
        }
        return out
    }

    static func accept(_ new: String, old: String) -> String {
        guard units(new) > count else { return new }
        if units(old) > count { return units(new) <= units(old) ? new : old }
        return clamp(new)
    }
}

enum Palette {
    static let hexes = ["#FF3B30", "#FF9500", "#FFCC00", "#34C759", "#00C7BE", "#30B0C7", "#007AFF", "#5856D6", "#AF52DE", "#FF2D55", "#A2845E", "#8E8E93"]
}

enum RepeatEndMode: Hashable {
    case never, onDate, after

    init(end: Date?, count: Int?) {
        self = count != nil ? .after : (end != nil ? .onDate : .never)
    }
}

struct CustomRepeat: Codable, Hashable {
    enum Frequency: String, Codable, CaseIterable, Identifiable {
        case daily, weekly, monthly, yearly
        var id: String { rawValue }
    }
    var frequency: Frequency = .weekly

    var interval: Int = 1

    var weekdays: [Int] = []

    var monthDays: [Int] = []

    var months: [Int] = []

    static func starting(_ day: Date) -> CustomRepeat {
        CustomRepeat(frequency: .weekly, interval: 1, weekdays: [Calendar.spider.component(.weekday, from: day)])
    }

    var ordinal: Int? = nil

    var ordinalDay: Int = 1

    func matches(_ day: Date, first: Date) -> Bool {
        let cal = Calendar.spider
        guard day >= first else { return false }
        let n = max(1, interval)
        switch frequency {
        case .daily:
            return cal.dateComponents([.day], from: first, to: day).day! % n == 0
        case .weekly:
            let w0 = cal.dateInterval(of: .weekOfYear, for: first)!.start, w = cal.dateInterval(of: .weekOfYear, for: day)!.start
            guard (cal.dateComponents([.day], from: w0, to: w).day! / 7) % n == 0 else { return false }
            return (weekdays.isEmpty ? [cal.component(.weekday, from: first)] : weekdays).contains(cal.component(.weekday, from: day))
        case .monthly:
            let m = (cal.component(.year, from: day) - cal.component(.year, from: first)) * 12 + cal.component(.month, from: day) - cal.component(.month, from: first)
            guard m % n == 0 else { return false }
            if let ordinal { return Self.ordinalMatch(day, ordinal, ordinalDay) }
            return (monthDays.isEmpty ? [cal.component(.day, from: first)] : monthDays).contains(cal.component(.day, from: day))
        case .yearly:
            guard (cal.component(.year, from: day) - cal.component(.year, from: first)) % n == 0 else { return false }
            guard (months.isEmpty ? [cal.component(.month, from: first)] : months).contains(cal.component(.month, from: day)) else { return false }
            if let ordinal { return Self.ordinalMatch(day, ordinal, ordinalDay) }
            return cal.component(.day, from: day) == cal.component(.day, from: first)
        }
    }

    static func ordinalMatch(_ day: Date, _ o: Int, _ kind: Int) -> Bool {
        let cal = Calendar.spider
        let month = cal.dateInterval(of: .month, for: day)!
        let count = cal.range(of: .day, in: .month, for: day)!.count
        let days = (0..<count).map { cal.date(byAdding: .day, value: $0, to: month.start)! }.filter { d in
            let wd = cal.component(.weekday, from: d)
            switch kind {
            case 1...7: return wd == kind
            case 9: return (2...6).contains(wd)
            case 10: return wd == 1 || wd == 7
            default: return true
            }
        }
        guard !days.isEmpty else { return false }
        let pick = o < 0 ? days.last! : (o <= days.count ? days[o - 1] : nil)
        return pick.map { cal.isDate($0, inSameDayAs: day) } ?? false
    }
}

enum RepeatRule: String, Codable, CaseIterable, Identifiable {
    case none, daily, weekdays, weekly, biweekly, monthly, yearly, custom

    static let menu: [RepeatRule] = [.none, .daily, .weekdays, .weekly, .biweekly, .monthly, .yearly, .custom]

    var id: String { rawValue }

    init(from decoder: Decoder) throws {
        self = RepeatRule(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .none
    }

    var label: String {
        switch self {
        case .none: String(localized: "Never", bundle: .localized)
        case .daily: String(localized: "Every Day", bundle: .localized)
        case .weekdays: String(localized: "Every Weekday", bundle: .localized)
        case .weekly: String(localized: "Every Week", bundle: .localized)
        case .biweekly: String(localized: "Every 2 Weeks", bundle: .localized)
        case .monthly: String(localized: "Every Month", bundle: .localized)
        case .yearly: String(localized: "Every Year", bundle: .localized)
        case .custom: String(localized: "Custom", bundle: .localized)
        }
    }

    var component: Calendar.Component? {
        switch self {
        case .none: nil
        case .daily, .weekdays, .custom: .day
        case .weekly, .biweekly: .weekOfYear
        case .monthly: .month
        case .yearly: .year
        }
    }

    var step: Int { self == .biweekly ? 2 : 1 }
}

struct SpiderEvent: Codable, Identifiable, Hashable {
    var id = UUID()
    var title: String
    var start: Date

    var end: Date
    var allDay: Bool
    var colorHex: String
    var repeatRule: RepeatRule = .none

    var repeatEnd: Date?

    var repeatCount: Int? = nil

    var custom: CustomRepeat? = nil

    var skipped: [Date] = []

    var monthYear: Bool? = nil

    var year: Bool? = nil

    var day: Bool? = nil

    var week: Bool? = nil

    var externalID: String? = nil

    var modifiedAt: Date? = nil

    var syncedAt: Date? = nil

    var note: String? = nil

    var url: String? = nil

    var alerts: [Int]? = nil

    var calendarLink: String? = nil

    var tagID: UUID? = nil

    var seriesID: UUID? = nil

    var countdown: Bool? = nil

    var isExternal: Bool { externalID != nil }

    func lastDay(count: Int) -> Date? {
        guard let component = repeatRule.component, count > 0 else { return nil }
        let cal = Calendar.spider
        var plain = self
        plain.repeatEnd = nil
        plain.repeatCount = nil
        plain.skipped = []

        var list: [Occurrence] = []
        if repeatRule == .custom {
            var years = 1
            repeat {
                list = plain.occurrences(in: DateInterval(start: start, end: cal.date(byAdding: .year, value: years, to: start)!))
                years *= 2
            } while list.count < count && years <= 64
        } else {
            let end = cal.date(byAdding: component, value: count * repeatRule.step * 2 + 1, to: start)!
            list = plain.occurrences(in: DateInterval(start: start, end: end))
        }
        guard let last = list.count >= count ? list[count - 1] : list.last else { return nil }
        return cal.startOfDay(for: last.start)
    }

    var showsInMonth: Bool { monthYear ?? allDay }

    var showsInYear: Bool { year ?? showsInMonth }

    var showsInDay: Bool { day ?? true }

    var showsInWeek: Bool { week ?? showsInDay }

    func shows(in scale: Scale) -> Bool {
        switch scale {
        case .day: showsInDay

        case .week: showsInWeek
        case .month: showsInMonth
        case .year: showsInYear
        }
    }

    mutating func applyVisibilityDefault(scale: Scale) {

        day = nil
        week = nil

        monthYear = scale != .day && scale != .week
        year = scale == .year
    }

    func nextOccurrence(after date: Date) -> Occurrence? {
        guard repeatRule.component != nil else {
            return start >= date ? Occurrence(event: self, start: start, end: end) : nil
        }
        if let repeatEnd, repeatEnd.addingTimeInterval(86_400) <= date { return nil }

        let from = Swift.max(start, date)
        var years = 1
        while years <= 64 {
            let end = Calendar.spider.date(byAdding: .year, value: years, to: from)!
            if let hit = occurrences(in: DateInterval(start: from, end: end.addingTimeInterval(1))).first(where: { $0.start >= date }) { return hit }
            if let repeatEnd, repeatEnd < end { return nil }
            years *= 2
        }
        return nil
    }

    func occurrences(in interval: DateInterval) -> [Occurrence] {
        let cal = Calendar.spider
        func overlaps(_ s: Date, _ e: Date) -> Bool { s < interval.end && max(e, s.addingTimeInterval(1)) > interval.start }
        guard let component = repeatRule.component else {
            return overlaps(start, end) ? [Occurrence(event: self, start: start, end: end)] : []
        }
        let length = end.timeIntervalSince(start)
        let days = allDay ? cal.dateComponents([.day], from: start, to: end).day ?? 1 : 0
        let limit = repeatEnd.flatMap { cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: $0)) } ?? .distantFuture

        let step = repeatRule.step
        var k = 0
        if component == .day || component == .weekOfYear {
            let period: TimeInterval = (component == .day ? 86_400 : 7 * 86_400) * Double(step)
            k = max(0, Int((interval.start.timeIntervalSince(start) - length) / period) - 1)
        }
        var result: [Occurrence] = []
        while k < 100_000, let s = cal.date(byAdding: component, value: k * step, to: start), s < interval.end, s < limit {

            if repeatRule == .weekdays, [1, 7].contains(cal.component(.weekday, from: s)) {
                k += 1
                continue
            }

            if repeatRule == .custom, !(custom ?? CustomRepeat()).matches(cal.startOfDay(for: s), first: cal.startOfDay(for: start)) {
                k += 1
                continue
            }
            let e = allDay ? cal.date(byAdding: .day, value: days, to: s)! : s.addingTimeInterval(length)
            if overlaps(s, e), !skipped.contains(where: { abs($0.timeIntervalSince(s)) < 1 }) {
                result.append(Occurrence(event: self, start: s, end: e))
            }
            k += 1
        }
        return result
    }
}

struct Occurrence: Identifiable, Hashable {
    let event: SpiderEvent
    let start: Date
    let end: Date

    var id: String { "\(event.id.uuidString)-\(start.timeIntervalSince1970)" }
    var title: String { event.title.isEmpty ? String(localized: "New Event", bundle: .localized) : event.title }
    var allDay: Bool { event.allDay }
    var color: Color { Color(hex: event.colorHex) ?? .gray }
}

extension [SpiderEvent] {

    func occurrences(in interval: DateInterval) -> [Occurrence] {
        flatMap { $0.occurrences(in: interval) }.sorted { $0.start != $1.start ? $0.start < $1.start : $0.end > $1.end }
    }

    func upcoming(from now: Date, scale: Scale, limit: Int) -> [Occurrence] {
        let through = WheelSpec.rolledThrough(scale: scale, now: now, rolling: SharedStore.rolling(scale),
                                              rollTo: SharedStore.rollTo(scale), grid: SharedStore.yearGrid)
        let end = Swift.max(Calendar.spider.date(byAdding: .day, value: 60, to: now)!, through ?? .distantPast)
        var list = occurrences(in: DateInterval(start: now.addingTimeInterval(-86_400), end: end))
            .filter { $0.end > now && $0.event.shows(in: scale) }
        if scale == .year {

            func key(_ e: SpiderEvent) -> String { e.externalID ?? e.id.uuidString }
            var seen = Set(list.map { key($0.event) })
            let far = filter { $0.shows(in: scale) && !seen.contains(key($0)) }
                .compactMap { $0.nextOccurrence(after: end) }
                .sorted { $0.start != $1.start ? $0.start < $1.start : $0.end > $1.end }
            list += far.filter { seen.insert(key($0.event)).inserted }
        }
        return [Occurrence](list.prefix(limit))
    }
}

enum WidgetBackground: String, AppEnum {

    case automatic, white, black

    case gray, beige, lemon, pink, lavender, sky, mint

    case charcoal, navy, teal, forest, bordeaux, purple

    case nightGlow, sandLayers, blueLayers

    case vintageCloth, cordovan, burntPaper, brushedSteel

    case photo

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Background"
    static var caseDisplayRepresentations: [WidgetBackground: DisplayRepresentation] = [
        .automatic: "Automatic",
        .white: "White",
        .black: "Black",
        .gray: "Gray",
        .beige: "Beige",
        .lemon: "Lemon",
        .pink: "Pink",
        .lavender: "Lavender",
        .sky: "Sky Blue",
        .mint: "Mint",
        .charcoal: "Charcoal",
        .navy: "Navy",
        .teal: "Teal",
        .forest: "Forest",
        .bordeaux: "Bordeaux",
        .purple: "Purple",
        .nightGlow: "Night Glow",
        .sandLayers: "Sand Layers",
        .blueLayers: "Blue Layers",
        .vintageCloth: "Vintage Cloth",
        .cordovan: "Cordovan",
        .burntPaper: "Burnt Paper",
        .brushedSteel: "Brushed Steel",
        .photo: "Your Photo",
    ]

    private static func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color {
        Color(red: r / 255, green: g / 255, blue: b / 255)
    }

    var color: Color {
        switch self {
        case .automatic: Color(uiColor: .systemBackground)
        case .white: .white
        case .black: .black
        case .gray: Self.rgb(237, 237, 242)
        case .beige: Self.rgb(242, 233, 220)
        case .lemon: Self.rgb(251, 247, 204)
        case .pink: Self.rgb(250, 228, 232)
        case .lavender: Self.rgb(232, 228, 248)
        case .sky: Self.rgb(222, 237, 250)
        case .mint: Self.rgb(222, 245, 235)
        case .charcoal: Self.rgb(44, 46, 52)
        case .navy: Self.rgb(20, 28, 56)
        case .teal: Self.rgb(14, 66, 70)
        case .forest: Self.rgb(22, 52, 40)
        case .bordeaux: Self.rgb(70, 18, 32)
        case .purple: Self.rgb(46, 26, 72)

        case .nightGlow: Self.rgb(5, 3, 8)
        case .sandLayers: Self.rgb(184, 160, 136)
        case .blueLayers: Self.rgb(26, 58, 150)

        case .vintageCloth: Self.rgb(235, 227, 200)
        case .cordovan: Self.rgb(56, 37, 28)
        case .burntPaper: Self.rgb(219, 198, 163)
        case .brushedSteel: Self.rgb(196, 196, 197)

        case .photo: PhotoPattern.averageColor ?? Self.rgb(200, 200, 204)
        }
    }

    var patternName: String? {
        switch self {
        case .sandLayers: "pat_sand"
        case .blueLayers: "pat_blue"
        case .vintageCloth: "pat_vintagecloth"
        case .cordovan: "pat_cordovan"
        case .burntPaper: "pat_burntpaper"
        case .brushedSteel: "pat_brushedsteel"
        case .photo: PhotoPattern.name
        default: nil
        }
    }

    var scheme: ColorScheme? {
        switch self {
        case .automatic: nil
        case .photo: PhotoPattern.isDark ? .dark : .light
        case .white, .gray, .beige, .lemon, .pink, .lavender, .sky, .mint, .sandLayers,
             .vintageCloth, .burntPaper, .brushedSteel: .light
        case .black, .charcoal, .navy, .teal, .forest, .bordeaux, .purple, .nightGlow, .blueLayers,
             .cordovan: .dark
        }
    }

    init(stored raw: String?) {
        guard let raw else { self = .automatic; return }
        if let v = WidgetBackground(rawValue: raw) { self = v; return }
        let moved: [String: WidgetBackground] = [
            "silver": .gray, "cream": .beige, "peach": .beige, "lilac": .pink, "aqua": .sky, "sage": .mint,
            "slate": .charcoal, "indigo": .navy, "ocean": .navy, "olive": .forest, "brown": .bordeaux, "red": .bordeaux,

            "liquidSilver": .gray,

            "retroPaper": .beige, "brownLeather": .bordeaux, "blueGrayCloth": .gray, "underwater": .sky,
        ]
        self = moved[raw] ?? .automatic
    }

    static func migrateStored() {
        for key in [SharedStore.backgroundKey, SharedStore.dialKey] {
            guard let raw = SharedStore.defaults.string(forKey: key), WidgetBackground(rawValue: raw) == nil else { continue }
            SharedStore.defaults.set(WidgetBackground(stored: raw).rawValue, forKey: key)
        }
        if let dir = SharedStore.container?
            .appendingPathComponent("plates"), FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.removeItem(at: dir)
        }
    }
}

struct PatternFill: View {
    let style: WidgetBackground
    var square = false

    @AppStorage(SharedStore.Key.photoRevision, store: SharedStore.defaults) private var photoRevision = 0

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        if style == .nightGlow {

            GeometryReader { geo in
                let h = geo.size.height
                ZStack {
                    style.color
                    RadialGradient(colors: [Color(red: 0x5B / 255, green: 0x2B / 255, blue: 0xD6 / 255).opacity(0.55),
                                            Color(red: 0x2A / 255, green: 0x11 / 255, blue: 0x70 / 255).opacity(0.12), .clear],
                                   center: .bottomLeading, startRadius: 0, endRadius: h * 0.8)
                    RadialGradient(colors: [Color(red: 0xFF / 255, green: 0x7A / 255, blue: 0x2F / 255).opacity(0.32), .clear],
                                   center: UnitPoint(x: 0.6, y: 0), startRadius: 0, endRadius: h * 0.37)
                }
            }
        } else if square, PatternImages.fitsToFrame, let name = style.patternName {

            GeometryReader { geo in
                if let image = PatternImages.fitted(name, pixel: CGSize(width: (geo.size.width * displayScale).rounded(),
                                                                        height: (geo.size.height * displayScale).rounded()),
                                                    revision: photoRevision) {
                    Image(uiImage: image).resizable().frame(width: geo.size.width, height: geo.size.height)
                } else {
                    style.color
                }
            }
            .id(style == .photo ? photoRevision : 0)
        } else if let image = style.patternName.flatMap({ PatternImages.image($0, square: square, revision: photoRevision) }) {

            Color.clear
                .overlay { Image(uiImage: image).resizable().scaledToFill() }
                .clipped()
                .id(style == .photo ? photoRevision : 0)
        } else {
            style.color
        }
    }
}

enum PatternImages {
    nonisolated(unsafe) private static var cache: [String: UIImage] = [:]

    private static let revision = 4
    private static let revisionKey = "patterns.revision"

    private static func sourceURL(_ name: String) -> URL? {
        SharedStore.container?.appendingPathComponent(name == PhotoPattern.name ? "patterns/photo_sq.jpg" : "patterns/\(name)_src.jpg")
    }

    private static func fullURL(_ name: String) -> URL? {
        SharedStore.container?.appendingPathComponent("patterns/\(name)_full.jpg")
    }

    private static func candidates(_ name: String, large: Bool) -> [(url: URL, square: Bool)] {
        guard let dir = SharedStore.container?.appendingPathComponent("patterns") else { return [] }
        if name == PhotoPattern.name {
            let sq = (dir.appendingPathComponent("photo_sq.jpg"), true)
            return large ? [(dir.appendingPathComponent("photo_full.jpg"), true), sq] : [sq]
        }
        return (large ? [sourceURL(name), fullURL(name)] : [sourceURL(name)]).compactMap { $0 }.map { ($0, false) }
    }

    private static var requestsURL: URL? { SharedStore.container?.appendingPathComponent("patterns/requests.txt") }

    private static var isExtension: Bool { Bundle.main.bundlePath.hasSuffix(".appex") }

    static var fitsToFrame: Bool { isExtension }

    static func fitted(_ name: String, pixel: CGSize, revision photoRevision: Int = 0, large: Bool = !isExtension) -> UIImage? {
        let w = Int(pixel.width), h = Int(pixel.height)
        guard w > 0, h > 0, let dir = SharedStore.container?.appendingPathComponent("patterns") else { return nil }
        let photo = name == PhotoPattern.name

        let prefix = photo ? "\(name)_f\(photoRevision)_" : "\(name)_"
        let file = "\(prefix)\(w)x\(h).jpg"
        let out = dir.appendingPathComponent(file)

        if FileManager.default.fileExists(atPath: out.path) { return UIImage(contentsOfFile: out.path) }
        let size = CGSize(width: w, height: h)

        func pick(_ list: [(url: URL, square: Bool)]) -> (source: CGImageSource, square: Bool, k: CGFloat, long: Int)? {
            var best: (source: CGImageSource, square: Bool, k: CGFloat, long: Int)?
            for c in list {
                guard let source = CGImageSourceCreateWithURL(c.url as CFURL, nil),
                      let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
                      let pw = props[kCGImagePropertyPixelWidth] as? Int, let ph = props[kCGImagePropertyPixelHeight] as? Int, pw > 0, ph > 0 else { continue }
                let sw = CGFloat(c.square ? min(pw, ph) : pw), sh = CGFloat(c.square ? min(pw, ph) : ph)
                let k = max(size.width / sw, size.height / sh)
                if best == nil || k < best!.k { best = (source, c.square, k, max(pw, ph)) }
            }
            return best
        }

        let best = pick(candidates(name, large: large))
        var provisional = false
        if !large, let b = best, b.k > 1.001, let better = pick(candidates(name, large: true)), better.k < b.k - 0.005 {
            provisional = true
        }

        if best == nil {
            let old = dir.appendingPathComponent(photo ? "photo_384.jpg" : "\(name)_384.jpg")
            return FileManager.default.fileExists(atPath: old.path) ? UIImage(contentsOfFile: old.path) : nil
        }
        guard let best else { return nil }
        WidgetTrace.note("pattern \(file) before \(WidgetTrace.footprintMB(peak: false)) MB\(provisional ? " provisional" : "")")
        var held: CGImage?
        let ok: Bool = autoreleasepool {

            if best.k >= (photo ? 0.97 : 0.75), best.k <= 1,
               let full = CGImageSourceCreateImageAtIndex(best.source, 0, nil) {
                var cg = full
                if best.square, cg.width != cg.height {
                    let side = min(cg.width, cg.height)
                    if let c = cg.cropping(to: CGRect(x: (cg.width - side) / 2, y: (cg.height - side) / 2, width: side, height: side)) { cg = c }
                }
                if cg.width >= w, cg.height >= h,
                   let cut = cg.cropping(to: CGRect(x: (cg.width - w) / 2, y: (cg.height - h) / 2, width: w, height: h)) {
                    if provisional { held = cut; return true }
                    return writeJPEG(cut, to: out, dir: dir)
                }
            }
            if best.k <= 1, best.long > 0 {
                let opts: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                             kCGImageSourceCreateThumbnailWithTransform: true,
                                             kCGImageSourceShouldCacheImmediately: true,
                                             kCGImageSourceThumbnailMaxPixelSize: Int((CGFloat(best.long) * best.k).rounded(.up)) + 2]
                if let cg = CGImageSourceCreateThumbnailAtIndex(best.source, 0, opts as CFDictionary), cg.width >= w, cg.height >= h,
                   let cut = cg.cropping(to: CGRect(x: (cg.width - w) / 2, y: (cg.height - h) / 2, width: w, height: h)) {
                    if provisional { held = cut; return true }
                    return writeJPEG(cut, to: out, dir: dir)
                }
            }

            guard var cg = CGImageSourceCreateImageAtIndex(best.source, 0, nil) else { return false }
            if best.square, cg.width != cg.height {
                let side = min(cg.width, cg.height)
                guard let cut = cg.cropping(to: CGRect(x: (cg.width - side) / 2, y: (cg.height - side) / 2, width: side, height: side)) else { return false }
                cg = cut
            }

            if provisional {
                let kk = max(size.width / CGFloat(cg.width), size.height / CGFloat(cg.height))
                let cw = min(CGFloat(cg.width), (size.width / kk).rounded()), ch = min(CGFloat(cg.height), (size.height / kk).rounded())
                held = cg.cropping(to: CGRect(x: ((CGFloat(cg.width) - cw) / 2).rounded(), y: ((CGFloat(cg.height) - ch) / 2).rounded(), width: cw, height: ch))
                return held != nil
            }
            let sw = CGFloat(cg.width), sh = CGFloat(cg.height)
            let k = max(size.width / sw, size.height / sh)
            let rect = CGRect(x: (size.width - sw * k) / 2, y: (size.height - sh * k) / 2, width: sw * k, height: sh * k)
            guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return false }
            ctx.interpolationQuality = .high

            ctx.draw(cg, in: rect)
            guard let made = ctx.makeImage() else { return false }
            if provisional { held = made; return true }
            return writeJPEG(made, to: out, dir: dir)
        }
        WidgetTrace.note("pattern \(file) after \(WidgetTrace.footprintMB(peak: false)) MB peak \(WidgetTrace.footprintMB(peak: true)) MB")
        guard ok else { return nil }
        if provisional, let held {
            request(name, w: w, h: h, revision: photoRevision)
            return UIImage(cgImage: held)
        }
        if photo, let names = try? FileManager.default.contentsOfDirectory(atPath: dir.path) {

            let mine = { (s: String) in s.hasPrefix("\(name)_r") || s.hasPrefix("\(name)_f") }
            for old in names where mine(old) && !old.hasPrefix(prefix) {
                try? FileManager.default.removeItem(at: dir.appendingPathComponent(old))
            }
        }
        return UIImage(contentsOfFile: out.path)
    }

    private static func request(_ name: String, w: Int, h: Int, revision: Int) {
        guard let url = requestsURL else { return }
        let line = "\(name) \(w) \(h) \(revision)"
        let now = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        guard !now.split(separator: "\n").contains(Substring(line)) else { return }
        try? (now + line + "\n").write(to: url, atomically: true, encoding: .utf8)
    }

    static func processRequests() {
        guard !isExtension, let url = requestsURL, let text = try? String(contentsOf: url, encoding: .utf8), !text.isEmpty else { return }
        try? FileManager.default.removeItem(at: url)
        var made = 0
        for line in text.split(separator: "\n") {
            let p = line.split(separator: " ")
            guard p.count == 4, let w = Int(p[1]), let h = Int(p[2]), let rev = Int(p[3]) else { continue }
            let name = String(p[0])

            if name == PhotoPattern.name && rev != SharedStore.defaults.integer(forKey: SharedStore.Key.photoRevision) { continue }
            if autoreleasepool(invoking: { fitted(name, pixel: CGSize(width: w, height: h), revision: rev, large: true) }) != nil { made += 1 }
        }
        if made > 0 { WidgetCenter.shared.reloadAllTimelines() }
    }

    private static func writeJPEG(_ image: CGImage, to url: URL, dir: URL) -> Bool {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let tmp = dir.appendingPathComponent(".\(UUID().uuidString).jpg")
        guard let dest = CGImageDestinationCreateWithURL(tmp as CFURL, "public.jpeg" as CFString, 1, nil) else { return false }
        CGImageDestinationAddImage(dest, image, [kCGImageDestinationLossyCompressionQuality: 0.9] as CFDictionary)
        guard CGImageDestinationFinalize(dest) else { try? FileManager.default.removeItem(at: tmp); return false }
        _ = try? FileManager.default.removeItem(at: url)
        do { try FileManager.default.moveItem(at: tmp, to: url) } catch { try? FileManager.default.removeItem(at: tmp); return false }
        return true
    }

    static func image(_ name: String, square: Bool, revision: Int = 0) -> UIImage? {
        if name == PhotoPattern.name { return PhotoPattern.image(square: square) }
        let key = square ? name + "_sq" : name
        if let hit = cache[key] { return hit }
        let found = UIImage(named: key)
        if let found { cache[key] = found }
        return found
    }

    static func install() {
        let replaced = SharedStore.defaults.integer(forKey: revisionKey) < revision
        var failed = false
        var wrote = false
        let dir = SharedStore.container?.appendingPathComponent("patterns")
        for style in WidgetBackground.allCases {
            guard let name = style.patternName, name != PhotoPattern.name, let src = sourceURL(name),
                  replaced || !FileManager.default.fileExists(atPath: src.path),
                  let full = UIImage(named: name + "_sq") else { continue }

            guard let srcData = full.jpegData(compressionQuality: 0.92) else { failed = true; continue }
            try? FileManager.default.createDirectory(at: src.deletingLastPathComponent(), withIntermediateDirectories: true)
            if (try? srcData.write(to: src, options: .atomic)) == nil { failed = true } else { wrote = true }

            if let tall = UIImage(named: name), let tallData = tall.jpegData(compressionQuality: 0.92), let fu = fullURL(name) {
                if (try? tallData.write(to: fu, options: .atomic)) == nil { failed = true }
            } else { failed = true }

            if replaced, let dir, let names = try? FileManager.default.contentsOfDirectory(atPath: dir.path) {
                for old in names where old.hasPrefix(name + "_") && old.range(of: #"_\d+x\d+\.jpg$"#, options: .regularExpression) != nil {
                    try? FileManager.default.removeItem(at: dir.appendingPathComponent(old))
                }
            }
        }

        if replaced, let dir, let names = try? FileManager.default.contentsOfDirectory(atPath: dir.path) {
            for old in names where old.hasSuffix("_384.jpg") {
                try? FileManager.default.removeItem(at: dir.appendingPathComponent(old))
            }
        }
        if replaced && !failed { SharedStore.defaults.set(revision, forKey: revisionKey) }

        if wrote { WidgetCenter.shared.reloadAllTimelines() }

        DispatchQueue.global(qos: .utility).async { processRequests() }
    }
}

enum WidgetTrace {

    static func footprintMB(peak: Bool = true) -> Int {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let r = withUnsafeMutablePointer(to: &info) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) } }
        let bytes: UInt64 = peak ? UInt64(max(0, info.ledger_phys_footprint_peak)) : info.phys_footprint
        return r == KERN_SUCCESS ? Int(bytes / 1_048_576) : -1
    }

    static func note(_ step: String) {
        #if DEBUG
        Logger(subsystem: "spider.widget", category: "trace").notice("trace \(step, privacy: .public)")
        #endif
    }
}

struct CycleWidgetScaleIntent: AppIntent {
    static var title: LocalizedStringResource = "Switch View"
    static var isDiscoverable = false

    func perform() async throws -> some IntentResult {
        WidgetTrace.note("tap")
        SharedStore.widgetSwitchedAt = Date()
        SharedStore.widgetScale = SharedStore.widgetScale.next
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

enum PhoneCalendar {
    static let store = EKEventStore()

    static var authorized: Bool { EKEventStore.authorizationStatus(for: .event) == .fullAccess }

    static var enabled: Bool { SharedStore.phoneCalendar && SharedStore.plusEffective && authorized }

    static var calendars: [EKCalendar] {
        let hidden = SharedStore.hiddenCalendars

        let own = SharedStore.writeCalendarID
        return store.calendars(for: .event).filter {
            !hidden.contains($0.calendarIdentifier) && $0.calendarIdentifier != own && $0.title != CalendarWriterName.title
        }
    }

    static func ekEvents(in interval: DateInterval) -> [EKEvent] {
        guard enabled else { return [] }
        let cals = calendars
        guard !cals.isEmpty else { return [] }

        var out: [EKEvent] = []
        var seen = Set<String>()
        var start = interval.start
        while start < interval.end {
            let end = min(Calendar.spider.date(byAdding: .year, value: 3, to: start)!, interval.end)
            for e in store.events(matching: store.predicateForEvents(withStart: start, end: end, calendars: cals)) {
                let key = "\(e.eventIdentifier ?? "")|\(e.startDate.timeIntervalSince1970)"
                if seen.insert(key).inserted { out.append(e) }
            }
            start = end
        }
        return out
    }

    static func events(in interval: DateInterval) -> [SpiderEvent] {
        ekEvents(in: interval).map(event(from:))
    }

    static func withoutDuplicates(_ external: [SpiderEvent], of app: [SpiderEvent]) -> [SpiderEvent] {
        guard !external.isEmpty, !app.isEmpty else { return external }
        func key(_ title: String, _ s: Date, _ e: Date, _ allDay: Bool) -> String {
            "\(title)|\(s.timeIntervalSinceReferenceDate)|\(e.timeIntervalSinceReferenceDate)|\(allDay)"
        }
        let lo = external.map(\.start).min()!, hi = external.map(\.end).max()!
        let keys = Set(app.occurrences(in: DateInterval(start: lo, end: max(hi, lo.addingTimeInterval(1))))
            .map { key($0.event.title, $0.start, $0.end, $0.allDay) })
        return external.filter { !keys.contains(key($0.title, $0.start, $0.end, $0.allDay)) }
    }

    static func event(from ek: EKEvent) -> SpiderEvent {
        let cal = Calendar.spider
        let start = ek.isAllDay ? cal.startOfDay(for: ek.startDate) : ek.startDate!
        let end = ek.isAllDay ? cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: ek.endDate))! : ek.endDate!
        let key = "\(ek.eventIdentifier ?? "")|\(ek.startDate.timeIntervalSince1970)"
        return SpiderEvent(id: stableID(key), title: ek.title ?? "", start: start, end: max(end, start), allDay: ek.isAllDay,
                           colorHex: hex(ek.calendar?.cgColor), monthYear: ek.isAllDay || !SharedStore.calendarAllDayOnly,
                           externalID: ek.eventIdentifier)
    }

    private static func stableID(_ key: String) -> UUID {
        let d = Array(Insecure.MD5.hash(data: Data(key.utf8)))
        return UUID(uuid: (d[0], d[1], d[2], d[3], d[4], d[5], d[6], d[7], d[8], d[9], d[10], d[11], d[12], d[13], d[14], d[15]))
    }

    static func hex(_ color: CGColor?) -> String {
        guard let color, let srgb = color.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil),
              let c = srgb.components, c.count >= 3 else { return "#8E8E93" }
        func b(_ v: CGFloat) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", b(c[0]), b(c[1]), b(c[2]))
    }

    static func window(around date: Date) -> DateInterval {
        let cal = Calendar.spider
        let year = cal.dateInterval(of: .year, for: date)!
        return DateInterval(start: cal.date(byAdding: .month, value: -1, to: year.start)!,
                            end: cal.date(byAdding: .month, value: 13, to: year.end)!)
    }
}

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case ja
    case en
    case zhHant = "zh-Hant"
    case zhHans = "zh-Hans"
    case ko
    case sv, nb, da, fi
    case icelandic = "is"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: String(localized: "System", bundle: .localized)
        case .ja: "日本語"
        case .en: "English"
        case .zhHant: "繁體中文"
        case .zhHans: "简体中文"
        case .ko: "한국어"
        case .sv: "Svenska"
        case .nb: "Norsk bokmål"
        case .da: "Dansk"
        case .fi: "Suomi"
        case .icelandic: "Íslenska"
        }
    }
}

enum Localizer {
    static let key = "ui.language"

    static var language: AppLanguage {
        get { SharedStore.defaults.string(forKey: key).flatMap(AppLanguage.init(rawValue:)) ?? .system }
        set {
            SharedStore.defaults.set(newValue.rawValue, forKey: key)
            apply()
            SharedStore.reloadWidgets()
        }
    }

    static func code() -> String {
        let lang = language
        if lang != .system { return lang.rawValue }
        return resolve(Locale.preferredLanguages.first ?? "en")
    }

    static var wordMonths: Bool { ["en", "sv", "nb", "da", "fi", "is"].contains(code()) }

    static func resolve(_ id: String) -> String {
        let s = id.lowercased()
        if s.hasPrefix("ja") { return "ja" }
        if s.hasPrefix("ko") { return "ko" }
        if s.hasPrefix("sv") { return "sv" }
        if s.hasPrefix("nb") || s.hasPrefix("nn") || s.hasPrefix("no") { return "nb" }
        if s.hasPrefix("da") { return "da" }
        if s.hasPrefix("fi") && !s.hasPrefix("fil") { return "fi" }
        if s.hasPrefix("is") { return "is" }
        if s.hasPrefix("yue") { return s.contains("hans") ? "zh-Hans" : "zh-Hant" }
        if s.hasPrefix("zh") {
            if s.contains("hant") { return "zh-Hant" }
            if s.contains("hans") { return "zh-Hans" }
            if s.hasSuffix("-tw") || s.hasSuffix("-hk") || s.hasSuffix("-mo") { return "zh-Hant" }
            return "zh-Hans"
        }
        return "en"
    }

    static var locale: Locale {
        switch code() {
        case "ja": Locale(identifier: "ja_JP")
        case "zh-Hant": Locale(identifier: "zh_Hant_TW")
        case "zh-Hans": Locale(identifier: "zh_Hans_CN")
        case "ko": Locale(identifier: "ko_KR")
        case "sv": Locale(identifier: "sv_SE")
        case "nb": Locale(identifier: "nb_NO")
        case "da": Locale(identifier: "da_DK")
        case "fi": Locale(identifier: "fi_FI")
        case "is": Locale(identifier: "is_IS")
        default: Locale(identifier: "en_US")
        }
    }

    static func apply() {
        LanguageBundle.install()
        let c = code()
        LanguageBundle.override = Bundle.main.path(forResource: c, ofType: "lproj").flatMap(Bundle.init(path:))

        let defaults = UserDefaults.standard
        let testing = defaults.bool(forKey: "SpiderUITest") && !defaults.bool(forKey: "SpiderPhrase")
        Phrase.chinese = c.hasPrefix("zh") ? c : nil
        PhraseHook.on = (c == "ja" || c.hasPrefix("zh")) && Bundle.main.bundleURL.pathExtension != "appex" && !testing && !defaults.bool(forKey: "SpiderPhraseOff")
        Phrase.off = testing
    }
}

enum PhraseHook {
    nonisolated(unsafe) static var on = false
    private static let lock = NSLock()
    nonisolated(unsafe) private static var cache: [String: String] = [:]
    nonisolated(unsafe) private static var attributed: [NSAttributedString: NSAttributedString] = [:]

    private static func applies(_ text: String, table: String?) -> Bool {
        on && !Phrase.spoken && (table == nil || table == "Localizable") && !text.contains("%") && Phrase.applies(text)
    }

    static func shape(_ text: String, table: String?) -> String {
        guard applies(text, table: table) else { return text }
        lock.lock(); defer { lock.unlock() }
        if let kept = cache[text] { return kept }
        let kept = Phrase.keep(text)
        cache[text] = kept
        return kept
    }

    static func shape(_ source: NSAttributedString, table: String?) -> NSAttributedString {
        let text = source.string
        guard applies(text, table: table) else { return source }
        lock.lock(); defer { lock.unlock() }
        if let done = attributed[source] { return done }
        let kept = Phrase.keep(text)
        var result = source
        if kept != text {
            let out = NSMutableAttributedString(string: kept)
            let last = max(source.length - 1, 0)
            var origin = 0
            for (i, unit) in kept.utf16.enumerated() {
                let attributes = source.attributes(at: min(origin, last), effectiveRange: nil)
                if !attributes.isEmpty { out.setAttributes(attributes, range: NSRange(location: i, length: 1)) }
                if unit != 0x2060 { origin += 1 }
            }
            result = out
        }
        attributed[source] = result
        return result
    }
}

extension Bundle {

    static var localized: Bundle { LanguageBundle.override ?? .main }
}

private final class LanguageBundle: Bundle, @unchecked Sendable {
    nonisolated(unsafe) static var override: Bundle?
    nonisolated(unsafe) private static var installed = false

    static func install() {
        guard !installed else { return }
        installed = true
        object_setClass(Bundle.main, LanguageBundle.self)
    }

    override func localizedString(forKey key: String, value: String?, table tableName: String?) -> String {
        let text = Self.override?.localizedString(forKey: key, value: value, table: tableName) ?? super.localizedString(forKey: key, value: value, table: tableName)
        return PhraseHook.shape(text, table: tableName)
    }

    override func __localizedAttributedString(forKey key: String, value: String?, table tableName: String?) -> NSAttributedString {
        PhraseHook.shape(super.__localizedAttributedString(forKey: key, value: value, table: tableName), table: tableName)
    }

    @available(iOS 18.4, *)
    override func __localizedString(forKey key: String, value: String?, table tableName: String?, localizations: [String]) -> String {
        PhraseHook.shape(super.__localizedString(forKey: key, value: value, table: tableName, localizations: localizations), table: tableName)
    }
}

enum SyncKind: String, CaseIterable, Codable {
    case events, tags
}

protocol Syncable: Codable, Equatable {
    var id: UUID { get set }
    var modifiedAt: Date? { get set }
    var syncedAt: Date? { get set }

    func sameContent(as other: Self) -> Bool
}

extension Syncable {
    func sameContent(as other: Self) -> Bool {
        var a = self, b = other
        a.modifiedAt = nil; a.syncedAt = nil
        b.modifiedAt = nil; b.syncedAt = nil
        return a == b
    }
}

extension SpiderEvent: Syncable {

    func sameContent(as other: SpiderEvent) -> Bool {
        var a = self, b = other
        a.modifiedAt = nil; a.syncedAt = nil; a.calendarLink = nil
        b.modifiedAt = nil; b.syncedAt = nil; b.calendarLink = nil
        return a == b
    }
}

enum SyncClock {
    private static let lock = NSLock()
    private static var file: URL? {
        SharedStore.container?.appendingPathComponent("Library", isDirectory: true)
            .appendingPathComponent("sync-timing.txt")
    }
    private static let fmt: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        f.timeZone = .current
        return f
    }()

    static func stamp(_ d: Date) -> String { fmt.string(from: d) }

    static func note(_ line: @autoclosure () -> String) {
        #if DEBUG
        guard let file else { return }
        let text = "\(stamp(Date())) \(line())\n"
        lock.lock(); defer { lock.unlock() }
        if let h = try? FileHandle(forWritingTo: file) {
            h.seekToEndOfFile()
            h.write(Data(text.utf8))
            try? h.close()
        } else {
            try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? Data(text.utf8).write(to: file)
        }
        #endif
    }
}

enum SyncLedger {
    private static var d: UserDefaults { SharedStore.defaults }
    private static func pendingKey(_ k: SyncKind) -> String { "sync.pending.\(k.rawValue)" }
    private static func deletedKey(_ k: SyncKind) -> String { "sync.deleted.\(k.rawValue)" }
    private static let lastUidKey = "sync.lastUid"

    static var lastUid: String? {
        get { d.string(forKey: lastUidKey) }
        set { d.set(newValue, forKey: lastUidKey) }
    }

    static func pending(_ k: SyncKind) -> Set<String> { Set(d.stringArray(forKey: pendingKey(k)) ?? []) }

    static func markPending<S: Sequence>(_ ids: S, _ k: SyncKind) where S.Element == String {
        var all = pending(k)
        let before = all.count
        all.formUnion(ids)
        if all.count != before { d.set(Array(all), forKey: pendingKey(k)) }
    }

    static func clearPending(_ id: String, _ k: SyncKind) {
        var all = pending(k)
        guard all.remove(id) != nil else { return }
        d.set(Array(all), forKey: pendingKey(k))
    }

    static func clearAllPending() {
        for k in SyncKind.allCases { d.removeObject(forKey: pendingKey(k)) }
    }

    static func tombstones(_ k: SyncKind) -> [String: Double] {
        d.dictionary(forKey: deletedKey(k)) as? [String: Double] ?? [:]
    }

    static func setTombstones(_ value: [String: Double], _ k: SyncKind) {
        d.set(value, forKey: deletedKey(k))
    }

    static func removeTombstone(_ id: String, _ k: SyncKind) {
        var all = tombstones(k)
        guard all.removeValue(forKey: id) != nil else { return }
        setTombstones(all, k)
    }

    static func clearAllTombstones() {
        for k in SyncKind.allCases { d.removeObject(forKey: deletedKey(k)) }
    }

    static func noteLocal(_ k: SyncKind, changed: [String], removed: [String], at date: Date) {
        guard !changed.isEmpty || !removed.isEmpty else { return }
        var dead = tombstones(k)
        for id in changed { dead.removeValue(forKey: id) }
        for id in removed { dead[id] = date.timeIntervalSinceReferenceDate }

        if dead.count > 1000 {
            dead = Dictionary(uniqueKeysWithValues: dead.sorted { $0.value > $1.value }.prefix(1000).map { ($0.key, $0.value) })
        }
        setTombstones(dead, k)
        markPending(changed + removed, k)
    }
}

enum SyncMerge {
    struct Remote<T: Syncable> {
        let id: String
        let modified: Date
        let deleted: Bool
        let item: T?
    }

    static let zero = Date(timeIntervalSinceReferenceDate: 0)

    static func decode<T: Syncable>(_ dict: [String: Any]) -> Remote<T>? {
        guard let id = dict["id"] as? String, let t = (dict["modified"] as? NSNumber)?.doubleValue else { return nil }
        let modified = Date(timeIntervalSinceReferenceDate: t)
        if dict["deleted"] as? Bool == true {
            return Remote(id: id, modified: modified, deleted: true, item: nil)
        }
        guard let json = dict["json"] as? String, let data = json.data(using: .utf8),
              let item = try? JSONDecoder().decode(T.self, from: data), item.id.uuidString == id else { return nil }
        return Remote(id: id, modified: modified, deleted: false, item: item)
    }

    enum Losers {

        case newerWins

        case leaveForApp
    }

    static func apply<T: Syncable>(_ remote: [Remote<T>], to local: [T], kind: SyncKind, full: Bool, losers: Losers) -> [T]? {
        var byId = Dictionary(local.map { ($0.id.uuidString, $0) }, uniquingKeysWith: { a, _ in a })
        let pending = SyncLedger.pending(kind)
        let dead = SyncLedger.tombstones(kind)
        var added: [T] = []
        var changed = false
        for r in remote {

            if losers == .leaveForApp, pending.contains(r.id) || dead[r.id] != nil { continue }

            if let t = dead[r.id] {
                guard r.modified > Date(timeIntervalSinceReferenceDate: t) else { continue }
                SyncLedger.removeTombstone(r.id, kind)
                SyncLedger.clearPending(r.id, kind)
            }
            let mine = byId[r.id]
            if r.deleted {

                guard let mine, (mine.modifiedAt ?? .distantPast) <= r.modified else { continue }
                SharedStore.noteDeadLink((mine as? SpiderEvent)?.calendarLink, at: r.modified)
                byId[r.id] = nil
                SyncLedger.clearPending(r.id, kind)
                changed = true
                continue
            }
            guard var item = r.item else { continue }
            item.syncedAt = r.modified
            if let mine {

                let m = mine.modifiedAt ?? .distantPast
                let waiting = pending.contains(r.id)
                let localWins = waiting ? m >= r.modified : m > r.modified
                if localWins {

                    if mine.syncedAt != r.modified {
                        var keep = mine
                        keep.syncedAt = r.modified
                        byId[r.id] = keep
                        changed = true
                    }
                    continue
                }
                SyncLedger.clearPending(r.id, kind)
                if mine == item { continue }

                byId[r.id] = item
            } else {
                byId[r.id] = item
                added.append(item)
            }
            changed = true
        }
        if full {

            let alive = Set(remote.map(\.id))
            for (id, item) in byId where item.syncedAt != nil && !alive.contains(id) {
                if losers == .leaveForApp, pending.contains(id) { continue }
                SharedStore.noteDeadLink((item as? SpiderEvent)?.calendarLink)
                byId[id] = nil
                SyncLedger.clearPending(id, kind)
                changed = true
            }
        }
        guard changed else { return nil }

        return local.compactMap { byId[$0.id.uuidString] } + added.compactMap { byId[$0.id.uuidString] }
    }
}

enum CloudPeek {

    private struct Creds: Codable {
        var uid: String
        var refresh: String
        var apiKey: String
        var project: String
        var idToken: String?
        var until: Date?
    }

    private static var file: URL? {
        SharedStore.container?.appendingPathComponent("peek.json")
    }

    private static func load() -> Creds? {
        guard let file, let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(Creds.self, from: data)
    }

    private static func save(_ c: Creds) {
        guard let file else { return }

        try? JSONEncoder().encode(c).write(to: file, options: [.atomic, .completeFileProtectionUnlessOpen])
    }

    static func remember(uid: String?, refresh: String?, apiKey: String?, project: String?) {
        guard let uid, let refresh, let apiKey, let project else {
            if let file { try? FileManager.default.removeItem(at: file) }
            return
        }
        if let old = load(), old.uid == uid, old.refresh == refresh { return }
        save(Creds(uid: uid, refresh: refresh, apiKey: apiKey, project: project))
    }

    static var canRead: Bool { load() != nil }

    private static func idToken() async -> String? {
        guard var creds = load() else { return nil }
        if let token = creds.idToken, let until = creds.until, until > Date().addingTimeInterval(60) { return token }
        guard var c = URLComponents(string: "https://securetoken.googleapis.com/v1/token") else { return nil }
        c.queryItems = [URLQueryItem(name: "key", value: creds.apiKey)]
        guard let url = c.url else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = "grant_type=refresh_token&refresh_token=\(creds.refresh)".data(using: .utf8)
        req.timeoutInterval = 2.5
        guard let (data, res) = try? await URLSession.shared.data(for: req),
              (res as? HTTPURLResponse)?.statusCode == 200,
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let token = obj["id_token"] as? String else { return nil }
        creds.idToken = token
        creds.until = Date().addingTimeInterval(Double(obj["expires_in"] as? String ?? "3600") ?? 3600)

        if let fresh = obj["refresh_token"] as? String { creds.refresh = fresh }
        save(creds)
        return token
    }

    @discardableResult
    static func pullEvents() async -> Bool {
        guard let token = await idToken(), let creds = load() else { return false }
        var docs: [[String: Any]] = []
        var pageToken: String?
        repeat {
            guard var c = URLComponents(string: "https://firestore.googleapis.com/v1/projects/\(creds.project)/databases/(default)/documents/users/\(creds.uid)/events") else { return false }
            c.queryItems = [URLQueryItem(name: "pageSize", value: "300")] + (pageToken.map { [URLQueryItem(name: "pageToken", value: $0)] } ?? [])
            guard let url = c.url else { return false }
            var req = URLRequest(url: url)
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            req.timeoutInterval = 2.5

            guard let (data, res) = try? await URLSession.shared.data(for: req),
                  (res as? HTTPURLResponse)?.statusCode == 200,
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return false }
            docs += (obj["documents"] as? [[String: Any]] ?? []).compactMap { plain($0["fields"] as? [String: Any]) }
            pageToken = obj["nextPageToken"] as? String
        } while pageToken != nil
        let remote: [SyncMerge.Remote<SpiderEvent>] = docs.compactMap { SyncMerge.decode($0) }
        guard let merged = SyncMerge.apply(remote, to: SharedStore.loadEvents(), kind: .events, full: true, losers: .leaveForApp) else { return false }
        SharedStore.saveEvents(merged)
        return true
    }

    private static func plain(_ fields: [String: Any]?) -> [String: Any]? {
        guard let fields else { return nil }
        var out: [String: Any] = [:]
        for (k, v) in fields {
            guard let v = v as? [String: Any] else { continue }
            if let s = v["stringValue"] as? String { out[k] = s }
            else if let b = v["booleanValue"] as? Bool { out[k] = b }
            else if let d = v["doubleValue"] as? Double { out[k] = NSNumber(value: d) }
            else if let i = v["integerValue"] as? String, let n = Double(i) { out[k] = NSNumber(value: n) }
        }
        return out
    }

    static func withTimeout(seconds: Double, _ work: @escaping @Sendable () async -> Void) async {
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await work() }
            group.addTask { try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000)) }
            await group.next()
            group.cancelAll()
        }
    }
}

enum PlusEntitlement {
    static let monthlyID = "com.artemis.spider.plus.monthly"
    static let yearlyID = "com.artemis.spider.plus.yearly"
    static let lifetimeID = "com.artemis.spider.plus.lifetime"
    static let allIDs = [monthlyID, yearlyID, lifetimeID]

    struct Found {
        let productID: String
        let isLifetime: Bool

        let expiry: Date?

        var isTrial = false

        var willAutoRenew = false

        var until: Date? { PlusRule.until(expiry: expiry, willAutoRenew: willAutoRenew, now: Date()) }
    }

    static func current() async -> Found? {
        var found: Found?
        for await result in Transaction.currentEntitlements {
            guard case .verified(let txn) = result, allIDs.contains(txn.productID), txn.revocationDate == nil else { continue }
            if txn.productID == lifetimeID {
                found = Found(productID: txn.productID, isLifetime: true, expiry: nil)
            } else if found?.isLifetime != true {
                let trial: Bool
                if #available(iOS 17.2, *) {
                    trial = txn.offer?.type == .introductory && txn.offer?.paymentMode == .freeTrial
                } else {

                    let mode = (txn.offerPaymentModeStringRepresentation ?? "").uppercased().replacingOccurrences(of: "_", with: "")
                    trial = txn.offerType == .introductory && mode == "FREETRIAL"
                }
                var renew = false
                if let status = await txn.subscriptionStatus, case .verified(let info) = status.renewalInfo { renew = info.willAutoRenew }
                found = Found(productID: txn.productID, isLifetime: false, expiry: txn.expirationDate, isTrial: trial, willAutoRenew: renew)
            }
        }
        return found
    }

    static func revoked(_ productID: String) async -> Bool {
        guard let result = await Transaction.latest(for: productID), case .verified(let txn) = result else { return false }
        return txn.revocationDate != nil
    }

    static func refreshFromWidget() async {
        guard !SharedStore.plusOverridden, let found = await current() else { return }

        if SharedStore.plusViaRemote, SharedStore.storedPlus {
            guard let stored = SharedStore.plusUntil, let mine = found.until, mine >= stored else { return }
        }
        SharedStore.plusViaRemote = false
        SharedStore.plusEffective = true
        SharedStore.plusUntil = found.until
    }
}

struct PlusRemoteEntry: Codable, Equatable {

    let platform: String
    let purchased: Bool

    let until: Date?
    let productID: String?
}

enum PlusRule {

    static let renewalAllowance: TimeInterval = 86_400

    static func until(expiry: Date?, willAutoRenew: Bool, now: Date) -> Date? {
        guard let expiry else { return nil }
        let end = willAutoRenew ? expiry.addingTimeInterval(renewalAllowance) : expiry
        return max(end, now.addingTimeInterval(3600))
    }

    static func keepWhenMissing(storedPlus: Bool, storedUntil: Date?, overridden: Bool, revoked: Bool, now: Date) -> Bool {
        guard storedPlus, !overridden, !revoked, let until = storedUntil else { return false }
        return until > now
    }

    static let remoteGrace: TimeInterval = 86_400

    struct RemoteGrant: Equatable {

        let until: Date?
    }

    static func remote(_ entries: [PlusRemoteEntry], ownPlatform: String, ownExpiry: Date?, now: Date) -> RemoteGrant? {
        var end: Date?
        for e in entries where e.purchased {
            guard let until = e.until else { return RemoteGrant(until: nil) }
            if e.platform == ownPlatform, let ownExpiry, abs(until.timeIntervalSince(ownExpiry)) < 2 { continue }
            let last = until.addingTimeInterval(e.platform == "web" ? 0 : remoteGrace)
            if last > now, end.map({ last > $0 }) ?? true { end = last }
        }
        return end.map { RemoteGrant(until: $0) }
    }
}

enum CalendarWriterName {
    static let title = "TimeSpinner"
}

enum PhotoPattern {
    static let name = "pat_photo"
    nonisolated(unsafe) private static var cache: [String: UIImage] = [:]

    private static func url(_ file: String) -> URL? { SharedStore.container?.appendingPathComponent("patterns/\(file)") }

    static var exists: Bool { url("photo_sq.jpg").map { FileManager.default.fileExists(atPath: $0.path) } ?? false }

    static var averageColor: Color? {
        guard let v = SharedStore.defaults.array(forKey: SharedStore.Key.photoRGB) as? [Double], v.count == 3 else { return nil }
        return Color(red: v[0] / 255, green: v[1] / 255, blue: v[2] / 255)
    }

    static var isDark: Bool { SharedStore.defaults.bool(forKey: SharedStore.Key.photoDark) }

    static func image(square: Bool) -> UIImage? {
        let rev = SharedStore.defaults.integer(forKey: SharedStore.Key.photoRevision)
        let file = square ? "photo_sq.jpg" : "photo_full.jpg"
        let key = "\(file)#\(rev)"
        if let hit = cache[key] { return hit }
        guard let path = url(file)?.path, let img = UIImage(contentsOfFile: path) else { return nil }
        cache = cache.filter { $0.key.hasSuffix("#\(rev)") }
        cache[key] = img
        return img
    }

    static func save(_ data: Data) -> Bool {
        guard let src = UIImage(data: data), let dir = SharedStore.container?.appendingPathComponent("patterns") else { return false }

        func render(_ size: CGSize, crop: CGRect? = nil) -> UIImage {
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            return UIGraphicsImageRenderer(size: size, format: format).image { _ in
                if let crop {

                    let k = size.width / crop.width
                    src.draw(in: CGRect(x: -crop.minX * k, y: -crop.minY * k, width: src.size.width * k, height: src.size.height * k))
                } else {
                    src.draw(in: CGRect(origin: .zero, size: size))
                }
            }
        }
        let w = src.size.width, h = src.size.height
        guard w > 0, h > 0 else { return false }
        let long = max(w, h)
        let k = min(1, 2796 / long)
        let full = render(CGSize(width: (w * k).rounded(), height: (h * k).rounded()))
        let side = min(w, h)
        let crop = CGRect(x: (w - side) / 2, y: (h - side) / 2, width: side, height: side)
        let sq = render(CGSize(width: 1024, height: 1024), crop: crop)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for (img, file) in [(full, "photo_full.jpg"), (sq, "photo_sq.jpg")] {
            guard let data = img.jpegData(compressionQuality: 0.9), let u = url(file), (try? data.write(to: u, options: .atomic)) != nil else { return false }
        }

        let tiny = render(CGSize(width: 32, height: 32), crop: crop)
        guard let cg = tiny.cgImage, let ctx = CGContext(data: nil, width: 32, height: 32, bitsPerComponent: 8, bytesPerRow: 32 * 4,
                                                          space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: 32, height: 32))
        guard let buf = ctx.data?.assumingMemoryBound(to: UInt8.self) else { return false }
        var sum = [0.0, 0.0, 0.0]
        for i in 0..<(32 * 32) { for c in 0..<3 { sum[c] += Double(buf[i * 4 + c]) } }
        let rgb = sum.map { $0 / Double(32 * 32) }
        func lin(_ c: Double) -> Double { let v = c / 255; return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        let y = 0.2126 * lin(rgb[0]) + 0.7152 * lin(rgb[1]) + 0.0722 * lin(rgb[2])
        SharedStore.defaults.set(rgb, forKey: SharedStore.Key.photoRGB)
        SharedStore.defaults.set(1.05 / (y + 0.05) > (y + 0.05) / 0.05, forKey: SharedStore.Key.photoDark)
        SharedStore.defaults.set(SharedStore.defaults.integer(forKey: SharedStore.Key.photoRevision) + 1, forKey: SharedStore.Key.photoRevision)
        cache = [:]
        return true
    }
}

enum Phrase {
    private static let closers = Set("、。，．！？：；）」』】〕》〉・ー〜…‥々ぁぃぅぇぉっゃゅょァィゥェォッャュョ,.!?:;)]}")
    private static let openers = Set("（「『【〔《〈([{")
    private static let stops = Set("、。，．！？：；")

    private static let marks = Set("、。，．！？：；）」』】〕》〉・,.!?:;)]}")
    private static func kana(_ c: Character) -> Bool { c.unicodeScalars.first.map { (0x3040...0x309F).contains($0.value) } ?? false }
    private static func cjk(_ c: Character) -> Bool {
        guard let u = c.unicodeScalars.first?.value else { return false }
        return (0x3040...0x30FF).contains(u) || (0x4E00...0x9FFF).contains(u) || (0x3400...0x4DBF).contains(u) || u == 0x3005
    }

    private static func kata(_ c: Character) -> Bool { c != "・" && (c.unicodeScalars.first.map { (0x30A0...0x30FF).contains($0.value) } ?? false) }

    private static let particles = Set("にはがをのでともへやか")

    private static let independents = ["でき", "いつ", "そろ", "なり", "なる", "なっ", "なれ", "あり", "ある", "あっ", "ずれ", "その", "この", "あの", "どの", "それ", "これ", "あれ", "どれ",
                                       "ここ", "そこ", "どこ", "すべて", "すぐ", "また", "まだ", "もう", "おすすめ", "まとめ", "わか", "つけ", "つな", "はじ", "くださ", "もど", "いずれ"]
    private static let afterParticles: Set<String> = ["は", "が", "を", "に", "へ", "と", "も", "の", "や", "か", "で", "て", "から", "まで", "より", "には", "では", "とは", "にも", "でも", "へは", "とも"]
    private static func kanji(_ c: Character) -> Bool {
        guard let u = c.unicodeScalars.first?.value else { return false }
        return (0x4E00...0x9FFF).contains(u) || (0x3400...0x4DBF).contains(u) || u == 0x3005
    }
    private static func latin(_ c: Character) -> Bool { (c.unicodeScalars.first?.value ?? 0x3000) < 0x250 && (c.isLetter || c.isNumber) }

    nonisolated(unsafe) static var chinese: String?

    static func applies(_ text: String) -> Bool { text.contains { kana($0) || kata($0) } || (chinese != nil && text.contains { kanji($0) }) }

    static let zhWords: [String] = [
        "小组件", "指针", "方格", "时间", "办理", "订阅", "买断", "无需", "长按", "轻点", "读取", "写入", "时段", "时长", "天数", "重试", "重置", "稍后",
        "解锁", "账号", "加载", "评分", "主屏", "云端", "顶部", "内侧", "对齐", "横幅", "全屏", "滑动", "拖放", "叠加", "层叠", "竖向", "联动", "自选",
        "顺延", "倒计时", "一次性", "上个月", "前一天", "指定日期", "工作日", "每个", "第一", "第几", "免责", "真题", "运营者", "浅色", "天蓝色", "海蓝色",
        "柠檬黄", "奶油色", "薰衣草", "白纸", "牛皮纸", "木纹", "拉丝", "哑光", "小工具", "指針", "時間", "辦理", "訂閱", "買斷", "無需", "長按", "取用",
        "時長", "恢復", "載入", "主畫面", "平板電腦", "中點", "分開", "層疊", "疊加", "上個月", "第幾", "視為", "變快", "放得下", "天藍色", "海藍色", "橄欖色",
        "木紋", "霧面", "錶盤", "其余", "其餘", "下个月", "下個月", "简称", "簡稱",

        "之后", "之後", "免费", "免費", "需要", "使用", "圓盤", "檢視", "捲動", "接下來", "登出", "自訂", "同步", "即可", "移到", "橫向", "水藍色", "青綠色",
        "細線", "看起來", "拖到", "拿起", "放到", "不會", "填滿", "更多", "最多", "過多", "加上", "所在"]

    private static let zhTail = Set("的了吗嗎呢吧啊着著过過们們")

    private static func chineseSegments(_ text: String, _ tokens: [String]) -> [String] {
        let chars = Array(text)
        var inside = Set<Int>()
        for word in zhWords {
            let w = Array(word)
            guard w.count > 1, chars.count >= w.count else { continue }
            for at in 0...(chars.count - w.count) where chars[at..<(at + w.count)].elementsEqual(w) {
                for k in (at + 1)..<(at + w.count) { inside.insert(k) }
            }
        }
        var out: [String] = []
        var pos = 0
        var prev: String?
        for t in tokens {
            guard let first = t.first else { continue }
            var glue = false
            if !out.isEmpty, let p = prev, let last = p.last {
                if inside.contains(pos) { glue = true }
                else if t.allSatisfy({ $0 == " " || $0 == "\u{3000}" }) { glue = true }
                else if p.allSatisfy({ $0 == " " || $0 == "\u{3000}" }) { glue = false }
                else if closers.contains(first) || first == "\u{201D}" || first == "\u{2019}" { glue = true }
                else if openers.contains(last) || last == "\u{201C}" || last == "\u{2018}" { glue = true }
                else if t.count == 1, zhTail.contains(first) { glue = true }
                else if last.isNumber, cjk(first) { glue = true }
                else if latin(last), latin(first) { glue = true }
            }
            if glue { out[out.count - 1] += t } else { out.append(t) }
            pos += t.count
            prev = t
        }
        return out
    }

    static func segments(_ text: String) -> [String] {

        var source = text
        if chinese == "zh-Hant", let simple = text.applyingTransform(StringTransform("Hant-Hans"), reverse: false), simple.count == text.count { source = simple }
        var tokens: [String] = []
        var at = source.startIndex
        tokenizerLock.lock()
        tokenizer.string = source
        tokenizer.setLanguage(chinese != nil ? .simplifiedChinese : .japanese)
        tokenizer.enumerateTokens(in: source.startIndex..<source.endIndex) { range, _ in

            let lower = max(at, range.lowerBound)
            guard lower < range.upperBound else { return true }
            for c in source[at..<lower] { tokens.append(String(c)) }
            tokens.append(String(source[lower..<range.upperBound]))
            at = range.upperBound
            return true
        }
        tokenizerLock.unlock()
        for c in source[at...] { tokens.append(String(c)) }
        if chinese != nil {
            let chars = Array(text)
            var start = 0
            let original = tokens.map { token -> String in
                let piece = String(chars[start..<(start + token.count)])
                start += token.count
                return piece
            }
            return chineseSegments(text, original)
        }
        var out: [String] = []
        for (i, t) in tokens.enumerated() {
            guard let first = t.first else { continue }
            let prev = i > 0 ? tokens[i - 1] : nil
            let blank = t.allSatisfy { $0 == " " || $0 == "\u{3000}" }
            let prevBlank = prev.map { $0.allSatisfy { $0 == " " || $0 == "\u{3000}" } } ?? false
            let next = i + 1 < tokens.count ? tokens[i + 1] : nil

            let second = t.dropFirst().first
            let prefix = ((t == "お" || t == "ご") && (next?.first.map(kanji) ?? false)) || (t.count >= 2 && (first == "お" || first == "ご") && (second.map(kanji) ?? false))

            let afterStop = prev?.last.map { stops.contains($0) || $0 == "・" } ?? false

            let independent = kana(first) && (prev.map { afterParticles.contains($0) } ?? false) && independents.contains { t.hasPrefix($0) } && !((prev == "で" || prev == "の") && first == "あ")
            let attaches = (kana(first) && !prefix && !afterStop && !independent) || closers.contains(first)
            var glue = false
            if out.isEmpty || prev == nil { glue = false }
            else if blank { glue = true }
            else if prevBlank { glue = kana(first) && t.count <= 2 }
            else if attaches { glue = true }
            else if let last = prev?.last, openers.contains(last) { glue = true }
            else if let last = prev?.last, last.isNumber, cjk(first) { glue = true }

            else if prev == "お" || prev == "ご", kanji(first) { glue = true }

            else if let last = prev?.last, kanji(last) || kata(last) || latin(last), kanji(first) || kata(first) { glue = true }

            else if t.count == 1, cjk(first), !kana(first), let seg = out.last, seg.count >= 2, seg[seg.index(seg.endIndex, offsetBy: -2)].isNumber, let tail = seg.last, cjk(tail) { glue = true }

            else if let last = prev?.last, kata(last), kata(first) { glue = true }

            else if let p = prev, p.count == 2, let p0 = p.first, let p1 = p.last, cjk(p0), !kana(p0), kana(p1), !particles.contains(p1), cjk(first), !kana(first) { glue = true }
            else if let last = prev?.last, latin(last), latin(first) { glue = true }
            if glue { out[out.count - 1] += t } else { out.append(t) }
        }
        return out
    }

    private static let tokenizerLock = NSLock()
    nonisolated(unsafe) private static let tokenizer = NLTokenizer(unit: .word)

    nonisolated(unsafe) static var off = false

    static var spoken: Bool { UIAccessibility.isVoiceOverRunning }

    static func keep(_ text: String) -> String {
        guard !off, !spoken, applies(text) else { return text }
        if text.contains("\n") {
            return text.split(separator: "\n", omittingEmptySubsequences: false).map { keep(String($0)) }.joined(separator: "\n")
        }
        var result = ""
        for segment in segments(text) {

            var body = Substring(segment)
            var tail = ""
            while let last = body.last, last == " " { tail.append(last); body = body.dropLast() }
            let chars = Array(body)
            for (i, c) in chars.enumerated() {
                result.append(c == " " ? "\u{00A0}" : c)

                if i + 1 < chars.count, c != " ", chars[i + 1] != " ", cjk(c) || cjk(chars[i + 1]), !marks.contains(chars[i + 1]), !openers.contains(c) { result.append("\u{2060}") }
            }
            result += tail
        }
        return result
    }
}
