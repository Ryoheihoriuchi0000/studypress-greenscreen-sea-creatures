import Foundation

enum Scale: String, CaseIterable, Identifiable, Codable {
    case year, month, week, day

    var id: String { rawValue }

    var component: Calendar.Component {
        switch self {
        case .year: .year
        case .month: .month
        case .week: .weekOfYear
        case .day: .day
        }
    }

    var viewName: LocalizedStringResource {
        switch self {
        case .year: "Year View"
        case .month: "Month View"
        case .week: "Week View"
        case .day: "Day View"
        }
    }

    var next: Scale { step(1) }

    var previous: Scale { step(-1) }

    private func step(_ d: Int) -> Scale {
        let order: [Scale] = [.year, .month, .week, .day]
        let shown = SharedStore.visibleScales
        var i = order.firstIndex(of: self) ?? 0
        for _ in 0..<order.count {
            i = (i + d + order.count) % order.count
            if shown.contains(order[i]) { return order[i] }
        }
        return self
    }

    var finer: Scale? {
        switch self {
        case .year: .month
        case .month: .week
        case .week: .day
        case .day: nil
        }
    }

    var label: String {
        switch self {
        case .year: String(localized: "Year", bundle: .localized)
        case .month: String(localized: "Month", bundle: .localized)
        case .week: String(localized: "Week", bundle: .localized)
        case .day: String(localized: "Day", bundle: .localized)
        }
    }
}

extension Calendar {

    func scaleInterval(_ s: Scale, for d: Date) -> DateInterval? {
        guard s == .week else { return dateInterval(of: s.component, for: d) }
        var c = self
        c.firstWeekday = SharedStore.yearGridMonday ? 2 : 1
        return c.dateInterval(of: .weekOfYear, for: d)
    }

    static var spider: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.locale = Localizer.locale
        c.timeZone = .current
        c.firstWeekday = Calendar.current.firstWeekday
        return c
    }
}

enum Fmt {
    private static var cache: [String: DateFormatter] = [:]

    static func string(_ date: Date, _ template: String) -> String {
        let key = template + Localizer.locale.identifier
        let f: DateFormatter
        if let c = cache[key] {
            f = c
        } else {
            f = DateFormatter()
            f.calendar = .spider
            f.locale = Localizer.locale
            f.setLocalizedDateFormatFromTemplate(template)
            cache[key] = f
        }
        return f.string(from: date)
    }

    static func markedRuns(_ date: Date, _ template: String, scale: Scale) -> [(text: String, mark: Bool)] {
        let pattern = DateFormatter.dateFormat(fromTemplate: template, options: 0, locale: Localizer.locale) ?? template
        let target: Character = scale == .year ? "y" : scale == .month ? "M" : "d"
        let f = DateFormatter()
        f.calendar = .spider
        f.locale = Localizer.locale
        var runs: [(String, Bool)] = []
        let chars = Array(pattern)
        var i = 0
        while i < chars.count {
            let ch = chars[i]
            if ch == "'" {

                var j = i + 1, lit = ""
                while j < chars.count {
                    if chars[j] == "'" { if j + 1 < chars.count && chars[j + 1] == "'" { lit.append("'"); j += 2; continue }; break }
                    lit.append(chars[j]); j += 1
                }
                runs.append((i + 1 == j ? "'" : lit, false)); i = j + 1; continue
            }
            if ch.isLetter && ch.isASCII {
                var j = i
                while j < chars.count && chars[j] == ch { j += 1 }
                f.dateFormat = String(chars[i..<j])
                let v = f.string(from: date)
                if ch == target || ((scale == .day || scale == .week) && ch == "E") {
                    if ch == "y" {
                        let cut = v.index(v.endIndex, offsetBy: -min(2, v.count))
                        runs.append((String(v[..<cut]), false)); runs.append((String(v[cut...]), true))
                    } else if ch == "M" && !Localizer.wordMonths {
                        for c in v { runs.append((String(c), c.isNumber)) }
                    } else { runs.append((v, true)) }
                } else { runs.append((v, false)) }
                i = j; continue
            }
            runs.append((String(ch), false)); i += 1
        }
        return runs.filter { !$0.0.isEmpty }.map { (text: $0.0, mark: $0.1) }
    }

    static func date(_ d: Date) -> String { string(d, "yMMMd") }
    static func weekday(_ d: Date) -> String { string(d, "EEEE") }
    static func dateWeekday(_ d: Date) -> String { string(d, "yMMMdEEE") }
    static func time(_ d: Date) -> String { string(d, "jm") }
    static func year(_ d: Date) -> String { string(d, "y") }
    static func monthShort(_ d: Date) -> String { string(d, "MMM") }
    static func dayNumber(_ d: Date) -> String { string(d, "d") }

    static func dayWeekday(_ d: Date) -> String {
        Localizer.wordMonths ? string(d, "EEE d") : "\(dayNumber(d))(\(string(d, "EEE")))"
    }

    static func duration(_ seconds: TimeInterval, allDay: Bool = false) -> String {
        if allDay {
            let days = max(1, Int((seconds / 86_400).rounded()))
            return "\(days)d"
        }
        let total = Int((seconds / 60).rounded())
        let h = total / 60, m = total % 60
        if h == 0 { return "\(m)m" }
        if m == 0 { return "\(h)h" }
        return "\(h)h\(m)m"
    }

    static func statDuration(_ seconds: TimeInterval) -> String {
        let total = Int((seconds / 60).rounded())
        let h = total / 60, m = total % 60
        if h == 0 { return "\(m)m" }
        return "\(h)h" + String(format: "%02dm", m)
    }

    private static func interval(_ a: Date, _ b: Date, template: String) -> String {
        let f = DateIntervalFormatter()
        f.calendar = .spider
        f.locale = Localizer.locale
        f.dateTemplate = template
        return f.string(from: a, to: b)
    }

    private static var dash: String { Localizer.code() == "ja" ? "〜" : "–" }

    static func day(_ d: Date) -> String { string(d, "MdEEE") }

    private static func eventDay(_ d: Date, now: Date, weekday: Bool = true) -> String {
        let cal = Calendar.spider
        let far = d >= cal.date(byAdding: .year, value: 1, to: cal.startOfDay(for: now))!
        return string(d, (far ? "y" : "") + (weekday ? "MdEEE" : "Md"))
    }

    static func short(_ event: Occurrence, now: Date, weekday: Bool = true) -> String {
        let day: (Date) -> String = { eventDay($0, now: now, weekday: weekday) }
        let cal = Calendar.spider
        let last = event.end > event.start ? event.end.addingTimeInterval(-1) : event.end
        let oneDay = cal.isDate(event.start, inSameDayAs: last)
        if event.allDay {
            if !oneDay { return day(event.start) + dash + day(last) }
            return cal.isDate(event.start, inSameDayAs: now) ? String(localized: "All-day", bundle: .localized) : day(event.start)
        }
        if !oneDay { return day(event.start) + " " + time(event.start) + dash + day(last) }
        let span = "\(time(event.start))–\(time(event.end))"
        return cal.isDate(event.start, inSameDayAs: now) ? span : day(event.start) + " " + span
    }

    static func when(_ event: Occurrence, now: Date) -> String {
        let cal = Calendar.spider
        let day: (Date) -> String = { eventDay($0, now: now) }

        let lastMoment: Date = event.end > event.start ? event.end.addingTimeInterval(-1) : event.end
        if event.allDay {
            if cal.isDate(event.start, inSameDayAs: lastMoment) {
                return cal.isDate(event.start, inSameDayAs: now) ? String(localized: "All-day", bundle: .localized) : day(event.start)
            }
            return day(event.start) + dash + day(lastMoment)
        }
        let length = statDuration(event.end.timeIntervalSince(event.start))
        if cal.isDate(event.start, inSameDayAs: now) && cal.isDate(event.start, inSameDayAs: lastMoment) {

            return "\(time(event.start))–\(time(event.end)) · \(length)"
        }
        return "\(day(event.start)) \(time(event.start)) · \(length)"
    }

    static func whenParts(_ event: Occurrence, now: Date) -> (when: String, length: String?) {
        let cal = Calendar.spider
        let lastMoment: Date = event.end > event.start ? event.end.addingTimeInterval(-1) : event.end
        if event.allDay { return (when(event, now: now), nil) }
        let length = statDuration(event.end.timeIntervalSince(event.start))
        if cal.isDate(event.start, inSameDayAs: now) && cal.isDate(event.start, inSameDayAs: lastMoment) {
            return ("\(time(event.start))–\(time(event.end))", length)
        }
        return ("\(eventDay(event.start, now: now)) \(time(event.start))", length)
    }

    static func countdown(_ oc: Occurrence, now: Date) -> String? {
        guard oc.event.countdown == true else { return nil }
        return countdown(to: oc.start, now: now)
    }

    static func countdownRuns(_ text: String) -> [(text: String, number: Bool)] {
        var out: [(text: String, number: Bool)] = []
        for ch in text {
            let n = ch.isNumber
            if let last = out.last, last.number == n { out[out.count - 1].text.append(ch) } else { out.append((String(ch), n)) }
        }
        return out
    }

    static func countdown(to start: Date, now: Date) -> String? {
        let left = start.timeIntervalSince(now)
        guard left > 0 else { return nil }
        if left < 3600 {
            let m = max(1, Int((left / 60).rounded(.up)))
            return String(localized: "in \(m) min", bundle: .localized)
        }
        if left < 86_400 {
            return String(localized: "in \(Int(left / 3600)) hr", bundle: .localized)
        }
        let cal = Calendar.spider
        let d = max(1, cal.dateComponents([.day], from: cal.startOfDay(for: now), to: cal.startOfDay(for: start)).day ?? 1)
        return String(localized: "in \(d) days", bundle: .localized)
    }

    static func span(_ start: Date, _ end: Date, allDay: Bool, scale: Scale) -> String {
        let cal = Calendar.spider
        if allDay {
            let last = end > start ? end.addingTimeInterval(-1) : end
            let text = cal.isDate(start, inSameDayAs: last) ? day(start) : day(start) + dash + day(last)
            return "\(text) · \(duration(end.timeIntervalSince(start), allDay: true))"
        }
        let length = statDuration(end.timeIntervalSince(start))
        if scale == .day { return "\(time(start))–\(time(end)) · \(length)" }
        let last = end > start ? end.addingTimeInterval(-1) : end
        let tail = cal.isDate(start, inSameDayAs: last) ? time(end) : day(end) + " " + time(end)
        return "\(day(start)) \(time(start))–\(tail) · \(length)"
    }
}
