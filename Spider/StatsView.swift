import Charts
import SwiftUI

struct StatsView: View {
    @Environment(CalendarStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @Environment(\.horizontalSizeClass) private var sizeClass

    @Environment(\.dynamicTypeSize) private var typeSize
    @ObservedObject private var plus = PlusStore.shared

    @State var scale: Scale
    @State var anchor: Date
    @State private var showPaywall = false

    @State private var focus: String?

    @State private var showPrevious = false

    @State private var heatWidth: CGFloat = 0

    init(initialScale: Scale, anchor: Date) {
        _scale = State(initialValue: initialScale)
        _anchor = State(initialValue: anchor)
    }

    private struct Total: Identifiable {
        let id: String
        let title: String
        let color: Color
        let seconds: TimeInterval
    }

    private struct Bar: Identifiable {
        let id = UUID()
        let unit: Int
        let group: String
        let hours: Double
    }

    private var interval: DateInterval { Calendar.spider.scaleInterval(scale, for: anchor)! }

    private var periodTitle: String {
        switch scale {
        case .year: Fmt.year(interval.start)
        case .month: Fmt.string(interval.start, "yMMMM")
        case .week: "\(Fmt.string(interval.start, "MMMd"))〜\(Fmt.string(interval.end.addingTimeInterval(-1), "MMMd"))"
        case .day: Fmt.date(interval.start)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { Haptic.tap(); dismiss() } label: {
                    Label("Calendar", systemImage: "chevron.left")
                        .labelStyle(.titleAndIcon)
                }
                .glassButtonStyle()
                .controlSize(.large)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            Picker("Period", selection: $scale.haptic()) {
                ForEach(Scale.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.top, 12)

            HStack {
                RoundGlassButton(symbol: "chevron.left", label: "Previous") { step(-1) }
                Spacer()
                Text(periodTitle).font(.headline)
                Spacer()
                RoundGlassButton(symbol: "chevron.right", label: "Next Period") { step(1) }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)

            ZStack {
                content
                    .blur(radius: plus.isFull ? 0 : 6)
                    .allowsHitTesting(plus.isFull)
                if !plus.isFull {
                    VStack(spacing: 14) {

                        Text(verbatim: Phrase.keep(String(localized: "Statistics are available with TimeSpinner Plus.", bundle: .localized)))
                            .font(.headline)
                            .multilineTextAlignment(.center)
                        Button("See TimeSpinner Plus") { Haptic.tap(); showPaywall = true }
                            .glassButtonStyle(prominent: true)
                            .controlSize(.large)
                    }
                    .padding(24)
                }
            }
        }
        .tint(WheelPainter.red)
        .background(Color(uiColor: .systemBackground))
        .sheet(isPresented: $showPaywall) { PaywallView().debugScreenFrame() }

        .task(id: interval) {
            let cal = Calendar.spider
            let prev = cal.scaleInterval(scale, for: cal.date(byAdding: scale.component, value: -1, to: interval.start)!)!
            store.ensureExternal(covering: DateInterval(start: prev.start, end: interval.end))
        }
    }

    private func step(_ delta: Int) {
        anchor = Calendar.spider.date(byAdding: scale.component, value: delta, to: anchor)!
    }

    private var content: some View {
        let cal = Calendar.spider
        let events = store.occurrences(in: interval).filter { !$0.allDay }
        let totals = Self.totals(events, in: interval)
        let maxSeconds = totals.map(\.seconds).max() ?? 1
        let sum = totals.reduce(0) { $0 + $1.seconds }
        let wide = sizeClass == .regular
        return ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                if wide {

                    HStack(alignment: .top, spacing: 16) {
                        VStack(alignment: .leading, spacing: 6) { totalSection(totals, maxSeconds: maxSeconds) }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        VStack(alignment: .leading, spacing: 6) {
                            if !totals.isEmpty { shareSection(totals, sum: sum) }
                            if !totals.isEmpty && scale != .day { section("Days and Average per Day") { perDay(events, totals: totals, cal: cal) } }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    if !totals.isEmpty {
                        focusChips(totals)

                        HStack(alignment: .top, spacing: 16) {
                            section("Trend") { trendSection(totals: totals) }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        if scale != .day {
                            section("Weekday & Hour Heatmap") { heatmap(events, totals: totals, cal: cal) }
                        }
                    }
                } else {
                    totalSection(totals, maxSeconds: maxSeconds)
                    if !totals.isEmpty {
                        shareSection(totals, sum: sum)
                        focusChips(totals)
                        section("Trend") { trendSection(totals: totals) }
                        if scale != .day {
                            section("Weekday & Hour Heatmap") { heatmap(events, totals: totals, cal: cal) }
                            section("Days and Average per Day") { perDay(events, totals: totals, cal: cal) }
                        }
                    }
                }

                section(scale == .year ? "Compared with Last Year" : (scale == .month ? "Compared with Last Month" : (scale == .week ? "Compared with Last Week" : "Compared with the Previous Day"))) {
                    comparison(totals, cal: cal, columns: wide ? 3 : 1)
                }
            }
            .padding(16)
        }
    }

    private func totalSection(_ totals: [Total], maxSeconds: TimeInterval) -> some View {
        section("Total") {
                    VStack(spacing: 0) {
                        if totals.isEmpty {
                            Text("No events with a time.")
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .padding(.horizontal, 20)
                        }
                        ForEach(Array(totals.enumerated()), id: \.element.id) { index, t in
                            VStack(spacing: 8) {
                                HStack(spacing: 12) {
                                    Circle().fill(t.color).frame(width: 10, height: 10)
                                    Text(t.title).lineLimit(1)
                                    Spacer()
                                    Text(Fmt.statDuration(t.seconds)).foregroundStyle(.secondary).monospacedDigit()
                                }
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(Color(uiColor: .tertiarySystemFill))
                                        Capsule().fill(t.color).frame(width: geo.size.width * t.seconds / maxSeconds)
                                    }
                                }
                                .frame(height: 8)
                                .padding(.leading, 22)
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)

                            .frame(maxHeight: .infinity)
                            .overlay(alignment: .top) {
                                if index > 0 { Rectangle().fill(Color(uiColor: .separator)).frame(height: 0.5).padding(.leading, 42) }
                            }
                        }
                    }
                    .frame(maxHeight: .infinity)
                }
    }

    private func shareSection(_ totals: [Total], sum: TimeInterval) -> some View {
        section("Share") {
                        HStack(alignment: .center, spacing: 20) {
                            Chart(totals) { t in
                                SectorMark(angle: .value("Time", t.seconds), innerRadius: .ratio(0.58), angularInset: 1)
                                    .foregroundStyle(t.color)
                            }
                            .frame(width: 150, height: 150)
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(totals.prefix(6)) { t in
                                    HStack(spacing: 8) {
                                        Circle().fill(t.color).frame(width: 8, height: 8)

                                        Text(t.title).lineLimit(1).minimumScaleFactor(0.7)
                                        Spacer(minLength: 6)
                                        Text(Self.percent(t.seconds / sum)).foregroundStyle(.secondary).monospacedDigit()
                                    }
                                    .font(.subheadline)
                                }
                            }
                        }
                        .padding(20)
                    }
    }

    private func section<Content: View>(_ title: LocalizedStringKey, @ViewBuilder _ body: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.footnote).foregroundStyle(.secondary).padding(.horizontal, 16).padding(.top, 12)

            body()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
    }

    private static func percent(_ v: Double) -> String {
        v.formatted(.percent.precision(.fractionLength(0)).locale(Localizer.locale))
    }

    private func focusChips(_ totals: [Total]) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                chip(String(localized: "All", bundle: .localized), color: .secondary, on: focus == nil) { focus = nil }
                ForEach(totals) { t in
                    chip(t.title, color: t.color, on: focus == t.title) { focus = focus == t.title ? nil : t.title }
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
        .padding(.top, 12)
    }

    private func chip(_ title: String, color: Color, on: Bool, action: @escaping () -> Void) -> some View {
        Button { Haptic.tap(); action() } label: {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 8, height: 8)
                Text(title).lineLimit(1)
            }
            .font(.subheadline)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(on ? color.opacity(0.18) : Color(uiColor: .secondarySystemBackground), in: Capsule())
            .overlay(Capsule().strokeBorder(on ? color : .clear, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }

    private func focusColor(_ totals: [Total]) -> Color {
        focus.flatMap { f in totals.first { $0.title == f }?.color } ?? WheelPainter.red
    }

    private func trendSection(totals: [Total]) -> some View {
        let cal = Calendar.spider
        let unit: Calendar.Component = switch scale { case .year: .month; case .month: .day; case .week: .day; case .day: .hour }
        let prev = cal.scaleInterval(scale, for: cal.date(byAdding: scale.component, value: -1, to: interval.start)!)!
        let all = store.occurrences(in: DateInterval(start: prev.start, end: interval.end))
            .filter { !$0.allDay && (focus == nil || $0.title == focus) }
        func hours(_ from: Date, _ to: Date) -> Double { Self.split(all, from: from, to: to).values.reduce(0, +) / 3600 }
        struct Point: Identifiable { let id: String; let label: String; let hours: Double; let series: String }
        var points: [Point] = []
        var labels: [String] = []
        var i = 0
        var cursor = interval.start
        while cursor < interval.end {
            let next = cal.date(byAdding: unit, value: 1, to: cursor)!
            let label: String = switch scale {
            case .year: Fmt.monthShort(cursor)
            case .month: "\(cal.component(.day, from: cursor))"
            case .week: Fmt.weekday(cursor)
            case .day: "\(cal.component(.hour, from: cursor))"
            }
            labels.append(label)
            points.append(Point(id: "now-\(i)", label: label, hours: hours(cursor, next), series: "now"))

            if showPrevious {
                let p0 = cal.date(byAdding: unit, value: i, to: prev.start)!, p1 = cal.date(byAdding: unit, value: 1, to: p0)!
                if p0 < prev.end { points.append(Point(id: "prev-\(i)", label: label, hours: hours(p0, p1), series: "prev")) }
            }
            cursor = next
            i += 1
        }
        let count = labels.count
        let step = max(1, Int((Double(count) / 7).rounded(.up)))
        let shown = Set(labels.enumerated().filter { $0.offset % step == 0 || $0.offset == count - 1 }.map(\.element))
        let current = points.filter { $0.series == "now" }
        let avg = current.map(\.hours).reduce(0, +) / Double(max(current.count, 1))
        let top = max(points.map(\.hours).max() ?? 0, 0.5) * 1.1
        let color = focusColor(totals)
        return VStack(alignment: .leading, spacing: 10) {
            Toggle(isOn: $showPrevious.haptic()) {
                HStack(spacing: 8) {

                    Path { p in p.move(to: CGPoint(x: 0, y: 5)); p.addLine(to: CGPoint(x: 22, y: 5)) }
                        .stroke(Color.secondary, style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
                        .frame(width: 22, height: 10)
                    Text("Show the Previous Period")
                }
                .font(.subheadline)
            }
            Chart {
                ForEach(current) { p in
                    AreaMark(x: .value("Unit", p.label), y: .value("Hours", p.hours))
                        .interpolationMethod(.monotone)
                        .foregroundStyle(.linearGradient(colors: [color.opacity(0.5), color.opacity(0.04)], startPoint: .top, endPoint: .bottom))
                }
                ForEach(points) { p in
                    LineMark(x: .value("Unit", p.label), y: .value("Hours", p.hours), series: .value("Series", p.series))
                        .interpolationMethod(.monotone)
                        .foregroundStyle(p.series == "now" ? color : Color.secondary.opacity(0.8))
                        .lineStyle(p.series == "now" ? StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)
                                                     : StrokeStyle(lineWidth: 1.6, lineCap: .round, dash: [4, 3]))
                }
                ForEach(current) { p in
                    PointMark(x: .value("Unit", p.label), y: .value("Hours", p.hours))
                        .symbolSize(16)
                        .foregroundStyle(color)
                }
                if avg > 0 {
                    RuleMark(y: .value("Average", avg))
                        .foregroundStyle(color.opacity(0.5))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 3]))
                }
            }
            .chartYScale(domain: 0...top)
            .chartXScale(domain: labels)

            .chartXAxis {
                AxisMarks(values: labels) { v in
                    AxisValueLabel { if let t = v.as(String.self), shown.contains(t) { Text(t) } }
                }
            }
            .chartYAxisLabel(String(localized: "Hours", bundle: .localized))

            .chartXAxisLabel(scale == .month ? String(localized: "Day of Month", bundle: .localized)
                             : (scale == .day ? String(localized: "Hour of Day", bundle: .localized) : ""), alignment: .trailing)
            .frame(minHeight: 220, maxHeight: .infinity)
        }
        .padding(16)
    }

    private func heatmap(_ events: [Occurrence], totals: [Total], cal: Calendar) -> some View {
        var cells: [Int: [Int: TimeInterval]] = [:]
        for e in events where focus == nil || e.title == focus {
            var cursor = max(e.start, interval.start)
            let end = min(e.end, interval.end)
            while cursor < end {
                let hourStart = cal.dateInterval(of: .hour, for: cursor)!.start
                let next = min(cal.date(byAdding: .hour, value: 1, to: hourStart)!, end)
                cells[cal.component(.weekday, from: hourStart), default: [:]][cal.component(.hour, from: hourStart), default: 0] += next.timeIntervalSince(cursor)
                cursor = next
            }
        }
        let symbols = cal.shortStandaloneWeekdaySymbols
        let order = (0..<7).map { (cal.firstWeekday - 1 + $0) % 7 + 1 }
        let peak = cells.values.flatMap(\.values).max() ?? 1

        let values = order.map { wd in (0..<24).map { h in (cells[wd]?[h] ?? 0) / max(peak, 1) } }
        let color = focusColor(totals)
        let empty = Color(uiColor: .tertiarySystemFill)
        let unit = String(localized: "Hour of Day", bundle: .localized)

        let font = Self.heatFont(typeSize)
        func textWidth(_ t: String) -> CGFloat { (t as NSString).size(withAttributes: [.font: font]).width }
        let layout = Self.heatLayout(width: heatWidth, baseSize: font.pointSize,
                                     weekdayEm: (symbols.map(textWidth).max() ?? font.pointSize) / font.pointSize,
                                     hourLine: font.lineHeight, lastHour: textWidth("21"), unit: textWidth(unit))
        return VStack(alignment: .leading, spacing: 0) {
            if let l = layout {
                HStack(alignment: .top, spacing: 0) {
                    VStack(spacing: 0) {
                        ForEach(order, id: \.self) { wd in
                            Text(symbols[wd - 1])
                                .font(.system(size: l.weekdaySize))
                                .lineLimit(1)
                                .fixedSize()
                                .frame(width: l.labelWidth, height: l.pitch, alignment: .leading)
                        }
                    }
                    Canvas { context, _ in
                        let inset = (l.pitch - l.side) / 2
                        for row in 0..<7 {
                            for hour in 0..<24 {
                                let value = values[row][hour]
                                let rect = CGRect(x: CGFloat(hour) * l.pitch + inset, y: CGFloat(row) * l.pitch + inset, width: l.side, height: l.side)
                                context.fill(Path(roundedRect: rect, cornerRadius: l.side * Self.heatCorner),
                                             with: .color(value > 0 ? color.opacity(0.15 + 0.85 * value) : empty))
                            }
                        }
                    }
                    .frame(width: l.pitch * 24, height: l.pitch * 7)
                }

                ZStack(alignment: .topLeading) {
                    ForEach(Array(stride(from: 0, to: 24, by: 3)), id: \.self) { hour in
                        Text("\(hour)")
                            .fixedSize()
                            .position(x: l.labelWidth + (CGFloat(hour) + 0.5) * l.pitch, y: l.hourLine / 2)
                    }
                    if l.unitInline {
                        Text(unit).fixedSize().frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                .frame(height: l.hourLine)
                .padding(.top, Self.heatHourGap)
                if !l.unitInline {
                    Text(unit).fixedSize().frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .dynamicTypeSize(...Self.heatTypeCap)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { heatWidth = $0 }
        .padding(.init(top: 16, leading: 16, bottom: Self.heatBottom, trailing: 16))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Weekday & Hour Heatmap"))
    }

    static let heatTypeCap: DynamicTypeSize = .xxxLarge

    static let heatCorner: CGFloat = 0.17

    static let heatHourGap: CGFloat = 2

    static let heatBottom: CGFloat = 12

    static func heatFont(_ size: DynamicTypeSize) -> UIFont {
        let category = UIContentSizeCategory(min(size, heatTypeCap))
        return UIFont.preferredFont(forTextStyle: .caption2, compatibleWith: UITraitCollection(preferredContentSizeCategory: category))
    }

    struct HeatLayout: Equatable {

        let labelWidth: CGFloat

        let pitch: CGFloat

        let side: CGFloat

        let weekdaySize: CGFloat

        let hourLine: CGFloat

        let unitInline: Bool

        let height: CGFloat
    }

    static func heatLayout(width: CGFloat, baseSize: CGFloat, weekdayEm: CGFloat, hourLine: CGFloat, lastHour: CGFloat, unit: CGFloat) -> HeatLayout? {
        guard width > 0, baseSize > 0, weekdayEm > 0 else { return nil }
        let gap: CGFloat = 5

        let fit: CGFloat = 0.86
        var size = baseSize
        var pitch = (width - weekdayEm * size - gap) / 24
        if size > pitch * fit {
            size = fit * (width - gap) / 24 / (1 + fit * weekdayEm / 24)
            pitch = (width - weekdayEm * size - gap) / 24
        }
        guard pitch > 0, size > 0 else { return nil }
        let labelWidth = weekdayEm * size + gap

        let lastRight = labelWidth + 21.5 * pitch + lastHour / 2
        let unitInline = width - unit >= lastRight + 4
        let height = pitch * 7 + heatHourGap + hourLine + (unitInline ? 0 : hourLine)
        return HeatLayout(labelWidth: labelWidth, pitch: pitch, side: pitch * 0.9, weekdaySize: size, hourLine: hourLine, unitInline: unitInline, height: height)
    }

    private func perDay(_ events: [Occurrence], totals: [Total], cal: Calendar) -> some View {
        var daysByTitle: [String: Int] = [:]
        var cursor = interval.start
        while cursor < interval.end {
            let next = cal.date(byAdding: .day, value: 1, to: cursor)!
            let parts = Self.split(events, from: cursor, to: next)
            for (title, seconds) in parts where seconds > 0 { daysByTitle[title, default: 0] += 1 }
            cursor = next
        }

        if UIDevice.current.userInterfaceIdiom == .phone {
            return AnyView(VStack(spacing: 0) {
                ForEach(Array(totals.prefix(8).enumerated()), id: \.element.id) { index, t in
                    let days = max(1, daysByTitle[t.title] ?? 1)
                    if index > 0 {
                        Rectangle().fill(Color(uiColor: .separator)).frame(height: 0.5).padding(.leading, 22)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 12) {
                            Circle().fill(t.color).frame(width: 10, height: 10)
                            Text(t.title).lineLimit(1)
                        }

                        let total = Text("Total: \(days) days").foregroundStyle(.secondary)
                        let average = Text("Average: \(Fmt.statDuration((t.seconds / Double(days) / 60).rounded() * 60))")
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 16) { total.fixedSize(); average.fixedSize() }
                            VStack(alignment: .leading, spacing: 2) { total; average }
                        }
                        .font(.subheadline).monospacedDigit()
                        .padding(.leading, 22)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 10)
                }
            }
            .padding(.horizontal, 20))
        }

        return AnyView(Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 0) {
            ForEach(Array(totals.prefix(8).enumerated()), id: \.element.id) { index, t in
                let days = max(1, daysByTitle[t.title] ?? 1)
                if index > 0 {
                    Rectangle().fill(Color(uiColor: .separator)).frame(height: 0.5)
                        .gridCellColumns(3)
                        .padding(.leading, 42)
                }
                GridRow {
                    HStack(spacing: 12) {
                        Circle().fill(t.color).frame(width: 10, height: 10)
                        Text(t.title).lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text("Total: \(days) days").foregroundStyle(.secondary).monospacedDigit().lineLimit(1)
                    Text("Average: \(Fmt.statDuration((t.seconds / Double(days) / 60).rounded() * 60))")
                        .monospacedDigit().lineLimit(1)
                }
                .frame(minHeight: 44)
            }
        }
        .padding(.horizontal, 20))
    }

    private func comparison(_ totals: [Total], cal: Calendar, columns: Int = 1) -> some View {
        let prevStart = cal.date(byAdding: scale.component, value: -1, to: interval.start)!
        let prev = cal.scaleInterval(scale, for: prevStart)!
        let prevTotals = Self.totals(store.occurrences(in: prev).filter { !$0.allDay }, in: prev)
        let before = Dictionary(prevTotals.map { ($0.title, $0.seconds) }, uniquingKeysWith: { a, _ in a })
        let now = Set(totals.map(\.title))
        let rows = totals.map { ($0.title, $0.color, $0.seconds, $0.seconds - (before[$0.title] ?? 0)) }
            + prevTotals.filter { !now.contains($0.title) }.map { ($0.title, $0.color, 0.0, -$0.seconds) }
        return VStack(spacing: 0) {
            if rows.isEmpty {
                Text("No events with a time.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(.horizontal, 20)
            }

            let shown = Array(rows.prefix(columns > 1 ? 10 * columns : 10))
            let per = max(1, (shown.count + columns - 1) / columns)
            HStack(alignment: .top, spacing: 0) {
                ForEach(0..<columns, id: \.self) { c in
                    if c > 0 { Rectangle().fill(Color(uiColor: .separator)).frame(width: 0.5) }
                    comparisonRows(Array(shown.dropFirst(c * per).prefix(per)))
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func comparisonRows(_ rows: [(String, Color, TimeInterval, TimeInterval)]) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                if index > 0 {
                    Rectangle().fill(Color(uiColor: .separator)).frame(height: 0.5)
                        .gridCellColumns(3)
                        .padding(.leading, 22)
                }
                GridRow {
                    HStack(spacing: 8) {
                        Circle().fill(row.1).frame(width: 10, height: 10)
                        Text(row.0).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text(Fmt.statDuration(row.2)).foregroundStyle(.secondary).monospacedDigit().lineLimit(1).fixedSize()
                        .gridColumnAlignment(.trailing)
                    Text(Self.signed(row.3))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(row.3 > 0 ? Color.green : (row.3 < 0 ? WheelPainter.red : .secondary))
                        .monospacedDigit()
                        .lineLimit(1)
                        .fixedSize()
                        .gridColumnAlignment(.trailing)
                }
                .frame(minHeight: 44)
            }
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, alignment: .top)
    }

    private static func signed(_ seconds: TimeInterval) -> String {
        if abs(seconds) < 60 { return "±0" }
        return (seconds > 0 ? "+" : "−") + Fmt.statDuration(abs(seconds))
    }

    private static func split(_ events: [Occurrence], from: Date, to: Date) -> [String: TimeInterval] {
        var out: [String: TimeInterval] = [:]
        for e in events {
            let s = max(e.start, from), t = min(e.end, to)
            guard t > s else { continue }
            out[e.title, default: 0] += t.timeIntervalSince(s)
        }
        return out
    }

    private static func totals(_ events: [Occurrence], in interval: DateInterval) -> [Total] {
        var byTitle: [String: (Color, TimeInterval)] = [:]
        for e in events {
            let s = max(e.start, interval.start), t = min(e.end, interval.end)
            guard t > s else { continue }
            byTitle[e.title] = (byTitle[e.title]?.0 ?? e.color, (byTitle[e.title]?.1 ?? 0) + t.timeIntervalSince(s))
        }
        return byTitle
            .sorted { $0.value.1 != $1.value.1 ? $0.value.1 > $1.value.1 : $0.key < $1.key }
            .map { Total(id: $0.key, title: $0.key, color: $0.value.0, seconds: $0.value.1) }
    }
}
