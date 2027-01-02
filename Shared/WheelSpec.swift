import SwiftUI

enum G {
    static let base: CGFloat = 393
    static let center: CGFloat = base / 2
    static let hub: CGFloat = 54
    static let platter: CGFloat = 176

    static let yearMonthLabel: CGFloat = 52
    static let yearCalInner: CGFloat = 72
    static let yearCalOuter: CGFloat = 172

    static let monthOuter: CGFloat = 152
    static let monthDayLabel: CGFloat = 163
    static let monthTodayOuter: CGFloat = 175

    static let dayOuter: CGFloat = 155

    static let dayHourLabel: CGFloat = 166
    static let pieHole: CGFloat = 62
    static let pieOuter: CGFloat = 150
}

struct WheelLabel {
    let angle: Double
    let radius: CGFloat
    let text: String
    let emphasized: Bool
    let today: Bool
    let weekend: Bool
    let small: Bool

    var dy: CGFloat = 0

    var along = false

    var runs: [(text: String, mark: Bool)]? = nil
}

struct YearCell {
    let a0: Double
    let a1: Double
    let r0: CGFloat
    let r1: CGFloat
    let day: Int
    let monthIndex: Int
    let sunday: Bool
    let today: Bool
    let past: Bool

    var colors: [Color] = []

    var next = false
}

struct WheelItem: Identifiable {
    let id: String
    let occurrence: Occurrence
    let a0: Double
    let a1: Double
    let color: Color
    var lane = 0
    var lanes = 1

    var span = 1

    var title: String { occurrence.title }
}

struct AngleWarp: Equatable {
    let f0: Double
    let f1: Double
    static let factor = 3.0
    private var length: Double { f1 - f0 }

    private var squeeze: Double { (360 - Self.factor * length) / (360 - length) }

    func forward(_ a: Double) -> Double {
        let c = squeeze
        if a <= f0 { return a * c }
        if a <= f1 { return f0 * c + (a - f0) * Self.factor }
        return f0 * c + Self.factor * length + (a - f1) * c
    }

    func inverse(_ w: Double) -> Double {
        let c = squeeze
        let w0 = f0 * c, w1 = w0 + Self.factor * length
        if w <= w0 { return w / c }
        if w <= w1 { return f0 + (w - w0) / Self.factor }
        return f1 + (w - w1) / c
    }
}

struct WheelSpec {
    let scale: Scale
    let interval: DateInterval
    var now: Date
    let items: [WheelItem]
    let labels: [WheelLabel]
    let yearCells: [YearCell]

    let spokes: [Double]

    let todaySlot: (Double, Double)?

    var pastUntil: Double
    var nowAngle: Double?
    var centerBig: String
    var centerSmall: String

    let unitStarts: [Date]

    let yearColumns: Int
    let yearOffset: Int

    var grid = false

    var warp: AngleWarp?

    var halfCenter: Double = 0

    var hub: CGFloat = 12
    var hole: CGFloat = 16

    var rollFrom: Date?
    var rollUntil: Double?

    var rollCell: (column: Int, row: Int)?

    static func rolledThrough(scale: Scale, now: Date, rolling: Bool, rollTo: Int, grid: Bool) -> Date? {
        guard rolling else { return nil }
        let interval = Calendar.spider.scaleInterval(scale, for: now)!
        guard let from = rollStart(scale: scale, interval: interval, now: now, rollTo: rollTo) else { return nil }
        return shift(from, by: 1, scale: scale, interval: interval, grid: scale == .year && grid)
    }

    static func rollStart(scale: Scale, interval: DateInterval, now: Date, rollTo: Int) -> Date? {
        let cal = Calendar.spider
        let natural = scale == .day ? now : cal.startOfDay(for: now)
        guard rollTo > 0 else { return natural }
        let component: Calendar.Component = switch scale { case .year: .month; case .month: .day; case .week: .day; case .day: .hour }
        let chosen = cal.date(byAdding: component, value: rollTo, to: interval.start)!
        return chosen <= natural ? chosen : nil
    }

    static func shift(_ d: Date, by step: Int, scale: Scale, interval: DateInterval, grid: Bool) -> Date {
        let cal = Calendar.spider
        switch scale {
        case .day:
            return cal.date(byAdding: .day, value: step, to: d)!
        case .week:
            return cal.date(byAdding: .day, value: 7 * step, to: d)!
        case .year:

            return grid ? cal.date(byAdding: .day, value: 364 * step, to: d)! : cal.date(byAdding: .year, value: step, to: d)!
        case .month:

            let from = step > 0 ? interval.start : interval.end
            let to = step > 0 ? interval.end : interval.start
            let day = cal.startOfDay(for: d)
            let days = cal.dateComponents([.day], from: from, to: day).day!
            return cal.date(byAdding: .day, value: days, to: to)!.addingTimeInterval(d.timeIntervalSince(day))
        }
    }

    func toNext(_ d: Date) -> Date { Self.shift(d, by: 1, scale: scale, interval: interval, grid: grid) }
    func toCurrent(_ d: Date) -> Date { Self.shift(d, by: -1, scale: scale, interval: interval, grid: grid) }

    private var yearWraps: Bool { scale == .year && grid && yearColumns == 52 }

    var yearTurn: Double {
        guard scale == .year, grid else { return 0 }
        return Double(yearOffset + (yearWraps ? yearExtra : 0)) / 7 / Double(yearColumns) * 360
    }

    private var yearExtra: Int { Calendar.spider.dateComponents([.day], from: interval.start, to: interval.end).day! - 364 }

    var editRange: DateInterval {
        guard let from = rollFrom else { return interval }
        return DateInterval(start: from, end: toNext(from))
    }

    func angle(_ date: Date) -> Double {

        if rollFrom != nil, date >= interval.end {
            let d = toCurrent(date)
            return d >= interval.end ? 360 : rawAngle(d)
        }
        return rawAngle(date)
    }

    private func rawAngle(_ date: Date) -> Double {
        let a = plainAngle(date)
        return warp?.forward(a) ?? a
    }

    private func plainAngle(_ date: Date) -> Double {
        switch scale {
        case .year where grid:
            var idx = date.timeIntervalSince(interval.start) / 86_400 + Double(yearOffset)
            if yearWraps { idx = idx.truncatingRemainder(dividingBy: 364) }
            return idx / 7 / Double(yearColumns) * 360 - yearTurn
        case .year, .month, .week, .day:
            return date.timeIntervalSince(interval.start) / interval.duration * 360
        }
    }

    func date(at angle: Double) -> Date {
        guard let until = rollUntil else { return rawDate(at: angle) }

        var a = angle.truncatingRemainder(dividingBy: 360)
        if a < 0 { a += 360 }
        let d = rawDate(at: a)

        if yearWraps, let from = rollFrom { return d < from ? toNext(d) : d }
        return a < until ? toNext(d) : d
    }

    private func rawDate(at angle: Double) -> Date {
        let a = min(max(warp?.inverse(angle) ?? angle, 0), 360)
        switch scale {
        case .year where grid:

            var t = a + yearTurn
            if t >= 360 { t -= 360 }
            var idx = t / 360 * Double(yearColumns) * 7
            if yearWraps, idx < Double(yearOffset + yearExtra) { idx += 364 }
            let d = interval.start.addingTimeInterval((idx - Double(yearOffset)) * 86_400)
            return min(max(d, interval.start), interval.end)
        case .year, .month, .week, .day:
            return interval.start.addingTimeInterval(interval.duration * a / 360)
        }
    }

    func date(atLocal p: CGPoint, side: CGFloat) -> Date? {
        let k = side / G.base
        let x = p.x / k - G.center, y = p.y / k - G.center
        let r = hypot(x, y)
        guard r > G.hub, r < G.base / 2 else { return nil }
        var a = atan2(Double(x), Double(-y)) * 180 / .pi
        if a < 0 { a += 360 }
        return yearDate(radius: r, angle: a) ?? date(at: a)
    }

    func yearDate(radius r: CGFloat, angle a: Double) -> Date? {
        guard scale == .year, grid, r >= G.yearCalInner, r < G.yearCalOuter else { return nil }
        var t = ((warp?.inverse(a) ?? a) + yearTurn).truncatingRemainder(dividingBy: 360)
        if t < 0 { t += 360 }
        let column = min(yearColumns - 1, max(0, Int(t / 360 * Double(yearColumns))))
        let row = min(6, Int((r - G.yearCalInner) / ((G.yearCalOuter - G.yearCalInner) / 7)))
        var idx = column * 7 + row
        if yearWraps, idx < yearOffset + yearExtra { idx += 364 }
        let d = idx - yearOffset
        guard d >= 0, let date = Calendar.spider.date(byAdding: .day, value: d, to: interval.start), date < interval.end else { return nil }
        if let from = rollFrom, date < from { return toNext(date) }
        return date
    }

    func yearCellFrame(of day: Date) -> (a0: Double, a1: Double, r0: CGFloat, r1: CGFloat)? {
        guard scale == .year, grid else { return nil }
        let cal = Calendar.spider
        let d = cal.dateComponents([.day], from: interval.start, to: cal.startOfDay(for: day)).day ?? -1
        guard d >= 0 else { return nil }
        var idx = d + yearOffset
        if yearWraps, idx >= 364 { idx -= 364 }
        let column = idx / 7, row = idx % 7
        guard column < yearColumns else { return nil }
        let band = (G.yearCalOuter - G.yearCalInner) / 7
        func f(_ a: Double) -> Double { warp?.forward(a) ?? a }
        return (f(Double(column) / Double(yearColumns) * 360 - yearTurn), f(Double(column + 1) / Double(yearColumns) * 360 - yearTurn),
                G.yearCalInner + CGFloat(row) * band, G.yearCalInner + CGFloat(row + 1) * band)
    }

    var focusRanges: [(Double, Double)] {
        guard scale == .year || scale == .week else { return [] }
        var edges: [Double] = [0, 360]
        for d in unitStarts {
            let a = min(max(angle(d), 0), 360)
            if !edges.contains(where: { abs($0 - a) < 0.000_1 }) { edges.append(a) }
        }
        edges.sort()
        return zip(edges, edges.dropFirst()).filter { $0.1 - $0.0 > 0.5 }.map { ($0.0, $0.1) }
    }

    func focusIndex(atRawAngle a: Double) -> Int? {
        focusRanges.firstIndex { a >= $0.0 && a < $0.1 }
    }

    func focusWarp(_ index: Int) -> AngleWarp? {
        let r = focusRanges
        guard r.indices.contains(index) else { return nil }
        return AngleWarp(f0: r[index].0, f1: r[index].1)
    }

    func unit(at angle: Double) -> Date? {
        let d = date(at: angle)
        return unitStarts.last { $0 <= d }
    }

    func laneRadii(_ item: WheelItem) -> (CGFloat, CGFloat) {
        let band = (G.pieOuter - hole) / CGFloat(item.lanes)
        let r0 = hole + band * CGFloat(item.lane)
        return (r0, r0 + band * CGFloat(item.span))
    }

    static func half(scale: Scale, events: [SpiderEvent], at date: Date, grid: Bool = false) -> WheelSpec {
        let cal = Calendar.spider
        let current = build(scale: scale, anchor: date, events: [], now: date, grid: grid)
        let angle = current.angle(date)
        let center = Int((angle + 45) / 90) % 4 * 90
        guard center == 0 else {
            var spec = build(scale: scale, anchor: date, events: events, now: date, grid: grid)
            spec.halfCenter = Double(center)
            return spec
        }
        let late = angle < 45
        let interval = cal.scaleInterval(scale, for: date)!
        let anchor = late ? interval.start.addingTimeInterval(-1) : date
        let base = cal.scaleInterval(scale, for: anchor)!

        let rollAt: Date = switch scale {
        case .year: cal.date(byAdding: .month, value: 3, to: base.start)!
        case .month: cal.date(byAdding: .day, value: (cal.range(of: .day, in: .month, for: anchor)!.count + 3) / 4, to: base.start)!
        case .week: cal.date(byAdding: .day, value: 2, to: base.start)!
        case .day: cal.date(byAdding: .hour, value: 6, to: base.start)!
        }
        var spec = build(scale: scale, anchor: anchor, events: events, now: date, grid: grid, rollAt: rollAt)
        if late {

            spec.centerBig = current.centerBig
            spec.centerSmall = current.centerSmall
            spec.nowAngle = 360 + spec.angle(date)
            spec.pastUntil = 360 + spec.angle(scale == .day ? date : cal.startOfDay(for: date))
        }
        return spec
    }

    static func build(scale: Scale, anchor: Date, events: [SpiderEvent], now: Date, rolling: Bool = false, rollTo: Int = 0,
                      grid: Bool = false, mondayStart: Bool = SharedStore.yearGridMonday, warp: AngleWarp? = nil,
                      rollAt: Date? = nil) -> WheelSpec {
        let cal = Calendar.spider
        let interval = cal.scaleInterval(scale, for: anchor)!
        let todayStart = cal.startOfDay(for: now)

        let events = events.filter { $0.shows(in: scale) }

        var rollFrom: Date? = rollAt
        if rollAt == nil && rolling && interval.contains(now) {
            rollFrom = rollStart(scale: scale, interval: interval, now: now, rollTo: rollTo)
        }
        let grid = scale == .year && grid
        func toNext(_ d: Date) -> Date { shift(d, by: 1, scale: scale, interval: interval, grid: grid) }
        func toCurrent(_ d: Date) -> Date { shift(d, by: -1, scale: scale, interval: interval, grid: grid) }

        var placed: [(oc: Occurrence, s: Date, e: Date, next: Bool)] = []
        let from = rollFrom ?? interval.start
        for oc in events.occurrences(in: DateInterval(start: from, end: interval.end)) {
            let s = max(oc.start, from), e = min(oc.end, interval.end)
            if e >= s { placed.append((oc, s, e, false)) }
        }
        if let rollFrom {
            let nextStart = toNext(interval.start), nextEnd = toNext(rollFrom)
            if nextEnd > nextStart {
                for oc in events.occurrences(in: DateInterval(start: nextStart, end: nextEnd)) {
                    let s = toCurrent(max(oc.start, nextStart)), e = min(toCurrent(min(oc.end, nextEnd)), rollFrom)
                    if e >= s { placed.append((oc, s, e, true)) }
                }
            }
        }

        let yearDays = scale == .year ? cal.range(of: .day, in: .year, for: anchor)!.count : 0
        let jan1Weekday = cal.component(.weekday, from: interval.start)

        let weekStart = grid && mondayStart ? 2 : 1
        let yearOffset = (jan1Weekday - weekStart + 7) % 7

        let wraps = grid && (rollFrom.map { $0 >= cal.date(byAdding: .day, value: yearDays - 364, to: interval.start)! } ?? false)
        let yearColumns = scale == .year ? (wraps ? 52 : Int(ceil(Double(yearDays + yearOffset) / 7))) : 1

        let turn = grid ? Double(yearOffset + (wraps ? yearDays - 364 : 0)) / 7 / Double(yearColumns) * 360 : 0

        func wp(_ a: Double) -> Double { warp?.forward(a) ?? a }
        func angle(_ d: Date) -> Double {
            let a: Double
            switch scale {
            case .year where grid:
                var idx = d.timeIntervalSince(interval.start) / 86_400 + Double(yearOffset)
                if wraps { idx = idx.truncatingRemainder(dividingBy: 364) }
                a = idx / 7 / Double(yearColumns) * 360 - turn
            case .year, .month, .week, .day:
                a = d.timeIntervalSince(interval.start) / interval.duration * 360
            }
            return warp?.forward(a) ?? a
        }

        let shown = grid ? [] : placed.filter { !((scale == .day || scale == .week) && $0.oc.allDay) }
        var items: [WheelItem] = []
        for p in shown {
            let a0 = angle(p.s), a1 = max(angle(p.e), a0)
            items.append(WheelItem(id: p.next ? p.oc.id + "-next" : p.oc.id, occurrence: p.oc, a0: a0, a1: a1, color: p.oc.color))
        }

        items.sort { $0.a0 != $1.a0 ? $0.a0 < $1.a0 : $0.a1 > $1.a1 }
        var cluster: [Int] = []
        var laneEnds: [Double] = []
        var clusterEnd = -1.0
        func closeCluster() {
            for i in cluster { items[i].lanes = max(1, laneEnds.count) }
            cluster.removeAll()
            laneEnds.removeAll()
        }
        for i in items.indices {
            if items[i].a0 >= clusterEnd { closeCluster() }
            if let free = laneEnds.firstIndex(where: { $0 <= items[i].a0 }) {
                items[i].lane = free
                laneEnds[free] = items[i].a1
            } else {
                items[i].lane = laneEnds.count
                laneEnds.append(items[i].a1)
            }
            cluster.append(i)
            clusterEnd = max(clusterEnd, items[i].a1)
        }
        closeCluster()

        for i in items.indices {
            let outer = items.indices
                .filter { $0 != i && items[$0].lane > items[i].lane && items[$0].a0 < items[i].a1 && items[$0].a1 > items[i].a0 }
                .map { items[$0].lane }
                .min()
            items[i].span = (outer ?? items[i].lanes) - items[i].lane
        }

        var labels: [WheelLabel] = []
        var cells: [YearCell] = []
        var spokes: [Double] = []
        var unitStarts: [Date] = []
        var todaySlot: (Double, Double)?
        let centerBig: String
        let centerSmall: String
        var rollCell: (column: Int, row: Int)?

        switch scale {
        case .year where !grid:

            for m in 0..<12 {
                let start = cal.date(byAdding: .month, value: m, to: interval.start)!
                let end = cal.date(byAdding: .month, value: m + 1, to: interval.start)!
                unitStarts.append(start)

                if let rollFrom, start < rollFrom { unitStarts.append(toNext(start)) }

                let coming = rollFrom.map { start < $0 } ?? false
                let isNow = (start <= now && now < end) || (coming && cal.isDate(toNext(start), equalTo: now, toGranularity: .month))
                labels.append(WheelLabel(angle: (angle(start) + angle(end)) / 2, radius: G.monthDayLabel, text: Fmt.monthShort(start),
                                         emphasized: isNow, today: isNow, weekend: false, small: false))
            }
            centerBig = "\(cal.component(.year, from: interval.start))"
            centerSmall = String(localized: "Year", bundle: .localized)
        case .year:
            let band = (G.yearCalOuter - G.yearCalInner) / 7

            var dayColors = Array(repeating: [Color](), count: yearDays)
            let sorted = placed.sorted {
                let l0 = $0.oc.end.timeIntervalSince($0.oc.start), l1 = $1.oc.end.timeIntervalSince($1.oc.start)
                return l0 != l1 ? l0 > l1 : $0.s < $1.s
            }
            for p in sorted {
                let s = p.s, e = p.e
                let last = max(s, e.addingTimeInterval(-1))
                let d0 = max(0, cal.dateComponents([.day], from: interval.start, to: cal.startOfDay(for: s)).day!)
                let d1 = min(yearDays - 1, cal.dateComponents([.day], from: interval.start, to: cal.startOfDay(for: last)).day!)
                guard d0 <= d1 else { continue }
                for d in d0...d1 { dayColors[d].append(p.oc.color) }
            }
            for m in 0..<12 {
                let start = cal.date(byAdding: .month, value: m, to: interval.start)!
                let end = cal.date(byAdding: .month, value: m + 1, to: interval.start)!
                unitStarts.append(start)

                let shownFrom = max(start, rollFrom ?? start)
                guard shownFrom < end else { continue }
                if start == shownFrom { spokes.append(angle(start)) }
                let isNow = start <= now && now < end
                let mid = shownFrom.addingTimeInterval(end.timeIntervalSince(shownFrom) / 2)
                labels.append(WheelLabel(angle: angle(mid), radius: G.yearMonthLabel, text: Fmt.monthShort(start),
                                         emphasized: isNow, today: isNow, weekend: false, small: false))
            }
            if let rollFrom {

                let nextYear = cal.date(byAdding: .year, value: 1, to: interval.start)!
                for m in 0..<12 {
                    let start = cal.date(byAdding: .month, value: m, to: nextYear)!
                    let end = cal.date(byAdding: .month, value: m + 1, to: nextYear)!
                    let s = toCurrent(start), e = min(toCurrent(end), rollFrom)
                    guard s < e else { continue }
                    unitStarts.append(start)
                    spokes.append(angle(s))

                    if interval.contains(now), cal.component(.month, from: start) == cal.component(.month, from: now) { continue }
                    let mid = s.addingTimeInterval(e.timeIntervalSince(s) / 2)
                    let isNow = rollAt != nil && cal.isDate(start, equalTo: now, toGranularity: .month)
                    labels.append(WheelLabel(angle: angle(mid), radius: G.yearMonthLabel, text: Fmt.monthShort(start),
                                             emphasized: isNow, today: isNow, weekend: false, small: false))
                }
            }
            for d in 0..<yearDays {
                let idx = wraps ? (d + yearOffset) % 364 : d + yearOffset
                let w = idx / 7, wd = idx % 7
                let date = cal.date(byAdding: .day, value: d, to: interval.start)!
                let next = rollFrom.map { date < $0 } ?? false
                let shownDate = next ? toNext(date) : date
                if date == rollFrom { rollCell = (w, wd) }

                if next && shownDate < interval.end { continue }
                cells.append(YearCell(a0: wp(Double(w) / Double(yearColumns) * 360 - turn), a1: wp(Double(w + 1) / Double(yearColumns) * 360 - turn),
                                      r0: G.yearCalInner + CGFloat(wd) * band, r1: G.yearCalInner + CGFloat(wd + 1) * band,
                                      day: cal.component(.day, from: shownDate), monthIndex: cal.component(.month, from: shownDate) - 1,
                                      sunday: cal.component(.weekday, from: shownDate) == 1,
                                      today: date == todayStart || (next && shownDate == todayStart),
                                      past: !next && date < todayStart && (now < interval.end || rollAt != nil), colors: dayColors[d], next: next))
            }

            centerBig = "\(cal.component(.year, from: interval.start))"
            centerSmall = String(localized: "Year", bundle: .localized)
        case .month:
            let days = cal.range(of: .day, in: .month, for: anchor)!.count
            let symbols = cal.veryShortStandaloneWeekdaySymbols
            let nextMonthEnd = cal.date(byAdding: .month, value: 1, to: interval.end)!
            for d in 0..<days {
                let start = cal.date(byAdding: .day, value: d, to: interval.start)!
                let end = cal.date(byAdding: .day, value: d + 1, to: interval.start)!

                let next = rollFrom.map { start < $0 } ?? false
                let shownDate = next ? toNext(start) : start
                if next && shownDate >= nextMonthEnd { continue }
                unitStarts.append(shownDate)
                let wd = cal.component(.weekday, from: shownDate)
                let mid = (angle(start) + angle(end)) / 2
                let isToday = shownDate == todayStart
                if isToday { todaySlot = (angle(start), angle(end)) }

                labels.append(WheelLabel(angle: mid, radius: G.monthDayLabel, text: "\(cal.component(.day, from: shownDate))",
                                         emphasized: isToday, today: isToday, weekend: false, small: false, dy: 3.5))
                labels.append(WheelLabel(angle: mid, radius: G.monthDayLabel, text: symbols[wd - 1],
                                         emphasized: isToday, today: isToday, weekend: wd == 1, small: true, dy: -6.5))
            }
            centerBig = Fmt.monthShort(interval.start)
            centerSmall = Fmt.year(interval.start)
        case .week:

            let symbols = cal.veryShortStandaloneWeekdaySymbols
            for d in 0..<7 {
                let start = cal.date(byAdding: .day, value: d, to: interval.start)!
                let end = cal.date(byAdding: .day, value: d + 1, to: interval.start)!
                let next = rollFrom.map { start < $0 } ?? false
                let shownDate = next ? toNext(start) : start
                unitStarts.append(shownDate)
                let wd = cal.component(.weekday, from: shownDate)
                let mid = (angle(start) + angle(end)) / 2
                let isToday = shownDate == todayStart

                let runs = Fmt.markedRuns(shownDate, "MMMdEEE", scale: .week).map { (text: $0.text, mark: $0.mark && isToday) }
                labels.append(WheelLabel(angle: mid, radius: G.monthDayLabel, text: runs.map(\.text).joined(),
                                         emphasized: isToday, today: isToday, weekend: wd == 1, small: false, along: true, runs: runs))
            }
            centerBig = Fmt.monthShort(interval.start)
            centerSmall = Fmt.year(interval.start)
        case .day:
            for h in 0..<24 {
                let t = cal.date(byAdding: .hour, value: h, to: interval.start)!
                labels.append(WheelLabel(angle: angle(t), radius: G.dayHourLabel, text: "\(h)",
                                         emphasized: h % 3 == 0, today: false, weekend: false, small: h % 3 != 0))
            }
            centerBig = "\(cal.component(.day, from: interval.start))"
            centerSmall = Fmt.weekday(interval.start)
        }

        unitStarts.sort()

        let pastUntil: Double

        if now >= interval.end {
            pastUntil = 0
        } else if now <= interval.start {
            pastUntil = 0
        } else {

            pastUntil = scale == .day ? angle(now) : angle(todayStart)
        }

        var spec = WheelSpec(
            scale: scale, interval: interval, now: now,
            items: items, labels: labels, yearCells: cells, spokes: spokes,
            todaySlot: todaySlot, pastUntil: pastUntil,
            nowAngle: interval.contains(now) ? angle(now) : nil,
            centerBig: centerBig, centerSmall: centerSmall, unitStarts: unitStarts,
            yearColumns: yearColumns, yearOffset: yearOffset, grid: grid,
            rollFrom: rollFrom, rollUntil: rollFrom.map(angle), rollCell: rollCell
        )
        spec.warp = warp
        return spec
    }
}
