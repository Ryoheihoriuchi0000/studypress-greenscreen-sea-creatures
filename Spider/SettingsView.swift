import EventKit
import PhotosUI
import SwiftUI
import WidgetKit

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var starRain = false
    @ObservedObject private var plus = PlusStore.shared
    @EnvironmentObject private var auth: AuthService
    @ObservedObject private var admin = AdminStatus.shared
    @ObservedObject private var device = DeviceAppearance.shared

    @State private var showPaywall = false

    @State private var dimPast = SharedStore.dimPast
    @State private var overlapDrop = SharedStore.overlapDrop
    @State private var fastDrag = SharedStore.fastDrag

    private enum Route: Hashable {
        case fastDrag

        case overlap

        case yearGrid

        case visibleScales

        case tagList

        case guide(String, Int)

        case help

        case account
    }
    @State private var path: [Route]
    #if DEBUG

    @State private var shotReauth = UserDefaults.standard.string(forKey: "SpiderShotSettings") == "reauth"
    #endif

    init(opensOverlap: Bool = false, opensYearGrid: Bool = false, opensDisplay: Bool = false, opensTags: Bool = false) {
        var initial: [Route] = opensTags ? [.tagList] : opensDisplay ? [.visibleScales] : (opensYearGrid ? [.yearGrid] : (opensOverlap ? [.overlap] : []))
        #if DEBUG

        if let shot = UserDefaults.standard.string(forKey: "SpiderShotSettings") {
            let parts = shot.split(separator: ":").map(String.init)
            switch parts.first {
            case "fastDrag": initial = [.fastDrag]
            case "overlap": initial = [.overlap]
            case "yearGrid": initial = [.yearGrid]
            case "guide" where parts.count >= 2: initial = [.guide(parts[1], parts.count >= 3 ? Int(parts[2]) ?? 0 : 0)]
            case "help": initial = [.help]
            case "account": initial = [.account]
            case "tagList": initial = [.tagList]
            default: break
            }
        }
        #endif
        _path = State(initialValue: initial)
    }
    @State private var hiddenScales = SharedStore.hiddenScales
    @State private var handLabel = SharedStore.handLabel
    @State private var yearGrid = SharedStore.yearGrid

    @State private var weekMonday = SharedStore.yearGridMonday

    @State private var rollYear = RollSettingsView.menuValue(.year)
    @State private var rollMonth = RollSettingsView.menuValue(.month)
    @State private var rollWeek = RollSettingsView.menuValue(.week)
    @State private var rollDay = RollSettingsView.menuValue(.day)
    @State private var phoneCalendar = SharedStore.phoneCalendar && PhoneCalendar.authorized
    @State private var calendarAllDayOnly = SharedStore.calendarAllDayOnly
    @State private var calendarWrite = SharedStore.calendarWrite
    @State private var widgetBackground = SharedStore.widgetBackground
    @State private var widgetDial = SharedStore.widgetDial
    @AppStorage(WatchFrame.key, store: SharedStore.appDefaults) private var watchFrame: WatchFrame = .none
    @AppStorage(WatchDial.key, store: SharedStore.appDefaults) private var watchDial: WatchDial = .black
    @State private var restoreMessage: String?
    @State private var languageChoice = Localizer.language

    static var privacyURL: URL { page("privacy") }
    static var supportURL: URL { page("support") }

    private static func page(_ kind: String) -> URL {
        let suffix: String = switch Localizer.code() {
        case "ja": ""
        case "ko": "-ko"
        case "zh-Hans": "-zh-Hans"
        case "zh-Hant": "-zh-Hant"
        default: "-en"
        }
        return URL(string: "https://example.com/spider-\(kind)\(suffix).html")!
    }
    static let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let reviewURL = URL(string: "https://apps.apple.com/app/id6827433158?action=write-review")!

    static var contactURL: URL {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let subject = "TimeSpinner \(version)".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "TimeSpinner"
        return URL(string: "mailto:support@example.com?subject=\(subject)")!
    }

    var body: some View {
        ScrollViewReader { proxy in
        NavigationStack(path: $path) {

            Form {

                Section {

                    Button {
                        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                        if UIAccessibility.isReduceMotionEnabled { openURL(Self.reviewURL) } else { starRain = true }
                    } label: {
                        ReviewCard()
                    }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("Settings.writeReview")
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                Section {

                    Button { showPaywall = true } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 29, height: 29)

                                .background(LinearGradient.spiderPlus, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: "TimeSpinner Plus").font(.headline).foregroundStyle(.primary)
                                if plus.isFull {
                                    Text("Unlocked").font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            Spacer(minLength: 0)
                            if plus.isFull {
                                Image(systemName: "checkmark.seal.fill").foregroundStyle(.green)
                            } else {
                                Image(systemName: "chevron.forward").font(.caption).foregroundStyle(.tertiary)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Button {
                        Task {
                            await plus.restore()

                            restoreMessage = plus.lastError ?? plus.lastNotice
                        }
                    } label: {
                        row("arrow.clockwise", .gray, plus.restoring ? "Restoring…" : "Restore Purchases")
                    }
                    .buttonStyle(.plain)
                    .disabled(plus.restoring)
                    .alert("Restore Purchases", isPresented: Binding(get: { restoreMessage != nil }, set: { if !$0 { restoreMessage = nil } })) {
                        Button("OK", role: .cancel) {}
                    } message: {
                        Text(verbatim: Phrase.keep(restoreMessage ?? ""))
                    }
                }
                Section {
                    if AuthService.isConfigured {
                        NavigationLink {
                            if auth.isSignedIn { AccountView() } else { SignInView() }
                        } label: {
                            HStack {
                                row("person.crop.circle", .green, "Account")
                                Text(auth.isSignedIn ? (auth.email ?? String(localized: "Apple Account", bundle: .localized)) : String(localized: "Not Logged In", bundle: .localized))
                                    .foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                            }
                        }
                    }

                    NavigationLink {
                        CalendarImportView(phoneCalendar: $phoneCalendar, calendarAllDayOnly: $calendarAllDayOnly, calendarWrite: $calendarWrite)
                    } label: {

                        HStack {
                            row("calendar", WheelPainter.red, "Calendar Integration")
                            Text(plus.isFull && (phoneCalendar || calendarWrite) ? "On" : "Off").foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("Sync")
                }
                Section {

                    Picker(selection: $device.choice) {
                        ForEach(AppAppearance.allCases) { Text($0.title).tag($0) }
                    } label: {
                        row("circle.lefthalf.filled", .indigo, "App Appearance")
                    }
                    .pickerStyle(.menu)
                    NavigationLink {
                        WidgetColorView(background: $widgetBackground, dial: $widgetDial)
                    } label: {
                        HStack {
                            row("paintpalette", .pink, "Background and Dial Colors")

                            ColorSwatch(color: SharedStore.shownColor(widgetBackground, plus: plus.isFull), size: 20)
                            ColorSwatch(color: SharedStore.shownColor(widgetDial, plus: plus.isFull), size: 20)
                        }
                    }
                    NavigationLink {
                        WatchDesignView(frame: $watchFrame, dial: $watchDial)
                    } label: {
                        HStack {
                            row("stopwatch", .gray, "Watch Design")

                            let shown = WatchDesign.shown(watchFrame, watchDial, plus: plus.isFull)
                            if shown.isOn {
                                WatchMini(watch: shown, size: 24)
                            } else {
                                Text("Off").foregroundStyle(.secondary)
                            }
                        }
                    }
                    NavigationLink {
                        LanguageView(selection: $languageChoice)
                    } label: {
                        HStack {
                            row("globe", .blue, "Language")
                            Text(verbatim: languageChoice.label).foregroundStyle(.secondary)
                        }
                    }
                    NavigationLink {
                        YearGridSettingsView(on: $yearGrid)
                    } label: {
                        HStack {
                            row("square.grid.3x3", .teal, "Show Year as Grid")
                            Text(yearGrid ? "On" : "Off").foregroundStyle(.secondary)
                        }
                    }
                    Picker(selection: $weekMonday) {
                        Text("Sunday").tag(false)
                        Text("Monday").tag(true)
                    } label: {
                        row("calendar", WheelPainter.red, "Week Starts On")
                    }
                    NavigationLink {
                        HandLabelSettingsView(on: $handLabel)
                    } label: {
                        HStack {
                            row("clock", .gray, "Show Date and Time on the Hand")
                            Text(handLabel ? "On" : "Off").foregroundStyle(.secondary)
                        }
                    }
                    NavigationLink {
                        RollSettingsView(dimPast: $dimPast, rollYear: $rollYear, rollMonth: $rollMonth, rollWeek: $rollWeek, rollDay: $rollDay)
                    } label: {
                        HStack {
                            row("forward", .orange, "Show Next in Passed Time")
                            Text([rollYear, rollMonth, rollWeek, rollDay].contains { $0 >= 0 } ? "On" : "Off").foregroundStyle(.secondary)
                        }
                    }

                    NavigationLink {
                        DimPastSettingsView(on: $dimPast, rollYear: rollYear, rollMonth: rollMonth, rollWeek: rollWeek, rollDay: rollDay)
                    } label: {
                        HStack {
                            row("moon", .indigo, "Dim Past Days")
                            Text(dimPast ? "On" : "Off").foregroundStyle(.secondary)
                        }
                    }

                    NavigationLink {
                        VisibleScalesSettingsView(hidden: Binding(get: { hiddenScales }, set: {
                            hiddenScales = $0
                            SharedStore.hiddenScales = $0
                            SharedStore.reloadWidgets()
                        }))
                    } label: {
                        HStack {
                            row("eye", .blue, "Views to Show")
                            Text(VisibleScalesSettingsView.summary(hidden: hiddenScales)).foregroundStyle(.secondary).lineLimit(1)
                        }
                    }
                } header: {
                    Text("Appearance & Display").id("displaySection")
                }

                Section {

                    NavigationLink {
                        OverlapSettingsView(mode: Binding(get: { overlapDrop }, set: { overlapDrop = $0; SharedStore.overlapDrop = $0 }))
                    } label: {
                        HStack {
                            row("square.stack", .green, "Event Overlap")
                            Text(overlapDrop.label).foregroundStyle(.secondary)
                        }
                    }
                    NavigationLink {
                        fastDragView
                    } label: {
                        HStack {
                            row("hand.point.up.left", .orange, "Fast Drag")
                            Text(fastDrag ? "On" : "Off").foregroundStyle(.secondary)
                        }
                    }

                    NavigationLink {
                        TagListSettingsView()
                    } label: {
                        row("tag", .purple, "Edit Tags")
                    }
                    .accessibilityIdentifier("Settings.editTags")
                } header: {
                    Text("Controls")
                }
                Section {
                    NavigationLink { AppGuideView() } label: { row("book", .orange, "How to Use") }
                    NavigationLink { AppGuideView(widget: true) } label: { row(widgetGuideSymbol, .purple, "How to Use Widgets") }
                    NavigationLink { HelpView() } label: { row("questionmark.circle", .blue, "Help") }

                    Link(destination: Self.reviewURL) { row("star", .yellow, "Rate This App") }
                        .buttonStyle(.plain)
                    Link(destination: Self.contactURL) { row("envelope", .teal, "Contact Us") }
                        .buttonStyle(.plain)

                    Button {
                        NotificationCenter.default.post(name: .spiderStartTutorial, object: nil)
                    } label: {
                        row("graduationcap.fill", .indigo, "Replay Tutorial")
                    }
                    .buttonStyle(.plain)
                    Link(destination: Self.privacyURL) { row("hand.raised", .gray, "Privacy Policy") }
                        .buttonStyle(.plain)
                    NavigationLink {
                        LegalDocView(title: "Terms of Service", text: LegalText.terms)
                    } label: { row("doc.text", .gray, "Terms of Service") }
                    HStack {
                        row("info.circle", .gray, "Version")
                        Text(verbatim: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Other")
                } footer: {
                    Text(verbatim: "© Artemis")
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                }

                if plus.ownerOverrideAllowed, UserDefaults.standard.string(forKey: "SpiderShotOpen") == nil { ownerSection }
            }

            .id(languageChoice)
            .navigationTitle("Settings")

            .navigationDestination(for: Route.self) { route in
                switch route {
                case .fastDrag: fastDragView
                case .overlap:
                    OverlapSettingsView(mode: Binding(get: { overlapDrop }, set: { overlapDrop = $0; SharedStore.overlapDrop = $0 }))
                case .yearGrid: YearGridSettingsView(on: $yearGrid)
                case .visibleScales:
                    VisibleScalesSettingsView(hidden: Binding(get: { hiddenScales }, set: {
                        hiddenScales = $0
                        SharedStore.hiddenScales = $0
                        SharedStore.reloadWidgets()
                    }))
                case .tagList: TagListSettingsView()
                case .guide(let topic, let step): AppGuideView(widget: topic.hasPrefix("w_"), focusTopic: topic, focusStep: step)
                case .help: HelpView()
                case .account: SignInView()
                }
            }
            #if DEBUG
            .sheet(isPresented: $shotReauth) { ReauthView { _ in }.debugScreenFrame() }
            #endif
            .sheet(isPresented: $showPaywall) { PaywallView().debugScreenFrame() }
            .navigationBarTitleDisplayMode(.inline)
            .overlay { if starRain { StarRain { starRain = false; openURL(Self.reviewURL) } } }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {

                    Button("Done", systemImage: "checkmark") { Haptic.tap(); dismiss() }
                }
            }
            .onChange(of: dimPast) { _, v in SharedStore.dimPast = v; SharedStore.reloadWidgets() }
            .onChange(of: handLabel) { _, v in SharedStore.handLabel = v; SharedStore.reloadWidgets() }
            .onChange(of: yearGrid) { _, v in SharedStore.yearGrid = v; SharedStore.reloadWidgets() }
            .onChange(of: weekMonday) { _, v in SharedStore.yearGridMonday = v; SharedStore.reloadWidgets() }
            .onChange(of: rollYear) { _, v in RollSettingsView.save(v, for: .year) }
            .onChange(of: rollMonth) { _, v in RollSettingsView.save(v, for: .month) }
            .onChange(of: rollWeek) { _, v in RollSettingsView.save(v, for: .week) }
            .onChange(of: rollDay) { _, v in RollSettingsView.save(v, for: .day) }
            .onChange(of: calendarAllDayOnly) { _, v in SharedStore.calendarAllDayOnly = v; SharedStore.reloadWidgets() }
            .onChange(of: widgetBackground) { _, v in SharedStore.widgetBackground = v; SharedStore.reloadWidgets() }
            .onChange(of: widgetDial) { _, v in SharedStore.widgetDial = v; SharedStore.reloadWidgets() }
            .onChange(of: languageChoice) { _, v in Localizer.language = v }
        }
        .tint(WheelPainter.red)
        }
    }

    private var fastDragView: some View {
        FastDragSettingsView(on: Binding(get: { fastDrag }, set: { fastDrag = $0; SharedStore.fastDrag = $0 }))
    }

    private var ownerSection: some View {
        Section {
            Picker("Plus State", selection: $plus.ownerOverride) {
                Text("Off (Real State)").tag(Bool?.none)
                Text("Show as Plus").tag(Bool?.some(true))
                Text("Show as Free").tag(Bool?.some(false))
            }
            .pickerStyle(.inline)
            .labelsHidden()
            Button {
                dismiss()
                UpdateNotice.shared.showNow()
            } label: {
                Text("Show What’s New").frame(maxWidth: .infinity)
            }
            .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
        } header: {
            Text("Owner")
        }
    }

    private var widgetGuideSymbol: String {
        if #available(iOS 18, *) { return "widget.small" }
        return "square.grid.2x2"
    }

    private func row(_ symbol: String, _ color: Color, _ title: LocalizedStringKey) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 17))
                .foregroundStyle(WheelPainter.red)
                .frame(width: 28)
            Text(title).foregroundStyle(.primary)
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
    }

}

struct AllDayOnlyHelpView: View {
    var body: some View {
        GeometryReader { geo in
            let width = min(geo.size.width - 40, 520)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Events with a time, such as meals and meetings, become thin lines in Month and Year Views, which makes the calendar look cluttered.")
                        .font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    Self.sample("Off: events with a time are counted, and the trip and vacation become small.", allDayOnly: false, width: width)
                    Self.sample("On: only all-day events appear. Events with a time are read only into Day View, so Month View and Year View stay simple.", allDayOnly: true, width: width)
                }
                .padding(.vertical, 24)
                .frame(width: width)
                .frame(maxWidth: .infinity)
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("About This Setting")
        .navigationBarTitleDisplayMode(.inline)
    }

    static func sample(_ text: LocalizedStringKey, allDayOnly: Bool, width: CGFloat) -> some View {
        let side = min(width - 24, 340)
        let now = Date()
        let events = Self.sampleEvents(now: now).filter { !allDayOnly || $0.allDay }
        let spec = WheelSpec.build(scale: .month, anchor: now, events: events, now: now)
        return VStack(alignment: .leading, spacing: 10) {
            Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
            Canvas { ctx, size in

                WheelPainter(spec: spec, k: size.width / G.base, dimPast: false).drawBase(&ctx)
            }
            .frame(width: side * G.base / (G.platter * 2), height: side * G.base / (G.platter * 2))
            .frame(width: side, height: side)
            .background(Circle().fill(Color(uiColor: .systemBackground)).frame(width: side, height: side))
            .frame(maxWidth: .infinity)
            .padding(12)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .accessibilityHidden(true)
        }
    }

    static func sampleEvents(now: Date) -> [SpiderEvent] {
        let cal = Calendar.spider
        let month = cal.dateInterval(of: .month, for: now)!
        let days = cal.range(of: .day, in: .month, for: now)!.count
        func day(_ d: Int) -> Date { cal.date(byAdding: .day, value: d - 1, to: month.start)! }
        func at(_ d: Int, _ h: Int, _ m: Int = 0) -> Date { cal.date(bySettingHour: h, minute: m, second: 0, of: day(d))! }
        var list: [SpiderEvent] = []
        for d in 1...days {
            let wd = cal.component(.weekday, from: day(d))
            if (2...6).contains(wd) {
                list.append(SpiderEvent(title: String(localized: "Meeting", bundle: .localized), start: at(d, 10), end: at(d, 11), allDay: false, colorHex: "#007AFF", monthYear: true))
                list.append(SpiderEvent(title: String(localized: "Meal", bundle: .localized), start: at(d, 12), end: at(d, 13), allDay: false, colorHex: "#FF9500", monthYear: true))
            }
            if d % 3 == 0 {
                list.append(SpiderEvent(title: String(localized: "Workout", bundle: .localized), start: at(d, 19), end: at(d, 20), allDay: false, colorHex: "#34C759", monthYear: true))
            }
        }
        func allDay(_ title: String, _ d: Int, _ n: Int, _ hex: String) -> SpiderEvent {
            SpiderEvent(title: title, start: day(d), end: cal.date(byAdding: .day, value: n, to: day(d))!, allDay: true, colorHex: hex)
        }
        list.append(allDay(String(localized: "Trip", bundle: .localized), 4, 3, "#34C759"))
        list.append(allDay(String(localized: "Business Trip", bundle: .localized), 12, 2, "#007AFF"))
        list.append(allDay(String(localized: "Deadline", bundle: .localized), 20, 1, "#FF3B30"))
        list.append(allDay(String(localized: "Vacation", bundle: .localized), min(24, days - 4), 4, "#AF52DE"))
        return list
    }
}

struct PhoneCalendarPicker: View {
    @State private var hidden = SharedStore.hiddenCalendars
    private let groups: [(source: String, calendars: [EKCalendar])] = {
        let all = PhoneCalendar.store.calendars(for: .event)
        let bySource = Dictionary(grouping: all) { PhoneCalendarPicker.sourceName($0.source) }
        return bySource.keys.sorted().map { key in (key, bySource[key]!.sorted { $0.title < $1.title }) }
    }()

    private static func sourceName(_ source: EKSource?) -> String {
        switch source?.sourceType {
        case .local: String(localized: "On My Device", bundle: .localized)
        case .subscribed: String(localized: "Subscribed Calendars", bundle: .localized)
        case .birthdays: String(localized: "Other", bundle: .localized)
        default: source?.title ?? ""
        }
    }

    var body: some View {
        List {
            ForEach(groups, id: \.source) { group in
                Section(group.source) {
                    ForEach(group.calendars, id: \.calendarIdentifier) { cal in
                        let shown = !hidden.contains(cal.calendarIdentifier)
                        Button {
                            if shown { hidden.insert(cal.calendarIdentifier) } else { hidden.remove(cal.calendarIdentifier) }
                            SharedStore.hiddenCalendars = hidden
                            SharedStore.reloadWidgets()
                        } label: {
                            HStack {
                                Circle().fill(Color(hex: PhoneCalendar.hex(cal.cgColor)) ?? .gray).frame(width: 12, height: 12)
                                Text(cal.title).foregroundStyle(.primary)
                                Spacer()
                                if shown { Image(systemName: "checkmark").foregroundStyle(.tint) }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .navigationTitle("Calendars to Import")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct WidgetColorView: View {
    @Binding var background: WidgetBackground
    @Binding var dial: WidgetBackground
    @ObservedObject private var plus = PlusStore.shared
    @State private var showPaywall = false

    @State private var previewScale = SharedStore.widgetScale

    @State private var showPhotoPicker = false
    @State private var photoItem: PhotosPickerItem?
    @State private var photoForDial = false

    @AppStorage(SharedStore.Key.photoRevision, store: SharedStore.defaults) private var photoRevision = 0

    var body: some View {
        GeometryReader { geo in
            let width = min(geo.size.width - 40, 520)

            VStack(spacing: 0) {

                WidgetSample(kind: .small, scale: previewScale, width: min(width * 0.68, 280),
                             background: SharedStore.shownColor(background, plus: plus.isFull),
                             dial: SharedStore.shownColor(dial, plus: plus.isFull), corners: false)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)
                    .padding(.bottom, 12)
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        palette("Background", selection: $background, scaleButton: true)
                        palette("Dial", selection: $dial, isDial: true)
                        Text("Automatic follows the light or dark appearance of your device.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    .padding(.top, 12)
                    .padding(.bottom, 24)
                    .frame(width: width)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("Background and Dial Colors")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { PaywallView().debugScreenFrame() }
        .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {

                if let data = try? await item.loadTransferable(type: Data.self), PhotoPattern.save(data) {
                    if photoForDial { dial = .photo } else { background = .photo }
                    SharedStore.reloadWidgets()
                }
                photoItem = nil
            }
        }
    }

    private func palette(_ title: LocalizedStringKey, selection: Binding<WidgetBackground>,
                         choices: [WidgetBackground] = WidgetBackground.allCases, scaleButton: Bool = false, isDial: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title).font(.headline)
                Spacer()

                if scaleButton {
                    Button {
                        previewScale = previewScale.next
                    } label: {
                        Label { Text(previewScale.viewName) } icon: { Image(systemName: "arrow.up.arrow.down") }
                            .labelStyle(.titleAndIcon)
                    }
                    .modifier(PillButton(tint: WheelPainter.red))
                    .accessibilityHint(Text("Switch View"))
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 8), spacing: 12) {
                ForEach(choices, id: \.self) { c in

                    let locked = c != .automatic && !plus.isFull
                    Button {
                        if locked {
                            showPaywall = true
                        } else if c == .photo, !PhotoPattern.exists || SharedStore.shownColor(selection.wrappedValue, plus: plus.isFull) == .photo {

                            photoForDial = isDial
                            showPhotoPicker = true
                        } else {
                            selection.wrappedValue = c
                        }
                    } label: {
                        ColorSwatch(color: c, size: 32)
                            .padding(3)
                            .overlay(Circle().strokeBorder(Color.accentColor,
                                                           lineWidth: SharedStore.shownColor(selection.wrappedValue, plus: plus.isFull) == c ? 2.5 : 0))
                            .frame(maxWidth: .infinity)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(WidgetBackground.caseDisplayRepresentations[c]?.title ?? ""))
                }
            }
            .padding(12)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

struct WatchDesignView: View {

    private enum Part { case frame, dial }

    @Binding var frame: WatchFrame
    @Binding var dial: WatchDial
    @ObservedObject private var plus = PlusStore.shared
    @State private var showPaywall = false
    @State private var part: Part = .frame

    @State private var sample = RollSettingsView.sample(rolling: false, grid: true)

    private var shown: WatchDesign { WatchDesign.shown(frame, dial, plus: plus.isFull) }

    private var dressed: WatchDesign { WatchDesign(frame: shown.isOn ? shown.frame : .silver, dial: dial) }

    var body: some View {

        VStack(spacing: 0) {
            stage
            panel
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("Watch Design")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {

            if #available(iOS 26.0, *) {
                ToolbarItem(placement: .topBarTrailing) { onSwitch }.sharedBackgroundVisibility(.hidden)
            } else {
                ToolbarItem(placement: .topBarTrailing) { onSwitch }
            }
        }
        .sheet(isPresented: $showPaywall) { PaywallView().debugScreenFrame() }
    }

    private var onSwitch: some View {
        Toggle("Watch Design", isOn: Binding(get: { shown.isOn }, set: { on in
            Haptic.tap()
            if !on { frame = .none } else { pick { frame = .silver } }
        }))
        .labelsHidden()
        .toggleStyle(.switch)
        .tint(WheelPainter.red)
    }

    private var stage: some View {
        GeometryReader { geo in
            let side = max(0, min(geo.size.width - 40, geo.size.height - 32, 560))
            ZStack {
                WheelPreview(spec: sample, side: shown.isOn ? side : side * G.base / (G.platter * 2), dimPast: false, watch: shown)
                    .frame(width: side, height: side)
                    .id("\(shown.frame.rawValue)-\(shown.dial.rawValue)")
                    .transition(.opacity)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .background {

                RadialGradient(colors: [(shown.isOn ? shown.frame.side : .clear).opacity(0.34), .clear],
                               center: .center, startRadius: side * 0.42, endRadius: side * 0.72)
                    .frame(width: side * 1.44, height: side * 1.44)
            }
            .animation(.easeInOut(duration: 0.25), value: shown)
        }
        .accessibilityHidden(true)
    }

    private var panel: some View {
        VStack(spacing: 18) {
            HStack(spacing: 10) {
                tab(.frame, "Frame", value: shown.frame.title)
                tab(.dial, "Dial", value: shown.isOn ? shown.dial.title : "Off")
            }
            .padding(.horizontal, 20)
            switch part {
            case .frame:
                strip("Metal Frame", WatchFrame.metals, selected: shown.frame) { cell($0, $0.title, WatchDesign(frame: $0, dial: dial)) }
                strip("Wood Frame", WatchFrame.woods, selected: shown.frame) { cell($0, $0.title, WatchDesign(frame: $0, dial: dial)) }
            case .dial:
                strip("Dial Color", WatchDial.colors, selected: shown.isOn ? shown.dial : nil) { cell($0, $0.title, WatchDesign(frame: dressed.frame, dial: $0)) }
                strip("Dial Material", WatchDial.materials, selected: shown.isOn ? shown.dial : nil) { cell($0, $0.title, WatchDesign(frame: dressed.frame, dial: $0)) }
            }
        }
        .padding(.top, 20)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground)
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32, style: .continuous))
            .ignoresSafeArea(edges: .bottom))
    }

    private func tab(_ p: Part, _ title: LocalizedStringKey, value: LocalizedStringKey) -> some View {
        let on = part == p
        return Button {
            Haptic.tap()
            part = p
        } label: {
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.caption).foregroundStyle(.secondary)
                Text(value).font(.headline).foregroundStyle(.primary).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(Color(.tertiarySystemFill).opacity(on ? 1 : 0.45), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.accentColor, lineWidth: on ? 2 : 0))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func strip<T: Identifiable & Equatable, C: View>(_ title: LocalizedStringKey, _ items: [T], selected: T?,
                                                            @ViewBuilder _ cell: @escaping (T) -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.semibold)).padding(.horizontal, 20)
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(items) { cell($0).id($0.id) }
                    }
                    .padding(.horizontal, 12)
                }
                .onAppear { if let selected, items.contains(selected) { proxy.scrollTo(selected.id, anchor: .center) } }
            }
        }
    }

    private func cell(_ f: WatchFrame, _ title: LocalizedStringKey, _ look: WatchDesign) -> some View {
        choice(title, look, on: shown.frame == f) { frame = f }
    }

    private func cell(_ d: WatchDial, _ title: LocalizedStringKey, _ look: WatchDesign) -> some View {
        choice(title, look, on: shown.isOn && shown.dial == d) {
            dial = d
            if frame == .none { frame = .silver }
        }
    }

    private func choice(_ title: LocalizedStringKey, _ look: WatchDesign, on: Bool, apply: @escaping () -> Void) -> some View {
        Button {
            Haptic.tap()
            pick(apply)
        } label: {
            VStack(spacing: 5) {
                WatchMini(watch: look, size: 56)
                    .padding(4)
                    .overlay(Circle().strokeBorder(Color.accentColor, lineWidth: on ? 2.5 : 0))
                Text(title).font(.caption2.weight(on ? .bold : .regular)).foregroundStyle(on ? .primary : .secondary)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(width: 74)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func pick(_ apply: () -> Void) {
        if plus.isFull { apply() } else { showPaywall = true }
    }
}

struct WatchMini: View {
    let watch: WatchDesign
    var size: CGFloat = 56

    var body: some View {
        WatchSwatch(name: watch.frame.swatchName, size: size)
            .overlay(Circle().strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.5))
            .overlay {
                WatchSwatch(name: watch.dial.swatchName, size: size * 0.68)
                    .overlay(Circle().strokeBorder(Color.black.opacity(0.4), lineWidth: 1))
            }
    }
}

struct WatchSwatch: View {
    let name: String
    var size: CGFloat = 24

    var body: some View {
        Image(name).resizable().interpolation(.high)
            .frame(width: size, height: size)
            .clipShape(Circle())
    }
}

struct ColorSwatch: View {
    let color: WidgetBackground
    var size: CGFloat = 24

    @AppStorage(SharedStore.Key.photoRevision, store: SharedStore.defaults) private var photoRevision = 0

    var body: some View {
        Group {
            if color == .automatic {
                Circle().fill(Color.white)
                    .overlay(Rectangle().fill(Color.black).frame(width: size / 2).frame(maxWidth: .infinity, alignment: .trailing))
                    .clipShape(Circle())
            } else {
                Circle().fill(color.color)
                    .overlay { PatternFill(style: color, square: true).clipShape(Circle()) }
                    .overlay {

                        if color == .photo, photoRevision >= 0, !PhotoPattern.exists {
                            Image(systemName: "photo.badge.plus").font(.system(size: size * 0.45)).foregroundStyle(WheelPainter.red)
                        }
                    }
            }
        }
        .overlay(Circle().strokeBorder(Color(uiColor: .systemGray3), lineWidth: 1))
        .frame(width: size, height: size)
    }
}

struct WidgetSample: View {

    static func size(_ family: WheelWidgetView.Kind) -> CGSize {
        if UIDevice.current.userInterfaceIdiom == .pad {
            switch family {
            case .small: return CGSize(width: 136, height: 136)
            case .medium, .half: return CGSize(width: 300, height: 136)
            case .large: return CGSize(width: 300, height: 300)
            case .extraLarge, .portrait: return CGSize(width: 628, height: 300)
            }
        }
        switch family {
        case .small: return CGSize(width: 162, height: 162)
        case .medium, .half: return CGSize(width: 348, height: 162)
        case .large: return CGSize(width: 348, height: 364)
        case .portrait: return CGSize(width: 348, height: 566)
        case .extraLarge: return CGSize(width: 628, height: 300)
        }
    }

    @Environment(CalendarStore.self) private var store

    @ObservedObject private var device = DeviceAppearance.shared
    let kind: WheelWidgetView.Kind
    var scale: Scale = .day
    let width: CGFloat
    var background: WidgetBackground = SharedStore.shownColor(SharedStore.widgetBackground)
    var dial: WidgetBackground = SharedStore.shownColor(SharedStore.widgetDial)

    var corners = true

    var plus = true

    var grid: Bool? = nil

    var demo = false

    var basic = false

    var at: Date? = nil

    static func demoEvents(now: Date) -> [SpiderEvent] {
        CalendarStore.demoYear(now: now) + CalendarStore.demoMore(now: now)
            + CalendarStore.demoToday(now: now) + CalendarStore.demoPastDays(now: now)
    }

    var body: some View {
        let full = Self.size(kind)
        let k = width / full.width

        let half = kind == .half
        let now = at ?? (half ? Calendar.spider.startOfDay(for: Date()).addingTimeInterval(16 * 3600 + 42 * 60) : Date())
        let events = demo ? (half && scale == .day ? CalendarStore.demoToday(now: now) : Self.demoEvents(now: now)) : store.allEvents
        let spec = half ? WheelSpec.half(scale: scale, events: events, at: now, grid: basic ? false : (grid ?? SharedStore.yearGrid))
            : WheelSpec.build(scale: scale, anchor: now, events: events, now: now,
                              rolling: basic ? false : SharedStore.rolling(scale), rollTo: SharedStore.rollTo(scale),
                              grid: basic ? false : (grid ?? SharedStore.yearGrid))
        let soon = events.upcoming(from: now, scale: scale, limit: 20)

        let background = demo ? WidgetBackground.white : background
        let dial = demo ? WidgetBackground.white : dial
        let entry = WheelEntry(date: now, spec: spec, plus: plus, dimPast: basic ? false : SharedStore.dimPast,
                               background: background, dial: dial, upcoming: soon)
        return VStack(spacing: 6) {
            WheelWidgetView(entry: entry, sampleKind: kind, corners: corners)
                .frame(width: full.width, height: full.height)
                .background { PatternFill(style: background, square: true) }

                .environment(\.colorScheme, background.scheme ?? device.device)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .scaleEffect(k)
                .frame(width: width, height: full.height * k)
                .shadow(color: .black.opacity(0.12), radius: 4, y: 1)
        }
    }
}

struct AppGuideView: View {

    var widget = false

    var focusTopic: String? = nil
    var focusStep: Int? = nil
    @State private var open: Set<String> = []

    private struct Step {
        var image: String? = nil

        var image2: String? = nil
        let text: LocalizedStringKey

        var samples = false

        var widgetKind: WheelWidgetView.Kind? = nil
    }

    private struct Topic: Identifiable {
        let id: String
        let title: LocalizedStringKey
        let steps: [Step]
    }

    private struct Group: Identifiable {
        let id: String
        let title: LocalizedStringKey
        let topics: [Topic]
    }

    private let allGroups: [Group] = [
        Group(id: "events", title: "Events", topics: [
            Topic(id: "add", title: "Add an event", steps: [
                Step(image: "guide_add_plus", text: "Tap ① ＋ at the bottom right."),
                Step(image: "guide_add_drag", text: "Touch and hold ② a tag, then drop it on the wheel to add an event at that position."),
                Step(image: "guide_add_day", text: "Tap ③ an empty part of the wheel to add an event there."),
            ]),

            Topic(id: "show", title: "Show events", steps: [
                Step(image: "guide_add_monthyear", text: "The event appears only in the views that are on. The views that are on at first depend on the view you add the event in.", samples: true),
            ]),
            Topic(id: "move", title: "Move an event or change its length", steps: [
                Step(image: "guide_move", text: "Touch and hold ① an event, then drag it to move it. Drag ② a handle to change the time."),
            ]),
            Topic(id: "edit", title: "Edit or delete an event", steps: [
                Step(image: "guide_edit_open", text: "Tap ① an event to open Edit Event."),
                Step(image: "guide_edit_delete", text: "To delete it, tap ② Delete Event."),
            ]),
        ]),
        Group(id: "wheel", title: "Wheel", topics: [
            Topic(id: "switch", title: "Switch between year, month and day", steps: [
                Step(image: "guide_switch", text: "Tap ① Yearly, Monthly or Daily at the top to switch. You can also swipe left or right on ② the wheel."),
                Step(image: "guide_nav", text: "Swipe up or down on ③ the wheel to move to the next or previous period. Tap ④ the button at the top left to show today."),
            ]),

            Topic(id: "tags", title: "Create a tag", steps: [
                Step(image: "guide_tag_new", text: "When you save an event from New Event, a tag with the same name is added."),
            ]),
            Topic(id: "tagedit", title: "Edit or delete a tag", steps: [

                Step(image: "guide_tag_choice", text: "Tap a tag, then choose ① Edit Tag."),
                Step(image: "guide_tag_edit", text: "In Edit Tag, update the default settings (such as the duration and color) used when you add this tag."),
                Step(text: "To delete it, tap ② Delete Tag."),
            ]),

            Topic(id: "tagsettings", title: "Edit tags in Settings", steps: [
                Step(image: "guide_tagset_row", text: "In Settings, tap ① Edit Tags under Controls."),
                Step(image: "guide_tagset_period", text: "Tap ② Year View, Month View, Week View or Day View to switch the period. ③ In this state, the “Trip” tag appears in the list when you add an event from the Year or Month wheel. It does not appear in Week or Day. Tap each button to choose which views the tag appears in."),
                Step(image: "guide_tagset_edit", text: "Tap ④ Edit to reorder tags with ⑤ the three lines or delete them with ⑥ the trash."),
                Step(text: "Tap the trash mark to delete the tag itself and every event registered with it. To hide it from Year View only, cancel, tap ⑦ the Year View button, and switch it to gray."),
            ]),
        ]),
        Group(id: "widget", title: "Widget", topics: [
            Topic(id: "w_add", title: "Add the widget", steps: [
                Step(image: "guide_w_edit_mode", text: "Touch and hold ① an empty spot on the Home Screen, then tap ② the edit button at the top left."),
                Step(image: "guide_w_edit_menu", text: "Tap ③ Add Widget."),
                Step(image: "guide_w_gallery", text: "Choose ④ TimeSpinner from the list."),
                Step(image: "guide_w_size_pick", text: "⑤ Swipe left or right to choose a size, then tap ⑥ Add Widget."),
            ]),
            Topic(id: "w_kinds", title: "Widget sizes and what they show", steps: Self.widgetKindSteps),
            Topic(id: "w_switch", title: "Switch the widget between year, month and day", steps: [
                Step(image: "guide_w_center", image2: "guide_w_center_half", text: "Each time you tap ① inside the wheel, it switches in the order Year View, Month View, Day View."),
            ]),
        ]),
        Group(id: "sync", title: "Sync", topics: [
            Topic(id: "sync_login", title: "Sync across devices", steps: [
                Step(image: "guide_sync_row", text: "In Settings, tap ① Account under Sync."),
                Step(image: "guide_sync_login", text: "Enter your email address and password, then tap ② Log In. If this is your first time, tap ③ Create Account. ④ You can also log in with Apple."),
            ]),
            Topic(id: "sync_account", title: "Log out or delete the account", steps: [
                Step(image: "guide_sync_account", text: "① Log Out stops syncing. ② Delete Account deletes the data in the cloud. Events and tags on this device are kept."),
            ]),
        ]),
        Group(id: "more", title: "More", topics: [
            Topic(id: "colors", title: "Change the colors", steps: [
                Step(image: "guide_w_settings", text: "In Settings, tap ① Background and Dial Colors under Appearance & Display."),
                Step(image: "guide_w_colors", text: "Choose the colors of ② the background and ③ the dial. Colors other than Automatic are available with TimeSpinner Plus."),
            ]),
            Topic(id: "stats", title: "See statistics", steps: [
                Step(image: "guide_stats_open", text: "Tap ① the Stats button at the bottom left."),
                Step(image: "guide_stats", text: "Choose ② year, month or day to see how the time in that period was spent, by total, trend and more."),
            ]),
            Topic(id: "settings", title: "Display settings", steps: [
                Step(image: "guide_settings_display", text: "Switch these under Appearance & Display in Settings.\n① Show Year as Grid: see the date and weekday of every day of the year in squares.\n② Show Date and Time on the Hand: the hand tells today's date or the current time.\n③ Show Next in Passed Time: the passed part shows events up to tomorrow, next month or next year.\n④ Dim Past Days: events from today on stand out."),
            ]),
        ]),
    ]

    private var groups: [Group] { allGroups.filter { ($0.id == "widget") == widget } }

    private static var widgetKindSteps: [Step] {
        let pad = UIDevice.current.userInterfaceIdiom == .pad
        var steps: [Step] = [
            Step(text: "Every size shows the wheel, the current time and date at the top left, and the next three events in the other three corners."),
            Step(text: "Small: the wheel and the four corners.", widgetKind: .small),
            Step(text: "Medium: also shows the 4th to 7th events in a list on the right.", widgetKind: .medium),
            Step(text: "Half circle: shows half of the wheel, larger. The current time and date are at the top left, and the current or next event is at the top right. The half shown changes so that now stays near the top.", widgetKind: .half),
            Step(text: "Large: shows a bigger wheel and the four corners.", widgetKind: .large),
        ]
        if pad { steps.append(Step(text: "Extra large: also shows the 4th to 13th events in two columns on the right.", widgetKind: .extraLarge)) }
        if #available(iOS 27.0, *) { steps.append(Step(text: "Extra large (tall): also shows the 4th to 13th events in two columns below the wheel.", widgetKind: .portrait)) }
        return steps
    }

    var body: some View {
        GeometryReader { geo in
            let width = min(geo.size.width - 40, 520)
            ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ForEach(groups) { group in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(group.title).font(.title3.weight(.bold))
                            VStack(spacing: 0) {
                                ForEach(Array(group.topics.enumerated()), id: \.element.id) { i, topic in
                                    if i > 0 { Divider().padding(.leading, 16) }
                                    row(topic, width: width - 32)
                                }
                            }
                            .background(Color(.secondarySystemGroupedBackground),
                                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }
                }
                .padding(.vertical, 24)
                .frame(width: width)
                .frame(maxWidth: .infinity)
            }
            .onAppear {
                guard let focusTopic else { return }
                open.insert(focusTopic)

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    withAnimation { reader.scrollTo("\(focusTopic)-\(focusStep ?? 0)", anchor: .top) }
                }
            }
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(widget ? "How to Use Widgets" : "How to Use")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ topic: Topic, width: CGFloat) -> some View {
        let isOpen = open.contains(topic.id)
        return VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    if isOpen { open.remove(topic.id) } else { open.insert(topic.id) }
                }
            } label: {
                HStack {
                    Text(topic.title).font(.body).foregroundStyle(.primary)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                }
                .padding(.horizontal, 16).padding(.vertical, 13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if isOpen {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(topic.steps.enumerated()), id: \.offset) { i, step in
                        VStack(alignment: .leading, spacing: 14) {
                            GuideStep(text: step.text, image: step.image, image2: step.image2, width: width)
                            if let kind = step.widgetKind {
                                let full = WidgetSample.size(kind)
                                WidgetSample(kind: kind, scale: SharedStore.widgetScale, width: min(width, full.width), demo: true)
                                    .frame(maxWidth: .infinity)
                            }
                            if step.samples {
                                GuideViewFigure(width: width)
                                Text("Events with a time, such as meals and meetings, become thin lines in Month and Year Views, which makes the calendar look cluttered.")
                                    .font(.subheadline).fixedSize(horizontal: false, vertical: true)
                                AllDayOnlyHelpView.sample("Month and Year also on: events with a time also appear in Month and Year Views, and the trip and vacation become small.",
                                                          allDayOnly: false, width: width)
                                AllDayOnlyHelpView.sample("Only Day on: events with a time appear only in Day View, so Month View and Year View stay simple.",
                                                          allDayOnly: true, width: width)
                            }
                        }
                        .id("\(topic.id)-\(i)")
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .transition(.opacity)
            }
        }
    }
}

private struct GuideViewFigure: View {
    let width: CGFloat

    private func asset(_ s: Scale) -> String {
        switch s {
        case .year: "guide_view_year"
        case .month: "guide_view_month"
        case .week: "guide_view_week"
        case .day: "guide_view_day"
        }
    }

    private func starts(in added: Scale, shows scale: Scale) -> Bool {
        var e = SpiderEvent(title: "", start: Date(), end: Date(), allDay: false, colorHex: "")
        e.applyVisibilityDefault(scale: added)
        return e.shows(in: scale)
    }

    var body: some View {
        VStack(spacing: 4) {
            ForEach([Scale.year, .month, .week, .day]) { s in
                if let ui = UIImage.guide(asset(s)) {
                    Image(uiImage: ui).resizable().scaledToFit()
                        .frame(maxWidth: min(width, ui.size.width))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.primary.opacity(0.1)))
                }
                Image(systemName: "arrow.down").font(.system(size: 20, weight: .heavy)).foregroundStyle(WheelPainter.red)
                    .padding(.vertical, 2)
                HStack(spacing: 0) {
                    ForEach([Scale.day, .week, .month, .year]) { t in

                        VStack(spacing: 4) {
                            Text(t.viewName).font(.footnote).lineLimit(1).minimumScaleFactor(0.8)
                            MiniSwitch(on: starts(in: s, shows: t))
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.vertical, 8)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .padding(.bottom, s == .day ? 0 : 12)
            }
        }
        .frame(maxWidth: .infinity)

        .padding(12)
        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityHidden(true)
    }
}

private struct StarRain: View {
    let onFinish: () -> Void
    private static let count = 28

    private struct Star: Identifiable {
        let id: Int
        let x: CGFloat
        let size: CGFloat
        let delay: Double
        let fall: Double
        let spin: Double
        let strength: CGFloat
    }

    @State private var stars: [Star] = []
    @State private var shade = false
    private let soft = UIImpactFeedbackGenerator(style: .rigid)

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.opacity(shade ? 0.38 : 0).ignoresSafeArea()
                ForEach(stars) { star in
                    FallingStar(star: star, height: geo.size.height, width: geo.size.width, soft: soft)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture { }
        .onAppear {
            soft.prepare()
            var list: [Star] = []
            for i in 0..<Self.count {

                list.append(Star(id: i, x: CGFloat.random(in: 0.05...0.95), size: CGFloat.random(in: 18...36),
                                 delay: Double(i) * 0.018 + Double.random(in: 0...0.011), fall: Double.random(in: 0.42...0.58),
                                 spin: Double.random(in: -300...300), strength: CGFloat.random(in: 0.55...1.0)))
            }
            stars = list
            withAnimation(.easeOut(duration: 0.3)) { shade = true }

            let end = (list.map { $0.delay + $0.fall * 0.97 }.max() ?? 0.9) - 0.05
            DispatchQueue.main.asyncAfter(deadline: .now() + end) {
                UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 1.0)
                onFinish()
            }
        }
    }

    private struct FallingStar: View {
        let star: Star
        let height: CGFloat
        let width: CGFloat
        let soft: UIImpactFeedbackGenerator
        @State private var y: CGFloat = -60
        @State private var angle: Double = 0

        var body: some View {
            Image(systemName: "star.fill")
                .font(.system(size: star.size))
                .foregroundStyle(LinearGradient(colors: [Color(red: 1, green: 0.88, blue: 0.3), Color(red: 1, green: 0.66, blue: 0.1)], startPoint: .top, endPoint: .bottom))
                .shadow(color: Color(red: 1, green: 0.8, blue: 0.2).opacity(0.7), radius: 6)
                .rotationEffect(.degrees(angle))
                .position(x: width * star.x, y: y)
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + star.delay) {
                        soft.impactOccurred(intensity: star.strength)
                        withAnimation(.easeIn(duration: star.fall)) { y = height + 60; angle = star.spin }
                    }
                }
        }
    }
}

private struct ReviewCard: View {
    @ScaledMetric(relativeTo: .footnote) private var bodySize: CGFloat = 13

    private var message: some View {
        Text("Thank you for always using TimeSpinner. Your review is a great encouragement for development. Your rating also helps other people discover this app.").foregroundStyle(.white.opacity(0.88))
    }

    private func lines(_ size: CGFloat) -> some View {
        let all = String(localized: "Thank you for always using TimeSpinner. Your review is a great encouragement for development. Your rating also helps other people discover this app.", bundle: .localized)
            .split(separator: "\n").map(String.init)
        let upper = all.dropLast(2).joined(separator: "\n")
        let lower = all.suffix(2).joined(separator: "\n")
        return VStack(alignment: .leading, spacing: 0) {
            if !upper.isEmpty { Text(verbatim: upper).fixedSize() }
            Text(verbatim: lower).fixedSize().padding(.trailing, 36)
        }
        .font(.system(size: size))
        .foregroundStyle(.white.opacity(0.88))
        .accessibilityElement(children: .combine)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 0) {

                Text("★ Please write a review").font(.title2.weight(.bold)).foregroundStyle(.white)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 8)
                Text("Rate Now").font(.subheadline.weight(.bold)).foregroundStyle(Color(red: 0.690, green: 0.063, blue: 0.165))
                    .padding(.horizontal, 16).padding(.vertical, 7).background(.white, in: Capsule())
                    .fixedSize()
            }

            ViewThatFits(in: .horizontal) {
                ForEach([1.0, 0.97, 0.94, 0.91, 0.88, 0.85, 0.82, 0.79, 0.76], id: \.self) { factor in
                    lines(bodySize * factor)
                }
                message.font(.footnote).fixedSize(horizontal: false, vertical: true).padding(.trailing, 28)
            }

            HStack(alignment: .bottom, spacing: 8) {
                Spacer(minLength: 0)
                Text("From indie developer Artemis").font(.footnote.weight(.semibold)).foregroundStyle(.white)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Image("developer_memoji").resizable().scaledToFit().frame(width: 40)
            }
            .padding(.trailing, -8)
            .padding(.bottom, 16)

            .padding(.top, -43)
            .zIndex(-1)
        }
        .padding(.top, 16).padding(.leading, 16).padding(.trailing, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(ReviewSurface())

        .contentShape(Rectangle())
    }
}

private struct ReviewSurface: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        if #available(iOS 26.0, *) {
            content.clipShape(shape).glassEffect(Glass.clear.tint(WheelPainter.red), in: shape)
        } else {
            content.background(WheelPainter.red, in: shape).clipShape(shape)
        }
    }
}

private struct MiniSwitch: View {
    let on: Bool

    var body: some View {
        Capsule().fill(on ? WheelPainter.red : Color(.systemGray4))
            .frame(width: 34, height: 20)
            .overlay(alignment: on ? .trailing : .leading) {
                Circle().fill(.white).padding(2).shadow(color: .black.opacity(0.15), radius: 0.5, y: 0.5)
            }
    }
}

private struct GuideBadge: View {
    let n: Int

    var body: some View {
        Text("\(n)")
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 22, height: 22)
            .background(Circle().fill(WheelPainter.red))
            .overlay(Circle().strokeBorder(.white, lineWidth: 1.5))
    }
}

struct HelpView: View {
    @State private var open: Set<String> = Self.initialOpen

    private static var initialOpen: Set<String> {
        #if DEBUG
        if let ids = UserDefaults.standard.string(forKey: "SpiderShotHelpOpen") {
            return Set(ids.split(separator: ",").map(String.init))
        }
        #endif
        return []
    }

    private struct HelpItem: Identifiable {
        let id: String
        let question: LocalizedStringKey
        let answer: LocalizedStringKey
        var image: String? = nil

        var lockSample = false
    }

    private struct HelpGroup: Identifiable {
        let id: String
        let title: LocalizedStringKey
        let ids: [String]
    }

    private let groups: [HelpGroup] = [
        HelpGroup(id: "wheel", title: "Wheel Display", ids: ["monthyear", "today", "roll", "title", "dim"]),
        HelpGroup(id: "events", title: "Events", ids: ["add_tag", "move", "name"]),
        HelpGroup(id: "widget", title: "Widget", ids: ["widget_view", "lock"]),
        HelpGroup(id: "sync", title: "Sync", ids: ["sync_missing", "sync_colors"]),
    ]

    private let items: [HelpItem] = [
        HelpItem(id: "monthyear", question: "Events do not appear in Month or Year View",
                 answer: "Turn on Show in Month View or Show in Year View in Edit Event. For Calendar Import, turn off All-Day Events Only in Month and Year Views.", image: "help_monthyear"),
        HelpItem(id: "today", question: "I want to quickly return the wheel to the current year, month and day",
                 answer: "Tap the button at the top left to return the wheel to the current year, month and day.", image: "help_today"),
        HelpItem(id: "roll", question: "Next year’s events do not appear in the year wheel",
                 answer: "In Show Next in Passed Time in Settings, choose a range for Year View.", image: "help_roll"),
        HelpItem(id: "title", question: "An event’s name does not appear",
                 answer: "Short events do not show their name on the wheel. Check them in Event List.", image: "help_title"),
        HelpItem(id: "add_tag", question: "How to add an event with a tag",
                 answer: "Touch and hold a tag, then drag it onto the wheel to add an event. Tap a tag to choose Add Event or Edit Tag.", image: "help_add_tag"),
        HelpItem(id: "move", question: "An event cannot be moved",
                 answer: "Touch and hold the event, then drag without lifting your finger.", image: "help_move"),
        HelpItem(id: "dim", question: "Past days are not dimmed",
                 answer: "The part that shows the next period is not dimmed. Make the range of Show Next in Passed Time shorter to dim the rest.", image: "help_dim"),
        HelpItem(id: "name", question: "An event name stops partway",
                 answer: "Event and tag names can be up to 20 letters or numbers, or 10 Chinese, Japanese or Korean characters, so that they fit on the wheel.", image: "help_name"),
        HelpItem(id: "widget_view", question: "I want to switch the widget between Year, Month and Day",
                 answer: "The widget switches between Year, Month and Day separately from the app. Tap inside the widget's wheel to switch it.", image: "help_widget_center"),
        HelpItem(id: "lock", question: "The widget shows a lock",
                 answer: "The widget is available with TimeSpinner Plus.", lockSample: true),
        HelpItem(id: "sync_missing", question: "Events do not appear on another device",
                 answer: "Log in with the same account on both devices.", image: "help_sync_account"),
        HelpItem(id: "sync_colors", question: "Colors are different on another device",
                 answer: "Colors and display settings are not synced. Set them on each device.", image: "help_sync_colors"),
    ]

    var body: some View {
        GeometryReader { geo in
            let width = min(geo.size.width - 40, 520)
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ForEach(groups) { group in
                        let list = group.ids.compactMap { id in items.first { $0.id == id } }
                        VStack(alignment: .leading, spacing: 8) {
                            Text(group.title).font(.title3.weight(.bold))
                            VStack(spacing: 0) {
                                ForEach(Array(list.enumerated()), id: \.element.id) { i, item in
                                    if i > 0 { Divider().padding(.leading, 16) }
                                    row(item, width: width - 32)
                                }
                            }
                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }
                }
                .padding(.vertical, 24)
                .frame(width: width)
                .frame(maxWidth: .infinity)
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("Help")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ item: HelpItem, width: CGFloat) -> some View {
        let isOpen = open.contains(item.id)
        return VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    if isOpen { open.remove(item.id) } else { open.insert(item.id) }
                }
            } label: {
                HStack {
                    Text(item.question).font(.body).foregroundStyle(.primary).multilineTextAlignment(.leading)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                }
                .padding(.horizontal, 16).padding(.vertical, 13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if isOpen {
                VStack(alignment: .leading, spacing: 10) {
                    GuideStep(text: item.answer, image: item.image, width: width)
                    if item.lockSample {
                        WidgetSample(kind: .small, scale: SharedStore.widgetScale, width: min(width * 0.5, 170), plus: false, demo: true)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .transition(.opacity)
            }
        }
    }
}

private struct GuideSection<Content: View>: View {
    let title: LocalizedStringKey
    var note: LocalizedStringKey? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.title3.weight(.bold))
            VStack(alignment: .leading, spacing: 12) { content() }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.accentColor.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            if let note {
                Text(note).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct GuideStep: View {
    let text: LocalizedStringKey
    let image: String?
    var image2: String? = nil
    let width: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true)

            ForEach([image, image2].compactMap { $0 }, id: \.self) { picture($0) }
        }
    }

    @ViewBuilder
    private func picture(_ name: String) -> some View {
        if let ui = UIImage.guide(name) {
            Image(uiImage: ui).resizable().scaledToFit()
                .frame(maxWidth: min(width, ui.size.width))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.primary.opacity(0.1)))
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
        }
    }
}

@MainActor
final class UpdateNotice: ObservableObject {
    static let shared = UpdateNotice()

    static let version: String? = "1.4.4"

    static let alreadySeen: Set<String> = ["1.3.7"]

    static func showsTrialItem(seen: String?, last: String?, current: String, hasEvents: Bool, full: Bool) -> Bool {
        guard !alreadySeen.contains(seen ?? "") else { return false }

        let existing = last.map { $0 != current } ?? hasEvents

        return existing && !full
    }

    private(set) var trialDays = PlusTrial.defaultDays

    private let seenKey = "update.notice.seen"
    private let lastVersionKey = "update.notice.lastVersion"

    @Published var isPresented = false

    @Published private(set) var unlockPage = false

    nonisolated static let unlockKey = "display.unlockNotice"

    @Published private(set) var isPreview = false

    private var d: UserDefaults { SharedStore.appDefaults }
    private var current: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "" }

    func checkOnLaunch(hasEvents: Bool) {
        trialDays = PlusTrial.days
        let last = d.string(forKey: lastVersionKey)
        d.set(current, forKey: lastVersionKey)
        let seen = d.string(forKey: seenKey)

        guard let target = Self.version, current.compare(target, options: .numeric) != .orderedAscending, seen != target else { return }
        d.set(target, forKey: seenKey)

        guard last.map({ $0 != current }) ?? hasEvents else { return }
        isPreview = false

        unlockPage = d.bool(forKey: Self.unlockKey) && !(PlusStore.shared.isFull && !PlusStore.shared.isTrial)
        isPresented = true
        shownThisLaunch = true
    }

    private(set) var shownThisLaunch = false

    func showNow() {
        trialDays = PlusTrial.days > 0 ? PlusTrial.days : PlusTrial.defaultDays
        isPreview = true
        unlockPage = true
        isPresented = true
    }

    func dismiss() {
        if unlockPage {
            unlockPage = false
            return
        }
        isPreview = false
        isPresented = false
    }
}

enum TrialText {
    static func title(_ days: Int) -> Text {
        text(String(localized: "Use Plus Free for \(days) Days", bundle: .localized, locale: Localizer.locale))
    }

    static func body(_ days: Int) -> Text {
        text(String(localized: "Plus features such as the year grid, the date and time on the hand, colors, and widgets are available. No payment is needed. After \(days) days, you’ll be back on the free version.",
                    bundle: .localized, locale: Localizer.locale))
    }

    private static func text(_ plain: String) -> Text {
        Text(verbatim: PhraseHook.on ? Phrase.keep(plain) : plain).accessibilityLabel(Text(verbatim: plain))
    }
}

struct TrialEndCard: View {
    var onPlans: () -> Void
    var onClose: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            HStack(alignment: .top, spacing: 11) {
                Image(systemName: "hourglass")
                    .font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(WheelPainter.red, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Your Plus trial has ended").font(.subheadline.weight(.semibold))
                    Text("To keep using Plus, you need to purchase it.")
                        .font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            VStack(spacing: 6) {
                Button(action: onPlans) {
                    Text("View Plans").font(.body.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .tint(WheelPainter.red)
                .accessibilityIdentifier("trialend.plans")
                Button(action: onClose) {
                    Text("Close").font(.body).frame(maxWidth: .infinity).padding(.vertical, 10)
                }
                .tint(WheelPainter.red)
                .accessibilityIdentifier("trialend.close")
            }
        }
        .padding(20)
        .frame(maxWidth: 380)
        .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.2), radius: 20, y: 6)
    }
}

struct TrialOfferCard: View {

    var existing: Bool

    var days: Int
    var onClose: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            HStack(alignment: .top, spacing: 11) {
                Image(systemName: "gift.fill")
                    .font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(WheelPainter.red, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    TrialText.title(days).font(.subheadline.weight(.semibold))
                    TrialText.body(days)
                        .font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            Button(action: onClose) {
                Text("OK").font(.body.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(WheelPainter.red)
            .accessibilityIdentifier("trial.ok")
        }
        .padding(20)
        .frame(maxWidth: 380)
        .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.2), radius: 20, y: 6)
    }
}

struct UpdateNoticeCard: View {

    var unlockPage = false
    var onClose: () -> Void

    var onOpenOverlap: () -> Void = {}

    var onOpenYearGrid: () -> Void = {}

    var onOpenDisplay: () -> Void = {}

    var onOpenTags: () -> Void = {}

    private struct Item: Identifiable {
        let id: String
        let symbol: String
        let title: Text
        let body: Text

        var open: (() -> Void)? = nil

        var openLabel: LocalizedStringKey = "Open Settings"

        var countdownPreview = false

        var todayDatePreview = false

        var yearCellPreview = false

        var halfPreview = false
    }

    private var unlockedList: some View {
        HStack(alignment: .top, spacing: 11) {
            Image(systemName: "lock.open.fill")
                .font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(WheelPainter.red, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 7) {
                Text("The following Plus features are now permanently unlocked").font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(PaywallView.displayItems, id: \.0) { item in
                    HStack(spacing: 7) {
                        Image(systemName: item.0).font(.caption.weight(.semibold)).foregroundStyle(WheelPainter.red).frame(width: 18)
                        Text(item.1).font(.caption)
                    }
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var items: [Item] {
        [

            Item(id: "half", symbol: halfSymbol, title: Text("Half-Circle Widget"),
                 body: Text("You can now add a medium widget that shows the wheel as a large half circle."),
                 halfPreview: true),
        ]
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("What’s New").font(.title3.weight(.bold)).padding(.top, 8)
            VStack(alignment: .leading, spacing: 12) {
                if unlockPage { unlockedList }
                ForEach(unlockPage ? [] : items) { it in

                    VStack(spacing: 16) {
                        HStack(alignment: .top, spacing: 11) {
                            Image(systemName: it.symbol)
                                .font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                                .frame(width: 32, height: 32)
                                .background(WheelPainter.red, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                it.title.font(.subheadline.weight(.semibold))
                                it.body.font(.caption).foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                                if let open = it.open {
                                    Button(action: open) {
                                        Text(it.openLabel).font(.caption.weight(.semibold))
                                            .padding(.horizontal, 10).padding(.vertical, 5)
                                            .overlay(Capsule().strokeBorder(WheelPainter.red, lineWidth: 1.5))
                                            .contentShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                    .foregroundStyle(WheelPainter.red)
                                    .padding(.top, 6)

                                    .frame(maxWidth: .infinity, alignment: .trailing)
                                }
                            }
                            Spacer(minLength: 0)
                        }
                        if it.countdownPreview { countdownPreview }
                        if it.todayDatePreview { todayDatePreview }
                        if it.yearCellPreview { yearCellPreview }
                        if it.halfPreview { halfPreview }
                    }
                }
            }
            Button(action: onClose) {
                Text("OK").font(.body.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(WheelPainter.red)
        }
        .padding(20)
        .frame(maxWidth: 380)
        .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.2), radius: 20, y: 6)
    }

    private var halfSymbol: String {
        if #available(iOS 18, *) { return "widget.medium" }
        return "square.grid.2x2"
    }

    private var halfPreview: some View {
        WidgetSample(kind: .half, width: 250, demo: true)
            .rotation3DEffect(.degrees(-12), axis: (x: 1, y: 0, z: 0), perspective: 0.5)
            .shadow(color: .black.opacity(0.2), radius: 14, y: 12)
            .padding(.bottom, 6)
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }

    private var todayDatePreview: some View {
        let now = Date()
        return VStack(spacing: 4) {
            ForEach(Scale.allCases, id: \.self) { s in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(ContentView.todayText(now, scale: s)).fontWeight(.semibold)
                    Text(Fmt.time(now)).fontWeight(.regular)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            }
        }
        .padding(.vertical, 10).padding(.horizontal, 12)
        .frame(maxWidth: .infinity)
        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var yearCellPreview: some View {
        let width: CGFloat = 250
        let full = WidgetSample.size(.large)
        let height = full.height * width / full.width
        return WidgetSample(kind: .large, scale: .year, width: width, grid: true, demo: true)
            .frame(width: width, height: height / 2, alignment: .top)
            .clipped()
            .padding(.top, 10).padding(.horizontal, 24)
            .frame(maxWidth: .infinity)
            .background { Image("paywall_wall").resizable().scaledToFill() }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var countdownPreview: some View {
        let size = CountdownPreviewPlates.size

        return Color.clear
            .frame(idealWidth: size.width, idealHeight: size.height)
            .aspectRatio(size.width / size.height, contentMode: .fit)
            .frame(maxWidth: size.width)
            .overlay {
                GeometryReader { geo in

                    let k = min(1, max(0, geo.size.width / size.width))
                    CountdownPreviewPlates()

                        .scaleEffect(k)
                        .frame(width: size.width * k, height: size.height * k)
                        .shadow(color: .black.opacity(0.14), radius: 6, y: 3)
                        .frame(width: geo.size.width, height: geo.size.height)
                }
            }

            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }
}

struct AccountView: View {
    @EnvironmentObject private var auth: AuthService
    @Environment(\.dismiss) private var dismiss
    @State private var askSignOut = false
    @State private var askDelete = false
    @State private var showReauth = false
    @State private var deleting = false

    @State private var shownEmail: String?

    var body: some View {
        Form {
            Section {
                LabeledContent("Account") {
                    Text(auth.email ?? shownEmail ?? String(localized: "Apple Account", bundle: .localized)).lineLimit(1).truncationMode(.middle)
                }
            } footer: {
                Text("Log in from Sync in Settings to sync events and tags across your devices.")
            }
            Section {

                Button { askSignOut = true } label: {
                    Text("Log Out").frame(maxWidth: .infinity)
                }
                .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
                Button(role: .destructive) { askDelete = true } label: {
                    Text("Delete Account")
                        .frame(maxWidth: .infinity)
                        .overlay(alignment: .trailing) { if deleting { ProgressView() } }
                }
                .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
                .disabled(deleting)
            } footer: {
                if let err = auth.errorMessage, !auth.needsReauth, !deleting { Text(err).foregroundStyle(WheelPainter.red) }
            }
        }
        .navigationTitle("Account")
        .navigationBarTitleDisplayMode(.inline)

        .onChange(of: auth.isSignedIn) { _, signedIn in if !signedIn { dismiss() } }
        .onChange(of: auth.email, initial: true) { _, mail in if let mail { shownEmail = mail } }
        .alert("Log Out?", isPresented: $askSignOut) {
            Button("Log Out", role: .destructive) { Task { await auth.signOut() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(verbatim: Phrase.keep(String(localized: "Events and tags on this device are not deleted. Sync stops.", bundle: .localized)))
        }
        .alert("Delete Account?", isPresented: $askDelete) {
            Button("Delete", role: .destructive) { runDelete() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(verbatim: Phrase.keep(String(localized: "Events and tags in the cloud are deleted. Events and tags on this device are not deleted.", bundle: .localized)))
        }
        .sheet(isPresented: $showReauth) {
            ReauthView { ok in if ok { runDelete() } }
        }
    }

    private func runDelete() {
        deleting = true
        Task {
            let ok = await auth.deleteAccount()
            deleting = false
            if !ok && auth.needsReauth { showReauth = true }
        }
    }
}

struct CalendarImportView: View {
    @Binding var phoneCalendar: Bool
    @Binding var calendarAllDayOnly: Bool

    @State private var askAllDayOff = false
    @State private var calendarDenied = false
    @Environment(CalendarStore.self) private var store
    @Binding var calendarWrite: Bool

    @State private var askWriteOff = false
    @ObservedObject private var plus = PlusStore.shared

    @State private var showPaywall = false

    var body: some View {
        Form {

            if calendarDenied {
                Section {
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    } label: {
                        Text("Allow Access in Settings").frame(maxWidth: .infinity)
                    }
                }
            }
            Section {
                Toggle("Calendar Import", isOn: Binding(get: { phoneCalendar }, set: { Haptic.tap(); setPhoneCalendar($0) }))

                NavigationLink { CalendarImportHelpView() } label: {
                    Text("About This Setting")
                }
            } footer: {

                VStack(alignment: .leading, spacing: 6) {
                    Text("Reads events from the Calendar app on this device.")
                    CalendarServicesRow()
                    Text("Accounts added in the Settings app.")
                }
            }
            if phoneCalendar {
                Section {
                    NavigationLink { PhoneCalendarPicker() } label: { Text("Calendars to Import") }

                    Toggle("All-Day Events Only in Month and Year Views", isOn: Binding(get: { calendarAllDayOnly }, set: { on in
                        Haptic.tap()
                        if on { calendarAllDayOnly = true } else { askAllDayOff = true }
                    }))
                    .alert(Text(verbatim: Phrase.keep(String(localized: "All-Day Events Only in Month and Year Views", bundle: .localized))), isPresented: $askAllDayOff) {
                        Button("Turn Off", role: .destructive) { calendarAllDayOnly = false }
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text(verbatim: Phrase.keep(String(localized: "When off, events with a time also appear in Month and Year Views, which makes the calendar look cluttered.", bundle: .localized)))
                    }
                    NavigationLink { AllDayOnlyHelpView() } label: {
                        Text("About This Setting")
                    }
                }
            }

            Section {
                Toggle("Write to Calendar", isOn: Binding(get: { calendarWrite }, set: { Haptic.tap(); setCalendarWrite($0) }))
                NavigationLink { CalendarWriteHelpView() } label: {
                    Text("About This Setting")
                }
            } footer: {
                Text("Writes TimeSpinner events to the TimeSpinner calendar in the Calendar app.")
            }
        }
        #if DEBUG

        .onAppear { if UserDefaults.standard.bool(forKey: "SpiderShotDenied") { calendarDenied = true } }
        #endif

        .alert("Write to Calendar", isPresented: $askWriteOff) {
            Button("Turn Off", role: .destructive) {
                calendarWrite = false
                SharedStore.calendarWrite = false
                CalendarWriter.stop(store)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(verbatim: Phrase.keep(String(localized: "The TimeSpinner calendar is deleted from the Calendar app. Events in TimeSpinner are kept.", bundle: .localized)))
        }
        .sheet(isPresented: $showPaywall) { PaywallView().debugScreenFrame() }
        .navigationTitle("Calendar Integration")
        .navigationBarTitleDisplayMode(.inline)
    }

    static func sample(calendar: Bool) -> WheelSpec {
        let cal = Calendar.spider
        let now = Date()
        let month = cal.dateInterval(of: .month, for: now)!
        func day(_ d: Int) -> Date { cal.date(byAdding: .day, value: d - 1, to: month.start)! }
        func ev(_ title: String, _ d: Int, _ n: Int, _ hex: String) -> SpiderEvent {
            SpiderEvent(title: title, start: day(d), end: cal.date(byAdding: .day, value: n, to: day(d))!, allDay: true, colorHex: hex)
        }
        var events = AllDayOnlyHelpView.sampleEvents(now: now).filter(\.allDay)
        if calendar {
            events += [ev(String(localized: "Meeting", bundle: .localized), 8, 1, "#4285F4"),
                       ev(String(localized: "Event", bundle: .localized), 16, 2, "#E67C73"),
                       ev(String(localized: "Meeting", bundle: .localized), 27, 1, "#4285F4")]
        }
        return WheelSpec.build(scale: .month, anchor: now, events: events, now: now)
    }

    private func setCalendarWrite(_ on: Bool) {
        WidgetTrace.note("setCalendarWrite \(on)")
        if on, !plus.isFull { showPaywall = true; return }
        guard on else { askWriteOff = true; return }
        Task {
            let granted = PhoneCalendar.authorized ? true : ((try? await PhoneCalendar.store.requestFullAccessToEvents()) ?? false)
            calendarDenied = !granted
            calendarWrite = granted
            SharedStore.calendarWrite = granted
            if granted { CalendarWriter.schedule(store) }
        }
    }

    private func setPhoneCalendar(_ on: Bool) {

        if on, !plus.isFull { showPaywall = true; return }
        guard on else {
            phoneCalendar = false
            SharedStore.phoneCalendar = false
            SharedStore.reloadWidgets()
            return
        }
        Task {
            let granted = PhoneCalendar.authorized ? true : ((try? await PhoneCalendar.store.requestFullAccessToEvents()) ?? false)
            calendarDenied = !granted
            phoneCalendar = granted
            SharedStore.phoneCalendar = granted
            SharedStore.reloadWidgets()

            if granted { CalendarWriter.schedule(store) }
        }
    }
}

struct CalendarServicesRow: View {

    static let names = ["iCloud", "Google", "Outlook", "Yahoo!"]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { ForEach(Self.names, id: \.self, content: item) }
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 12) { ForEach(Self.names.prefix(2), id: \.self, content: item) }
                HStack(spacing: 12) { ForEach(Self.names.suffix(2), id: \.self, content: item) }
            }

            VStack(alignment: .leading, spacing: 4) { ForEach(Self.names, id: \.self, content: item) }
        }
    }

    private func item(_ name: String) -> some View {
        Label {
            Text(verbatim: name)
        } icon: {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
        }
        .labelStyle(.titleAndIcon)
        .fixedSize()
    }
}

struct CalendarImportHelpView: View {
    var body: some View {
        Form {
            Section {

                VStack(alignment: .leading, spacing: 10) {
                    CalendarFlow(from: .calendar, to: .app).frame(maxWidth: .infinity).accessibilityHidden(true)
                    Text("Events you add, edit or delete in the Calendar app are reflected in TimeSpinner.").font(.subheadline).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 6)
                VStack(alignment: .leading, spacing: 20) {
                    SampleWheelCard(text: "Off: only the events you added in this app appear.", spec: CalendarImportView.sample(calendar: false), sources: false)
                    SampleWheelCard(text: "On: events in the Calendar app on this device also appear on the wheel.", spec: CalendarImportView.sample(calendar: true), sources: true)
                }
                .padding(.vertical, 8)
            }
        }
        .navigationTitle("About This Setting")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct CalendarFlow: View {
    let from: ExplainIcon.Kind
    let to: ExplainIcon.Kind

    var body: some View {
        HStack(spacing: 14) {
            ExplainIcon(kind: from, size: 40)
            Image(systemName: "arrow.right").font(.system(size: 20, weight: .heavy)).foregroundStyle(WheelPainter.red)
            ExplainIcon(kind: to, size: 40)
        }
    }
}

struct CalendarWriteHelpView: View {
    private static let icon: CGFloat = 40

    var body: some View {
        Form {
            Section {

                row("Events you add, edit or delete in TimeSpinner are reflected in the Calendar app.") { CalendarFlow(from: .app, to: .calendar) }

                row("When you turn this setting off, TimeSpinner events are removed from the Calendar app. Events in TimeSpinner are kept.") { whenOff }
            }
        }
        .navigationTitle("About This Setting")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row<F: View>(_ text: LocalizedStringKey, @ViewBuilder figure: () -> F) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            figure().frame(maxWidth: .infinity).accessibilityHidden(true)
            Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 6)
    }

    private var whenOff: some View {
        HStack(alignment: .top, spacing: 26) {
            marked(.calendar, kept: false, caption: "Calendar: removed")
            marked(.app, kept: true, caption: "TimeSpinner: kept")
        }
    }

    private func marked(_ kind: ExplainIcon.Kind, kept: Bool, caption: LocalizedStringKey) -> some View {
        VStack(spacing: 6) {
            ExplainIcon(kind: kind, size: Self.icon).opacity(kept ? 1 : 0.4)
                .overlay(alignment: .topTrailing) {
                    Image(systemName: kept ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.system(size: 18)).symbolRenderingMode(.palette)
                        .foregroundStyle(.white, kept ? Color(.systemGreen) : WheelPainter.red)
                        .offset(x: 7, y: -7)
                }
            Text(caption).font(.caption).foregroundStyle(.secondary)
        }
    }
}

struct ExplainIcon: View {
    enum Kind { case app, calendar }
    let kind: Kind
    var size: CGFloat = 26

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
        switch kind {
        case .app:
            Image("AppIconImage").resizable().frame(width: size, height: size).clipShape(shape)
        case .calendar:

            shape.fill(.white)
                .overlay(alignment: .top) { WheelPainter.red.frame(height: size * 0.27) }
                .overlay {
                    VStack(spacing: size * 0.1) {
                        ForEach(0..<2, id: \.self) { _ in
                            HStack(spacing: size * 0.1) {
                                ForEach(0..<3, id: \.self) { _ in
                                    RoundedRectangle(cornerRadius: size * 0.03).fill(Color(.systemGray2))
                                        .frame(width: size * 0.13, height: size * 0.13)
                                }
                            }
                        }
                    }
                    .offset(y: size * 0.13)
                }
                .clipShape(shape)
                .overlay(shape.stroke(Color(.systemGray3), lineWidth: 0.5))
                .frame(width: size, height: size)
        }
    }
}

struct SourceIcons: View {
    let calendar: Bool
    var size: CGFloat = 26

    var body: some View {
        let b = size * 0.42
        HStack(spacing: b * 0.38 + size * 0.12) {
            icon(.app)
            if calendar { icon(.calendar) }
        }
        .padding(.top, b * 0.38).padding(.trailing, b * 0.38)
        .accessibilityHidden(true)
    }

    private func icon(_ kind: ExplainIcon.Kind) -> some View {
        let b = size * 0.42
        return ExplainIcon(kind: kind, size: size)
            .overlay(alignment: .topTrailing) {
                Circle().fill(.white)
                    .overlay(Circle().stroke(Color(.systemGray3), lineWidth: 0.5))
                    .overlay(Image(systemName: "plus").font(.system(size: b * 0.62, weight: .bold)).foregroundStyle(WheelPainter.red))
                    .frame(width: b, height: b)
                    .offset(x: b * 0.38, y: -b * 0.38)
            }
    }
}

struct LanguageView: View {
    @Binding var selection: AppLanguage

    var body: some View {
        Form {
            Section {
                ForEach(AppLanguage.allCases) { lang in
                    Button {
                        selection = lang
                    } label: {
                        HStack {
                            Text(verbatim: lang.label).foregroundStyle(.primary)
                            Spacer()
                            if selection == lang { Image(systemName: "checkmark").foregroundStyle(.tint) }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            } footer: {
                Text("System follows the language of your device. Languages the app does not support are shown in English.")
            }
        }
        .navigationBarTitleDisplayMode(.inline)

        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Language").font(.headline).id(selection)
            }
        }
    }
}

struct RollSettingsView: View {
    @Binding var dimPast: Bool
    @Binding var rollYear: Int
    @Binding var rollMonth: Int
    @Binding var rollWeek: Int
    @Binding var rollDay: Int
    @State private var askRollWithDim = false
    @ObservedObject private var plus = PlusStore.shared
    @State private var showPaywall = false

    static func menuValue(_ scale: Scale) -> Int { SharedStore.rolling(scale) ? SharedStore.rollTo(scale) : -1 }

    static func save(_ value: Int, for scale: Scale) {
        SharedStore.setRolling(value >= 0, for: scale)
        if value >= 0 { SharedStore.setRollTo(value, for: scale) }
        SharedStore.reloadWidgets()
    }

    var body: some View {
        Form {
            Section {
                rollPicker("Year View", scale: .year, selection: $rollYear)
                rollPicker("Month View", scale: .month, selection: $rollMonth)
                rollPicker("Week View", scale: .week, selection: $rollWeek)
                rollPicker("Day View", scale: .day, selection: $rollDay)
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Choose how far to show the next period for each view.")
                    Text("A view with a range shows the next period after that time has passed.")
                }
            }
            .alert("Show Next in Passed Time", isPresented: $askRollWithDim) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(verbatim: Phrase.keep(String(localized: "In views where the range is Until Now, nothing is dimmed. Make the range shorter to dim the rest.", bundle: .localized)))
            }

            Section {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Shows next year's, next month's or tomorrow's events in the passed part of the wheel.")
                        .font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    SampleWheelCard(text: "Off: the passed months keep this year’s finished events.", spec: Self.sample(rolling: false))

                    SampleWheelCard(text: "On (through February in this example): January and February show next year’s events.", spec: Self.sample(rolling: true, rollTo: 2), regions: true)
                }
                .padding(.vertical, 8)
            } header: {
                Text("About This Setting")
            }
        }
        .navigationTitle("Show Next in Passed Time")
        .navigationBarTitleDisplayMode(.inline)
        .modifier(DisplayPaywall(show: $showPaywall))
    }

    static func sample(rolling: Bool, rollTo: Int = 0, grid: Bool = false, mondayStart: Bool = SharedStore.yearGridMonday) -> WheelSpec {
        let cal = Calendar.spider
        let now = Date()
        let y = cal.component(.year, from: now)
        func day(_ year: Int, _ m: Int, _ d: Int) -> Date { cal.date(from: DateComponents(year: year, month: m, day: d))! }
        func ev(_ title: String, _ year: Int, _ m1: Int, _ d1: Int, _ days: Int, _ hex: String) -> SpiderEvent {
            SpiderEvent(title: title, start: day(year, m1, d1), end: cal.date(byAdding: .day, value: days, to: day(year, m1, d1))!, allDay: true, colorHex: hex)
        }
        let events = [
            ev(String(localized: "Project", bundle: .localized), y, 1, 10, 40, "#007AFF"),
            ev(String(localized: "Vacation", bundle: .localized), y, 4, 28, 7, "#34C759"),
            ev(String(localized: "Exam Prep", bundle: .localized), y, 6, 1, 30, "#AF52DE"),
            ev(String(localized: "Trip", bundle: .localized), y, 8, 10, 6, "#34C759"),
            ev(String(localized: "Business Trip", bundle: .localized), y, 11, 15, 4, "#007AFF"),
            ev(String(localized: "Event", bundle: .localized), y, 12, 20, 5, "#FF9500"),
            ev(String(localized: "Exam Prep", bundle: .localized), y + 1, 1, 15, 45, "#AF52DE"),
            ev(String(localized: "Trip", bundle: .localized), y + 1, 3, 20, 5, "#34C759"),
            ev(String(localized: "Project", bundle: .localized), y + 1, 5, 1, 50, "#007AFF"),
            ev(String(localized: "Vacation", bundle: .localized), y + 1, 8, 5, 10, "#34C759"),
        ]
        return WheelSpec.build(scale: .year, anchor: now, events: events, now: now, rolling: rolling, rollTo: rollTo, grid: grid, mondayStart: mondayStart)
    }

    static func rollOptions(_ scale: Scale) -> [Int] {
        switch scale { case .year: Array(1...11); case .month: Array(1...30); case .week: Array(1...6); case .day: Array(1...23) }
    }

    static func isUntilNow(_ value: Int, scale: Scale) -> Bool { value == 0 }

    static func anyUntilNow(year: Int, month: Int, week: Int, day: Int) -> Bool {
        isUntilNow(year, scale: .year) || isUntilNow(month, scale: .month) || isUntilNow(week, scale: .week) || isUntilNow(day, scale: .day)
    }

    private func rollPicker(_ title: LocalizedStringKey, scale: Scale, selection: Binding<Int>) -> some View {
        let cal = Calendar.spider
        let base = cal.scaleInterval(scale, for: Date())!.start

        let picked = Binding(get: { SharedStore.displayFree(plus: plus.isFull) ? selection.wrappedValue : -1 }, set: { v in

            if v >= 0 && !SharedStore.displayFree(plus: plus.isFull) { showPaywall = true; return }
            selection.wrappedValue = v
            if v == 0 && dimPast { askRollWithDim = true }
        })
        return Picker(title, selection: picked) {
            Text("Off").tag(-1)
            Text("Until Now").tag(0)
            ForEach(Self.rollOptions(scale), id: \.self) { v in
                switch scale {
                case .year:
                    Text("Through \(Fmt.monthShort(cal.date(byAdding: .month, value: v - 1, to: base)!))").tag(v)
                case .month:
                    Text("Through Day \(v)").tag(v)
                case .week:

                    Text("Through \(Fmt.weekday(cal.date(byAdding: .day, value: v - 1, to: base)!))").tag(v)
                case .day:
                    Text("Until \(Fmt.time(cal.date(byAdding: .hour, value: v, to: base)!))").tag(v)
                }
            }
        }
        .pickerStyle(.menu)
    }
}

struct SampleWheelCard: View {
    let text: LocalizedStringKey?
    let spec: WheelSpec
    var side: CGFloat = 300
    var handLabel = false

    var regions = false

    var dimPast = false

    var sources: Bool? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let text { Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
            Canvas { ctx, size in
                let painter = WheelPainter(spec: spec, k: size.width / G.base, dimPast: dimPast, handLabel: handLabel)
                painter.drawBase(&ctx)
                if regions, let b = spec.rollUntil, b > 0 { Self.drawRegions(&ctx, painter: painter, until: b, textScale: Self.regionTextScale, arrows: true) }
            }
            .frame(width: side * G.base / (G.platter * 2), height: side * G.base / (G.platter * 2))
            .frame(width: side, height: side)
            .background(Circle().fill(Color(uiColor: .systemBackground)).frame(width: side, height: side))
            .frame(maxWidth: .infinity)
            .padding(12)
            .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(alignment: .topTrailing) {
                if let sources { SourceIcons(calendar: sources).padding(.top, 6).padding(.trailing, 6) }
            }
            .accessibilityHidden(true)
        }
    }

    static let regionTextScale: CGFloat = 2.2

    static func drawRegions(_ ctx: inout GraphicsContext, painter: WheelPainter, until b: Double, textScale: CGFloat = 1, arrows: Bool = false) {
        let k = painter.k
        let r0 = painter.spec.hub + 3, r1 = G.monthTodayOuter
        let next = Color(red: 0x40 / 255, green: 0xA9 / 255, blue: 1)
        let this = Color(red: 1, green: 0x8C / 255, blue: 0)
        for (a0, a1, color, title) in [(1.2, b - 1.2, next, String(localized: "Next Year", bundle: .localized)),
                                       (b + 1.2, 358.8, this, String(localized: "This Year", bundle: .localized))] {
            ctx.stroke(painter.sector(r0, r1, a0, a1), with: .color(color), style: StrokeStyle(lineWidth: 3 * k * min(textScale, 1.5), lineJoin: .round))
            if arrows {

                let rm = (r0 + r1) / 2, s0 = a0 + 4, s1 = a1 - 4
                var arc = Path()
                let steps = max(8, Int((s1 - s0) / 2))
                for i in 0...steps {
                    let p = painter.pt(rm, s0 + (s1 - s0) * Double(i) / Double(steps))
                    if i == 0 { arc.move(to: p) } else { arc.addLine(to: p) }
                }
                let w = 3.4 * k
                ctx.stroke(arc, with: .color(color), style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))

                let tip = painter.pt(rm, s1)
                let back = painter.pt(rm, s1 - 1)
                let dx = tip.x - back.x, dy = tip.y - back.y
                let len = max(hypot(dx, dy), 0.001)
                let ux = dx / len, uy = dy / len
                let h = 9 * k
                var head = Path()
                head.move(to: CGPoint(x: tip.x - ux * h - uy * h * 0.6, y: tip.y - uy * h + ux * h * 0.6))
                head.addLine(to: tip)
                head.addLine(to: CGPoint(x: tip.x - ux * h + uy * h * 0.6, y: tip.y - uy * h - ux * h * 0.6))
                ctx.stroke(head, with: .color(color), style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
            }

            let p = painter.pt(textScale > 1 ? (r0 + r1) / 2 + (r1 - r0) * 0.22 : r1, (a0 + a1) / 2)
            let text = ctx.resolve(Text(title).font(.system(size: 11 * k * textScale, weight: .bold)).foregroundStyle(.white))
            let size = text.measure(in: CGSize(width: 600, height: 200))
            let pad = textScale
            let rect = CGRect(x: p.x - size.width / 2 - 6 * k * pad, y: p.y - size.height / 2 - 2 * k * pad, width: size.width + 12 * k * pad, height: size.height + 4 * k * pad)
            ctx.fill(Capsule().path(in: rect), with: .color(color))
            ctx.draw(text, at: p)
        }
    }
}

struct HandLabelSettingsView: View {
    @Binding var on: Bool
    @ObservedObject private var plus = PlusStore.shared
    @State private var showPaywall = false

    var body: some View {
        Form {
            Section {
                Toggle("Show Date and Time on the Hand", isOn: Binding(get: { on && SharedStore.displayFree(plus: plus.isFull) }, set: { v in
                    Haptic.tap()
                    if v && !SharedStore.displayFree(plus: plus.isFull) { showPaywall = true; return }
                    on = v
                }))
            }
            Section {
                VStack(alignment: .leading, spacing: 20) {
                    Text("The hand shows today's date (for example, Thu 29) in Year View and the current time (for example, 6:30) in Day View.")
                        .font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    SampleWheelCard(text: "Year View", spec: WheelSpec.build(scale: .year, anchor: Date(), events: [], now: Date()), handLabel: true)
                    SampleWheelCard(text: "Day View", spec: Self.daySample(), handLabel: true)
                    Text("In the grid Year View, today's square already has the date, so the hand does not show it.")
                        .font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 8)
            } header: {
                Text("About This Setting")
            }
        }
        .navigationTitle("Show Date and Time on the Hand")
        .navigationBarTitleDisplayMode(.inline)
        .modifier(DisplayPaywall(show: $showPaywall))
    }

    static func daySample() -> WheelSpec {
        let now = Date()
        return WheelSpec.build(scale: .day, anchor: now, events: AllDayOnlyHelpView.sampleEvents(now: now), now: now)
    }
}

struct DisplayPaywall: ViewModifier {
    @Binding var show: Bool
    func body(content: Content) -> some View {
        content.sheet(isPresented: $show) { PaywallView().debugScreenFrame() }
    }
}

extension SharedStore {

    @MainActor static func displayFree(plus: Bool) -> Bool { plus || displayLegacy == true }
}

struct DimPastSettingsView: View {
    @Binding var on: Bool
    let rollYear: Int
    let rollMonth: Int
    let rollWeek: Int
    let rollDay: Int

    @State private var askDimWithRoll = false
    @ObservedObject private var plus = PlusStore.shared
    @State private var showPaywall = false

    var body: some View {
        Form {
            Section {
                Toggle("Dim Past Days", isOn: Binding(get: { on && SharedStore.displayFree(plus: plus.isFull) }, set: { v in
                    Haptic.tap()
                    if v && !SharedStore.displayFree(plus: plus.isFull) { showPaywall = true; return }
                    on = v
                    if v && RollSettingsView.anyUntilNow(year: rollYear, month: rollMonth, week: rollWeek, day: rollDay) { askDimWithRoll = true }
                }))
            }
            .alert("Dim Past Days", isPresented: $askDimWithRoll) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(verbatim: Phrase.keep(String(localized: "In views where the range is Until Now, nothing is dimmed. Make the range shorter to dim the rest.", bundle: .localized)))
            }
            Section {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Dims the days before today so events from today on stand out.")
                        .font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    SampleWheelCard(text: "Off: past days look the same as the other days.", spec: Self.sample(), dimPast: false)
                    SampleWheelCard(text: "On: the days before today are dimmed.", spec: Self.sample(), dimPast: true)
                    Text("The part that shows the next period is not dimmed. Make the range of Show Next in Passed Time shorter to dim the rest.")
                        .font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 8)
            } header: {
                Text("About This Setting")
            }
        }
        .navigationTitle("Dim Past Days")
        .navigationBarTitleDisplayMode(.inline)
        .modifier(DisplayPaywall(show: $showPaywall))
    }

    static func sample() -> WheelSpec {
        let cal = Calendar.spider
        let month = cal.dateInterval(of: .month, for: Date())!
        let now = cal.date(byAdding: .hour, value: 17 * 24 + 12, to: month.start)!
        return WheelSpec.build(scale: .month, anchor: now, events: AllDayOnlyHelpView.sampleEvents(now: now), now: now)
    }
}

struct VisibleScalesSettingsView: View {
    @Binding var hidden: Set<Scale>
    @ObservedObject private var plus = PlusStore.shared
    @State private var showPaywall = false

    @State private var exampleWidth: CGFloat = 300

    var body: some View {
        Form {
            Section {
                ForEach(Scale.allCases) { s in
                    let on = !hidden.contains(s)
                    let last = on && hidden.count >= Scale.allCases.count - 1
                    Toggle(isOn: Binding(get: { on }, set: { v in
                        Haptic.tap()

                        if !v && !SharedStore.displayFree(plus: plus.isFull) { showPaywall = true; return }
                        var h = hidden
                        if v { h.remove(s) } else { h.insert(s) }
                        hidden = h
                    })) { Text(s.viewName) }

                    .disabled(last)
                }
            } footer: {
                Text("At least one view stays on.")
            }

            Section {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Views turned off are removed from both the tabs at the top and the widget.")
                        .font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Example: Month View turned off").font(.subheadline.weight(.semibold))

                        Text("In the App").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)

                        ScaleTabsSample(scales: [.year, .day], on: .year)
                            .frame(maxWidth: .infinity)
                            .accessibilityHidden(true)
                        Text("Widget").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)

                        let side = max(80, min(180, (exampleWidth - 26 - 20) / 2))
                        HStack(spacing: 10) {

                            sample(.year, side: side, press: true)
                            Image(systemName: "arrow.left.arrow.right")
                                .font(.system(size: 20, weight: .heavy)).foregroundStyle(WheelPainter.red)
                                .frame(width: 26)
                                .accessibilityHidden(true)
                            sample(.day, side: side, press: true)
                        }
                        .frame(maxWidth: .infinity)
                        Text("In the widget, tapping inside the wheel switches only between the views that are on.")
                            .font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { exampleWidth = $0 }
                    .padding(12)
                    .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .padding(.vertical, 8)
            } header: {
                Text("About This Setting")
            }
        }
        .navigationTitle("Views to Show")
        .navigationBarTitleDisplayMode(.inline)
        .modifier(DisplayPaywall(show: $showPaywall))
    }

    private func sample(_ scale: Scale, side: CGFloat, press: Bool = false) -> some View {
        VStack(spacing: 6) {
            WidgetSample(kind: .small, scale: scale, width: side, corners: false, demo: true, basic: true)
                .overlay {
                    if press {

                        ZStack {
                            Circle().strokeBorder(WheelPainter.red, lineWidth: 3)
                                .frame(width: side * 2 * G.pieOuter / G.base, height: side * 2 * G.pieOuter / G.base)
                            PressFinger(width: side * 0.27)
                                .position(PressFinger.center(tip: CGPoint(x: side / 2, y: side / 2), width: side * 0.27))
                        }
                        .frame(width: side, height: side)
                    }
                }
                .accessibilityHidden(true)
            Text(scale.viewName).font(.footnote.weight(.semibold))
        }
    }

    static func summary(hidden: Set<Scale>) -> String {
        let shown = Scale.allCases.filter { !hidden.contains($0) }
        if shown.count == Scale.allCases.count { return String(localized: "All", bundle: .localized) }
        return shown.map { Bundle.localized.localizedString(forKey: $0.viewName.key, value: nil, table: nil) }
            .formatted(.list(type: .and).locale(Localizer.locale))
    }
}

struct PressFinger: View {
    let width: CGFloat

    static let aspect: CGFloat = 89 / 82

    static func center(tip: CGPoint, width: CGFloat) -> CGPoint {
        CGPoint(x: tip.x + (0.5 - 0.134) * width, y: tip.y + 0.5 * width * aspect)
    }

    var body: some View {
        Image(systemName: "hand.point.up.left.fill")
            .resizable()
            .scaledToFit()
            .frame(width: width, height: width * Self.aspect)
            .foregroundStyle(Color(red: 40 / 255, green: 40 / 255, blue: 45 / 255))
            .shadow(color: .white, radius: 0, x: 1.5, y: 0)
            .shadow(color: .white, radius: 0, x: -1.5, y: 0)
            .shadow(color: .white, radius: 0, x: 0, y: 1.5)
            .shadow(color: .white, radius: 0, x: 0, y: -1.5)
            .allowsHitTesting(false)
    }
}

struct ScaleTabsSample: View {
    let scales: [Scale]
    let on: Scale

    var body: some View {
        HStack(spacing: 0) {
            ForEach(scales) { s in
                Text(s.viewName)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(s == on ? WheelPainter.red : Color.primary)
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
}

extension SharedStore.OverlapDrop {

    var label: LocalizedStringKey {
        switch self {
        case .ask: "Show Choices"
        case .sideBySide: "Add Side by Side"
        case .cutIn: "Add by Overwriting"
        }
    }
}

struct OverlapSettingsView: View {
    @Binding var mode: SharedStore.OverlapDrop

    var body: some View {
        Form {

            Section {
                Picker("Event Overlap", selection: $mode) {
                    ForEach(SharedStore.OverlapDrop.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
            Section {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Choose what happens when an event you add, move, or edit overlaps an existing event. With Show Choices, you choose Add Side by Side or Add by Overwriting each time. With Add Side by Side or Add by Overwriting, that option is used without showing choices. Add by Overwriting replaces the overlapping part with the event you added, moved, or edited, and deletes events that are completely covered.")
                        .font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    SampleWheelCard(text: "Add Side by Side", spec: Self.sample(cutIn: false))
                    SampleWheelCard(text: "Add by Overwriting", spec: Self.sample(cutIn: true))
                }
                .padding(.vertical, 8)
            } header: {
                Text("About This Setting")
            }
        }
        .navigationTitle("Event Overlap")
        .navigationBarTitleDisplayMode(.inline)

        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Event Overlap")
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
            }
        }
    }

    private static func sample(cutIn: Bool) -> WheelSpec {
        let now = Date()
        let cal = Calendar.spider
        func at(_ h: Int) -> Date { cal.date(bySettingHour: h, minute: 0, second: 0, of: now)! }
        func ev(_ key: String.LocalizationValue, _ from: Int, _ to: Int, _ hex: String) -> SpiderEvent {
            SpiderEvent(title: String(localized: key, bundle: .localized), start: at(from), end: at(to), allDay: false, colorHex: hex)
        }
        let study = ev("Study", 10, 11, "#30B0C7")
        let events = cutIn
            ? [ev("Work", 9, 10, "#007AFF"), study, ev("Work", 11, 12, "#007AFF"), ev("Meal", 12, 13, "#FF9500")]
            : [ev("Work", 9, 12, "#007AFF"), study, ev("Meal", 12, 13, "#FF9500")]
        return WheelSpec.build(scale: .day, anchor: now, events: events, now: now)
    }
}

struct FastDragSettingsView: View {
    @Binding var on: Bool

    var body: some View {
        Form {
            Section {
                Toggle("Fast Drag", isOn: $on.haptic())
            }
            Section {
                VStack(alignment: .leading, spacing: 20) {
                    Text("When on, a tag lifts without touching and holding: just put your finger on it and slide. Let go on the wheel to add an event at that position. Scroll the list by moving up and down on the strip at the right.")
                        .font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    FastDragSampleCard(text: "Off: touch and hold a tag, then move your finger onto the wheel.", image: "fastdrag_off")
                    FastDragSampleCard(text: "On: without touching and holding, put your finger on a tag and move it onto the wheel.", image: "fastdrag_on")
                }
                .padding(.vertical, 8)
            } header: {
                Text("About This Setting")
            }
        }
        .navigationTitle("Fast Drag")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct FastDragSampleCard: View {
    let text: LocalizedStringKey
    let image: String

    var body: some View {
        GuideStep(text: text, image: image, width: .infinity)
    }
}

struct YearGridSettingsView: View {
    @Binding var on: Bool
    @ObservedObject private var plus = PlusStore.shared
    @State private var showPaywall = false

    var body: some View {
        Form {
            Section {
                Toggle("Show Year as Grid", isOn: Binding(get: { on && SharedStore.displayFree(plus: plus.isFull) }, set: { v in
                    Haptic.tap()
                    if v && !SharedStore.displayFree(plus: plus.isFull) { showPaywall = true; return }
                    on = v
                }))
            }
            Section {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Shows the Year View as weekly squares. You can see the date and weekday of every day at a glance.")
                        .font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    SampleWheelCard(text: "Off: one turn of the wheel is one year.", spec: RollSettingsView.sample(rolling: false))
                    SampleWheelCard(text: "On: each day of the year is a square, from the inside to the outside week by week.", spec: RollSettingsView.sample(rolling: false, grid: true, mondayStart: SharedStore.yearGridMonday))
                }
                .padding(.vertical, 8)
            } header: {
                Text("About This Setting")
            }
        }
        .navigationTitle("Show Year as Grid")
        .navigationBarTitleDisplayMode(.inline)
        .modifier(DisplayPaywall(show: $showPaywall))
    }
}

enum ReviewPrompt {
    private static let seenKey = "review.lastSeenVersion"
    private static let askedAtKey = "review.lastAskedAt"

    private static let minimumEvents = 3

    static let interval: TimeInterval = 365.0 / 3 * 86_400

    static func shouldAsk(eventCount: Int) -> Bool {
        guard !SharedStore.isUITest else { return false }
        return decide(defaults: SharedStore.appDefaults, eventCount: eventCount, now: Date())
    }

    static func decide(defaults d: UserDefaults, eventCount: Int, now: Date) -> Bool {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        guard !version.isEmpty else { return false }
        guard d.string(forKey: seenKey) != nil else {
            d.set(version, forKey: seenKey)
            return false
        }
        d.set(version, forKey: seenKey)
        guard eventCount >= minimumEvents else { return false }

        if let last = d.object(forKey: askedAtKey) as? Date, now.timeIntervalSince(last) < interval { return false }
        d.set(now, forKey: askedAtKey)
        return true
    }
}

struct TagListSettingsView: View {
    @Environment(TagStore.self) private var tagStore
    @Environment(CalendarStore.self) private var store

    @State private var scale: Scale = .year
    @State private var editing = false
    @State private var editorTag: Tag?
    @State private var deleting: Tag?

    @StateObject private var tour = TagTour()

    private var tags: [Tag] { tagStore.tags(for: scale) }

    private func tourFrame(_ step: Int, _ on: Bool = true) -> some ViewModifier {
        TourFrame(tour: tour, step: step, on: on)
    }

    private struct TourFrame: ViewModifier {
        let tour: TagTour
        let step: Int
        let on: Bool
        func body(content: Content) -> some View {
            content.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                if on, tour.frames[step] != frame { tour.frames[step] = frame }
            }
        }
    }

    private var helpCard: some View {
        VStack(spacing: 0) {
            Button {
                Haptic.tap()
                tour.start()
            } label: { helpRow("play.fill", Text("Replay the Tutorial")) }
                .buttonStyle(.plain)
                .accessibilityIdentifier("TagList.replay")
            Divider().padding(.leading, 56)
            NavigationLink { AppGuideView(focusTopic: "tagsettings", focusStep: 0) } label: {
                helpRow("book", Text("See Detailed Instructions"))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("TagList.guide")
        }
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 16).padding(.top, 6)
    }

    private func helpRow(_ symbol: String, _ title: Text) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol).foregroundStyle(WheelPainter.red).frame(width: 28)
            title.foregroundStyle(.primary)
            Spacer(minLength: 8)
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 52)
        .contentShape(Rectangle())
    }

    private var newTag: Tag {
        let short = scale == .week || scale == .day
        var t = Tag(scale: short ? .day : .month, name: "", minutes: short ? 60 : 1440, allDay: !short, colorHex: Palette.hexes[6])
        t.yearOn = false; t.monthOn = false; t.weekOn = false; t.dayOn = false
        t.setListed(scale, true)
        return t
    }

    private func viewName(_ s: Scale) -> LocalizedStringKey {
        switch s {
        case .year: "Year View"
        case .month: "Month View"
        case .week: "Week View"
        case .day: "Day View"
        }
    }

    var body: some View {

        VStack(spacing: 0) {
            Picker("", selection: $scale) {
                ForEach(Scale.allCases) { Text(viewName($0)).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .accessibilityIdentifier("TagList.group")
            .modifier(tourFrame(0))
            .padding(.horizontal, 16).padding(.top, 4)
            sharedNote
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 2)
            helpCard
        List {
            Section {
                ForEach(tags) { tag in row(tag) }

                    .onMove { from, to in
                        guard let i = from.first, tags.indices.contains(i) else { return }
                        let target = to > i ? tags[min(to, tags.count) - 1] : tags[min(to, tags.count - 1)]
                        tagStore.move(tags[i].id, to: target.id, in: scale)
                    }
                if !editing {
                    Button {
                        Haptic.tap()
                        editorTag = newTag
                    } label: {
                        Label("New Tag", systemImage: "plus")
                    }
                    .accessibilityIdentifier("TagList.new")
                }
            }
        }

        .contentMargins(.top, 8, for: .scrollContent)

        .environment(\.editMode, .constant(editing ? .active : .inactive))
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Edit Tags")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(editing ? "Done" : "Edit") {
                    Haptic.tap()
                    withAnimation(.snappy) { editing.toggle() }
                }
                .modifier(tourFrame(2))
                .accessibilityIdentifier("TagList.edit")
            }
        }
        .onAppear {

            tour.enterStep = { s in withAnimation(.snappy) { editing = (s == 3) } }
            tour.finished = { withAnimation(.snappy) { editing = false } }
            #if DEBUG

            if UserDefaults.standard.bool(forKey: "SpiderTagListEditing") { editing = true }
            #endif
        }

        .task {
            guard !TagTour.seen, !TagTour.suppressed else { return }
            try? await Task.sleep(nanoseconds: 700_000_000)
            tour.start()
        }
        .onDisappear { tour.stop() }
        .sheet(item: $editorTag) { TagEditor(tag: $0).id($0.id) }

        .overlay {
            if let tag = deleting {
                let current = tagStore.tags.first { $0.id == tag.id } ?? tag

                let several = Scale.allCases.filter { current.listed(in: $0) }.count > 1
                let note = several
                    ? String(localized: "To remove it from this view only, cancel and tap its red mark in the list.", bundle: .localized)
                    : String(localized: "This removes the tag from every view and can’t be undone.", bundle: .localized)
                TagDeleteDialog(tag: current, counts: store.taggedCounts(tag.id), note: note) { deleteTag, future, past in
                    deleting = nil
                    store.deleteTagged(tag.id, future: future, past: past)
                    if deleteTag {
                        tagStore.delete(tag)
                        store.detachTag(tag.id)
                    }
                } cancel: {
                    deleting = nil
                }
            }
        }
    }

    private var sharedNote: some View {
        Text("Shown in the views marked in red.")
            .font(.footnote).foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 4)
    }

    private func row(_ tag: Tag) -> some View {

        HStack(alignment: .center, spacing: 8) {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 12) {
                Circle().fill(Color(hex: tag.colorHex) ?? .accentColor).frame(width: 18, height: 18)
                Text(verbatim: tag.name).lineLimit(1)
                Spacer(minLength: 8)
                Text(verbatim: tag.durationText).foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                guard !editing else { return }
                Haptic.tap()
                editorTag = tag
            }
            .accessibilityAddTraits(.isButton)

            HStack(spacing: 6) {
                ForEach(Scale.allCases) { s in
                    let on = tag.listed(in: s)
                    Button {
                        Haptic.tap()
                        tagStore.setListed(tag.id, s, !on)
                    } label: {

                        Text(viewName(s))
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .padding(.horizontal, 8)
                            .frame(maxWidth: .infinity, minHeight: 28)
                            .foregroundStyle(on ? Color.white : Color(uiColor: .tertiaryLabel))
                            .background(on ? WheelPainter.red : Color(uiColor: .systemFill), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("TagList.chip.\(tag.id.uuidString).\(s.rawValue)")
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)
            .modifier(tourFrame(1, tag.id == tags.first?.id))
        }
        if editing {
            Button {
                Haptic.tap()

                deleting = tag
            } label: {
                Image(systemName: "trash").foregroundStyle(.red).frame(width: 32, height: 32)
            }
            .buttonStyle(.borderless)
            .modifier(tourFrame(3, tag.id == tags.first?.id))
            .accessibilityLabel(Text("Delete Tag"))
        }
        }
    }
}

extension UIImage {

    static func guide(_ name: String) -> UIImage? {
        let code = Localizer.code()
        if let ui = UIImage(named: "\(name)_\(code)") { return ui }
        if ["sv", "nb", "da", "fi", "is"].contains(code), let en = UIImage(named: "\(name)_en") { return en }
        return UIImage(named: name)
    }
}
