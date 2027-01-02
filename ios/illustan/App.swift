import SwiftUI

@main
struct IllustanApp: App {
    @State private var study: Study
    @State private var store: PlusStore
    @State private var ads: Ads
    @State private var account: Account
    init() {
        _ = Speech.shared
        #if DEBUG
        if ProcessInfo.processInfo.environment["FRESH"] != nil {  // the test plays a new phone
            try? FileManager.default.removeItem(at: Study.folder.appending(path: "progress.json"))
            UserDefaults.standard.removeObject(forKey: "sync.owner")
        }
        if ProcessInfo.processInfo.environment["GOT"] == "" { for k in ["plus.gift", "plus.gift.news", "plus.on", "plus.id", "plus.end", "plus.seen"] { UserDefaults.standard.removeObject(forKey: k) } }  // the gift of a test before this one
        #endif
        let s = Study()
        _account = State(initialValue: Account(study: s))
        _study = State(initialValue: s); _store = State(initialValue: PlusStore(study: s)); _ads = State(initialValue: Ads(study: s))
    }
    var body: some Scene {
        WindowGroup { Small { RootView() }.environment(study).environment(store).environment(ads).environment(account).tint(Color.ink) }
    }
}

/// For the pictures of a trial: the app in the size of an iPhone SE.
struct Small<V: View>: View {
    @ViewBuilder let view: V
    var body: some View {
        #if DEBUG
        if ProcessInfo.processInfo.environment["SMALL"] != nil { view.frame(width: 375, height: 647).clipped() } else { view }
        #else
        view
        #endif
    }
}

struct RootView: View {
    @Environment(Study.self) private var study
    @Environment(PlusStore.self) private var store
    @Environment(Ads.self) private var ads
    @Environment(Account.self) private var account
    @Environment(\.scenePhase) private var phase
    #if DEBUG
    @State private var probe = ""
    @State private var one: Word?
    #endif
    @State private var tab = 0
    @AppStorage("intro.seen") private var seen = false
    @AppStorage(Hello.key) private var name = ""
    @AppStorage(Look.key) private var look = Look.light.rawValue
    // In three parts: as one expression it is too long for the compiler of Xcode 26.
    var body: some View {
        kept
        #if DEBUG
        .overlay { if !probe.isEmpty { Text(probe).background(Color.paper).accessibilityIdentifier("probe") } }
        // The page of one word, for the pictures on the App Store.
        .sheet(item: $one) { WordSheet(word: $0) }
        .task { one = ProcessInfo.processInfo.environment["CARD"].flatMap { Library.shared.word($0) } }
        .task { if ProcessInfo.processInfo.environment["ADS"] == "probe" { probe = await ads.probe() } }
        #endif
        .onChange(of: phase, initial: true) { _, p in
            if p == .active {
                study.refreshDay()
                Task { await store.refresh() }
                Task { await Pictures.shared.refresh() }
                if Account.on { Sync.shared.back(); PlusCloud.shared.back() }
            } else { study.save(); if p == .background, Account.on { Sync.shared.leave() } }
        }
    }
    /// What has to be started, and what follows a change.
    private var kept: some View {
        pages
        // First of all the question about tracking; asked again whenever the app comes to the front without an answer.
        .task(id: phase) {
            if phase == .active { await ads.inFront() } else if phase == .background { ads.away() }
        }
        .task { IconColor.look() }
        .onOpenURL { _ in tab = 0 }  // illustan://gift, from the event on the App Store
        .onChange(of: Pictures.shared.gift) { Task { await store.refresh() } }  // the switch was heard after the first look
        .onChange(of: ads.canShow) { if !ads.canShow { AdStrip.drop() } }
        .onChange(of: account.owner) { was, now in if was, !now { store.dropTest(); ads.dropTest() } }
        .onChange(of: study.plus) { if phase == .active { ads.startIfNeeded() } }
    }
    /// After the name, and never in the middle of the words about the pages: they wait for it.
    private var gift: Bool { store.news && seen && !name.isEmpty && !ads.cover && Tips.shared.step == nil }
    private var pages: some View {
        TabView(selection: $tab) {
            Tab("ホーム", systemImage: "house", value: 0) { page(HomeView { tab = 2 }, ground: .desk) }
            Tab("コア", systemImage: "smallcircle.filled.circle", value: 3) { page(CoreListView(), ads: false) }
            Tab("単語一覧", systemImage: "list.bullet", value: 1) { page(WordListView()) }
            Tab("記録", systemImage: "calendar", value: 2) { page(RecordView()) }
        }
        .tint(Color.glow)
        .onChange(of: Theme.shared.tone, initial: true) { TabLook.apply() }
        .onChange(of: tab) { Haptic.pick.play() }
        .onChange(of: study.plus ? look : Look.light.rawValue, initial: true) { Look.now(study.plus).apply() }
        .background(Color.paper)
        .foregroundStyle(Color.ink)
        .accessibilityHidden(!seen || name.isEmpty)
        .overlay { if seen, !name.isEmpty, !ads.cover { TipsView() } }
        .overlay { if gift { GiftView(paying: store.plan.map { !PlusStore.forGood($0.id) && $0.renews } ?? false) { withAnimation { store.told() } }.transition(.opacity) } }.animation(.default, value: gift)
        .task(id: seen && !name.isEmpty && !ads.cover && !store.news && Tips.shared.open) {
            guard seen, !name.isEmpty, !ads.cover, !store.news, Tips.shared.open else { return }
            try? await Task.sleep(for: .seconds(0.6))
            if !Task.isCancelled { Tips.shared.start(questions: !(study.newLeft.isEmpty && study.reviews.isEmpty)) }
        }
        .onChange(of: Tips.shared.step) { if case .tab(let t)? = Tips.shared.now?.on { tab = t } }
        .overlay { if seen, name.isEmpty { NameView {}.transition(.opacity) } }.animation(.default, value: name.isEmpty)
        .overlay { if !seen { IntroView { Tips.shared.begin(); withAnimation { seen = true } }.transition(.opacity) } }
        .dynamicTypeSize(.large)
        .overlay {
            if ads.cover {  // only while an advertisement is waited for: everybody else is at home at once
                IconTile(side: 120).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.paper.ignoresSafeArea())
                    .accessibilityElement(children: .ignore).accessibilityLabel(AppInfo.name).accessibilityIdentifier("cover")
            }
        }
    }
    /// The accent color is for the chosen tab only, not for what is inside. The advertisement stands right above the tab bar, which stays where every iPhone has it. コア has none: the button of its questions is there.
    private func page(_ v: some View, ads: Bool = true, ground: Color = .paper) -> some View {
        VStack(spacing: 0) { v.frame(maxWidth: .infinity, maxHeight: .infinity); if ads { AdStrip() } }.background(ground).tint(Color.ink)
    }
}
