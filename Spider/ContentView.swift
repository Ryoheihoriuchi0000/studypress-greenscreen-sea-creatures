import Charts
import EventKit
import StoreKit
import Combine
import SwiftUI
#if DEBUG
#endif

enum ActiveSheet: Identifiable {
    case settings
    case paywall
    case tagEditor(Tag)
    case eventEditor(EventDraft)

    case phoneEvent(EKEvent)

    var id: String {
        switch self {
        case .settings: "settings"
        case .paywall: "paywall"
        case .tagEditor(let t): "tag-\(t.id)"
        case .eventEditor(let d): "event-\(d.id)"
        case .phoneEvent(let e): "phone-\(e.eventIdentifier ?? "")"
        }
    }
}

func symbolName(_ preferred: String, fallback: String) -> String {
    UIImage(systemName: preferred) != nil ? preferred : fallback
}

struct ContentView: View {
    @Environment(CalendarStore.self) private var store
    @Environment(TagStore.self) private var tagStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var wasInBackground = false

    @State private var pendingPaywall = false

    @State private var paywallAfterAd = false

    @State private var launchCover = AdService.shared.beginColdStart()

    @State private var launchCoverThisLaunch = false

    @ObservedObject private var device = DeviceAppearance.shared
    private var deviceScheme: ColorScheme { device.scheme }
    @ObservedObject private var tracking = TrackingGate.shared
    @ObservedObject private var notice = UpdateNotice.shared
    @Environment(\.requestReview) private var requestReview

    @AppStorage(Localizer.key, store: SharedStore.defaults) private var language = AppLanguage.system.rawValue

    @AppStorage("scale", store: SharedStore.appDefaults) private var scale: Scale = .month
    @State private var anchor = Date()
    @State private var now = Date()
    @State private var spec: WheelSpec?

    @State private var specKey = ""

    @State private var swipeOffset: CGFloat = 0
    @State private var swipeNeighbors: (next: WheelSpec, previous: WheelSpec)?

    @State private var pageOffset: CGFloat = 0
    @State private var pageNeighbors: (next: WheelSpec, previous: WheelSpec)?

    @State private var pickerScale: Scale?

    @State private var settingsRev = 0

    private var displayOK: Bool { SharedStore.displayFree(plus: plus.isFull) }

    private var visibleScales: [Scale] {
        _ = settingsRev
        let hidden = displayOK ? SharedStore.hiddenScalesStored : []
        let shown = Scale.allCases.filter { !hidden.contains($0) }
        return shown.isEmpty ? Scale.allCases : shown
    }

    @State private var dateBlockHeight: CGFloat = 22
    private var barHeight: CGFloat { Self.spacing + dateBlockHeight }
    @State private var upcoming: [Occurrence] = []
    @State private var selection: WheelSelection?
    @State private var sheet: ActiveSheet?
    @State private var showStats = false

    @State private var noticeOnScreen = false

    @State private var trialOnScreen = false

    @State private var trialDays = PlusTrial.defaultDays

    @State private var trialEndOnScreen = false
    @State private var trialEndShownThisLaunch = false
    @State private var showPanel = false
    @State private var choices: [Occurrence] = []
    @State private var showChoices = false

    private var dimPast: Bool { _ = settingsRev; return SharedStore.dimPastStored && displayOK }
    private var yearGrid: Bool { _ = settingsRev; return SharedStore.yearGridStored && displayOK }
    private func rollingNow(_ s: Scale) -> Bool { SharedStore.rollingStored(s) && displayOK }

    private var rollKey: String {
        _ = settingsRev
        return Scale.allCases.map { "\($0.rawValue)\(rollingNow($0) ? SharedStore.rollTo($0) : -1)" }.joined(separator: ",")
    }
    @State private var yearGridMonday = SharedStore.yearGridMonday
    @State private var fastDrag = SharedStore.fastDrag

    @State private var settingsOpensOverlap = false

    @State private var settingsOpensYearGrid = false
    @State private var settingsOpensDisplay = false
    @State private var settingsOpensTags = false
    @AppStorage(SharedStore.backgroundKey, store: SharedStore.defaults) private var pickedBackground: WidgetBackground = .automatic
    @AppStorage(SharedStore.dialKey, store: SharedStore.defaults) private var pickedDial: WidgetBackground = .automatic

    @AppStorage(WatchFrame.key, store: SharedStore.appDefaults) private var pickedFrame: WatchFrame = .none
    @AppStorage(WatchDial.key, store: SharedStore.appDefaults) private var pickedWatchDial: WatchDial = .black
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject private var plus = PlusStore.shared
    private var watch: WatchDesign { WatchDesign.shown(pickedFrame, pickedWatchDial, plus: plus.isFull) }

    private var watchTurns: Bool { watch.isOn && !reduceMotion }

    private var background: WidgetBackground { SharedStore.shownColor(pickedBackground, plus: plus.isFull) }
    private var dial: WidgetBackground { SharedStore.shownColor(pickedDial, plus: plus.isFull) }
    @State private var dragging: (tag: Tag, point: CGPoint)?

    @State private var dragFocus: Int?
    @State private var warpSpec: WheelSpec?

    private var shownSpec: WheelSpec? { dragFocus != nil ? (warpSpec ?? spec) : spec }

    @State private var pendingDrop: SpiderEvent?

    @State private var pendingMove: PendingMove?

    @State private var tagChoice: Tag?
    @State private var wheelFrame: CGRect = .zero

    @State private var wheelGlobal: CGRect = .zero

    @StateObject private var coach = TutorialCoach()
    @Namespace private var scaleSpace

    var body: some View {
        sized

        .ignoresSafeArea(.keyboard)
        .id(language)

        .tint(WheelPainter.red)
        #if DEBUG

        .overlay(alignment: .topLeading) {
            if SharedStore.isUITest {
                Color.clear.frame(width: 1, height: 1)
                    .allowsHitTesting(false)
                    .accessibilityElement()
                    .accessibilityLabel(Text(verbatim: uiTestState))
                    .accessibilityIdentifier("uitest.state")
            }
        }
        #endif

        .onPreferenceChange(TutorialAnchorKey.self) { coach.anchors = $0 }

        .overlay {
            if selection != nil {
                GeometryReader { geo in
                    let o = geo.frame(in: .global).origin
                    Color.clear
                        .contentShape(SelectionShield(hole: wheelGlobal.offsetBy(dx: -o.x, dy: -o.y)), eoFill: true)
                        .gesture(DragGesture(minimumDistance: 0).onEnded { _ in
                            withAnimation(.snappy) { selection = nil }
                        })
                }
                .ignoresSafeArea()
            }
        }
        .overlay {
            if coach.isActive {
                TutorialOverlay(coach: coach) { TutorialCoach.markCompleted() }
                    .debugScreenFrame()
                    .ignoresSafeArea()
            }
        }
        .onAppear {

            showVisibleScale()
        }

        .task(id: tracking.settled || SharedStore.isUITest) {
            guard tracking.settled || SharedStore.isUITest,
                  !TutorialCoach.hasCompleted, !coach.isActive, !TutorialCoach.isScenarioLaunch else { return }
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled, !TutorialCoach.hasCompleted, !coach.isActive else { return }
            coach.start()
        }
        #if DEBUG

        .task { await openForShot() }

        .task { await exportYearGridWheel() }

        .overlay {
            switch UserDefaults.standard.string(forKey: "SpiderShotOpen") {
            case "widget":
                ZStack {
                    Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
                    VStack(spacing: 24) {
                        WidgetSample(kind: .large, scale: .month, width: 380)
                        WidgetSample(kind: .medium, scale: .day, width: 380)
                    }
                }
            case "widgets":

                ZStack {
                    Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
                    VStack(spacing: 16) {
                        WidgetSample(kind: .large, scale: .year, width: 380, grid: true)
                        WidgetSample(kind: .medium, scale: .year, width: 380, grid: false)
                        HStack(spacing: 16) {
                            WidgetSample(kind: .small, scale: .day, width: 182)
                            WidgetSample(kind: .small, scale: .month, width: 182)
                        }
                    }
                }
            case "halves", "halvesLate", "halvesNext":

                HalfSamples(edge: UserDefaults.standard.string(forKey: "SpiderShotOpen") ?? "")
            case "statsArt":
                StatsArt()
            case "widgetsPad":

                ZStack(alignment: .top) {
                    Color(uiColor: .systemGroupedBackground)
                    VStack(spacing: 20) {
                        WidgetSample(kind: .extraLarge, scale: .month, width: 980)
                        HStack(alignment: .top, spacing: 20) {
                            WidgetSample(kind: .large, scale: .year, width: 480, grid: true)
                            VStack(spacing: 20) {
                                WidgetSample(kind: .medium, scale: .year, width: 480, grid: false)
                                HStack(spacing: 20) {
                                    WidgetSample(kind: .small, scale: .day, width: 230)
                                    WidgetSample(kind: .small, scale: .month, width: 230)
                                }
                            }
                        }
                    }
                    .padding(.top, 80)
                }
                .ignoresSafeArea()
            case "wheel":

                if let spec {
                    ZStack {
                        Color.white.ignoresSafeArea()
                        WheelPreview(spec: spec, side: 396, dimPast: false, dial: .white)
                        Canvas { ctx, size in
                            WheelPainter(spec: spec, k: size.width / G.base, dimPast: false, surface: WidgetBackground.white.color).drawNow(&ctx)
                        }
                        .frame(width: 396, height: 396)
                    }
                    .environment(\.colorScheme, .light)
                }
            default:
                EmptyView()
            }
        }
        #endif

        .onReceive(NotificationCenter.default.publisher(for: .spiderStartTutorial)) { _ in
            TutorialCoach.reset()
            sheet = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { coach.start() }
        }

        .onOpenURL { url in
            if url == WheelWidgetView.paywallURL, !plus.isFull {

                if wasInBackground || launchCover { pendingPaywall = true } else { sheet = .paywall }
            }
            openWidgetScale(url)
        }
        .sheet(item: $sheet, onDismiss: reloadSettings) { sheet in

            Group {
            switch sheet {
            case .settings:
                SettingsView(opensOverlap: settingsOpensOverlap, opensYearGrid: settingsOpensYearGrid, opensDisplay: settingsOpensDisplay, opensTags: settingsOpensTags)
            case .paywall:
                PaywallView()

            case .tagEditor(let tag):
                TagEditor(tag: tag).id(tag.id)
            case .eventEditor(let draft):
                EventEditor(draft: draft) { noteCreatedForAds() }.id(draft.id)
            case .phoneEvent(let event):
                PhoneEventView(event: event)
                    .ignoresSafeArea()
                    .id(event.eventIdentifier ?? "")
            }
            }
            .preferredColorScheme(deviceScheme)
            .debugScreenFrame()
        }
        .fullScreenCover(isPresented: $showStats) {

            StatsView(initialScale: scale, anchor: anchor)
                .preferredColorScheme(deviceScheme)
                .debugScreenFrame()
        }
        .confirmationDialog("This overlaps an event.", isPresented: Binding(get: { pendingDrop != nil }, set: { if !$0 { pendingDrop = nil } }),
                            titleVisibility: .visible, presenting: pendingDrop) { new in
            Button("Add Side by Side") { finishDrop(new, cutIn: false) }
            Button("Add by Overwriting") { finishDrop(new, cutIn: true) }
            Button("Cancel", role: .cancel) { pendingDrop = nil }
        }

        .modifier(MoveOverlapDialog(pending: $pendingMove, choose: { finishMove($0, overwrite: $1) }, cancel: { cancelMove() }))

        .confirmationDialog(Text(verbatim: tagChoice?.name ?? ""), isPresented: Binding(get: { tagChoice != nil }, set: { if !$0 { tagChoice = nil } }),
                            titleVisibility: .visible, presenting: tagChoice) { tag in
            Button("Add Event") { addFromTag(tag) }.accessibilityIdentifier("TagChoice.add")
            Button("Edit Tag") { sheet = .tagEditor(tag) }.accessibilityIdentifier("TagChoice.edit")
            Button("Cancel", role: .cancel) { tagChoice = nil }
        }
        .confirmationDialog("Choose an Event", isPresented: $showChoices, titleVisibility: .visible) {
            ForEach(choices) { occurrence in
                Button(occurrence.title) { openEditor(occurrence) }
            }
        }
        .task(id: refreshKey) { rebuild() }
        .task {
            var tick: Double = 30
            #if DEBUG

            if let t = ProcessInfo.processInfo.environment["SPIDER_UITEST_NOW_TICK"].flatMap(Double.init) { tick = t }
            #endif
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(tick))
                now = Date()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { now = Date(); device.watch() }

            if phase == .background { wasInBackground = true }
            if phase == .active, wasInBackground { openedFromBackground() }
        }

        .task {
            try? await Task.sleep(for: .seconds(3))
            guard !SpiderATT.askedThisLaunch, !notice.shownThisLaunch, !notice.isPresented, !launchCoverThisLaunch,
                  coach.currentStep == nil, TutorialCoach.hasCompleted,
                  !trialEndShownThisLaunch, !(PlusTrial.endNoticeDue && !plus.isFull) else { return }
            if ReviewPrompt.shouldAsk(eventCount: store.events.count) { requestReview() }
        }

        .task(id: tracking.settled) {
            if tracking.settled { notice.checkOnLaunch(hasEvents: !store.events.isEmpty) }
        }

        .onReceive(Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()) { _ in

            offerTrialIfDue()

            offerTrialEndIfDue()

            guard notice.isPresented, !noticeOnScreen, tracking.settled, scenePhase == .active, !launchCover,
                  !coach.isActive, sheet == nil, !showStats, !UIApplication.somethingPresented else { return }
            noticeOnScreen = true

            WidgetTrace.note("notice shown")
        }
        .onChange(of: notice.isPresented) { _, on in if !on { noticeOnScreen = false } }
        .overlay {
            if noticeOnScreen {
                ZStack {
                    Color.black.opacity(0.35).ignoresSafeArea()
                        .onTapGesture { notice.dismiss() }
                    UpdateNoticeCard(unlockPage: notice.unlockPage, onClose: { notice.dismiss() }, onOpenOverlap: {
                        notice.dismiss()
                        settingsOpensOverlap = true
                        sheet = .settings
                    }, onOpenYearGrid: {
                        notice.dismiss()
                        settingsOpensYearGrid = true
                        sheet = .settings
                    }, onOpenDisplay: {
                        notice.dismiss()
                        settingsOpensDisplay = true
                        sheet = .settings
                    }, onOpenTags: {
                        notice.dismiss()
                        settingsOpensTags = true
                        sheet = .settings
                    })
                        .padding(.horizontal, 28)
                }
                .transition(.opacity)
            }
            if trialOnScreen { trialPop }
            if trialEndOnScreen { trialEndPop }
        }
        .animation(.easeOut(duration: 0.2), value: trialEndOnScreen)
        .animation(.easeOut(duration: 0.2), value: noticeOnScreen)
        .animation(.easeOut(duration: 0.2), value: trialOnScreen)
    }

    private var trialPop: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
                .onTapGesture { closeTrialPop() }
            TrialOfferCard(existing: false, days: trialDays, onClose: { closeTrialPop() })
                .padding(.horizontal, 28)
        }
        .transition(.opacity)
    }

    private func closeTrialPop() {
        guard trialOnScreen else { return }
        trialOnScreen = false
        PlusTrial.acceptOffer(days: trialDays)
    }

    private func offerTrialIfDue() {
        guard !trialOnScreen, PlusTrial.offerDue, !plus.isFull, tracking.settled, scenePhase == .active, !launchCover,
              !coach.isActive, sheet == nil, !showStats, !notice.isPresented, !noticeOnScreen,
              !UIApplication.somethingPresented else { return }
        trialDays = PlusTrial.days
        trialOnScreen = true
        WidgetTrace.note("trial offer shown")
    }

    private var trialEndPop: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
                .onTapGesture { trialEndOnScreen = false }
            TrialEndCard(onPlans: { trialEndOnScreen = false; sheet = .paywall }, onClose: { trialEndOnScreen = false })
                .padding(.horizontal, 28)
        }

        .debugScreenFrame()
        .transition(.opacity)
    }

    private func offerTrialEndIfDue() {
        guard !trialEndOnScreen, PlusTrial.endNoticeDue else { return }

        if plus.activePlan != nil { PlusTrial.markEndShown(); return }
        guard !plus.isFull, !trialOnScreen, tracking.settled, scenePhase == .active, !launchCover, !pendingPaywall,
              !coach.isActive, sheet == nil, !showStats, !notice.isPresented, !noticeOnScreen,
              !UIApplication.somethingPresented else { return }
        PlusTrial.markEndShown()
        trialEndShownThisLaunch = true
        trialEndOnScreen = true
        WidgetTrace.note("trial end shown")
    }

    private var shownDial: WidgetBackground { dial }

    private var refreshKey: String {
        let minute = Int(now.timeIntervalSince1970 / 60)
        return "\(scale.rawValue)|\(periodStart.timeIntervalSince1970)|\(store.revision)|\(minute)|\(yearGrid)|\(yearGridMonday)|\(dimPast)|\(rollKey)"
    }

    private var cardScheme: ColorScheme { background == .automatic ? (background.scheme ?? deviceScheme) : deviceScheme }

    private var cardColor: Color {

        background == .automatic ? Color(uiColor: .secondarySystemBackground) : Color(uiColor: .systemBackground)
    }

    private var periodStart: Date {
        Calendar.spider.scaleInterval(scale, for: anchor)!.start
    }

    private var sized: some View {
        main.debugScreenFrame()
            .onChange(of: plus.isFull, initial: true) { _, _ in showVisibleScale() }

            .overlay { if launchCover { LaunchAdCover().transition(.opacity) } }

            .onReceive(AdService.shared.$openAdShowing.dropFirst()) { showing in openAdShowingChanged(showing) }

            .task { await runLaunchCover() }
    }

    private var main: some View {
        GeometryReader { geo in
            let m = layout(geo.size)
            VStack(spacing: 0) {

                topBar(leading: m.edge / m.topK, trailing: (m.landscape ? m.listWidth + m.edge : m.edge) / m.topK)
                    .frame(width: geo.size.width / m.topK)
                    .scaleEffect(m.topK, anchor: .topLeading)
                    .frame(width: geo.size.width, height: m.top, alignment: .topLeading)
                    .zIndex(1)
                if m.landscape {

                    HStack(alignment: .top, spacing: 0) {
                        VStack(spacing: 0) {
                            scalePicker(width: m.wheelWidth - 2 * m.edge, k: m.k)
                                .padding(.vertical, m.gap)
                                .zIndex(1)
                            wheelArea(side: m.side, width: m.wheelWidth, height: m.diameter, k: m.k, edge: m.edge)
                        }
                        .frame(width: geo.size.width - m.listWidth)
                        lower(columns: 1, margin: 16)
                            .frame(width: m.listWidth)
                    }
                } else {

                    scalePicker(width: m.wheelWidth - 2 * m.edge, k: m.k)
                        .padding(.vertical, m.gap)
                        .frame(maxWidth: .infinity)
                        .zIndex(1)
                    wheelArea(side: m.side, width: m.wheelWidth, height: m.diameter, k: m.k, edge: m.edge)
                        .frame(maxWidth: .infinity)

                    lower(columns: m.pad ? 2 : 1, margin: m.edge)
                }
            }
        }
        .overlay {

            if let dragging {
                ZStack {
                    TagChip(tag: dragging.tag)
                        .scaleEffect(1.08)
                        .shadow(color: .black.opacity(0.2), radius: 8, y: 4)

                    if let p = dropPreview {
                        Text(Fmt.span(p.start, p.end, allDay: p.allDay, scale: scale).components(separatedBy: " · ").first ?? "")
                            .font(.footnote.weight(.medium))
                            .lineLimit(1)
                            .fixedSize()
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .glassPlate(in: Capsule())
                            .offset(y: -38)
                    }
                }

                .position(x: dragging.point.x, y: dragging.point.y - 56)
                .allowsHitTesting(false)
            }
        }

        .coordinateSpace(.named("root"))

        .onChange(of: dropPreview?.start) { old, new in
            if new != nil, old != nil, new != old { Haptic.hover() }
        }
        .background { PatternFill(style: background).ignoresSafeArea() }
        .safeAreaInset(edge: .bottom, spacing: 0) {

            BannerSlot()
                .background { background.color.ignoresSafeArea(edges: .bottom) }
        }
        .task(id: scenePhase) {

            guard scenePhase == .active else { return }

            AdService.shared.refreshRemoteSettings()
            PlusTrial.refreshRemoteDays()
            try? await Task.sleep(for: .milliseconds(600))

            guard !Task.isCancelled, scenePhase == .active else { return }
            if await SpiderATT.requestIfNeeded() { AdService.shared.startIfDue() }
        }
    }

    private struct Metrics {
        let pad: Bool
        let landscape: Bool
        let diameter: CGFloat
        let side: CGFloat

        let wheelWidth: CGFloat

        let listWidth: CGFloat

        let wheelRight: CGFloat
        let k: CGFloat

        var gap: CGFloat = 8.4

        var top: CGFloat = 0
        var topK: CGFloat = 1

        var edge: CGFloat = 24
    }

    static let buttonSide: CGFloat = 50
    static let spacing: CGFloat = 8.4

    private func layout(_ size: CGSize) -> Metrics {

        var m = layout(size, top: barHeight)
        m.top = barHeight
        guard m.pad else { return m }
        for _ in 0..<6 { m = layout(size, top: barHeight * m.k) }
        let topK = m.k
        m.top = barHeight * topK
        m.topK = topK
        return m
    }

    private func layout(_ size: CGSize, top: CGFloat) -> Metrics {
        let reach = G.platter
        let pad = UIDevice.current.userInterfaceIdiom == .pad
        let landscape = pad && size.width > size.height

        let phoneDiameter: CGFloat = 386

        let rowK = top / barHeight
        let b = Self.buttonSide * rowK, g = Self.spacing * rowK
        let row = g + b + g

        func edge(width: CGFloat, diameter: CGFloat) -> CGFloat {
            let dx = ((g + b) * (diameter + g)).squareRoot()
            return max(8 * rowK, width / 2 - b / 2 - dx)
        }
        if landscape {
            let listWidth = min(460, size.width * 0.36)
            let diameter = min(size.width - listWidth - 16, size.height - top - row - 16)
            let wheelWidth = diameter + 16
            let k = max(1, diameter / phoneDiameter)

            return Metrics(pad: pad, landscape: true, diameter: diameter, side: G.base * diameter / (2 * reach),
                           wheelWidth: wheelWidth, listWidth: max(listWidth, size.width - wheelWidth),
                           wheelRight: max(listWidth, size.width - wheelWidth), k: k,
                           gap: g, edge: edge(width: wheelWidth, diameter: diameter))
        }

        let diameter = min(size.width - 16, size.height - top - row - (pad ? 300 : 140))
        let wheelWidth = size.width
        let k = pad ? max(1, diameter / phoneDiameter) : 1
        return Metrics(pad: pad, landscape: false, diameter: diameter, side: G.base * diameter / (2 * reach),
                       wheelWidth: wheelWidth, listWidth: 0, wheelRight: (size.width - wheelWidth) / 2, k: k,
                       gap: g, edge: edge(width: wheelWidth, diameter: diameter))
    }

    private func addFromTag(_ tag: Tag) {
        openNew(CalendarStore.draft(from: tag, at: tagStart(tag)), tag: tag)
    }

    private func latestShownEnd(allDay: Bool) -> Date? {
        guard let spec = shownSpec else { return nil }
        var interval = spec.interval
        if spec.rollFrom != nil, let end = Calendar.spider.date(byAdding: scale.component, value: 1, to: interval.end) {
            interval = DateInterval(start: interval.start, end: end)
        }
        return store.occurrences(in: interval)
            .filter { $0.event.shows(in: scale) && $0.allDay == allDay && !$0.event.isExternal }
            .map(\.end).max()
    }

    private func tagStart(_ tag: Tag) -> Date {
        if tag.allDay { return latestShownEnd(allDay: true) ?? suggestedStart() }
        return latestShownEnd(allDay: false) ?? lastRecordedEnd() ?? suggestedStart()
    }

    @ViewBuilder
    private func lower(columns: Int, margin: CGFloat) -> some View {
        if showPanel {
            AddPanel(scale: scale,
                     onClose: { withAnimation(.snappy) { showPanel = false } },
                     onAddTag: addFromTag,
                     onEditTag: { sheet = .tagEditor($0) },
                     onChooseTag: { tagChoice = $0 },
                     onNewEvent: { openNew(CalendarStore.newEvent(start: suggestedStart(), scale: scale)) },
                     onDrag: { tag, point in
                         dragging = point.map { (tag, $0) }
                         updateDragFocus(point)
                     },
                     onDrop: dropTag,
                     columns: columns > 1 ? 4 : 2,
                     fastDrag: fastDrag)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        } else {
            nextList(columns: columns, margin: margin)
        }
    }

    private func topBar(leading: CGFloat, trailing: CGFloat) -> some View {
        TimelineView(.everyMinute) { context in

            let here = Calendar.spider.isDate(anchor, equalTo: context.date, toGranularity: scale.component)
            ViewThatFits(in: .horizontal) {

                HStack(alignment: .firstTextBaseline, spacing: 10) { dateText(context.date); timeText(context.date) }
                    .fixedSize()
                VStack(spacing: 0) { dateText(context.date); timeText(context.date) }
                    .fixedSize()
                VStack(spacing: 0) { dateText(context.date); timeText(context.date) }
                    .minimumScaleFactor(0.7)
            }
            .opacity(here ? 1 : 0)
            .accessibilityHidden(!here)
            .overlay {

                if !here { Text(periodText(now: context.date)).fontWeight(.semibold).fixedSize() }
            }
            .font(.body)
            .lineLimit(1)

            .padding(.bottom, -1)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { dateBlockHeight = $0 }
            .frame(maxWidth: .infinity)
            .padding(.leading, leading)
            .padding(.trailing, trailing)
            .padding(.top, Self.spacing)
        }
    }

    private func watchFlip(side: CGFloat, width: CGFloat, height: CGFloat) -> WatchFlip? {
        guard watchTurns else { return nil }

        let vertical = swipeNeighbors != nil && pageOffset == 0
        func back(_ spec: WheelSpec?, _ token: String) -> WheelPreview? {
            spec.map { WheelPreview(spec: $0, side: side, dimPast: dimPast, dial: shownDial, watch: watch, token: token) }
        }
        let k = side / G.base
        if vertical {
            return WatchFlip(watch: watch, k: k, vertical: true, degrees: Double(swipeOffset / max(height, 1)) * 180,
                             forward: back(swipeNeighbors?.next, "preview-down"), backward: back(swipeNeighbors?.previous, "preview-up"))
        }
        return WatchFlip(watch: watch, k: k, vertical: false, degrees: Double(pageOffset / max(width, 1)) * 180,
                         forward: back(pageNeighbors?.previous, "preview-right"), backward: back(pageNeighbors?.next, "preview-left"))
    }

    private func swipeSpring(commit: Bool) -> Animation {
        if watchTurns { return .spring(response: commit ? 0.55 : 0.45, dampingFraction: 0.86) }
        return commit ? .spring(response: 0.32, dampingFraction: 0.9) : .spring(response: 0.35, dampingFraction: 0.85)
    }

    private func wheelArea(side: CGFloat, width: CGFloat, height: CGFloat, k: CGFloat, edge: CGFloat) -> some View {

        let side = watch.isOn ? side * WatchFrame.fit : side
        return ZStack {
            if let spec = shownSpec {
                WheelView(token: specKey + "|w\(dragFocus ?? -1)", spec: spec, side: side, dimPast: dimPast, dial: shownDial, selection: $selection,
                          dropPreview: dropPreview,
                          onEvents: { hits in
                              if hits.count == 1 { openEditor(hits[0]) } else { choices = hits; showChoices = true }
                          },
                          onEmpty: { date, allDay in

                              openNew(CalendarStore.newEvent(start: date, scale: allDay ? .year : scale))
                          },
                          onCommit: { occurrence, start, end in commitMove(occurrence, start: start, end: end) },
                          onSwipeChanged: { dy in swipeChanged(dy) },
                          onSwipeEnded: { dy, predicted in swipeEnded(dy, predicted, distance: height) },
                          onPageChanged: { dx in pageChanged(dx) },
                          onPageEnded: { dx, predicted in pageEnded(dx, predicted, distance: width) },

                          swipeOffset: swipeOffset, swipeProgress: swipeProgress(height), pageOffset: pageOffset,
                          watch: watch, flip: watchFlip(side: side, width: width, height: height))
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("root")) } action: {
                        wheelFrame = $0
                    }
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { wheelGlobal = $0 }
                    .coachAnchor(.wheel)

                    .accessibilityAction(named: Text("Previous")) { step(-1) }
                    .accessibilityAction(named: Text("Next Period")) { step(1) }
                    .id("\(scale.rawValue)-\(periodStart.timeIntervalSince1970)")
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))

            }

            if !watchTurns, swipeOffset != 0, let n = swipeNeighbors {

                let p = swipeProgress(height)
                WheelPreview(spec: swipeOffset < 0 ? n.previous : n.next, side: side, dimPast: dimPast, dial: shownDial,
                             watch: watch, token: swipeOffset < 0 ? "preview-previous" : "preview-next")
                    .scaleEffect(0.9 + p * 0.1)
                    .opacity(0.4 + p * 0.6)
                    .offset(y: swipeOffset + (swipeOffset < 0 ? height : -height))
            }

            if !watchTurns, pageOffset != 0, let n = pageNeighbors {
                WheelPreview(spec: pageOffset < 0 ? n.next : n.previous, side: side, dimPast: dimPast, dial: shownDial,
                             watch: watch, token: pageOffset < 0 ? "preview-next" : "preview-previous")
                    .offset(x: pageOffset + (pageOffset < 0 ? width : -width))
            }
        }

        .frame(width: width, height: height)

        .mask(Rectangle().padding(.horizontal, pageOffset == 0 || watchTurns ? -24 : 0).padding(.vertical, swipeOffset == 0 || watchTurns ? -40 : 0))
        .overlay(alignment: .top) {

            if let sel = selection {
                eventBadge(sel.occurrence.title, Fmt.span(sel.start, sel.end, allDay: sel.occurrence.allDay, scale: scale))
            }
        }

        .overlay(alignment: .topLeading) {

            roundButton(symbolName("calendar.day", fallback: "calendar"), label: "Today") {
                withAnimation(.snappy) { selection = nil; anchor = Date(); now = Date() }
            }
            .coachAnchor(.today)
            .scaleEffect(k, anchor: .topLeading)
            .padding(.leading, edge)
        }
        .overlay(alignment: .topTrailing) {
            roundButton("gearshape", label: "Settings") { sheet = .settings }
                .scaleEffect(k, anchor: .topTrailing)
                .padding(.trailing, edge)
        }
        .overlay(alignment: .bottomLeading) {
            roundButton("chart.bar.xaxis", label: "Stats") { showStats = true }
                .coachAnchor(.stats)
                .scaleEffect(k, anchor: .bottomLeading)
                .padding(.leading, edge)
        }
        .overlay(alignment: .bottomTrailing) {
            roundButton(showPanel ? "xmark" : "plus", label: showPanel ? "Close" : "Add Event", tint: textTint) {
                withAnimation(.snappy) { showPanel.toggle() }
            }
            .coachAnchor(.addButton)
            .scaleEffect(k, anchor: .bottomTrailing)
            .padding(.trailing, edge)
        }
    }

    private func eventBadge(_ title: String, _ when: String) -> some View {
        ViewThatFits(in: .horizontal) {
            Text("\(title) · \(when)").lineLimit(1).fixedSize()
            VStack(spacing: 1) {
                Text(title).lineLimit(1)
                Text(when).lineLimit(1).minimumScaleFactor(0.7)
            }
        }
        .font(.subheadline)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .glassPlate(in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.horizontal, 64)
        .padding(.top, 6)
    }

    private var textTint: Color { WheelPainter.red }

    private func scalePicker(width: CGFloat, k: CGFloat) -> some View {
        HStack(spacing: 0) {

            ForEach(visibleScales) { s in
                let on = (pickerScale ?? scale) == s
                Button {
                    Haptic.tap()
                    withAnimation(.snappy) { selection = nil; scale = s }
                } label: {

                    Text(s.viewName)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(on ? textTint : Color.primary)
                        .lineLimit(1)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background {
                            if on {
                                Capsule().fill(Color(uiColor: .systemBackground))
                                    .shadow(color: .black.opacity(0.12), radius: 3, y: 1)
                                    .matchedGeometryEffect(id: "scale", in: scaleSpace)
                                    .padding(4)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .frame(width: width / k, height: Self.buttonSide)
        .glassPlate(in: Capsule())
        .scaleEffect(k, anchor: .top)
        .frame(width: width, height: Self.buttonSide * k, alignment: .top)
    }

    private func dateText(_ now: Date) -> some View {
        Text(todayText(now)).fontWeight(.semibold)
    }

    private func todayText(_ now: Date) -> AttributedString { Self.todayText(now, scale: scale) }

    static func todayText(_ now: Date, scale: Scale) -> AttributedString {
        let cal = Calendar.spider
        let style = Date.FormatStyle(locale: Localizer.locale, calendar: cal).year().month(.abbreviated).day().weekday(.abbreviated)
        var text = now.formatted(style.attributed)
        let big = markFont

        func mark(_ range: Range<AttributedString.Index>) {
            text[range].foregroundColor = WheelPainter.red
            text[range].font = big
        }
        let target: AttributeScopes.FoundationAttributes.DateFieldAttribute.Field = scale == .year ? .year : scale == .month ? .month : .day
        for run in text.runs {
            guard let field = run.foundation.dateField, field == target || ((scale == .day || scale == .week) && field == .weekday) else { continue }
            let range = run.range
            switch field {
            case .year:
                let end = range.upperBound
                let start = text.index(end, offsetByCharacters: -min(2, text[range].characters.count))
                mark(start..<end)
            case .month where !Localizer.wordMonths:

                var i = range.lowerBound
                while i < range.upperBound {
                    var next = text.index(afterCharacter: i)
                    if text.characters[i].isNumber {
                        while next < range.upperBound, text.characters[next].isNumber { next = text.index(afterCharacter: next) }
                        mark(i..<next)
                    }
                    i = next
                }
            default:
                mark(range)
            }
        }
        return text + lineHolder
    }

    private static var markFont: Font { .system(size: UIFont.preferredFont(forTextStyle: .body).pointSize + 1, weight: .semibold) }

    private static var lineHolder: AttributedString {
        var holder = AttributedString("\u{200B}")
        holder.font = markFont
        return holder
    }

    #if DEBUG

    private func exportYearGridWheel() async {
        guard UserDefaults.standard.bool(forKey: "SpiderExportWheel") else { return }
        try? await Task.sleep(for: .seconds(3))
        let spec = WheelSpec.build(scale: .year, anchor: Date(), events: store.allEvents, now: Date(), rolling: SharedStore.rolling(.year),
                                   rollTo: SharedStore.rollTo(.year), grid: true, mondayStart: yearGridMonday)
        let side = 2000 * G.base / (G.platter * 2)
        let r = ImageRenderer(content: WheelPreview(spec: spec, side: side, dimPast: false, dial: .white)
            .environment(\.colorScheme, .light))
        r.scale = 1
        guard let data = r.uiImage?.pngData(),
              let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        try? data.write(to: dir.appendingPathComponent("wheel_year_grid.png"))
        NSLog("EXPORT wheel_year_grid.png")
    }

    private func openForShot() async {

        let rounds = UserDefaults.standard.integer(forKey: "SpiderPaywallBench")
        if rounds > 0 {
            await OpenBench.run(rounds: rounds, open: { sheet = .paywall }, close: { sheet = nil })
            return
        }
        guard let what = UserDefaults.standard.string(forKey: "SpiderShotOpen") else { return }
        try? await Task.sleep(for: .seconds(1.5))
        switch what {
        case "settings": sheet = .settings
        case "paywall": sheet = .paywall

        case "notice": notice.showNow()

        case "trialend": trialEndOnScreen = true
        case "stats": showStats = true
        case "add": withAnimation(.snappy) { showPanel = true }
        case "tag": if let t = tagStore.tags.first { sheet = .tagEditor(t) }

        case _ where what.hasPrefix("drag:"):
            let q = what.split(separator: ":").dropFirst().compactMap { Double($0) }
            if q.count == 2, let t = tagStore.tags.first(where: { $0.minutes >= 60 }) ?? tagStore.tags.first, wheelFrame.width > 0 {
                let p = CGPoint(x: wheelFrame.minX + wheelFrame.width * q[0], y: wheelFrame.minY + wheelFrame.height * q[1])
                dragging = (t, p)
                updateDragFocus(p)
            }
        case "select", "edit":
            let cal = Calendar.spider
            func threeDays(_ oc: Occurrence) -> Bool {
                oc.event.allDay && cal.dateComponents([.day], from: oc.start, to: oc.end).day == 3
            }
            let item = spec?.items.first(where: { threeDays($0.occurrence) })
            if what == "select" {
                guard let item else { return }
                let oc = item.occurrence
                selection = WheelSelection(occurrence: oc, itemID: item.id, start: oc.start, end: oc.end)
            } else {

                let now = Date()
                guard let year = cal.dateInterval(of: .year, for: now),
                      let oc = item?.occurrence ?? store.occurrences(in: year)
                        .filter({ threeDays($0) && $0.start <= now })
                        .max(by: { $0.start < $1.start }) else { return }
                sheet = .eventEditor(EventDraft(event: oc.event, occurrence: oc))
            }
        default: break
        }
    }
    #endif

    private func periodText(now: Date) -> AttributedString {
        let cal = Calendar.spider
        var style = Date.FormatStyle(locale: Localizer.locale, calendar: cal)
        switch scale {
        case .year: style = style.year()
        case .month: style = style.year().month(.wide)
        case .week: style = style.year().month(.abbreviated).day()
        case .day: style = style.year().month(.abbreviated).day().weekday(.abbreviated)
        }

        let base = scale == .week ? (cal.scaleInterval(.week, for: anchor)?.start ?? anchor) : anchor
        let nowBase = scale == .week ? (cal.scaleInterval(.week, for: now)?.start ?? now) : now
        var text = base.formatted(style.attributed)
        if scale == .week, let end = cal.scaleInterval(.week, for: anchor)?.end.addingTimeInterval(-1) {
            var endStyle = Date.FormatStyle(locale: Localizer.locale, calendar: cal)
            endStyle = endStyle.month(.abbreviated).day()
            text += AttributedString("〜") + end.formatted(endStyle.attributed)
        }
        let big = Self.markFont
        func mark(_ range: Range<AttributedString.Index>) {
            text[range].foregroundColor = WheelPainter.red
            text[range].font = big
        }
        let differs: [AttributeScopes.FoundationAttributes.DateFieldAttribute.Field: Bool] = [
            .year: cal.component(.year, from: base) != cal.component(.year, from: nowBase),
            .month: cal.component(.month, from: base) != cal.component(.month, from: nowBase),
            .day: cal.component(.day, from: base) != cal.component(.day, from: nowBase),
            .weekday: scale == .day && cal.component(.day, from: anchor) != cal.component(.day, from: now),
        ]
        for run in text.runs {
            guard let field = run.foundation.dateField, differs[field] == true else { continue }
            let range = run.range
            switch field {
            case .year:

                let end = range.upperBound
                let start = text.index(end, offsetByCharacters: -min(2, text[range].characters.count))
                mark(start..<end)
            case .month where !Localizer.wordMonths:

                var i = range.lowerBound
                while i < range.upperBound {
                    var next = text.index(afterCharacter: i)
                    if text.characters[i].isNumber {
                        while next < range.upperBound, text.characters[next].isNumber { next = text.index(afterCharacter: next) }
                        mark(i..<next)
                    }
                    i = next
                }
            default:
                mark(range)
            }
        }
        return text + Self.lineHolder
    }

    private func timeText(_ now: Date) -> some View {
        Text(Fmt.time(now)).foregroundStyle(.primary).monospacedDigit()
    }

    private func roundButton(_ symbol: String, label: LocalizedStringKey, tint: Color = .primary, action: @escaping () -> Void) -> some View {
        RoundGlassButton(symbol: symbol, label: label, tint: tint, action: action)
    }

    private func nextList(columns: Int, margin: CGFloat) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {

                Text("Event List")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, margin + 16)
                if upcoming.isEmpty {
                    Text("No upcoming events.")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .padding(.horizontal, 20)
                        .background(cardColor, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                        .environment(\.colorScheme, cardScheme)
                        .padding(.horizontal, margin)
                } else {
                    let per = columns > 1 ? (upcoming.count + 1) / 2 : upcoming.count
                    HStack(alignment: .top, spacing: 12) {
                        nextCard(Array(upcoming.prefix(per)))
                        if columns > 1 {
                            nextCard(Array(upcoming.dropFirst(per)))
                        }
                    }
                    .padding(.horizontal, margin)
                }
            }
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }

    private func nextCard(_ list: [Occurrence]) -> some View {

        let font = UIFont.monospacedDigitSystemFont(ofSize: UIFont.preferredFont(forTextStyle: .subheadline).pointSize, weight: .regular)
        func width(_ t: String) -> CGFloat { ceil((t as NSString).size(withAttributes: [.font: font]).width) + 1 }
        let parts = list.map { Fmt.whenParts($0, now: now) }
        let whenW = parts.filter { $0.length != nil }.map { width($0.when) }.max() ?? 0
        let lengthW = parts.compactMap(\.length).map(width).max() ?? 0
        let gap: CGFloat = 8

        let block = whenW > 0 ? whenW + gap + lengthW : 0

        let body = UIFont.preferredFont(forTextStyle: .subheadline).pointSize
        func nameText(_ event: Occurrence, live: Bool) -> some View {
            Text(event.title)
                .foregroundStyle(live ? WheelPainter.red : .primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }

        @ViewBuilder func countdownLine(_ event: Occurrence) -> some View {
            if plus.isFull, let left = Fmt.countdown(event, now: now) {
                Text(Fmt.countdownText(left, color: event.color, bold: .caption.weight(.bold).monospacedDigit()))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(1)
                    .accessibilityIdentifier("countdown.\(event.title)")
            }
        }
        @ViewBuilder func row(_ event: Occurrence, part: (when: String, length: String?), live: Bool, fit: Int) -> some View {
            HStack(spacing: 12) {

                Group {
                    if live {

                        Image(systemName: symbolName("clock.arrow.trianglehead.clockwise.rotate.90.path.dotted", fallback: "clock.arrow.circlepath"))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(event.color)
                            .accessibilityLabel(Text("In Progress"))
                    } else {
                        Circle().fill(event.color).frame(width: 10, height: 10)
                    }
                }
                .frame(width: 14)
                if fit == 4 {

                    let date = Text(part.when)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .lineLimit(1)
                    VStack(alignment: .trailing, spacing: 1) {
                        nameText(event, live: live).frame(maxWidth: .infinity, alignment: .leading)
                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                date.fixedSize()
                                countdownLine(event)
                            }
                            VStack(alignment: .trailing, spacing: 1) {
                                date.minimumScaleFactor(0.7)
                                countdownLine(event)
                            }
                        }
                    }
                    .padding(.vertical, 6)
                } else {
                nameText(event, live: live).layoutPriority(1)
                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 1) {

                Group {
                    if let length = part.length, fit == 0 {
                        HStack(spacing: gap) {

                            Text(part.when).frame(width: whenW, alignment: .trailing)
                            Text(length).frame(width: lengthW, alignment: .trailing)
                        }
                    } else if let length = part.length, fit == 3 {
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(part.when)
                            Text(length)
                        }
                    } else if let length = part.length {
                        HStack(spacing: gap) {
                            Text(part.when)

                            Text(length).frame(width: fit == 1 ? lengthW : nil, alignment: .trailing)
                        }
                    } else {
                        Text(part.when).minimumScaleFactor(0.7)
                    }
                }
                .font(fit < 2 ? .subheadline : .system(size: body * (fit == 2 ? 0.85 : 0.7)))
                .fixedSize(horizontal: fit > 0 && part.length != nil, vertical: false)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .lineLimit(1)
                .frame(minWidth: part.length == nil || fit > 0 ? 0 : block, alignment: .trailing)
                countdownLine(event)
                }

                .layoutPriority(0.5)
                }
            }
        }
        return VStack(spacing: 0) {
            ForEach(Array(list.enumerated()), id: \.element.id) { index, event in
                Button { Haptic.tap(); openEditor(event) } label: {

                    let live = event.start <= now && now < event.end
                    let part = parts[index]

                    Group {
                        if part.length == nil {

                            ViewThatFits(in: .horizontal) {
                                row(event, part: part, live: live, fit: 0)
                                row(event, part: part, live: live, fit: 1)
                                row(event, part: part, live: live, fit: 2)
                                row(event, part: part, live: live, fit: 4)
                            }
                        } else {
                            ViewThatFits(in: .horizontal) {
                                row(event, part: part, live: live, fit: 0)
                                row(event, part: part, live: live, fit: 1)
                                row(event, part: part, live: live, fit: 2)
                                row(event, part: part, live: live, fit: 3)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .overlay(alignment: .top) {
                    if index > 0 {
                        Rectangle().fill(Color(uiColor: .separator)).frame(height: 0.5).padding(.leading, 46)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .background(cardColor, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .environment(\.colorScheme, cardScheme)
    }

    private func step(_ delta: Int) {
        let next = Calendar.spider.date(byAdding: scale.component, value: delta, to: anchor)!
        withAnimation(.snappy) {
            selection = nil
            anchor = next
        }
    }

    private func lastRecordedEnd() -> Date? {
        store.events.filter { !$0.allDay && !$0.isExternal && $0.modifiedAt != nil }
            .max { $0.modifiedAt! < $1.modifiedAt! }?.end
    }

    private func suggestedStart() -> Date {
        let cal = Calendar.spider
        let interval = cal.scaleInterval(scale, for: anchor)!
        if interval.contains(now) {
            return cal.dateInterval(of: .hour, for: now)!.end
        }
        return cal.date(bySettingHour: 9, minute: 0, second: 0, of: interval.start)!
    }

    private func openEditor(_ occurrence: Occurrence) {

        if occurrence.event.isExternal {
            if let source = store.externalSource[occurrence.event.id] { sheet = .phoneEvent(source) }
            return
        }

        let current = store.event(id: occurrence.event.id) ?? occurrence.event
        sheet = .eventEditor(EventDraft(event: current, occurrence: Occurrence(event: current, start: occurrence.start, end: occurrence.end), overlapScale: scale))
    }

    private func openNew(_ event: SpiderEvent, tag: Tag? = nil) {
        var event = event
        event.applyVisibilityDefault(scale: scale)

        if let tag { event.applyTagOptions(tag) }
        sheet = .eventEditor(EventDraft(event: event, scale: scale, overlapScale: scale))
    }

    private func dropDate(_ tag: Tag, _ point: CGPoint) -> Date? {
        guard let spec = shownSpec, wheelFrame.contains(point) else { return nil }
        let local = CGPoint(x: point.x - wheelFrame.minX, y: point.y - wheelFrame.minY)
        guard let raw = spec.date(atLocal: local, side: wheelFrame.width) else { return nil }
        let cal = Calendar.spider
        switch scale {
        case .day:
            return besideNeighbor(tag, DragStep.snap(raw))
        case .week:
            return besideNeighbor(tag, DragStep.snap(raw))
        case .month:
            return tag.allDay ? cal.startOfDay(for: raw) : besideNeighbor(tag, DragStep.snap(raw))
        case .year:
            return cal.date(bySettingHour: 9, minute: 0, second: 0, of: raw)!
        }
    }

    private func besideNeighbor(_ tag: Tag, _ start: Date) -> Date {
        let length = TimeInterval(max(5, tag.minutes) * 60)
        let window = DateInterval(start: start.addingTimeInterval(-86_400), end: start.addingTimeInterval(length + 86_400))
        let others = store.occurrences(in: window).filter { !$0.allDay && $0.end > $0.start }.map { ($0.start, $0.end) }
        return DragStep.beside(start: start, length: length, others: others)
    }

    private func updateDragFocus(_ point: CGPoint?) {
        guard let point else {

            DispatchQueue.main.async { setDragFocus(nil) }
            return
        }
        guard let spec, scale == .year || scale == .week, wheelFrame.contains(point) else { setDragFocus(nil); return }
        let k = wheelFrame.width / G.base
        let x = (point.x - wheelFrame.minX) / k - G.center, y = (point.y - wheelFrame.minY) / k - G.center
        guard hypot(x, y) > G.hub, hypot(x, y) < G.base / 2 else { setDragFocus(nil); return }
        var a = atan2(Double(x), Double(-y)) * 180 / .pi
        if a < 0 { a += 360 }

        let raw = (dragFocus != nil ? warpSpec?.warp?.inverse(a) : nil) ?? a
        setDragFocus(spec.focusIndex(atRawAngle: raw))
    }

    private func setDragFocus(_ focus: Int?) {
        guard focus != dragFocus else { return }
        guard let focus, let spec, let warp = spec.focusWarp(focus) else {
            dragFocus = nil
            warpSpec = nil
            return
        }
        warpSpec = WheelSpec.build(scale: scale, anchor: anchor, events: store.allEvents, now: spec.now, rolling: rollingNow(scale),
                                   rollTo: SharedStore.rollTo(scale), grid: yearGrid, mondayStart: yearGridMonday, warp: warp)
        dragFocus = focus
        Haptic.hover()
    }

    private var dropPreview: SpiderEvent? {
        guard let dragging, let date = dropDate(dragging.tag, dragging.point) else { return nil }
        return CalendarStore.draft(from: dragging.tag, at: date)
    }

    private func dropTag(_ tag: Tag, _ point: CGPoint) {
        guard let date = dropDate(tag, point) else { return }
        var new = CalendarStore.draft(from: tag, at: date)
        new.applyVisibilityDefault(scale: scale)
        new.applyTagOptions(tag)

        let overlaps = !store.overlapping(new, scale: scale).isEmpty
        switch SharedStore.overlapDrop {
        case .ask where overlaps:
            pendingDrop = new
        case .cutIn where overlaps:
            finishDrop(new, cutIn: true)
        default:
            finishDrop(new, cutIn: false)
        }
    }

    private func noteCreatedForAds() {
        guard !coach.isActive else { return }
        AdService.shared.noteEventCreated()
    }

    private func finishDrop(_ new: SpiderEvent, cutIn: Bool) {
        pendingDrop = nil
        if cutIn { store.cutIn(new, scale: scale) } else { store.upsert(new) }
        Haptic.drop()
        noteCreatedForAds()
    }

    private func commitMove(_ occurrence: Occurrence, start: Date, end: Date) {
        let draft = store.moved(occurrence, start: start, end: end)
        let overlaps = CalendarStore.asksOverlap(draft, editing: occurrence, scope: .thisOnly)
            && !store.overlapping(draft, editing: occurrence, scale: scale).isEmpty
        switch SharedStore.overlapDrop {
        case .ask where overlaps:
            pendingMove = PendingMove(occurrence: occurrence, start: start, end: end)
        case .cutIn where overlaps:
            store.move(occurrence, start: start, end: end, overwrite: scale)
        default:
            store.move(occurrence, start: start, end: end)
        }
    }

    private func finishMove(_ move: PendingMove, overwrite: Bool) {
        pendingMove = nil

        if var sel = selection { sel.start = move.start; sel.end = move.end; selection = sel }
        store.move(move.occurrence, start: move.start, end: move.end, overwrite: overwrite ? scale : nil)
    }

    private func cancelMove() {
        pendingMove = nil
        if var sel = selection {
            sel.start = sel.occurrence.start
            sel.end = sel.occurrence.end
            selection = sel
        }
    }

    private func displayState() -> [String: Any] {
        let start = floor(Date().timeIntervalSince1970 / 60) * 60
        var entries: [Bool] = []
        for i in 0..<15 { entries.append(SharedStore.displayFree(at: Date(timeIntervalSince1970: start + Double(i) * 60))) }
        let visible: [String] = visibleScales.map { $0.rawValue }
        var out: [String: Any] = [:]
        out["free"] = SharedStore.displayFree()
        out["grid"] = yearGrid
        out["dim"] = dimPast
        out["roll"] = rollKey
        out["hand"] = SharedStore.handLabel
        out["visible"] = visible
        out["entries"] = entries

        var scales: [String] = []
        for i in 0..<15 { scales.append(SharedStore.widgetScale(at: Date(timeIntervalSince1970: start + Double(i) * 60)).rawValue) }
        out["entryScales"] = scales
        return out
    }

    private func reloadSettings() {
        store.reloadExternal()

        settingsRev += 1
        showVisibleScale()
        yearGridMonday = SharedStore.yearGridMonday
        fastDrag = SharedStore.fastDrag
        settingsOpensOverlap = false
        settingsOpensYearGrid = false
        settingsOpensDisplay = false
        settingsOpensTags = false
    }

    private func swipeProgress(_ distance: CGFloat) -> CGFloat {
        min(1, abs(swipeOffset) / max(distance, 1))
    }

    private func neighborSpec(_ s: Scale, at day: Date? = nil) -> WheelSpec {
        WheelSpec.build(scale: s, anchor: day ?? anchor, events: store.allEvents, now: Date(), rolling: rollingNow(s),
                        rollTo: SharedStore.rollTo(s), grid: yearGrid, mondayStart: yearGridMonday)
    }

    private func openWidgetScale(_ url: URL) {
        guard let s = WheelWidgetView.openScale(from: url), visibleScales.contains(s), coach.currentStep == nil else { return }
        selection = nil
        scale = s
        anchor = Date()
        now = Date()
    }

    private func openedFromBackground() {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(200))
            wasInBackground = false
            let busy = coach.currentStep != nil || notice.isPresented || sheet != nil
            let shown = AdService.shared.noteAppOpened(busy: busy)
            guard pendingPaywall else { return }
            pendingPaywall = false
            if shown { paywallAfterAd = true } else if !plus.isFull { sheet = .paywall }
        }
    }

    private func openAdShowingChanged(_ showing: Bool) {
        guard !showing else { return }
        if launchCover { endLaunchCover() }
        guard paywallAfterAd else { return }
        paywallAfterAd = false
        if !plus.isFull { sheet = .paywall }
    }

    private func runLaunchCover() async {
        guard launchCover else { return }
        launchCoverThisLaunch = true
        var limit: TimeInterval = 3
        #if DEBUG

        let debugLimit = UserDefaults.standard.double(forKey: "SpiderDebugLaunchLimit")
        if debugLimit > 0 { limit = debugLimit }
        #endif
        let shown = await AdService.shared.showColdStartAd(limit: limit)
        if shown {
            paywallAfterAd = pendingPaywall
            pendingPaywall = false
        } else {
            endLaunchCover()
        }
    }

    private func endLaunchCover() {
        withAnimation(.easeOut(duration: 0.2)) { launchCover = false }
        guard pendingPaywall else { return }
        pendingPaywall = false
        if !plus.isFull { sheet = .paywall }
    }

    private func showVisibleScale() {
        if !visibleScales.contains(scale) { selection = nil; scale = scale.next }
    }

    private func pageChanged(_ dx: CGFloat) {

        guard scale.next != scale else { return }

        if pageNeighbors == nil { pageNeighbors = (neighborSpec(scale.next), neighborSpec(scale.previous)) }
        pageOffset = dx
    }

    private func pageEnded(_ dx: CGFloat, _ predicted: CGFloat, distance: CGFloat) {
        let commit = abs(predicted) > distance / 2 || (abs(dx) > distance / 3 && dx * predicted > 0)
        guard commit, scale.next != scale else {
            withAnimation(swipeSpring(commit: false)) { pageOffset = 0 } completion: { pageNeighbors = nil }
            return
        }
        Haptic.tap()
        let forward = predicted < 0
        withAnimation(swipeSpring(commit: true)) {
            pageOffset = forward ? -distance : distance
            pickerScale = forward ? scale.next : scale.previous
        } completion: {

            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) {
                selection = nil
                scale = forward ? scale.next : scale.previous
                pickerScale = nil
                pageOffset = 0
                pageNeighbors = nil
            }
        }
    }

    private func swipeChanged(_ dy: CGFloat) {

        if swipeNeighbors == nil {
            let cal = Calendar.spider
            swipeNeighbors = (neighborSpec(scale, at: cal.date(byAdding: scale.component, value: 1, to: anchor)!),
                              neighborSpec(scale, at: cal.date(byAdding: scale.component, value: -1, to: anchor)!))
        }
        swipeOffset = dy
    }

    private func swipeEnded(_ dy: CGFloat, _ predicted: CGFloat, distance: CGFloat) {

        let commit = abs(predicted) > distance / 2 || (abs(dy) > distance / 3 && dy * predicted > 0)
        guard commit else {
            withAnimation(swipeSpring(commit: false)) { swipeOffset = 0 } completion: { swipeNeighbors = nil }
            return
        }
        Haptic.tap()
        let up = predicted < 0
        withAnimation(swipeSpring(commit: true)) {
            swipeOffset = up ? -distance : distance
        } completion: {

            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) {
                selection = nil

                anchor = Calendar.spider.date(byAdding: scale.component, value: up ? -1 : 1, to: anchor)!
                swipeOffset = 0
                swipeNeighbors = nil
            }
        }
    }

    @State private var warmedUp = false

    private func warmUpNeighbors() {
        guard !warmedUp else { return }
        warmedUp = true
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1))
            for s in Scale.allCases { _ = neighborSpec(s) }
        }
    }

    #if DEBUG

    @StateObject private var keyboardProbe = UITestKeyboardProbe()

    private var uiTestState: String {
        let f = DateFormatter()
        f.calendar = Calendar.spider
        f.timeZone = Calendar.spider.timeZone
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH:mm"
        func t(_ d: Date?) -> Any { d.map { f.string(from: $0) } ?? NSNull() }
        let events: [[String: Any]] = store.events.map { e in
            ["id": e.id.uuidString, "title": e.title, "start": t(e.start), "end": t(e.end), "allDay": e.allDay,
             "color": e.colorHex, "repeat": e.repeatRule.rawValue, "repeatEnd": t(e.repeatEnd),
             "skipped": e.skipped.map { f.string(from: $0) }, "tagID": e.tagID?.uuidString ?? NSNull(), "seriesID": e.seriesID?.uuidString ?? NSNull(),
             "showDay": e.showsInDay, "showWeek": e.showsInWeek, "monthYear": e.showsInMonth, "year": e.showsInYear, "alerts": e.alerts ?? [], "url": e.url ?? NSNull(), "note": e.note ?? NSNull(),
             "calendarLink": e.calendarLink ?? NSNull()]
        }
        let tags: [[String: Any]] = tagStore.tags.map { g in
            ["id": g.id.uuidString, "name": g.name, "scale": g.scale.rawValue, "minutes": g.minutes, "allDay": g.allDay,
             "color": g.colorHex, "repeat": g.repeatRule.rawValue, "repeatEnd": t(g.repeatEnd)]
        }

        let side = min(wheelGlobal.width, wheelGlobal.height)
        let k = side / G.base
        let ox = wheelGlobal.midX - side / 2, oy = wheelGlobal.midY - side / 2
        let wheel: [[String: Any]] = (spec?.items ?? []).map { i in
            let (r0, r1) = spec!.laneRadii(i)
            let r = (r0 + r1) / 2, a = (i.a0 + i.a1) / 2 * .pi / 180
            return ["id": i.occurrence.event.id.uuidString, "title": i.occurrence.title, "start": t(i.occurrence.start), "end": t(i.occurrence.end),
                    "x": Double(ox + (G.center + r * CGFloat(sin(a))) * k), "y": Double(oy + (G.center - r * CGFloat(cos(a))) * k)]
        }
        let list: [[String: Any]] = upcoming.map { o in
            ["id": o.event.id.uuidString, "title": o.title, "start": t(o.start), "end": t(o.end)]
        }
        let all: [String: Any] = ["events": events, "tags": tags, "wheel": wheel, "list": list,
                                  "scale": scale.rawValue, "anchor": t(anchor), "now": t(now),
                                  "selected": selection.map { $0.occurrence.event.id.uuidString } ?? NSNull(), "plus": plus.isFull, "paywallOpens": PaywallView.debugOpens,
                                  "display": displayState(),
                                  "calendarTitles": SharedStore.calendarWrite ? CalendarWriter.testCalendarTitles : [],
                                  "syncCheck": SyncMergeCheck.results,

                                  "syncing": AuthService.isConfigured ? SpiderSync.shared.isRunning : false,
                                  "marked": keyboardProbe.marked, "text": keyboardProbe.text, "markedLog": keyboardProbe.log]
        guard let data = try? JSONSerialization.data(withJSONObject: all, options: [.sortedKeys]) else { return "{}" }
        return String(decoding: data, as: UTF8.self)
    }
    #endif

    private func rebuild() {
        warmUpNeighbors()
        let current = Date()
        let key = refreshKey
        store.loadExternal(around: anchor)
        let built = WheelSpec.build(scale: scale, anchor: anchor, events: store.allEvents, now: current, rolling: rollingNow(scale), rollTo: SharedStore.rollTo(scale), grid: yearGrid, mondayStart: yearGridMonday)
        withAnimation(.snappy) { spec = built; specKey = key }

        upcoming = store.upcoming(from: current, limit: UIDevice.current.userInterfaceIdiom == .pad ? 12 : 8, scale: scale)

        if var sel = selection {
            if let item = built.items.first(where: { $0.occurrence.event.id == sel.occurrence.event.id
                && abs($0.occurrence.start.timeIntervalSince(sel.start)) < 1 }) {

                let dragging = sel.start != sel.occurrence.start || sel.end != sel.occurrence.end
                sel.occurrence = item.occurrence
                if !dragging { sel.start = item.occurrence.start; sel.end = item.occurrence.end }
                sel.itemID = item.id
                selection = sel
            } else {
                selection = nil
            }
        }
    }
}

struct PendingMove {
    let occurrence: Occurrence
    let start: Date
    let end: Date
}

struct MoveOverlapDialog: ViewModifier {
    @Binding var pending: PendingMove?
    let choose: (PendingMove, Bool) -> Void
    let cancel: () -> Void

    func body(content: Content) -> some View {
        content.confirmationDialog("This overlaps an event.",
                                   isPresented: Binding(get: { pending != nil }, set: { if !$0 && pending != nil { cancel() } }),
                                   titleVisibility: .visible, presenting: pending) { move in
            Button("Add Side by Side") { choose(move, false) }
            Button("Add by Overwriting") { choose(move, true) }
            Button("Cancel", role: .cancel) { cancel() }
        }
    }
}

struct PillButton: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let tint: Color

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *), !reduceTransparency {
            content.buttonStyle(.glass).tint(tint)
        } else {

            content.buttonStyle(SolidPillStyle(tint: tint))
        }
    }
}

extension View {

    @ViewBuilder
    func glassPlate<S: Shape>(in shape: S) -> some View {
        if #available(iOS 26.0, *) {
            glassEffect(.regular, in: shape)
        } else {
            background(.regularMaterial, in: shape)
        }
    }

    @ViewBuilder
    func glassButtonStyle(prominent: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            if prominent { buttonStyle(.glassProminent) } else { buttonStyle(.glass) }
        } else {
            if prominent { buttonStyle(.borderedProminent) } else { buttonStyle(.bordered) }
        }
    }
}

private struct SolidPillStyle: ButtonStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(tint)
            .padding(.horizontal, 14)
            .frame(height: 34)
            .background(Capsule().fill(Color(uiColor: .secondarySystemBackground)))
            .overlay(Capsule().strokeBorder(Color(uiColor: .separator).opacity(0.5), lineWidth: 0.5))
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(Capsule())
    }
}

struct RoundGlassButton: View {
    let symbol: String
    let label: LocalizedStringKey
    var tint: Color = .primary
    let action: () -> Void

    var body: some View {
        Button { Haptic.tap(); action() } label: {
            Image(systemName: symbol)
                .font(.title2.weight(.semibold))
                .frame(width: ContentView.buttonSide - 14, height: ContentView.buttonSide - 14)
        }
        .glassButtonStyle()
        .buttonBorderShape(.circle)
        .tint(tint)
        .accessibilityLabel(Text(label))
    }
}

struct SelectionShield: Shape {
    var hole: CGRect

    func path(in rect: CGRect) -> Path {
        var p = Path(rect)
        p.addEllipse(in: hole)
        return p
    }
}

final class TutorialCoach: ObservableObject {
    @Published var currentStep: TutorialStep?
    @Published var anchors: [TutorialStep: CGRect] = [:]

    var isActive: Bool { currentStep != nil }

    static var hasCompleted: Bool { SharedStore.appDefaults.bool(forKey: "tutorial.completed") }

    static func markCompleted() {
        SharedStore.appDefaults.set(true, forKey: "tutorial.completed")
        PlusTrial.markOfferPending()
    }
    static func reset() { SharedStore.appDefaults.removeObject(forKey: "tutorial.completed") }

    func start(at step: TutorialStep = .wheel) {
        guard currentStep == nil else { return }
        currentStep = step
    }

    func back() {
        guard let cur = currentStep, let prev = cur.previous else { return }
        currentStep = prev
    }

    @discardableResult
    func advance() -> Bool {
        guard let cur = currentStep else { return false }
        if let next = cur.next { currentStep = next; return false }
        currentStep = nil
        return true
    }

    func skip() { currentStep = nil }

    static var isScenarioLaunch: Bool {
        #if DEBUG
        let d = UserDefaults.standard
        if d.bool(forKey: "SpiderTutorial") { return false }
        return d.object(forKey: "SpiderDemo") != nil || d.string(forKey: "SpiderLang") != nil || d.double(forKey: "SpiderFrameW") > 0
        #else
        return false
        #endif
    }
}

enum TutorialStep: String, CaseIterable, Hashable {

    case wheel, addButton, drop, tagEdit, handle, swipeVertical, swipeHorizontal, today, stats, widget

    var next: TutorialStep? {
        let all = Self.allCases
        guard let i = all.firstIndex(of: self), i + 1 < all.count else { return nil }
        return all[i + 1]
    }

    var previous: TutorialStep? {
        let all = Self.allCases
        guard let i = all.firstIndex(of: self), i > 0 else { return nil }
        return all[i - 1]
    }

    var ordinal: Int { (Self.allCases.firstIndex(of: self) ?? 0) + 1 }
    var total: Int { Self.allCases.count }

    var showsSpotlight: Bool {
        switch self {
        case .wheel, .addButton, .today, .stats: true
        default: false
        }
    }

    var tooltipHeight: CGFloat {
        switch self {
        case .drop, .tagEdit, .swipeVertical, .swipeHorizontal: 300
        case .handle, .widget: 320
        default: 170
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .wheel: "Wheel"
        case .addButton: "Add an Event"
        case .drop: "Drop a Tag on the Wheel"
        case .tagEdit: "Edit or Delete a Tag"
        case .handle: "Change the Time"
        case .swipeVertical: "Move to Another Period"
        case .swipeHorizontal: "Year, Month and Day"
        case .today: "Today"
        case .stats: "Stats"
        case .widget: "Widget"
        }
    }

    var body: LocalizedStringKey? {
        switch self {
        case .wheel: "Events appear as wedges. The numbers around the edge are dates and times."
        case .addButton: "Tap ＋ to show your tags."
        case .drop: "Touch and hold a tag, then drag it onto the wheel."
        case .tagEdit: "Tap a tag and choose Edit Tag. To delete it, tap Delete Tag."
        case .handle: "Overlaps of 10 minutes or less line up with the edge of the next event."
        case .swipeVertical: "Swipe up or down on the wheel."
        case .swipeHorizontal: nil
        case .today: "Comes back to today from another period."
        case .stats: "Shows the total time and share for each event."
        case .widget: "Shows the wheel on the Home Screen."
        }
    }
}

private struct FigureAnchorKey: PreferenceKey {
    static var defaultValue: [String: Anchor<CGRect>] = [:]
    static func reduce(value: inout [String: Anchor<CGRect>], nextValue: () -> [String: Anchor<CGRect>]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

struct TutorialAnchorKey: PreferenceKey {
    static var defaultValue: [TutorialStep: CGRect] = [:]
    static func reduce(value: inout [TutorialStep: CGRect], nextValue: () -> [TutorialStep: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

extension View {

    func coachAnchor(_ step: TutorialStep) -> some View {
        background(GeometryReader { proxy in
            Color.clear.preference(key: TutorialAnchorKey.self, value: [step: proxy.frame(in: .global)])
        })
    }
}

extension Notification.Name {

    static let spiderStartTutorial = Notification.Name("spiderStartTutorial")
}

struct TutorialOverlay: View {
    @ObservedObject var coach: TutorialCoach
    let onFinish: () -> Void

    @State private var anchorTimedOut = false

    @State private var bubbleHeights: [TutorialStep: CGFloat] = [:]
    @State private var cardHeights: [TutorialStep: CGFloat] = [:]

    var body: some View {
        GeometryReader { proxy in
            if let step = coach.currentStep {
                let hasAnchor = coach.anchors[step] != nil
                ZStack {
                    if !step.showsSpotlight {
                        Color.black.opacity(0.72).ignoresSafeArea().onTapGesture { advance() }
                        centeredCard(step: step, screenSize: proxy.size)
                    } else if hasAnchor {
                        spotlightMask(step: step, screenSize: proxy.size)
                        tooltip(step: step, screenSize: proxy.size)
                    } else if anchorTimedOut {
                        Color.black.opacity(0.72).ignoresSafeArea().onTapGesture { advance() }
                        centeredCard(step: step, screenSize: proxy.size)
                    } else {
                        Color.black.opacity(0.72).ignoresSafeArea().allowsHitTesting(false)
                    }
                }
                .animation(.easeInOut(duration: 0.28), value: hasAnchor)
                .transition(.opacity)
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.22), value: coach.currentStep)
        .task(id: coach.currentStep) {
            anchorTimedOut = false
            guard let step = coach.currentStep else { return }
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            if coach.anchors[step] == nil { anchorTimedOut = true }
        }
    }

    private func spotlightMask(step: TutorialStep, screenSize: CGSize) -> some View {
        let frame = coach.anchors[step] ?? CGRect(x: screenSize.width / 2 - 30, y: screenSize.height / 2 - 30, width: 60, height: 60)
        let hole = frame.insetBy(dx: -8, dy: -8)

        let radius = max(8, min(hole.height / 2, 22))
        return Path { p in
            p.addRect(CGRect(origin: .zero, size: screenSize))
            p.addRoundedRect(in: hole, cornerSize: CGSize(width: radius, height: radius), style: .continuous)
        }
        .fill(Color.black.opacity(0.72), style: FillStyle(eoFill: true))
        .contentShape(Rectangle())
            .onTapGesture { location in
                if !hole.contains(location) { advance() }
            }
    }

    private static let cardCornerRadius: CGFloat = 16
    private static let arrowSize = CGSize(width: 22, height: 12)

    private func tooltip(step: TutorialStep, screenSize: CGSize) -> some View {
        let anchor = coach.anchors[step] ?? CGRect(x: screenSize.width / 2, y: screenSize.height / 2, width: 0, height: 0)
        let arrowH = Self.arrowSize.height
        let cardHeight = bubbleHeights[step].map { $0 - arrowH } ?? step.tooltipHeight
        let placement = tooltipPlacement(anchor: anchor, screenSize: screenSize, cardHeight: cardHeight)
        let pointsUp = placement.isBelow
        let tipScreenX = arrowTipScreenX(anchor: anchor, placement: placement)
        let bubbleWidth = placement.cardHalfWidth * 2
        let rawCenter = CGPoint(x: placement.cardCenter.x,
                                y: pointsUp ? placement.cardCenter.y - arrowH / 2 : placement.cardCenter.y + arrowH / 2)
        let bubbleHeight = cardHeight + arrowH

        let rawTop = rawCenter.y - bubbleHeight / 2
        let overBottom = max(0, (rawTop + bubbleHeight) - (screenSize.height - 16))
        let underTop = max(0, 16 - (rawTop - overBottom))
        let bubbleCenter = CGPoint(x: rawCenter.x, y: rawCenter.y - overBottom + underTop)
        let shape = BubbleShape(cornerRadius: Self.cardCornerRadius, arrowWidth: Self.arrowSize.width, arrowHeight: arrowH,
                                arrowTipX: tipScreenX - (bubbleCenter.x - placement.cardHalfWidth), arrowPointsUp: pointsUp)
        return cardBody(step: step)
            .padding(16)
            .padding(.top, pointsUp ? arrowH : 0)
            .padding(.bottom, pointsUp ? 0 : arrowH)
            .frame(width: bubbleWidth, alignment: .leading)
            .background(shape.fill(.regularMaterial))
            .overlay(shape.stroke(Color.primary.opacity(0.08), lineWidth: 1))
            .shadow(color: .black.opacity(0.25), radius: 18, y: 8)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { bubbleHeights[step] = $0 }
            .frame(height: bubbleHeight, alignment: .top)
            .position(bubbleCenter)
    }

    private func centeredCard(step: TutorialStep, screenSize: CGSize) -> some View {
        let cardW = min(screenSize.width - 48, 340)
        let maxH = max(240, screenSize.height - 64)
        let measured = cardHeights[step] ?? min(step.tooltipHeight, maxH)
        return ScrollView {
            cardBody(step: step)
                .padding(20)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { cardHeights[step] = $0 }
        }
        .scrollDisabled(measured <= maxH)
        .frame(width: cardW, height: min(measured, maxH), alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.regularMaterial))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.primary.opacity(0.08), lineWidth: 1))
        .shadow(color: .black.opacity(0.3), radius: 20, y: 10)
        .position(x: screenSize.width / 2, y: screenSize.height / 2)
    }

    private func cardBody(step: TutorialStep) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(verbatim: "\(step.ordinal) / \(step.total)").font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                Button("Skip") { coach.skip(); onFinish() }
                    .font(.subheadline).foregroundStyle(.secondary)
                    .buttonStyle(.plain)
            }

            Text(step.title).font(.title3.weight(.semibold))
                .lineLimit(step == .swipeHorizontal ? 1 : nil)
                .minimumScaleFactor(0.8)
            TutorialFigure(step: step)
            if let body = step.body {
                Text(body).font(.body).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {

                if step.previous != nil {
                    Button { coach.back() } label: {
                        Text("Back")
                            .font(.callout).foregroundStyle(.secondary)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .overlay(Capsule().stroke(Color.secondary.opacity(0.45), lineWidth: 1))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Button { advance() } label: {
                    Text(step.next == nil ? "Done" : "Next")
                        .font(.callout.weight(.semibold))
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(WheelPainter.red, in: Capsule())
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private struct TooltipPlacement {
        let cardCenter: CGPoint
        let cardHalfWidth: CGFloat
        let isBelow: Bool
    }

    private func tooltipPlacement(anchor: CGRect, screenSize: CGSize, cardHeight: CGFloat) -> TooltipPlacement {
        let tooltipW = min(screenSize.width - 32, 360)
        let gap: CGFloat = 22
        let preferBelow = anchor.maxY + gap + cardHeight < screenSize.height - 32
        let cy = preferBelow ? anchor.maxY + gap + cardHeight / 2 : anchor.minY - gap - cardHeight / 2
        let halfW = tooltipW / 2
        let cx = min(max(anchor.midX, halfW + 16), screenSize.width - halfW - 16)
        return TooltipPlacement(cardCenter: CGPoint(x: cx, y: cy), cardHalfWidth: halfW, isBelow: preferBelow)
    }

    private func arrowTipScreenX(anchor: CGRect, placement: TooltipPlacement) -> CGFloat {
        let left = placement.cardCenter.x - placement.cardHalfWidth + 24
        let right = placement.cardCenter.x + placement.cardHalfWidth - 24
        return min(max(anchor.midX, left), right)
    }

    private func advance() {
        if coach.advance() { onFinish() }
    }
}

private struct BubbleShape: Shape {
    let cornerRadius: CGFloat
    let arrowWidth: CGFloat
    let arrowHeight: CGFloat
    let arrowTipX: CGFloat
    let arrowPointsUp: Bool

    func path(in rect: CGRect) -> Path {
        let r = cornerRadius, aw = arrowWidth, ah = arrowHeight
        let tipX = min(max(arrowTipX, rect.minX + r + aw / 2), rect.maxX - r - aw / 2)
        var p = Path()
        if arrowPointsUp {
            let top = rect.minY + ah
            p.move(to: CGPoint(x: rect.minX + r, y: top))
            p.addLine(to: CGPoint(x: tipX - aw / 2, y: top))
            p.addLine(to: CGPoint(x: tipX, y: rect.minY))
            p.addLine(to: CGPoint(x: tipX + aw / 2, y: top))
            p.addLine(to: CGPoint(x: rect.maxX - r, y: top))
            p.addArc(center: CGPoint(x: rect.maxX - r, y: top + r), radius: r, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
            p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.maxY - r), radius: r, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
            p.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
            p.addArc(center: CGPoint(x: rect.minX + r, y: rect.maxY - r), radius: r, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
            p.addLine(to: CGPoint(x: rect.minX, y: top + r))
            p.addArc(center: CGPoint(x: rect.minX + r, y: top + r), radius: r, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        } else {
            let bottom = rect.maxY - ah
            p.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
            p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.minY + r), radius: r, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
            p.addLine(to: CGPoint(x: rect.maxX, y: bottom - r))
            p.addArc(center: CGPoint(x: rect.maxX - r, y: bottom - r), radius: r, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
            p.addLine(to: CGPoint(x: tipX + aw / 2, y: bottom))
            p.addLine(to: CGPoint(x: tipX, y: rect.maxY))
            p.addLine(to: CGPoint(x: tipX - aw / 2, y: bottom))
            p.addLine(to: CGPoint(x: rect.minX + r, y: bottom))
            p.addArc(center: CGPoint(x: rect.minX + r, y: bottom - r), radius: r, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
            p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
            p.addArc(center: CGPoint(x: rect.minX + r, y: rect.minY + r), radius: r, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        }
        p.closeSubpath()
        return p
    }
}

@MainActor
final class TagTour: ObservableObject {
    static let total = 4
    static let seenKey = "tagTour.seen"
    static var seen: Bool { SharedStore.appDefaults.bool(forKey: seenKey) }

    static var suppressed: Bool {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "SpiderTagTour") { return false }
        #endif
        return SharedStore.isUITest || TutorialCoach.isScenarioLaunch
    }

    @Published var step: Int?
    @Published var frames: [Int: CGRect] = [:]

    var enterStep: (Int) -> Void = { _ in }

    var finished: () -> Void = {}

    var isActive: Bool { step != nil }

    func start() {
        guard step == nil else { return }
        SharedStore.appDefaults.set(true, forKey: Self.seenKey)
        step = 0
        enterStep(0)
        TagTourWindow.show(self)
    }

    func next() {
        guard let s = step else { return }
        if s + 1 >= Self.total { close() } else { step = s + 1; enterStep(s + 1) }
    }

    func back() {
        guard let s = step, s > 0 else { return }
        step = s - 1
        enterStep(s - 1)
    }

    func close() {
        stop()
        finished()
    }

    func stop() {
        step = nil
        TagTourWindow.hide()
    }
}

@MainActor
enum TagTourWindow {
    private static var window: UIWindow?

    static func show(_ tour: TagTour) {
        guard window == nil else { return }
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first else { return }
        let w = UIWindow(windowScene: scene)
        w.windowLevel = .alert + 1
        w.backgroundColor = .clear
        w.overrideUserInterfaceStyle = scene.windows.first(where: \.isKeyWindow)?.overrideUserInterfaceStyle ?? .unspecified
        let host = UIHostingController(rootView: TagTourOverlay(tour: tour))
        host.view.backgroundColor = .clear
        w.rootViewController = host
        w.isHidden = false
        window = w
    }

    static func hide() {
        window?.isHidden = true
        window = nil
    }
}

struct TagTourOverlay: View {
    @ObservedObject var tour: TagTour

    @State private var timedOut = false
    @State private var bubbleHeight: CGFloat = 170

    private func text(_ step: Int) -> String {
        switch step {
        case 0: String(localized: "Tap Year View, Month View, Week View or Day View to switch the period.", bundle: .localized)
        case 1: String(localized: "Tap each button to choose which views the tag appears in.", bundle: .localized)
        case 2: String(localized: "Tap the Edit button to reorder tags with the three lines or delete them with the trash.", bundle: .localized)
        default: String(localized: "Tap the trash mark to delete the tag itself and every event registered with it.", bundle: .localized)
        }
    }

    var body: some View {
        GeometryReader { proxy in
            if let step = tour.step {
                ZStack {
                    if let frame = tour.frames[step] {
                        spotlight(frame: frame, size: proxy.size)
                        tooltip(step: step, frame: frame, size: proxy.size)
                    } else if timedOut {
                        Color.black.opacity(0.72)
                        card(step: step).frame(maxWidth: min(proxy.size.width - 48, 340))
                    } else {
                        Color.black.opacity(0.72)
                    }
                }
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.22), value: tour.step)
        .task(id: tour.step) {
            timedOut = false
            guard let step = tour.step else { return }
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            if tour.step == step, tour.frames[step] == nil { timedOut = true }
        }
    }

    private func spotlight(frame: CGRect, size: CGSize) -> some View {
        let hole = frame.insetBy(dx: -8, dy: -8)
        let radius = max(8, min(hole.height / 2, 22))
        return Path { p in
            p.addRect(CGRect(origin: .zero, size: size))
            p.addRoundedRect(in: hole, cornerSize: CGSize(width: radius, height: radius), style: .continuous)
        }
        .fill(Color.black.opacity(0.72), style: FillStyle(eoFill: true))
        .contentShape(Rectangle())
        .onTapGesture { }
    }

    private func tooltip(step: Int, frame: CGRect, size: CGSize) -> some View {
        let arrowH: CGFloat = 12
        let width = min(size.width - 32, 360)
        let gap: CGFloat = 22
        let cardHeight = bubbleHeight - arrowH
        let below = frame.maxY + gap + cardHeight < size.height - 32
        let cx = min(max(frame.midX, width / 2 + 16), size.width - width / 2 - 16)
        let cy = below ? frame.maxY + gap + cardHeight / 2 : frame.minY - gap - cardHeight / 2
        let rawCenter = CGPoint(x: cx, y: below ? cy - arrowH / 2 : cy + arrowH / 2)
        let rawTop = rawCenter.y - bubbleHeight / 2
        let overBottom = max(0, (rawTop + bubbleHeight) - (size.height - 16))
        let underTop = max(0, 16 - (rawTop - overBottom))
        let center = CGPoint(x: rawCenter.x, y: rawCenter.y - overBottom + underTop)
        let tipX = min(max(frame.midX, cx - width / 2 + 24), cx + width / 2 - 24)
        let shape = BubbleShape(cornerRadius: 16, arrowWidth: 22, arrowHeight: arrowH,
                                arrowTipX: tipX - (center.x - width / 2), arrowPointsUp: below)
        return card(step: step)
            .padding(16)
            .padding(.top, below ? arrowH : 0)
            .padding(.bottom, below ? 0 : arrowH)
            .frame(width: width, alignment: .leading)
            .background(shape.fill(.regularMaterial))
            .overlay(shape.stroke(Color.primary.opacity(0.08), lineWidth: 1))
            .shadow(color: .black.opacity(0.25), radius: 18, y: 8)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { bubbleHeight = $0 }
            .frame(height: bubbleHeight, alignment: .top)
            .position(center)
    }

    private func card(step: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(verbatim: "\(step + 1) / \(TagTour.total)").font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                Button { tour.close() } label: { Text(verbatim: String(localized: "Skip", bundle: .localized)) }
                    .font(.subheadline).foregroundStyle(.secondary)
                    .buttonStyle(.plain)
            }
            Text(verbatim: Phrase.keep(text(step)))
                .font(.body).foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                if step > 0 {
                    Button { tour.back() } label: {
                        Text(verbatim: String(localized: "Back", bundle: .localized))
                            .font(.callout).foregroundStyle(.secondary)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .overlay(Capsule().stroke(Color.secondary.opacity(0.45), lineWidth: 1))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Button { tour.next() } label: {
                    Text(verbatim: String(localized: step + 1 >= TagTour.total ? "Done" : "Next", bundle: .localized))
                        .font(.callout.weight(.semibold))
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(WheelPainter.red, in: Capsule())
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct TutorialFigure: View {
    let step: TutorialStep
    private let accent = WheelPainter.red

    var body: some View {
        switch step {
        case .drop: box { drop }
        case .tagEdit: box { tagEdit }
        case .handle: box { handle }
        case .swipeVertical: box { vertical }
        case .swipeHorizontal: box { horizontal }
        case .widget: box { widget }
        default: EmptyView()
        }
    }

    private func box<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        content()
            .frame(maxWidth: .infinity)
            .padding(11)
            .background(accent.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
    }

    private func wheel(_ wedges: [(Double, Double, Color)], size: CGFloat, selected: Bool = false) -> some View {
        Canvas { ctx, sz in
            let c = CGPoint(x: sz.width / 2, y: sz.height / 2), r = sz.width / 2
            func pt(_ rr: CGFloat, _ a: Double) -> CGPoint {
                CGPoint(x: c.x + rr * CGFloat(sin(a * .pi / 180)), y: c.y - rr * CGFloat(cos(a * .pi / 180)))
            }
            func sector(_ r0: CGFloat, _ r1: CGFloat, _ a0: Double, _ a1: Double) -> Path {
                Path { p in
                    for i in 0...20 { let q = pt(r1, a0 + (a1 - a0) * Double(i) / 20); i == 0 ? p.move(to: q) : p.addLine(to: q) }
                    for i in 0...20 { p.addLine(to: pt(r0, a1 - (a1 - a0) * Double(i) / 20)) }
                    p.closeSubpath()
                }
            }
            ctx.fill(Path(ellipseIn: CGRect(x: 0, y: 0, width: sz.width, height: sz.height)), with: .color(Color(uiColor: .systemBackground)))
            ctx.stroke(Path(ellipseIn: CGRect(x: 0.5, y: 0.5, width: sz.width - 1, height: sz.height - 1)), with: .color(Color(uiColor: .separator)), lineWidth: 1)
            for (a0, a1, col) in wedges {
                let s = sector(r * 0.3, r * 0.88, a0, a1)
                ctx.fill(s, with: .color(col.opacity(WheelPainter.eventFill)))
                ctx.stroke(s, with: .color(col.opacity(WheelPainter.eventEdge)), lineWidth: 1)
                if selected {
                    ctx.stroke(sector(r * 0.24, r * 0.94, a0 - 3, a1 + 3), with: .color(.primary), style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                    for a in [a0, a1] {
                        let h = pt(r * 0.59, a)
                        let dot = Path(ellipseIn: CGRect(x: h.x - 6, y: h.y - 6, width: 12, height: 12))
                        ctx.fill(dot, with: .color(Color(uiColor: .systemBackground)))
                        ctx.stroke(dot, with: .color(col), lineWidth: 2)
                    }
                }
            }
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 3, y: c.y - 3, width: 6, height: 6)), with: .color(WheelPainter.red))
        }
        .frame(width: size, height: size)
    }

    private func caption(_ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.subheadline.weight(.semibold))
            Text(detail).font(.subheadline).foregroundStyle(.secondary)
        }
    }

    private var drop: some View {

        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                caption("Added at the time you release", "10-minute steps")
                Text("Shopping")
                    .font(.subheadline)
                    .padding(.leading, 10).padding(.trailing, Self.pressGap).padding(.vertical, 6)
                    .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.purple, lineWidth: 2))
                    .overlay {
                        GeometryReader { g in
                            let p = CGPoint(x: g.size.width - Self.pressGap / 2, y: g.size.height / 2)
                            ripple.position(p)
                            finger(28).position(fingerCenter(tip: p, width: 28))
                        }
                    }
                    .anchorPreference(key: FigureAnchorKey.self, value: .bounds) { ["tag": $0] }

                    .padding(.bottom, 14)
            }
            Spacer(minLength: 34)
            wheel([(30, 75, .purple)], size: 100)
                .anchorPreference(key: FigureAnchorKey.self, value: .bounds) { ["wheel": $0] }
        }
        .overlayPreferenceValue(FigureAnchorKey.self) { a in
            GeometryReader { g in
                if let t = a["tag"], let w = a["wheel"] {
                    let tag = g[t], wheel = g[w]
                    let from = CGPoint(x: tag.maxX - Self.pressGap / 2, y: tag.midY)

                    let r = wheel.width / 2, ang = 52.5 * Double.pi / 180
                    let to = CGPoint(x: wheel.midX + r * 0.59 * CGFloat(sin(ang)), y: wheel.midY - r * 0.59 * CGFloat(cos(ang)))
                    dragArrow(from: from, to: to, startGap: 24, endGap: r * 0.22)
                }
            }
        }
    }

    private static let pressGap: CGFloat = 44

    private var ripple: some View {
        ZStack {
            ForEach([(10.0, 0.9), (15.5, 0.63), (21.0, 0.35)], id: \.0) { r, op in
                Circle().stroke(accent.opacity(op), lineWidth: 1.5).frame(width: r * 2, height: r * 2)
            }
        }
        .allowsHitTesting(false)
    }

    private func finger(_ width: CGFloat) -> some View {

        PressFinger(width: width)
    }

    private static let fingerAspect: CGFloat = PressFinger.aspect
    private func fingerCenter(tip: CGPoint, width: CGFloat) -> CGPoint {
        PressFinger.center(tip: tip, width: width)
    }

    private func dragArrow(from: CGPoint, to: CGPoint, startGap: CGFloat, endGap: CGFloat) -> some View {
        let dx = to.x - from.x, dy = to.y - from.y, len = max(1, hypot(dx, dy))
        let ux = dx / len, uy = dy / len
        let a = CGPoint(x: from.x + ux * startGap, y: from.y + uy * startGap)
        let b = CGPoint(x: to.x - ux * endGap, y: to.y - uy * endGap)
        let head: CGFloat = 9, spread = 0.5
        func wing(_ s: Double) -> CGPoint {
            let c = cos(s), sn = sin(s)
            return CGPoint(x: b.x - head * (ux * c - uy * sn), y: b.y - head * (uy * c + ux * sn))
        }
        return Path { p in
            p.move(to: a); p.addLine(to: b)
            p.move(to: wing(spread)); p.addLine(to: b); p.addLine(to: wing(-spread))
        }
        .stroke(accent, style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
        .allowsHitTesting(false)
    }

    private var tagEdit: some View {
        HStack(spacing: 10) {
            Text("Shopping")
                .font(.subheadline)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.purple, lineWidth: 2))
            Image(systemName: "arrow.right").font(.title2.weight(.bold)).foregroundStyle(accent)

            VStack(spacing: 5) {
                Text("Shopping")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 1)
                Text("Add Event")
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(Color.primary.opacity(0.07), in: Capsule())
                Text("Edit Tag")
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(Color.primary.opacity(0.07), in: Capsule())
                    .overlay(Capsule().strokeBorder(accent, lineWidth: 2))
            }
            .lineLimit(1)
            .padding(8)
            .frame(width: 130)
            .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(color: .black.opacity(0.12), radius: 6, y: 2)
        }
    }

    private var handle: some View {
        HStack(spacing: 12) {
            wheel([(40, 100, .blue)], size: 120, selected: true)
            VStack(alignment: .leading, spacing: 8) {
                caption("Touch and hold", "Select an event")
                caption("Drag", "Move the event")
                caption("Handle", "Change the start or end")
            }
            Spacer(minLength: 0)
        }
    }

    private func scaleTabs(_ on: Scale) -> some View {
        HStack(spacing: 0) {
            ForEach(Scale.allCases) { s in

                Text(s.viewName)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(s == on ? accent : Color.primary)
                    .lineLimit(1)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background {
                        if s == on {
                            Capsule().fill(Color(uiColor: .systemBackground))
                                .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
                                .padding(3)
                        }
                    }
            }
        }
        .frame(height: 32)
        .background(Color(uiColor: .tertiarySystemFill), in: Capsule())
    }

    private var vertical: some View {
        VStack(spacing: 10) {
            scaleTabs(.day)

            let arrows = wheel([(120, 180, .green), (250, 300, .blue)], size: 96)
                .overlay {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.up")
                        Image(systemName: "arrow.down")
                    }
                    .font(.title.weight(.bold))
                    .foregroundStyle(accent)
                    .shadow(color: .black.opacity(0.5), radius: 2)
                }
            let lines = Group {
                Text("Up: tomorrow")
                Text("Down: yesterday")
            }
            .font(.subheadline.weight(.semibold))
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 14) {
                    arrows
                    VStack(alignment: .leading, spacing: 22) { lines.fixedSize() }
                    Spacer(minLength: 0)
                }
                VStack(spacing: 8) {
                    arrows
                    VStack(alignment: .leading, spacing: 4) { lines }
                }
            }
        }
    }

    private var horizontal: some View {
        VStack(spacing: 8) {
            HStack(spacing: 2) {
                ForEach(Array(Scale.allCases.enumerated()), id: \.offset) { i, s in
                    if i > 0 {
                        Image(systemName: "arrow.left.arrow.right").font(.caption.weight(.semibold)).foregroundStyle(accent)
                            .frame(maxWidth: .infinity)
                    }
                    VStack(spacing: 4) {
                        wheel([(30 + Double(i) * 40, 90 + Double(i) * 40, .blue)], size: 44)

                        Text(s.viewName).font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .layoutPriority(1)
                }
            }

            Text(verbatim: Phrase.keep(String(localized: "Swipe left or right. The buttons at the top also switch the view.", bundle: .localized)))
                .font(.footnote).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var widget: some View {

        let side: CGFloat = 96
        let k = side / 116
        return HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 24 * k, style: .continuous)
                    .fill(Color(uiColor: .systemBackground))
                    .overlay(RoundedRectangle(cornerRadius: 24 * k, style: .continuous).strokeBorder(Color(uiColor: .separator), lineWidth: 1))
                wheel([(30, 90, .blue), (200, 250, .green)], size: 96 * k)
                Circle().strokeBorder(accent, lineWidth: 3).frame(width: 76 * k, height: 76 * k)

                finger(26).position(fingerCenter(tip: CGPoint(x: side / 2, y: side / 2), width: 26))
            }
            .frame(width: side, height: side)
            VStack(alignment: .leading, spacing: 10) {
                caption("Tap inside the wheel", "Year → Month → Day")
                if #available(iOS 27.0, *) {
                    caption("Sizes", "Small, Medium, Large, Extra Large, Tall")
                } else {
                    caption("Sizes", "Small, Medium, Large, Extra Large")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#if DEBUG

private struct HalfSamples: View {
    let edge: String

    private func day(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int, year: Int = 2026) -> Date {
        Calendar.spider.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private var rows: [(Scale, Date?, Bool)] {
        switch edge {
        case "halvesLate": [(.year, day(1, 10, 16, 42, year: 2027), false), (.year, day(1, 10, 16, 42, year: 2027), true),
                            (.month, day(12, 2, 16, 42), false), (.week, day(12, 20, 3, 0), false), (.day, day(12, 20, 1, 30), false)]
        case "halvesNext": [(.year, day(12, 20, 16, 42), false), (.year, day(12, 20, 16, 42), true),
                            (.month, day(12, 29, 16, 42), false), (.week, day(12, 19, 22, 0), false), (.day, day(12, 20, 22, 30), false)]
        default: [(.year, nil, false), (.month, nil, false), (.week, nil, false), (.day, nil, false)]
        }
    }

    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
            VStack(spacing: 8) {
                ForEach(rows.indices, id: \.self) { i in
                    WidgetSample(kind: .half, scale: rows[i].0, width: 340, grid: rows[i].2, demo: true, at: rows[i].1)
                }
            }
        }
    }
}

struct StatsArt: View {
    @Environment(CalendarStore.self) private var store

    static let gap: CGFloat = 10

    static let isPad = UIDevice.current.userInterfaceIdiom == .pad
    static let k: CGFloat = isPad ? 1.6 : 1
    static let screen: CGSize = {
        let b = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds.size ?? CGSize(width: 402, height: 874)
        return CGSize(width: b.width / k, height: b.height / k)
    }()

    static let islandBottom: CGFloat = isPad ? 24 / k : 48
    static let margin: CGFloat = 24
    static let cardWidth: CGFloat = screen.width - gap * 2
    static let top: CGFloat = islandBottom + margin
    static let segment: CGFloat = 30
    static let chips: CGFloat = 28
    static let pad: CGFloat = 12
    static let heatPadH: CGFloat = 6
    static let heatPadV: CGFloat = 8
    static let cellGap: CGFloat = 2
    static let dayLabel: CGFloat = 10
    static let cell: CGFloat = (cardWidth - heatPadH * 2 - dayLabel - cellGap * 24) / 24
    static let heatmap: CGFloat = heatPadV * 2 + cell * 7 + cellGap * 7 + 9
    static let heights: [CGFloat?] = [nil, nil, nil, heatmap]

    private struct Total: Identifiable { let id: String; let color: Color; let seconds: TimeInterval }

    var body: some View {
        let cal = Calendar.spider
        let month = cal.dateInterval(of: .month, for: Date())!
        let occ = store.occurrences(in: month).filter { !$0.allDay }
        var sums: [String: (Color, TimeInterval)] = [:]
        for o in occ { sums[o.title, default: (o.color, 0)].1 += o.end.timeIntervalSince(o.start) }
        let totals = sums.map { Total(id: $0.key, color: $0.value.0, seconds: $0.value.1) }.sorted { $0.seconds > $1.seconds }
        let sum = max(totals.reduce(0) { $0 + $1.seconds }, 1)
        let red = WheelPainter.red

        let today = cal.component(.day, from: Date())
        let days: [(day: Int, hours: Double)] = (1...today).map { d in
            let s = cal.date(byAdding: .day, value: d - 1, to: month.start)!
            let e = cal.date(byAdding: .day, value: 1, to: s)!
            let h = occ.reduce(0.0) { $0 + max(0, min($1.end, e).timeIntervalSince(max($1.start, s))) } / 3600
            return (d, h)
        }
        let avg = days.map(\.hours).reduce(0, +) / Double(max(days.count, 1))

        var cells: [Int: [Int: Double]] = [:]
        for o in occ {
            var t = o.start
            while t < o.end {
                let wd = cal.component(.weekday, from: t), h = cal.component(.hour, from: t)
                cells[wd, default: [:]][h, default: 0] += 1
                t = t.addingTimeInterval(3600)
            }
        }
        let peak = cells.values.flatMap(\.values).max() ?? 1
        var wcal = cal
        wcal.locale = Localizer.locale
        let symbols = wcal.veryShortStandaloneWeekdaySymbols
        return ZStack(alignment: .top) {
            Color.white.ignoresSafeArea()
            VStack(spacing: Self.gap) {
                Picker("Period", selection: .constant(Scale.month)) {
                    ForEach(Scale.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(width: Self.cardWidth, height: Self.segment)
                card(0) {
                    HStack(spacing: 18) {
                        Chart(Array(totals.enumerated()), id: \.element.id) { i, t in
                            SectorMark(angle: .value("Time", t.seconds), innerRadius: .ratio(0.58), angularInset: 1.5)
                                .foregroundStyle(t.color.opacity(1 - Double(i % 3) * 0.22))
                        }
                        .frame(width: 122, height: 122)
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(Array(totals.prefix(6).enumerated()), id: \.element.id) { i, t in
                                HStack(spacing: 7) {
                                    Circle().fill(t.color.opacity(1 - Double(i % 3) * 0.22)).frame(width: 9, height: 9)
                                    Text(t.id).lineLimit(1)
                                    Spacer(minLength: 4)
                                    Text((t.seconds / sum).formatted(.percent.precision(.fractionLength(0)).locale(Localizer.locale)))
                                        .foregroundStyle(.secondary).monospacedDigit()
                                }
                                .font(.system(size: 12.5))
                            }
                        }
                    }
                }
                card(0) {
                    VStack(spacing: 6) {
                        ForEach(totals.prefix(5)) { t in
                            VStack(spacing: 3) {
                                HStack(spacing: 8) {
                                    Circle().fill(t.color).frame(width: 9, height: 9)
                                    Text(t.id).lineLimit(1)
                                    Spacer()
                                    Text(Fmt.statDuration(t.seconds)).foregroundStyle(.secondary).monospacedDigit()
                                }
                                .font(.system(size: 12.5))
                                GeometryReader { g in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(Color(uiColor: .tertiarySystemFill))
                                        Capsule().fill(t.color).frame(width: g.size.width * t.seconds / (totals.first?.seconds ?? 1))
                                    }
                                }
                                .frame(height: 6)
                                .padding(.leading, 17)
                            }
                        }
                    }
                }

                HStack(spacing: 6) {
                    chip(String(localized: "All", bundle: .localized), color: .secondary, on: true)
                    ForEach(totals.prefix(5)) { t in chip(t.id, color: t.color, on: false) }
                }
                .frame(width: Self.cardWidth, height: Self.chips, alignment: .leading)
                .clipped()
                card(nil) {
                    Chart {
                        ForEach(days, id: \.day) { p in
                            AreaMark(x: .value("Day", p.day), y: .value("Hours", p.hours))
                                .interpolationMethod(.monotone)
                                .foregroundStyle(.linearGradient(colors: [red.opacity(0.5), red.opacity(0.04)], startPoint: .top, endPoint: .bottom))
                        }
                        ForEach(days, id: \.day) { p in
                            LineMark(x: .value("Day", p.day), y: .value("Hours", p.hours))
                                .interpolationMethod(.monotone).foregroundStyle(red)
                                .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                        }
                        ForEach(days, id: \.day) { p in
                            PointMark(x: .value("Day", p.day), y: .value("Hours", p.hours)).symbolSize(14).foregroundStyle(red)
                        }
                        RuleMark(y: .value("Average", avg)).foregroundStyle(red.opacity(0.5)).lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 3]))
                    }
                    .chartXScale(domain: 1...max(today, 2))
                    .chartXAxis { AxisMarks(values: .stride(by: 5)) { _ in AxisGridLine(); AxisValueLabel() } }
                }
                card(Self.heights[3]) {

                    VStack(spacing: Self.cellGap) {
                        ForEach(1...7, id: \.self) { wd in
                            HStack(spacing: Self.cellGap) {
                                Text(verbatim: symbols[wd - 1]).font(.system(size: 9)).foregroundStyle(.secondary).frame(width: Self.dayLabel)
                                ForEach(0..<24, id: \.self) { h in
                                    let v = (cells[wd]?[h] ?? 0) / peak
                                    RoundedRectangle(cornerRadius: 2.2, style: .continuous)
                                        .fill(v > 0 ? red.opacity(0.15 + 0.85 * v) : Color(uiColor: .tertiarySystemFill))
                                        .frame(width: Self.cell, height: Self.cell)
                                }
                            }
                        }
                        HStack(spacing: Self.cellGap) {
                            Color.clear.frame(width: Self.dayLabel, height: 1)
                            ForEach(0..<24, id: \.self) { h in
                                Text(verbatim: h % 3 == 0 ? "\(h)" : "").font(.system(size: 8)).foregroundStyle(.secondary)
                                    .fixedSize().frame(width: Self.cell, alignment: .leading)
                            }
                        }
                        .frame(height: 9 - Self.cellGap)
                    }
                }
            }
            .frame(height: Self.screen.height - Self.top - Self.margin, alignment: .top)
            .padding(.top, Self.top)
            .frame(width: Self.screen.width, height: Self.screen.height, alignment: .top)
            .scaleEffect(Self.k)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .ignoresSafeArea()
        .environment(\.colorScheme, .light)
    }

    private func chip(_ title: String, color: Color, on: Bool) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(title).lineLimit(1).fixedSize()
        }
        .font(.system(size: 12))
        .padding(.horizontal, 9)
        .frame(height: Self.chips)
        .background(on ? color.opacity(0.18) : Color(uiColor: .secondarySystemBackground), in: Capsule())
        .overlay(Capsule().strokeBorder(on ? color : .clear, lineWidth: 1.2))
    }

    private func card<C: View>(_ height: CGFloat?, @ViewBuilder _ content: () -> C) -> some View {

        content()
            .padding(.horizontal, height == Self.heatmap ? Self.heatPadH : Self.pad)
            .padding(.vertical, height == 0 ? 7 : (height == Self.heatmap ? Self.heatPadV : Self.pad))
            .frame(width: Self.cardWidth)
            .frame(height: height.flatMap { $0 > 0 ? $0 : nil })
            .frame(maxHeight: height == nil ? .infinity : nil)
            .fixedSize(horizontal: false, vertical: height != nil)
            .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
#endif

#if DEBUG

@MainActor
final class UITestKeyboardProbe: ObservableObject {
    @Published var marked = ""
    @Published var text = ""

    @Published var log: [String] = []
    private var timer: Timer?

    init() {
        guard SharedStore.isUITest else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.read() }
        }
    }

    private func read() {
        UIResponder.uiTestCurrent = nil
        UIApplication.shared.sendAction(#selector(UIResponder.uiTestCapture), to: nil, from: nil, for: nil)
        guard let input = UIResponder.uiTestCurrent as? UITextInput else { return }
        let all = input.textRange(from: input.beginningOfDocument, to: input.endOfDocument).flatMap { input.text(in: $0) } ?? ""
        let m = input.markedTextRange.flatMap { input.text(in: $0) } ?? ""
        if m != marked || all != text {
            marked = m
            text = all
            log.append("\(all)|\(m)")
            if log.count > 40 { log.removeFirst(log.count - 40) }
        }
    }
}

extension UIResponder {
    nonisolated(unsafe) static weak var uiTestCurrent: UIResponder?
    @objc func uiTestCapture() { UIResponder.uiTestCurrent = self }
}
#endif

struct DebugScreenFrame: ViewModifier {
    func body(content: Content) -> some View {
        #if DEBUG
        let d = UserDefaults.standard
        if d.double(forKey: "SpiderFrameW") > 0 {
            content
                .frame(width: d.double(forKey: "SpiderFrameW"), height: d.double(forKey: "SpiderFrameH"))
                .border(Color.gray.opacity(0.4))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        } else {
            content
        }
        #else
        content
        #endif
    }
}

extension View {
    func debugScreenFrame() -> some View { modifier(DebugScreenFrame()) }
}

private struct LaunchAdCover: View {
    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground).ignoresSafeArea()
            VStack(spacing: 14) {

                Image("AppIconImage")
                    .resizable()
                    .frame(width: 168, height: 168)
                    .clipShape(RoundedRectangle(cornerRadius: 37, style: .continuous))
                Text("Loading")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityIdentifier("launch.cover")
    }
}

#if DEBUG

@MainActor
enum OpenBench {
    static var requestedAt: CFTimeInterval = 0

    static func mark(_ what: String) {
        guard requestedAt > 0 else { return }
        NSLog("OPENBENCH %@ %d ms", what, Int((CACurrentMediaTime() - requestedAt) * 1000))
    }

    static func run(rounds: Int, open: @escaping () -> Void, close: @escaping () -> Void) async {

        let wait = UserDefaults.standard.double(forKey: "SpiderPaywallBenchWait")
        try? await Task.sleep(for: .seconds(wait > 0 ? wait : 4))
        for i in 1...rounds {
            let watch = FrameWatch()
            requestedAt = CACurrentMediaTime()
            watch.start()
            open()

            try? await Task.sleep(for: .seconds(6))
            let r = watch.stop()
            NSLog("OPENBENCH round %d firstFrame %d ms maxGap %d ms stalled %d ms settled %d ms frames %d", i, r.first, r.maxGap, r.stalled, r.settled, r.frames)
            close()
            try? await Task.sleep(for: .seconds(2.5))
        }
        requestedAt = 0
        NSLog("OPENBENCH done")
    }
}

@MainActor
final class FrameWatch: NSObject {
    private var link: CADisplayLink?
    private var started: CFTimeInterval = 0
    private var last: CFTimeInterval = 0
    private var first = -1, maxGap = 0, stalled = 0, frames = 0

    private var settled = 0

    func start() {
        started = CACurrentMediaTime()
        last = started
        let l = CADisplayLink(target: self, selector: #selector(tick))
        l.add(to: .main, forMode: .common)
        link = l
    }

    @objc private func tick() {
        let now = CACurrentMediaTime()
        let gap = Int((now - last) * 1000)
        if first < 0 { first = Int((now - started) * 1000) }
        maxGap = max(maxGap, gap)
        if gap > 34 { stalled += gap - 17 }
        if gap > 50 { settled = Int((now - started) * 1000) }
        frames += 1
        last = now
    }

    func stop() -> (first: Int, maxGap: Int, stalled: Int, settled: Int, frames: Int) {
        link?.invalidate()
        link = nil
        return (first, maxGap, stalled, settled, frames)
    }
}
#endif
