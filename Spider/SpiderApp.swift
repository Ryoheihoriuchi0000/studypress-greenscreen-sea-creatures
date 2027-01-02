import NaturalLanguage
import SwiftUI
import UserNotifications

@main
struct SpiderApp: App {
    @State private var store: CalendarStore
    @State private var tags: TagStore
    @StateObject private var auth: AuthService
    @Environment(\.scenePhase) private var phase
    @AppStorage(SharedStore.backgroundKey, store: SharedStore.defaults) private var pickedBackground: WidgetBackground = .automatic
    @ObservedObject private var plus = PlusStore.shared
    @ObservedObject private var device = DeviceAppearance.shared

    private var background: WidgetBackground { SharedStore.shownColor(pickedBackground, plus: plus.isFull) }

    @AppStorage(Localizer.key, store: SharedStore.defaults) private var language = AppLanguage.system.rawValue

    init() {
        #if DEBUG
        Self.prepareUITest()

        if SharedStore.isUITest, UserDefaults.standard.bool(forKey: "SpiderSelfCheck") { SelfCheck.run() }
        if SharedStore.isUITest, UserDefaults.standard.bool(forKey: "SpiderSyncMergeCheck") { SyncMergeCheck.run() }

        if let code = UserDefaults.standard.string(forKey: "SpiderLang"), let lang = AppLanguage(rawValue: code) { Localizer.language = lang }

        if let raw = UserDefaults.standard.string(forKey: "SpiderBackground"), let c = WidgetBackground(rawValue: raw) { SharedStore.widgetBackground = c }
        if let raw = UserDefaults.standard.string(forKey: "SpiderDial"), let c = WidgetBackground(rawValue: raw) { SharedStore.widgetDial = c }
        #endif

        PlusStore.decideDisplayLegacy()

        PlusTrial.decideAudience()

        Localizer.apply()

        UIDatePicker.appearance().minuteInterval = 5

        WidgetBackground.migrateStored()

        PatternImages.install()

        AuthService.configure()
        let store = CalendarStore()
        let tags = TagStore()
        _store = State(initialValue: store)
        _tags = State(initialValue: tags)
        _auth = StateObject(wrappedValue: AuthService())
        if AuthService.isConfigured && !AuthService.analyticsCheck { SpiderSync.shared.attach(calendar: store, tags: tags) }
        _ = PlusStore.shared
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .environment(tags)
                .environmentObject(auth)

                .onChange(of: background, initial: true) { _, bg in DeviceAppearance.applyWindowStyle(bg.scheme) }
                .environment(\.locale, Self.locale(for: language))
                .task {
                    #if DEBUG

                    if UserDefaults.standard.bool(forKey: "SpiderArcFit") { ArcFitCheck.run() }

                    if #available(iOS 18, *), UserDefaults.standard.bool(forKey: "SpiderWrapCheck") { WrapCheck.run() }
                    #endif
                    UNUserNotificationCenter.current().delegate = AlertPresenter.shared
                    device.watch()
                    DeviceAppearance.applyWindowStyle(background.scheme)
                    await auth.ensureAnonymous()

                    PlusTrial.refreshRemoteDays()
                    Task { await PaidLaunch.claim() }
                    #if DEBUG
                    await runTestAuthIfRequested()

                    if let name = UserDefaults.standard.string(forKey: "SpiderTestRename") {
                        let wait = UserDefaults.standard.double(forKey: "SpiderTestRenameDelay")
                        Task {
                            try? await Task.sleep(for: .seconds(wait))
                            store.testRename(to: name)
                        }
                    }

                    if UserDefaults.standard.bool(forKey: "SpiderTestWriteOff") {
                        SharedStore.calendarWrite = false
                        CalendarWriter.stop(store)
                        print("SpiderTestWriteOff 書き込みをオフにした")
                    }

                    if let op = UserDefaults.standard.string(forKey: "SpiderTestCalSide") {
                        Task {
                            try? await Task.sleep(for: .seconds(3))
                            print("SpiderTestCalSide \(op) \(CalendarWriter.testCalendarSide(op))")
                            CalendarWriter.schedule(store)
                        }
                    }
                    #endif
                }

                .onChange(of: auth.syncUid, initial: true) { _, uid in
                    AuthService.handOverToWidget()
                    guard AuthService.isConfigured else { return }
                    if let uid { SpiderSync.shared.start(uid: uid) } else { SpiderSync.shared.stop() }
                    AdminStatus.shared.refresh(uid: uid)

                    PlusCloud.start(uid: uid)
                    Task { await PaidLaunch.claim() }
                }
                .onChange(of: phase) { _, p in
                    if p == .active {

                        device.refresh()

                        Task { await PlusStore.shared.refreshEntitlements() }
                        Task { await PaidLaunch.claim() }

                        AdService.shared.refreshFreeWindow()

                        store.reloadFromDisk()

                        DispatchQueue.global(qos: .utility).async { PatternImages.processRequests() }
                    }
                    guard AuthService.isConfigured else { return }
                    switch p {
                    case .active: SpiderSync.shared.syncFromForeground(); PlatformUse.record()
                    case .background: SpiderSync.shared.pushOnBackground()
                    default: break
                    }
                }
        }
    }

    static var systemScheme: ColorScheme { DeviceAppearance.read() }

    private static func locale(for language: String) -> Locale { Localizer.locale }

    #if DEBUG

    private static func prepareUITest() {
        guard SharedStore.isUITest else { return }
        let fm = FileManager.default
        if !UserDefaults.standard.bool(forKey: "SpiderUITestKeep") {
            UserDefaults().removePersistentDomain(forName: SharedStore.uiTestSuite)
            if let dir = SharedStore.container { try? fm.removeItem(at: dir) }
        }
        if let dir = SharedStore.container { try? fm.createDirectory(at: dir, withIntermediateDirectories: true) }
        seedUITestEvents()

        if let text = ProcessInfo.processInfo.environment["SPIDER_UITEST_DEFAULTS"],
           let dict = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any] {
            for (k, v) in dict { SharedStore.defaults.set(v, forKey: k) }
        }
    }

    private static func seedUITestEvents() {
        guard let text = ProcessInfo.processInfo.environment["SPIDER_UITEST_SEED"],
              let list = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [[String: Any]] else { return }
        let cal = Calendar.spider
        let today = cal.startOfDay(for: Date())
        let events: [SpiderEvent] = list.map { d in
            let allDay = d["allDay"] as? Bool ?? false
            let day = cal.date(byAdding: .day, value: d["day"] as? Int ?? 0, to: today)!
            let start = allDay ? day : day.addingTimeInterval(TimeInterval((d["minute"] as? Int ?? 0) * 60))
            let length = d["length"] as? Int ?? 60
            let end = allDay ? cal.date(byAdding: .day, value: max(1, length / 1440), to: start)! : start.addingTimeInterval(TimeInterval(length * 60))
            var e = SpiderEvent(title: d["title"] as? String ?? "", start: start, end: end, allDay: allDay, colorHex: Palette.hexes[6])
            e.repeatRule = RepeatRule(rawValue: d["repeat"] as? String ?? "none") ?? .none

            if let endDay = d["repeatEndDay"] as? Int { e.repeatEnd = cal.date(byAdding: .day, value: endDay, to: today) }
            e.monthYear = d["monthYear"] as? Bool
            e.year = d["year"] as? Bool

            e.day = d["showDay"] as? Bool
            e.week = d["showWeek"] as? Bool

            if let key = d["tag"] as? String { e.tagID = TagStore.seedID(key) }
            return e
        }
        SharedStore.saveEvents(events)
    }

    private func runTestAuthIfRequested() async {
        let d = UserDefaults.standard
        guard let mode = d.string(forKey: "SpiderTestAuth") else { return }
        let email = d.string(forKey: "SpiderTestEmail") ?? ""
        let password = d.string(forKey: "SpiderTestPassword") ?? ""
        switch mode {
        case "signup": await auth.signUp(email: email, password: password)
        case "signin": await auth.signIn(email: email, password: password)
        case "signout": await auth.signOut()
        case "delete":

            if !(await auth.deleteAccount()), auth.needsReauth, await auth.reauthenticateWithEmail(password: password) {
                print("SpiderTestAuth 確認を求められたので確かめた")
                await auth.deleteAccount()
            }
        default: break
        }
        print("SpiderTestAuth \(mode) uid=\(auth.syncUid?.prefix(6) ?? "-") error=\(auth.errorMessage ?? "-")")
    }
    #endif
}

enum AppAppearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var title: LocalizedStringKey {
        switch self { case .system: "System"; case .light: "Light"; case .dark: "Dark" }
    }
    var scheme: ColorScheme? {
        switch self { case .system: nil; case .light: .light; case .dark: .dark }
    }
}

@MainActor
final class DeviceAppearance: ObservableObject {
    static let shared = DeviceAppearance()
    private static let key = "ui.appearance"

    @Published private(set) var device: ColorScheme = DeviceAppearance.read()

    @Published var choice: AppAppearance = AppAppearance(rawValue: SharedStore.defaults.string(forKey: DeviceAppearance.key) ?? "") ?? .system {
        didSet {
            SharedStore.defaults.set(choice.rawValue, forKey: Self.key)
            Self.applyWindowStyle(lastBackground)
        }
    }

    var scheme: ColorScheme { choice.scheme ?? device }
    private var watched: Set<ObjectIdentifier> = []
    private var lastBackground: ColorScheme?

    static func read() -> ColorScheme {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let style = scene?.traitCollection.userInterfaceStyle ?? UITraitCollection.current.userInterfaceStyle
        return style == .dark ? .dark : .light
    }

    static func applyWindowStyle(_ scheme: ColorScheme?) {
        shared.lastBackground = scheme
        let style: UIUserInterfaceStyle = switch scheme ?? shared.choice.scheme { case .dark: .dark; case .light: .light; default: .unspecified }
        for case let ws as UIWindowScene in UIApplication.shared.connectedScenes {
            ws.windows.forEach { $0.overrideUserInterfaceStyle = style }
        }
    }

    func refresh() {
        let now = Self.read()
        if now != device { device = now }
    }

    func watch() {
        refresh()
        KeyboardDismisser.attach()
        for case let ws as UIWindowScene in UIApplication.shared.connectedScenes where !watched.contains(ObjectIdentifier(ws)) {
            watched.insert(ObjectIdentifier(ws))
            ws.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { [weak self] (_: UIWindowScene, _: UITraitCollection) in
                MainActor.assumeIsolated { self?.refresh() }
            }
        }
    }
}

final class KeyboardDismisser: NSObject, UIGestureRecognizerDelegate {
    static let shared = KeyboardDismisser()

    static func attach() {
        for case let ws as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in ws.windows where !(window.gestureRecognizers ?? []).contains(where: { $0.delegate === shared }) {
                let tap = UITapGestureRecognizer(target: shared, action: #selector(dismiss(_:)))
                tap.cancelsTouchesInView = false
                tap.delegate = shared
                window.addGestureRecognizer(tap)
            }
        }
    }

    @objc private func dismiss(_ tap: UITapGestureRecognizer) {
        tap.view?.endEditing(true)
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        var v = touch.view
        while let view = v {
            if view is UITextField || view is UITextView { return false }
            v = view.superview
        }
        return true
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
}

#if DEBUG

@MainActor
enum ArcFitCheck {
    static func run() {
        let fm = FileManager.default
        let dir = fm.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("arcfit")
        try? fm.removeItem(at: dir)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        let before = Localizer.language

        let fixed = UserDefaults.standard.double(forKey: "SpiderArcFitNow")
        let now = fixed > 0 ? Date(timeIntervalSince1970: fixed) : Date()
        let sizes: [(String, WheelWidgetView.Kind, CGSize)] = [
            ("iPhone小", .small, CGSize(width: 162, height: 162)), ("iPhone中", .medium, CGSize(width: 348, height: 162)),
            ("iPhone大", .large, CGSize(width: 348, height: 364)), ("iPhone縦長", .portrait, CGSize(width: 348, height: 566)),
            ("特大", .extraLarge, CGSize(width: 628, height: 300)),
            ("iPad小", .small, CGSize(width: 136, height: 136)), ("iPad中", .medium, CGSize(width: 300, height: 136)),
            ("iPad大", .large, CGSize(width: 300, height: 300)),
        ]
        var lines: [String] = []
        var renders = 0, cutImages = 0, overlapImages = 0
        for code in ["ja", "en", "ko", "zh-Hans", "zh-Hant", "sv", "nb", "da", "fi", "is"] {
            guard let lang = AppLanguage(rawValue: code) else { continue }
            Localizer.language = lang
            var events = CalendarStore.demoYear(now: now) + CalendarStore.demoToday(now: now)

            if UserDefaults.standard.bool(forKey: "SpiderDemoCountdown") { for i in events.indices { events[i].countdown = true } }
            for scale in Scale.allCases {
                let spec = WheelSpec.build(scale: scale, anchor: now, events: events, now: now,
                                           rolling: SharedStore.rolling(scale), rollTo: SharedStore.rollTo(scale), grid: SharedStore.yearGrid)
                let soon = events.upcoming(from: now, scale: scale, limit: 20)
                let entry = WheelEntry(date: now, spec: spec, plus: true, dimPast: SharedStore.dimPast, background: .white, dial: .white, upcoming: soon)
                for (name, kind, size) in sizes {
                    CornerArcs.debugCuts = 0
                    CornerArcs.debugOverlaps = 0
                    let view = WheelWidgetView(entry: entry, sampleKind: kind)
                        .frame(width: size.width, height: size.height)
                        .background(Color.white)
                        .environment(\.colorScheme, .light)
                    let renderer = ImageRenderer(content: view)
                    renderer.scale = 3
                    if let data = renderer.uiImage?.pngData() { try? data.write(to: dir.appendingPathComponent("\(code)_\(scale.rawValue)_\(name).png")) }
                    renders += 1
                    if CornerArcs.debugCuts > 0 { cutImages += 1; lines.append("\(code) \(scale.rawValue) \(name) 四隅 \(CornerArcs.debugCuts)行") }
                    if CornerArcs.debugOverlaps > 0 { overlapImages += 1; lines.append("\(code) \(scale.rawValue) \(name) 重なり \(CornerArcs.debugOverlaps)組") }
                }
            }
        }
        Localizer.language = before
        let summary = "ARCFIT 描いた絵 \(renders) 四隅で切れた絵 \(cutImages) 四隅の字が重なった絵 \(overlapImages)"
        try? ([summary] + lines).joined(separator: "\n").write(to: dir.appendingPathComponent("summary.txt"), atomically: true, encoding: .utf8)
        print(summary)
    }
}

@MainActor
enum WrapCheck {
    final class Box { var starts: [Int] = []; var length = 0 }

    @available(iOS 18, *)
    struct Probe: TextRenderer {
        let box: Box
        func draw(layout: Text.Layout, in context: inout GraphicsContext) {
            var first: Text.Layout.CharacterIndex?
            var starts: [Int] = []
            for line in layout {
                var head: Text.Layout.CharacterIndex?
                for run in line { for index in run.characterIndices where head.map({ index < $0 }) ?? true { head = index } }
                guard let head else { continue }
                if first == nil { first = head }
                guard let first else { continue }
                starts.append(first.distance(to: head))
                for run in line { for index in run.characterIndices { box.length = max(box.length, first.distance(to: index) + 1) } }
            }
            box.starts = starts
        }
    }

    @available(iOS 18, *)
    static func layout(_ text: Text, font: Font, width: CGFloat) -> Box {
        let box = Box()
        let view = text.font(font).textRenderer(Probe(box: box)).frame(width: width, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true).environment(\.locale, Localizer.locale)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        _ = renderer.uiImage
        return box
    }

    static func tokenBounds(_ text: String) -> Set<Int> {

        if let code = Phrase.chinese {
            let ns = text as NSString
            let cf = CFStringTokenizerCreate(nil, text as CFString, CFRange(location: 0, length: ns.length), kCFStringTokenizerUnitWord, Locale(identifier: code) as CFLocale)
            var inside = Set<Int>()
            while CFStringTokenizerAdvanceToNextToken(cf) != [] {
                let r = CFStringTokenizerGetCurrentTokenRange(cf)
                if r.length > 1 { for i in (r.location + 1)..<(r.location + r.length) { inside.insert(i) } }
            }
            return Set(0...ns.length).subtracting(inside)
        }
        let tokenizer = NLTokenizer(unit: .word)
        tokenizer.string = text
        tokenizer.setLanguage(.japanese)
        var out = Set<Int>([0])
        var at = text.startIndex
        func offset(_ i: String.Index) -> Int { text.utf16.distance(from: text.startIndex, to: i) }
        tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
            var i = at
            while i < range.lowerBound { out.insert(offset(i)); i = text.index(after: i) }
            out.insert(offset(range.lowerBound)); out.insert(offset(range.upperBound))
            at = range.upperBound
            return true
        }
        var i = at
        while i < text.endIndex { out.insert(offset(i)); i = text.index(after: i) }
        return out
    }

    static func phraseBounds(_ text: String) -> Set<Int> {
        var out = Set<Int>([0])
        var from = 0
        for paragraph in text.split(separator: "\n", omittingEmptySubsequences: false) {
            var at = from
            for segment in Phrase.segments(String(paragraph)) { at += segment.utf16.count; out.insert(at) }
            from += paragraph.utf16.count + 1
        }
        return out
    }

    static func origins(_ kept: String) -> [Int] {
        var map: [Int] = []
        var at = 0
        for unit in kept.utf16 { map.append(at); if unit != 0x2060 { at += 1 } }
        map.append(at)
        return map
    }

    struct Count {
        var wrapped = 0, heads = 0, midWord = 0, midPhrase = 0
        var texts = Set<String>()
        var examples: [String] = []

        var byWidth: [Int: (heads: Int, mid: Int)] = [:]
    }

    @available(iOS 18, *)
    static func run() {
        let fm = FileManager.default
        let dir = fm.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("wrapcheck")
        try? fm.removeItem(at: dir)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)

        let code = UserDefaults.standard.string(forKey: "SpiderWrapCheckLang") ?? "ja"
        guard let path = Bundle.main.path(forResource: code, ofType: "lproj"), let bundle = Bundle(path: path),
              let url = bundle.url(forResource: "Localizable", withExtension: "strings"),
              let table = NSDictionary(contentsOf: url) as? [String: String] else {
            try? "WRAPCHECK 文の表が読めない".write(to: dir.appendingPathComponent("summary.txt"), atomically: true, encoding: .utf8)
            return
        }
        let before = Localizer.language
        let hookBefore = PhraseHook.on
        Localizer.language = AppLanguage(rawValue: code) ?? .ja
        Phrase.chinese = code.hasPrefix("zh") ? code : nil
        Phrase.off = false
        PhraseHook.on = true

        Localizer.apply()
        Phrase.chinese = code.hasPrefix("zh") ? code : nil
        Phrase.off = false
        PhraseHook.on = true
        let all = table.filter { Phrase.applies($0.value) && !$0.value.contains("%") }.sorted { $0.value < $1.value }
        let limit = UserDefaults.standard.integer(forKey: "SpiderWrapCheckMax")

        var pairs: [(key: String?, value: String)] = []
        var paragraphTexts = 0
        for (key, value) in (limit > 0 ? Array(all.prefix(limit)) : all) {
            if value.contains("\n") {
                paragraphTexts += 1
                for paragraph in value.split(separator: "\n") where Phrase.applies(String(paragraph)) { pairs.append((nil, String(paragraph))) }
            } else {
                pairs.append((key, value))
            }
        }
        let fonts: [(String, Font, UIFont)] = [
            ("17", .body, .preferredFont(forTextStyle: .body)), ("15", .subheadline, .preferredFont(forTextStyle: .subheadline)),
            ("13", .footnote, .preferredFont(forTextStyle: .footnote)),
        ]
        let widths: [CGFloat] = [150, 170, 238, 270, 284, 311, 320, 338, 354]
        let names = ["元の文", "印を入れた文", "画面と同じ引き方"]
        var counts = [Count](repeating: Count(), count: 3)
        var renders = 0

        var sameLength = 0, otherLength = 0
        for (key, value) in pairs {
            let words = tokenBounds(value), phrases = phraseBounds(value)
            let kept = Phrase.keep(value)
            let keptMap = origins(kept)
            let shown = key.map { Text(LocalizedStringKey($0)) } ?? Text(verbatim: PhraseHook.shape(value, table: nil))
            let variants: [(Text, [Int]?)] = [(Text(verbatim: value), nil), (Text(verbatim: kept), keptMap), (shown, keptMap)]
            if key != nil {
                let laid = layout(shown, font: .body, width: 4000).length
                if laid == kept.utf16.count { sameLength += 1 } else { otherLength += 1 }
            }
            let ns = value as NSString
            for (fontName, font, uiFont) in fonts {
                let oneLine = ns.size(withAttributes: [.font: uiFont]).width
                for width in widths where oneLine > width - 2 {
                    for (n, variant) in variants.enumerated() {
                        let heads = layout(variant.0, font: font, width: width).starts
                        renders += 1
                        guard heads.count > 1 else { continue }
                        counts[n].wrapped += 1
                        for raw in heads.dropFirst() {
                            let at = variant.1.map { $0[min(max(raw, 0), $0.count - 1)] } ?? raw
                            guard at > 0, at < ns.length, ns.character(at: at - 1) != 10 else { continue }
                            counts[n].heads += 1
                            let word = !words.contains(at), phrase = !phrases.contains(at)
                            if word { counts[n].midWord += 1 }
                            var slot = counts[n].byWidth[Int(width)] ?? (0, 0)
                            slot.heads += 1
                            if phrase { slot.mid += 1 }
                            counts[n].byWidth[Int(width)] = slot
                            guard phrase || (word && n == 1) else { continue }
                            if phrase {
                                counts[n].midPhrase += 1
                                counts[n].texts.insert(value)
                            }
                            let a = ns.substring(with: NSRange(location: max(0, at - 5), length: min(5, at)))
                            let b = ns.substring(with: NSRange(location: at, length: min(6, ns.length - at)))
                            let mark = "「\(a)／\(b)」"
                            if counts[n].examples.count < 40, !counts[n].examples.contains(where: { $0.hasSuffix(mark) }) {
                                counts[n].examples.append("\(word ? "語の途中" : "文節の途中") 字\(fontName) 幅\(Int(width))：\(mark)")
                            }
                        }
                    }
                }
            }
        }
        Localizer.language = before
        Localizer.apply()
        PhraseHook.on = hookBefore
        var lines = ["WRAPCHECK 文 \(pairs.count) 個 × 字の大きさ \(fonts.count) × 幅 \(widths.count)・組んだ回数 \(renders)（改行のある文 \(paragraphTexts) 個は段落ごとに数えた）"]
        lines.append("画面と同じ引き方で組んだ文の長さ：印を入れた文と同じ \(sameLength) 個・違う \(otherLength) 個")
        for (n, count) in counts.enumerated() {
            lines.append("\(names[n])：折り返した組 \(count.wrapped)・行の頭 \(count.heads)・語の途中 \(count.midWord)・文節の途中 \(count.midPhrase)（文 \(count.texts.count) 個）")
            lines.append("    幅ごと（文節の途中／行の頭）：" + widths.map { w in
                let slot = count.byWidth[Int(w)] ?? (0, 0)
                return "\(Int(w))＝\(slot.mid)/\(slot.heads)"
            }.joined(separator: "・"))
            lines += count.examples.map { "    " + $0 }
        }
        try? lines.joined(separator: "\n").write(to: dir.appendingPathComponent("summary.txt"), atomically: true, encoding: .utf8)
        print(lines[0])
    }
}
#endif
