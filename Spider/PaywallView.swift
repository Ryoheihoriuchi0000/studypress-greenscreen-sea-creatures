import Charts
import StoreKit
import SwiftUI

extension LinearGradient {

    static let spiderPlus = LinearGradient(
        colors: [Color(red: 1.0, green: 0.231, blue: 0.188),
                 Color(red: 0.690, green: 0.063, blue: 0.165)],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static let spiderPlusBackground = LinearGradient(
        stops: [.init(color: Color(red: 1.0, green: 0.50, blue: 0.42), location: 0),
                .init(color: Color(red: 1.0, green: 0.231, blue: 0.188), location: 0.35),
                .init(color: Color(red: 0.47, green: 0.03, blue: 0.12), location: 1)],
        startPoint: .topLeading, endPoint: .bottomTrailing)
}

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var plus = PlusStore.shared
    @State private var selected = PlusStore.yearlyID
    @Environment(\.displayScale) private var displayScale

    #if DEBUG
    nonisolated(unsafe) static var debugOpens = 0
    #endif

    private static let red = Color(red: 1.0, green: 0.231, blue: 0.188)

    private var inFlight: Bool { plus.purchasing || plus.restoring }
    private var busy: Bool { inFlight && !plus.lockExpired }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    header
                    if plus.isTrial { trialBadge } else if plus.isFull { activeBadge }
                    features
                    PreviewStrip()

                    if !plus.isFull || plus.isTrial {
                        plans
                        ctaButton
                        planNote
                        restoreRow
                    }
                    legalLinks
                }
                .padding(20)

                .disabled(busy)
            }
            .scrollContentBackground(.hidden)
            .background(LinearGradient.spiderPlusBackground.ignoresSafeArea())
            .navigationTitle("TimeSpinner Plus")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {

                    Button { dismiss() } label: {
                        Text("Close").foregroundStyle(.white)
                    }
                    .disabled(busy)
                }
            }
            .alert("Purchase Error",
                   isPresented: Binding(get: { plus.lastError != nil },
                                        set: { if !$0 { plus.lastError = nil } })) {
                Button("OK", role: .cancel) { plus.lastError = nil }
            } message: { Text(verbatim: Phrase.keep(plus.lastError ?? "")) }
            .alert("Notice",
                   isPresented: Binding(get: { plus.lastNotice != nil },
                                        set: { if !$0 { plus.lastNotice = nil } })) {
                Button("OK", role: .cancel) { plus.lastNotice = nil }
            } message: { Text(verbatim: Phrase.keep(plus.lastNotice ?? "")) }

            .task {
                while !Task.isCancelled, !(await plus.load()) {
                    try? await Task.sleep(for: .seconds(5))
                }
            }
            #if DEBUG

            .onAppear { Self.debugOpens += 1; OpenBench.mark("paywall appear") }

            .task {
                switch UserDefaults.standard.string(forKey: "SpiderTestBusy") {
                case "purchasing": plus.purchasing = true
                case "restoring": plus.restoring = true
                default: break
                }
            }
            #endif
        }

        .interactiveDismissDisabled(busy)

        .environment(\.colorScheme, .light)
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.system(size: 40, weight: .semibold)).foregroundStyle(.white)
            Text(verbatim: "TimeSpinner Plus").font(.largeTitle.bold()).foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
    }

    private var activeBadge: some View {
        Label("TimeSpinner Plus is active.", systemImage: "checkmark.seal.fill")
            .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
            .padding(.horizontal, 14).padding(.vertical, 10).frame(maxWidth: .infinity)
            .background(Color(red: 0.55, green: 0.04, blue: 0.12), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.7), lineWidth: 1))
    }

    private var trialBadge: some View {
        let days = PlusTrial.daysLeft(until: plus.trialEnd ?? Date())
        return Label {
            Text("Trial: \(days) days left")
        } icon: {
            Image(systemName: "gift.fill")
        }
        .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
        .padding(.horizontal, 14).padding(.vertical, 10).frame(maxWidth: .infinity)
        .background(Color(red: 0.55, green: 0.04, blue: 0.12), in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.7), lineWidth: 1))
        .accessibilityIdentifier("paywall.trialBadge")
    }

    private var features: some View {

        let display = Self.showsDisplay ? Self.displayItems : []
        return VStack(spacing: 0) {
            featureRow { bulletTitle("nosign", "No Ads") }
            featureLine
            featureRow { bulletTitle("square.grid.2x2", "Widget") }
            featureLine

            featureRow { checksRow("chart.bar", "Statistics (Yearly, Monthly, Daily)", [Text("Share by Tag"), Text("Trend by Period"), Text("Heatmap")]) }
            featureLine
            featureRow { bulletTitle("paintpalette", "Customize Background and Dial Colors") }
            featureLine

            featureRow { checksRow("calendar", "Calendar Integration", CalendarServicesRow.names.map { Text(verbatim: $0) }) }

            featureLine
            featureRow { bulletTitle("hourglass", "Countdown") }.accessibilityIdentifier("paywall.feature.countdown")
            ForEach(display, id: \.0) { item in
                featureLine
                featureRow { bulletTitle(item.0, item.1) }.accessibilityIdentifier("paywall.feature.display")
            }
        }
    }

    private func checksRow(_ symbol: String, _ title: LocalizedStringKey, _ items: [Text]) -> some View {
        HStack(alignment: .center, spacing: 12) {
            bulletIcon(symbol)
            VStack(alignment: .leading, spacing: 6) {
                bulletText(title)
                CheckItemsRow(items: items).font(.footnote.weight(.semibold)).foregroundStyle(.white)
            }

            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    static let displayItems: [(String, LocalizedStringKey)] = [
        ("square.grid.3x3", "Show Year as Grid"),
        ("clock", "Show Date and Time on the Hand"),
        ("forward", "Show Next in Passed Time"),
        ("moon", "Dim Past Days"),

        ("eye", "Choose Calendars to Show"),
    ]

    private static var showsDisplay: Bool { SharedStore.displayLegacy != true }

    private func featureRow<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        content()
            .padding(.leading, 12).padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
    }

    private var featureLine: some View {
        Rectangle().fill(Color.white.opacity(0.28))
            .frame(height: 2 / displayScale)
            .padding(.leading, 12)
    }

    private func bulletIcon(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
            .frame(width: 24)
    }

    private func bulletText(_ title: LocalizedStringKey) -> some View {

        Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func bulletTitle(_ symbol: String, _ title: LocalizedStringKey) -> some View {
        HStack(alignment: .center, spacing: 12) {
            bulletIcon(symbol)
            bulletText(title).layoutPriority(1)
            Spacer(minLength: 6)
        }
    }

    struct PreviewStrip: View {

        @Environment(\.horizontalSizeClass) private var sizeClass

        @State private var samples = SampleEntries()

        private static func later(_ index: Int, first: Int) -> Int? { index < first ? nil : index - first + 1 }

        var body: some View {

            let first = sizeClass == .regular ? 4 : 2
            #if DEBUG
            OpenBench.mark("strip body")
            #endif
            return ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12) {
                    previewCard("Widget", width: Self.widgetCardWidth, later: Self.later(0, first: first), wallpaper: true) { widgetSample }
                    previewCard("Statistics", later: Self.later(1, first: first)) { statsSample }
                    previewCard("Customize Background and Dial Colors", later: Self.later(2, first: first)) { colorsSample }
                    previewCard("Calendar Integration", later: Self.later(3, first: first)) { calendarSample }

                    countdownCard(later: Self.later(4, first: first))

                    if PaywallView.showsDisplay {
                        previewCard("Show Year as Grid", width: 285, later: Self.later(5, first: first)) { wheelSample(RollSettingsView.sample(rolling: false, grid: true), side: Self.bigWheel) }
                            .accessibilityIdentifier("paywall.preview.display")
                        previewCard("Show Date and Time on the Hand", width: 285, later: Self.later(6, first: first)) { wheelSample(HandLabelSettingsView.daySample(), handLabel: true, side: Self.bigWheel) }
                            .accessibilityIdentifier("paywall.preview.display")
                        previewCard("Show Next in Passed Time", width: 285, later: Self.later(7, first: first)) { wheelSample(RollSettingsView.sample(rolling: true, rollTo: 2), regions: true) }
                            .accessibilityIdentifier("paywall.preview.display")
                        previewCard("Dim Past Days", width: 285, later: Self.later(8, first: first)) { wheelSample(DimPastSettingsView.sample(), dimPast: true, side: Self.bigWheel) }
                            .accessibilityIdentifier("paywall.preview.display")
                        previewCard("Choose Calendars to Show", width: 416, later: Self.later(9, first: first)) { viewsSample }
                            .accessibilityIdentifier("paywall.preview.display")
                    }
                }
                .padding(.horizontal, 2).padding(.vertical, 2)
            }
        }

        private func previewCard<C: View>(_ label: LocalizedStringKey, width: CGFloat = 340, later: Int? = nil, wallpaper: Bool = false,
                                          @ViewBuilder _ content: @escaping () -> C) -> some View {
            VStack(spacing: 6) {
                Text(label).font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white).lineLimit(1)
                Group {
                    if let later { DeferredSample(order: later, content: content) } else { content() }
                }
                    .padding(16)
                    .frame(width: width, height: 285)

                    .background { if wallpaper, Self.showsWall { Image("paywall_wall").resizable().scaledToFill() } else { Color.white } }
                    .clipShape(RoundedRectangle(cornerRadius: 26))
                    .overlay(RoundedRectangle(cornerRadius: 26)
                        .strokeBorder(Color.black.opacity(0.10), lineWidth: 1.6))

                    .scaleEffect(previewScale)
                    .frame(width: width * previewScale, height: 285 * previewScale)
                    .shadow(color: .black.opacity(0.14), radius: 6, y: 3)
            }
        }

        private var previewScale: CGFloat { 212.0 / 340.0 }

        private func entry(scale: Scale, background: WidgetBackground = .white, dial: WidgetBackground = .white) -> WheelEntry {
            samples.entry(scale: scale, background: background, dial: dial)
        }

        private static var showsSmallWidgets: Bool {
            #if DEBUG
            return !PaywallProbe.noSmalls
            #else
            return true
            #endif
        }
        private static var showsWall: Bool {
            #if DEBUG
            return !PaywallProbe.noWall
            #else
            return true
            #endif
        }

        private static let widgetGap: CGFloat = 9
        private static var widgetStackWidth: CGFloat {
            let m = WidgetSample.size(.medium), s = WidgetSample.size(.small)
            let rm = m.height / m.width, rs = s.height / s.width
            return (253 - widgetGap + widgetGap / 2 * rs) / (rm + rs / 2)
        }

        private static var widgetCardWidth: CGFloat { widgetStackWidth.rounded() + 32 }

        private static let bigWheel: CGFloat = 270

        fileprivate static func homeWidget(_ entry: WheelEntry, _ kind: WheelWidgetView.Kind, width: CGFloat) -> some View {
            let size = WidgetSample.size(kind)
            let k = width / size.width
            return WheelWidgetView(entry: entry, sampleKind: kind)
                .frame(width: size.width, height: size.height)
                .background(Color.white)
                .environment(\.colorScheme, .light)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.black.opacity(0.08), lineWidth: 1))
                .scaleEffect(k)
                .frame(width: width, height: size.height * k)
        }

        private var widgetSample: some View {
            let w = Self.widgetStackWidth
            return VStack(spacing: Self.widgetGap) {
                Self.homeWidget(entry(scale: .day), .medium, width: w)
                if Self.showsSmallWidgets {
                    HStack(spacing: Self.widgetGap) {
                        Self.homeWidget(entry(scale: .year), .small, width: (w - Self.widgetGap) / 2)
                        Self.homeWidget(entry(scale: .month), .small, width: (w - Self.widgetGap) / 2)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }

        private func countdownCard(later: Int?) -> some View {
            VStack(spacing: 6) {
                Text("Countdown").font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white).lineLimit(1)

                CountdownPreviewPlates(later: later)
                    .scaleEffect(previewScale)
                    .frame(width: CountdownPreviewPlates.size.width * previewScale, height: CountdownPreviewPlates.size.height * previewScale)
                    .shadow(color: .black.opacity(0.14), radius: 6, y: 3)
            }
        }

        fileprivate static func countdownList(_ sample: CountdownSample, width: CGFloat) -> some View {
            VStack(spacing: 0) {
                ForEach(Array(sample.focus.enumerated()), id: \.element.id) { index, oc in
                    HStack(spacing: 12) {
                        Circle().fill(oc.color).frame(width: 10, height: 10).frame(width: 14)
                        Text(oc.title).foregroundStyle(.primary).lineLimit(1).minimumScaleFactor(0.8).layoutPriority(1)
                        Spacer(minLength: 8)
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(Fmt.whenParts(oc, now: sample.now).when)
                                .font(.subheadline).foregroundStyle(.secondary).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                            if let left = Fmt.countdown(oc, now: sample.now) {
                                Text(Fmt.countdownText(left, color: oc.color, bold: .caption.weight(.bold).monospacedDigit()))
                                    .font(.caption).foregroundStyle(.secondary).monospacedDigit().lineLimit(1)
                            }
                        }
                        .layoutPriority(0.5)
                    }
                    .padding(.horizontal, 20)
                    .frame(height: 44)
                    .overlay(alignment: .top) {
                        if index > 0 { Rectangle().fill(Color(uiColor: .separator)).frame(height: 0.5).padding(.leading, 46) }
                    }
                }
            }
            .frame(width: width)
            .background(Color(red: 242 / 255, green: 242 / 255, blue: 247 / 255), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .environment(\.colorScheme, .light)
            .dynamicTypeSize(.large)
        }

        private static let heat: [[Int]] = [
            [ 32,   0,  69,  37,  92,  70,  27,  43, 100,   0,  90],
            [  0,  62,  50,  52,   0,   0,  84,  96, 100,  33,   0],
            [  0,  93,  51,   0,   0,   0,   0,  63,   0,  38,   0],
            [  0,   0,  57,  30,  27,  91,  35,   0,  48,  55,  84],
            [ 75,   0,  58,   0,  81,  80,   0,   0,  39,   0,  77],
            [  0,   0,  99,   0,  83,  74,   0,  28,  64,  59,   0],
            [ 92,  99,  56,  30,  71,  46,  42,  60,   0,  91,  75],
        ]

        private var statsSample: some View {
            let now = Date()

            var order: [String] = []
            var sums: [String: (Color, TimeInterval)] = [:]
            for e in CalendarStore.demoToday(now: now) {
                if sums[e.title] == nil { order.append(e.title) }
                let c = Color(hex: e.colorHex) ?? .gray
                sums[e.title, default: (c, 0)].1 += e.end.timeIntervalSince(e.start)
            }
            typealias Total = (index: Int, title: String, color: Color, seconds: TimeInterval)
            var totals: [Total] = []
            for (i, title) in order.enumerated() {
                let v: (Color, TimeInterval) = sums[title] ?? (Color.gray, 0)
                totals.append((index: i, title: title, color: v.0, seconds: v.1))
            }
            totals.sort { (a: Total, b: Total) -> Bool in
                if a.seconds != b.seconds { return a.seconds > b.seconds }
                return a.index < b.index
            }
            let top = totals.first?.seconds ?? 1
            let red = PaywallView.red
            let now7: [Double] = [5, 7, 6, 8, 7, 9, 8], prev7: [Double] = [4, 5, 6, 5, 6, 7, 6]
            let empty = Color(uiColor: .tertiarySystemFill)
            return Grid(alignment: .center, horizontalSpacing: 12, verticalSpacing: 10) {
                GridRow {

                    VStack(spacing: 9) {
                        ForEach(totals.prefix(5), id: \.title) { t in
                            HStack(spacing: 5) {
                                Circle().fill(t.color).frame(width: 8, height: 8)
                                GeometryReader { g in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(Color(uiColor: .tertiarySystemFill))
                                        Capsule().fill(t.color).frame(width: g.size.width * t.seconds / top)
                                    }
                                }
                                .frame(height: 8)
                            }
                        }
                    }
                    .frame(width: 148, height: 92)

                    Chart(Array(totals.enumerated()), id: \.element.title) { i, t in
                        SectorMark(angle: .value("Time", t.seconds), innerRadius: .ratio(0.58), angularInset: 1)
                            .foregroundStyle(t.color.opacity(1 - Double(i % 3) * 0.25))
                    }
                    .frame(width: 92, height: 92)
                    .frame(width: 148)
                }
                GridRow {

                    Chart {
                        ForEach(Array(now7.enumerated()), id: \.offset) { i, v in
                            AreaMark(x: .value("Unit", i), y: .value("Hours", v))
                                .interpolationMethod(.monotone)
                                .foregroundStyle(.linearGradient(colors: [red.opacity(0.5), red.opacity(0.04)], startPoint: .top, endPoint: .bottom))
                        }
                        ForEach(Array(now7.enumerated()), id: \.offset) { i, v in
                            LineMark(x: .value("Unit", i), y: .value("Hours", v), series: .value("Series", "now"))
                                .interpolationMethod(.monotone).foregroundStyle(red)
                                .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                        }
                        ForEach(Array(prev7.enumerated()), id: \.offset) { i, v in
                            LineMark(x: .value("Unit", i), y: .value("Hours", v), series: .value("Series", "prev"))
                                .interpolationMethod(.monotone).foregroundStyle(Color.secondary.opacity(0.8))
                                .lineStyle(StrokeStyle(lineWidth: 1.4, dash: [4, 3]))
                        }
                        RuleMark(y: .value("Average", 7)).foregroundStyle(red.opacity(0.5)).lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 3]))
                    }
                    .chartXAxis(.hidden).chartYAxis(.hidden)
                    .frame(width: 148, height: 92)

                    Canvas { ctx, size in
                        let heat = Self.heat
                        let pitch = min(size.width / CGFloat(heat[0].count), size.height / CGFloat(heat.count))
                        let side = pitch * 0.88
                        let x0 = (size.width - pitch * CGFloat(heat[0].count)) / 2 + (pitch - side) / 2
                        let y0 = (size.height - pitch * CGFloat(heat.count)) / 2 + (pitch - side) / 2
                        for (d, row) in heat.enumerated() {
                            for (c, v) in row.enumerated() {
                                let rect = CGRect(x: x0 + pitch * CGFloat(c), y: y0 + pitch * CGFloat(d), width: side, height: side)
                                ctx.fill(Path(roundedRect: rect, cornerRadius: 1.6, style: .continuous),
                                         with: .color(v > 0 ? red.opacity(0.15 + 0.85 * Double(v) / 100) : empty))
                            }
                        }
                    }
                    .frame(width: 148, height: 92)
                }

                GridRow {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6, alignment: .leading), count: 4), alignment: .leading, spacing: 4) {
                        ForEach(Array(totals.prefix(8).enumerated()), id: \.element.title) { i, t in
                            HStack(spacing: 4) {
                                Circle().fill(t.color.opacity(1 - Double(i % 3) * 0.25)).frame(width: 7, height: 7)
                                Text(t.title).font(.system(size: 10)).lineLimit(1).minimumScaleFactor(0.7)
                            }
                        }
                    }
                    .frame(width: 308)
                    .gridCellColumns(2)
                }
            }

            .frame(width: 308)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }

        private var colorsSample: some View {

            let combos: [(WidgetBackground, WidgetBackground)] = [(.nightGlow, .nightGlow), (.sandLayers, .white), (.blueLayers, .blueLayers),
                                                                 (.vintageCloth, .white), (.cordovan, .cordovan), (.burntPaper, .white)]
            let top: [WidgetBackground] = [.nightGlow, .sandLayers, .blueLayers, .vintageCloth, .cordovan, .burntPaper, .brushedSteel, .photo]
            let bottom: [WidgetBackground] = [.sky, .mint, .charcoal, .navy, .teal, .forest, .bordeaux, .purple]
            let size = WidgetSample.size(.small)
            let side: CGFloat = 92
            let k = side / size.width

            return VStack(spacing: 9.25) {
                colorDots(top)
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(side), spacing: 12), count: 3), spacing: 12) {
                    ForEach(Array(combos.enumerated()), id: \.offset) { _, c in
                        WheelWidgetView(entry: entry(scale: .year, background: c.0, dial: c.1), sampleKind: .small)
                            .frame(width: size.width, height: size.height)
                            .background { PatternFill(style: c.0, square: true) }
                            .environment(\.colorScheme, c.0.scheme ?? .light)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .scaleEffect(k)
                            .frame(width: side, height: side)
                    }
                }
                colorDots(bottom)
            }
            .padding(.vertical, -6.75)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }

        private func colorDots(_ colors: [WidgetBackground]) -> some View {
            HStack(spacing: 0) {
                ForEach(Array(colors.enumerated()), id: \.offset) { i, c in
                    if i > 0 { Spacer(minLength: 0) }
                    if c == .photo {

                        Circle().fill(Color(red: 200 / 255, green: 200 / 255, blue: 204 / 255))
                            .overlay(Image(systemName: "photo.badge.plus").font(.system(size: 26 * 0.45)).foregroundStyle(WheelPainter.red))
                            .overlay(Circle().strokeBorder(Color(uiColor: .systemGray3), lineWidth: 1))
                            .frame(width: 26, height: 26)
                    } else {
                        ColorSwatch(color: c, size: 26)
                    }
                }
            }
            .frame(width: 300)
            .environment(\.colorScheme, .light)
        }

        private func wheelSample(_ spec: WheelSpec, dimPast: Bool = false, handLabel: Bool = false, regions: Bool = false, side: CGFloat = 250) -> some View {

            return Canvas { ctx, size in
                let painter = WheelPainter(spec: spec, k: size.width / G.base, dimPast: dimPast, handLabel: handLabel)
                painter.drawBase(&ctx)
                if regions, let b = spec.rollUntil, b > 0 { SampleWheelCard.drawRegions(&ctx, painter: painter, until: b, textScale: SampleWheelCard.regionTextScale, arrows: true) }
            }
            .frame(width: side * G.base / (G.platter * 2), height: side * G.base / (G.platter * 2))
            .frame(width: side, height: side)
            .background(Circle().fill(Color.white).frame(width: side, height: side))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }

        private var viewsSample: some View {
            let size = WidgetSample.size(.small)

            let k: CGFloat = 170 / size.width
            func one(_ scale: Scale) -> some View {
                VStack(spacing: 8) {
                    WheelWidgetView(entry: entry(scale: scale), sampleKind: .small)
                        .frame(width: size.width, height: size.height)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.black.opacity(0.08), lineWidth: 1))
                        .scaleEffect(k)
                        .frame(width: size.width * k, height: size.height * k)
                    Text(scale.viewName).font(.footnote.weight(.semibold)).foregroundStyle(.black)
                }
            }

            return VStack(spacing: 14) {
                ScaleTabsSample(scales: [.year, .day], on: .year)
                    .frame(width: 384)
                    .environment(\.colorScheme, .light)
                HStack(spacing: 10) {
                    one(.year)
                    Image(systemName: "arrow.left.arrow.right").font(.system(size: 20, weight: .semibold)).foregroundStyle(.gray)
                        .frame(width: 24)
                    one(.day)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }

        private var calendarSample: some View {
            let now = Date()
            let cal = Calendar.spider
            let month = cal.dateInterval(of: .month, for: now)!
            func day(_ d: Int) -> Date { cal.date(byAdding: .day, value: d - 1, to: month.start)! }
            func ev(_ key: String.LocalizationValue, _ d: Int, _ n: Int, _ hex: String) -> SpiderEvent {
                SpiderEvent(title: String(localized: key, bundle: .localized), start: day(d), end: cal.date(byAdding: .day, value: n, to: day(d))!, allDay: true, colorHex: hex)
            }
            let events = CalendarStore.demoYear(now: now).filter(\.allDay)
                + [ev("Meeting", 2, 1, "#4285F4"), ev("Event", 12, 2, "#E67C73"), ev("Meeting", 15, 1, "#4285F4"), ev("Event", 28, 1, "#E67C73")]
            let spec = WheelSpec.build(scale: .month, anchor: now, events: events, now: now)

            let side: CGFloat = 320
            return VStack(spacing: 10) {
                Color.clear.frame(height: 225)
                    .overlay(alignment: .bottom) {
                        Canvas { ctx, size in
                            WheelPainter(spec: spec, k: size.width / G.base, dimPast: false).drawBase(&ctx)
                        }
                        .frame(width: side * G.base / (G.platter * 2), height: side * G.base / (G.platter * 2))
                        .frame(width: side, height: side)
                        .offset(y: 4)
                    }
                    .clipped()
                    .padding(.horizontal, -8)
                CalendarServicesRow().font(.footnote).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.top, -8)
        }
    }

    private static let fallbackPrice: [String: String] = [
        PlusStore.yearlyID: "¥2,800", PlusStore.monthlyID: "¥600", PlusStore.lifetimeID: "¥4,400",
    ]

    private func price(_ id: String) -> String? {
        plus.product(id)?.displayPrice ?? (plus.storefrontJP ? Self.fallbackPrice[id] : nil)
    }

    private var plans: some View {
        VStack(spacing: 10) {
            planCard(PlusStore.yearlyID, title: "Yearly", unit: "/ year",
                     badge: plus.trialPeriod.map { String(localized: "\($0) free", bundle: .localized) })
            planCard(PlusStore.monthlyID, title: "Monthly", unit: "/ month", badge: nil)
            planCard(PlusStore.lifetimeID, title: "Lifetime", unit: "One-time", badge: nil)
        }
    }

    private func planCard(_ id: String, title: LocalizedStringKey, unit: LocalizedStringKey, badge: String?) -> some View {
        let on = selected == id
        return ZStack(alignment: .top) {
            Button { selected = id } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title).font(.system(size: 14, weight: .bold)).foregroundStyle(.black)
                        if let text = priceText(id) {
                            Text(text)
                                .font(.system(size: 13, weight: id == PlusStore.yearlyID ? .semibold : .regular))
                                .foregroundStyle(id == PlusStore.yearlyID ? Self.red : .black.opacity(0.6))
                        }

                        Text(id == PlusStore.lifetimeID ? "One-time payment. No renewal." : "Renews automatically. Cancel anytime.")
                            .font(.system(size: 13)).foregroundStyle(.black.opacity(0.6))
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        if let p = price(id) {
                            Text(verbatim: p).font(.system(size: 18, weight: .bold)).foregroundStyle(.black)
                        } else {
                            ProgressView().tint(.black).frame(height: 22)
                        }
                        Text(unit).font(.system(size: 10)).foregroundStyle(.black.opacity(0.6))
                    }
                }
                .padding(.vertical, 14).padding(.horizontal, 16)
                .background(on ? Color.white : Color.white.opacity(0.6), in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(on ? Self.red : Color.black.opacity(0.12), lineWidth: on ? 2.5 : 0.5))
                .contentShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("paywall.plan.\(id)")
            if let badge {
                Text(verbatim: badge)
                    .font(.system(size: 9, weight: .bold)).foregroundStyle(.white)
                    .padding(.vertical, 2).padding(.horizontal, 8)
                    .background(Self.red, in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.white, lineWidth: 1))
                    .offset(y: -10)
            }
        }
    }

    private func priceText(_ id: String) -> String? {
        guard let p = price(id) else { return nil }
        switch id {
        case PlusStore.yearlyID:

            if let trial = plus.trialPeriod {
                return String(localized: "\(trial) free, then \(p) / year", bundle: .localized)
            }
            return String(localized: "\(p) / year", bundle: .localized)
        case PlusStore.monthlyID: return String(localized: "\(p) / month", bundle: .localized)
        default: return String(localized: "\(p) once", bundle: .localized)
        }
    }

    private var ctaTitle: String {
        if selected == PlusStore.yearlyID, let trial = plus.trialPeriod {
            return String(localized: "Start Free Trial (\(trial))", bundle: .localized)
        }
        return String(localized: "Continue", bundle: .localized)
    }

    private var ctaButton: some View {
        Button {
            guard let product = plus.product(selected) else {

                Task { await plus.load() }
                return
            }
            Task {
                await plus.purchase(product)

                if plus.isFull && !plus.isTrial { dismiss() }
            }
        } label: {
            Group {
                if plus.purchasing { ProgressView().tint(Self.red) }
                else {
                    Text(verbatim: ctaTitle)
                        .font(.system(size: 15, weight: .bold)).foregroundStyle(Self.red)
                }
            }
            .frame(maxWidth: .infinity).frame(height: 50)
            .background(Color.white, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)

        .disabled(inFlight)
        .accessibilityIdentifier("paywall.cta")
    }

    private var planNote: some View {
        VStack(alignment: .leading, spacing: 4) {

            if let p = price(selected) {
                switch selected {
                case PlusStore.yearlyID: Text("・\(p) / year is charged automatically.")
                case PlusStore.monthlyID: Text("・\(p) / month is charged automatically.")
                default: Text("・\(p) is charged once.")
                }
            }
            Text("・Subscriptions renew automatically. Unless canceled at least 24 hours before the end of the current period, they renew at the same price for the same period.")
            Text("・Cancel anytime in Subscriptions in the Settings app.")
            Text("・The Lifetime plan is a one-time payment and does not renew.")
        }
        .font(.system(size: 12)).foregroundStyle(.white.opacity(0.8))
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var restoreRow: some View {
        Button { Task { await plus.restore() } } label: {
            Text(plus.restoring ? "Restoring…" : "Restore Purchases")
                .font(.footnote).foregroundStyle(.white.opacity(0.85))
                .frame(maxWidth: .infinity).frame(height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(inFlight)
        .accessibilityIdentifier("paywall.restore")
    }

    private var legalLinks: some View {
        VStack(spacing: 6) {
            Link(destination: SettingsView.termsURL) {
                Text("Terms of Use (EULA)")
                    .font(.system(size: 13)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).frame(height: 26)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("paywall.terms")
            Link(destination: SettingsView.privacyURL) {
                Text("Privacy Policy")
                    .font(.system(size: 13)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).frame(height: 26)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

struct CheckItemsRow: View {
    let items: [Text]

    static let iconGap: CGFloat = 2

    var body: some View {
        ViewThatFits(in: .horizontal) {
            row(Array(items.indices))
            VStack(alignment: .leading, spacing: 4) {
                row(Array(items.indices.prefix(2)))
                row(Array(items.indices.dropFirst(2)))
            }
            VStack(alignment: .leading, spacing: 4) { ForEach(Array(items.indices), id: \.self) { item($0) } }
        }
    }

    private func row(_ indices: [Int]) -> some View {
        HStack(spacing: 12) { ForEach(indices, id: \.self) { item($0) } }
    }

    private func item(_ i: Int) -> some View {
        HStack(alignment: .center, spacing: Self.iconGap) {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            items[i]
        }
        .fixedSize()
        .accessibilityElement(children: .combine)
    }
}

private struct DeferredSample<Content: View>: View {

    let order: Int
    @ViewBuilder let content: () -> Content
    @State private var ready = false

    var body: some View {
        ZStack {
            if ready { content() }
        }
        .task {
            guard !ready else { return }
            try? await Task.sleep(for: .milliseconds(450 + 70 * order))
            ready = true
        }
    }
}

@MainActor
private final class SampleEntries {
    private var made: [Scale: (now: Date, spec: WheelSpec?, upcoming: [Occurrence])] = [:]

    nonisolated init() {}

    func entry(scale: Scale, background: WidgetBackground, dial: WidgetBackground) -> WheelEntry {
        #if DEBUG
        if PaywallProbe.noCache { made[scale] = nil }
        #endif
        let m: (now: Date, spec: WheelSpec?, upcoming: [Occurrence])
        if let hit = made[scale] {
            m = hit
        } else {
            let now = Date()

            let events = CalendarStore.demoYear(now: now) + CalendarStore.demoToday(now: now)
            m = (now, WheelSpec.build(scale: scale, anchor: now, events: events, now: now), events.upcoming(from: now, scale: scale, limit: 8))
            made[scale] = m
            #if DEBUG
            OpenBench.mark("entry \(scale.rawValue)")
            #endif
        }
        return WheelEntry(date: m.now, spec: m.spec, plus: true, dimPast: false, background: background, dial: dial, upcoming: m.upcoming)
    }
}

#if DEBUG

enum PaywallProbe {
    static let flags = UserDefaults.standard.integer(forKey: "SpiderPaywallProbe")
    static let noCache = flags & 1 != 0
    static let noSmalls = flags & 2 != 0
    static let noWall = flags & 4 != 0
}
#endif

@MainActor
private struct CountdownSample {
    let now: Date

    let focus: [Occurrence]

    let entry: WheelEntry

    private static var cached: (day: Date, sample: CountdownSample)?
    static func current() -> CountdownSample {
        let day = Calendar.spider.startOfDay(for: Date())
        if let cached, cached.day == day { return cached.sample }
        let sample = make()
        cached = (day, sample)
        return sample
    }

    private static func make() -> CountdownSample {
        let cal = Calendar.spider

        let now = cal.date(bySettingHour: 21, minute: 0, second: 0, of: Date()) ?? Date()
        var events = CalendarStore.demoYear(now: now) + CalendarStore.demoToday(now: now)
        let ahead = DateInterval(start: now, end: cal.date(byAdding: .day, value: 200, to: now)!)
        let picked = Set(events.occurrences(in: ahead).filter { $0.allDay && $0.start > now }.prefix(2).map(\.event.id))
        for i in events.indices where picked.contains(events[i].id) { events[i].countdown = true }
        let all = events.occurrences(in: DateInterval(start: now.addingTimeInterval(-86_400), end: ahead.end)).filter { $0.end > now }
        let focus = all.filter { $0.event.countdown == true && $0.start > now }.prefix(2)
        let others = all.filter { $0.event.countdown != true }

        let rows = (Array(others.dropFirst(3).prefix(2)) + focus).sorted { $0.start < $1.start }
        let spec = WheelSpec.build(scale: .day, anchor: now, events: events, now: now)
        let entry = WheelEntry(date: now, spec: spec, plus: true, dimPast: false, background: .white, dial: .white,
                               upcoming: Array(others.prefix(3)) + rows)
        return CountdownSample(now: now, focus: Array(focus), entry: entry)
    }
}

struct CountdownPreviewPlates: View {

    var later: Int? = nil

    static let size = CGSize(width: 340, height: 285)

    var body: some View {
        let listW: CGFloat = 353
        let ks = 308 / listW
        let top = (2 * 44 * ks).rounded() + 24

        let bottom = Self.size.height - top - 10
        VStack(spacing: 10) {
            Group {
                if let later { DeferredSample(order: later) { PaywallView.PreviewStrip.countdownList(CountdownSample.current(), width: listW).scaleEffect(ks) } }
                else { PaywallView.PreviewStrip.countdownList(CountdownSample.current(), width: listW).scaleEffect(ks) }
            }
            .frame(width: Self.size.width, height: top)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Color.black.opacity(0.10), lineWidth: 1.6))
            Group {
                if let later { DeferredSample(order: later) { PaywallView.PreviewStrip.homeWidget(CountdownSample.current().entry, .medium, width: 308) } }
                else { PaywallView.PreviewStrip.homeWidget(CountdownSample.current().entry, .medium, width: 308) }
            }
            .frame(width: Self.size.width, height: bottom)
            .background { Image("paywall_wall").resizable().scaledToFill() }
            .clipShape(RoundedRectangle(cornerRadius: 26))
            .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(Color.black.opacity(0.10), lineWidth: 1.6))
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }
}
