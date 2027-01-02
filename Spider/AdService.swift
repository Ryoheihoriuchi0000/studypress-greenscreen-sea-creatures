import AppTrackingTransparency
import Combine
import SwiftUI
import UIKit

#if canImport(GoogleMobileAds)
import FirebaseAuth
import FirebaseFirestore
import GoogleMobileAds
import OSLog

@MainActor
final class AdService: NSObject, ObservableObject {
    static let shared = AdService()

    enum Unit {
        #if DEBUG
        static let banner = "ca-app-pub-3940256099942544/2435281174"
        static let interstitial = "ca-app-pub-3940256099942544/4411468910"
        static let appOpen = "ca-app-pub-3940256099942544/5575463023"
        #else
        static let banner = "ca-app-pub-3940256099942544/2435281174"
        static let interstitial = "ca-app-pub-3940256099942544/4411468910"
        static let appOpen = "ca-app-pub-3940256099942544/5575463023"
        #endif
    }

    private static let enabledKey = "ads.interstitialEnabled"
    private static let everyKey = "ads.interstitialEvery"
    private static let freeHoursKey = "ads.adFreeHours"
    private static let roundsKey = "ads.creates"
    private static let launchEveryKey = "ads.launchEvery"
    private static let opensKey = "ads.opens"

    private var interstitialEnabled: Bool { SharedStore.appDefaults.object(forKey: Self.enabledKey) as? Bool ?? true }

    private var createsPerAd: Int { max(2, SharedStore.appDefaults.object(forKey: Self.everyKey) as? Int ?? 2) }

    private var opensPerAd: Int { max(0, SharedStore.appDefaults.object(forKey: Self.launchEveryKey) as? Int ?? 3) }

    private var adFreeAfterStart: TimeInterval { (SharedStore.appDefaults.object(forKey: Self.freeHoursKey) as? Double ?? 24) * 60 * 60 }

    func refreshRemoteSettings() {
        let d = SharedStore.appDefaults
        #if DEBUG

        let u = UserDefaults.standard

        if u.object(forKey: "SpiderDebugLaunchAdsEvery") != nil { d.set(u.integer(forKey: "SpiderDebugLaunchAdsEvery"), forKey: Self.launchEveryKey) }
        if u.object(forKey: "SpiderDebugAdsEnabled") != nil || u.object(forKey: "SpiderDebugAdsEvery") != nil || u.object(forKey: "SpiderDebugAdFreeHours") != nil {
            if u.object(forKey: "SpiderDebugAdsEnabled") != nil { d.set(u.bool(forKey: "SpiderDebugAdsEnabled"), forKey: Self.enabledKey) }
            if u.object(forKey: "SpiderDebugAdsEvery") != nil { d.set(u.integer(forKey: "SpiderDebugAdsEvery"), forKey: Self.everyKey) }
            if u.object(forKey: "SpiderDebugAdFreeHours") != nil { d.set(u.double(forKey: "SpiderDebugAdFreeHours"), forKey: Self.freeHoursKey) }
            Self.log.notice("config/ads（起動引数）ads=\(self.interstitialEnabled, privacy: .public) every=\(self.createsPerAd, privacy: .public) hours=\(self.adFreeAfterStart / 3600, privacy: .public)")
            applied()
            return
        }
        #endif
        guard AuthService.isConfigured else { return }
        Task {
            let snap: DocumentSnapshot
            do {
                snap = try await Firestore.firestore().document("config/ads").getDocument(source: .server)
            } catch {
                Self.log.notice("config/ads 読めず \(error.localizedDescription, privacy: .public)")
                return
            }
            guard snap.exists else { Self.log.notice("config/ads 無し（既定のまま）"); return }
            if let on = snap.get("ads") as? Bool { d.set(on, forKey: Self.enabledKey) }
            if let n = (snap.get("adsEvery") as? NSNumber)?.intValue { d.set(n, forKey: Self.everyKey) }
            if let h = (snap.get("adFreeHours") as? NSNumber)?.doubleValue, h >= 0 { d.set(h, forKey: Self.freeHoursKey) }
            if let n = (snap.get("launchAdsEvery") as? NSNumber)?.intValue, n >= 0 { d.set(n, forKey: Self.launchEveryKey) }
            Self.log.notice("config/ads ads=\(self.interstitialEnabled, privacy: .public) every=\(self.createsPerAd, privacy: .public) hours=\(self.adFreeAfterStart / 3600, privacy: .public)")
            applied()
        }
    }

    private func applied() {
        if !interstitialEnabled { interstitial = nil }
        if opensPerAd == 0 { appOpenAd = nil }
        refreshFreeWindow()
    }

    private static let log = Logger(subsystem: "spider.ads", category: "config")

    @Published private(set) var started = false
    private var starting = false
    private var interstitial: InterstitialAd?
    private var loadingInterstitial = false

    fileprivate var appOpenAd: AppOpenAd?
    fileprivate var appOpenLoadedAt: Date?
    fileprivate var loadingAppOpen = false
    fileprivate var openAdClosedAt: Date?

    @Published fileprivate(set) var openAdShowing = false

    fileprivate var coldStartDue: Bool?
    private var plusWatch: AnyCancellable?

    var blocked: Bool { PlusStore.shared.isFull || (SharedStore.isUITest && !SharedStore.uiTestAds) }

    var canShow: Bool { started && !blocked && !inFirstDay }

    private static let startedKey = "ads.startedAt"

    private var startedAt: Date {
        #if DEBUG

        let ago = UserDefaults.standard.double(forKey: "SpiderDebugInstalledAgo")
        if ago > 0 { return Date().addingTimeInterval(-ago) }
        #endif
        let d = SharedStore.appDefaults
        let seen = d.object(forKey: Self.startedKey) as? Date ?? Date()
        guard AuthService.isConfigured, let created = Auth.auth().currentUser?.metadata.creationDate, created < seen else { return seen }
        d.set(created, forKey: Self.startedKey)
        return created
    }

    var inFirstDay: Bool { Date().timeIntervalSince(startedAt) < adFreeAfterStart }

    func refreshFreeWindow() {
        objectWillChange.send()
        loadInterstitial()
        loadAppOpen()
    }

    private var rounds: Int {
        get { SharedStore.appDefaults.integer(forKey: Self.roundsKey) }
        set { SharedStore.appDefaults.set(newValue, forKey: Self.roundsKey) }
    }

    private override init() {
        super.init()

        if SharedStore.appDefaults.object(forKey: Self.startedKey) == nil { SharedStore.appDefaults.set(Date(), forKey: Self.startedKey) }
        plusWatch = PlusStore.shared.$isFull
            .removeDuplicates()
            .sink { [weak self] full in
                Task { @MainActor in
                    self?.objectWillChange.send()
                    if !full { self?.startIfDue() }
                }
            }
    }

    func startIfDue() {
        guard !started, !starting, !blocked, TrackingGate.shared.settled else { return }
        Task { await start() }
    }

    func start() async {
        guard !blocked, !started, !starting else { return }
        starting = true
        _ = await MobileAds.shared.start()
        starting = false
        started = true
        loadInterstitial()
        loadAppOpen()
    }

    private func loadInterstitial() {
        guard canShow, interstitialEnabled, interstitial == nil, !loadingInterstitial else { return }
        loadingInterstitial = true
        Task {
            defer { loadingInterstitial = false }
            if let ad = try? await InterstitialAd.load(with: Unit.interstitial, request: Request()) {
                ad.fullScreenContentDelegate = self
                interstitial = ad
            }
        }
    }

    func noteEventCreated() {
        guard canShow else { return }
        rounds = min(rounds + 1, createsPerAd)
        guard rounds >= createsPerAd, interstitialEnabled else { return }
        rounds = 0
        guard let ad = interstitial else { loadInterstitial(); return }
        interstitial = nil

        Task {
            try? await Task.sleep(for: .milliseconds(700))
            ad.present(from: UIApplication.topMostViewController)
        }
    }
}

extension AdService: FullScreenContentDelegate {
    nonisolated func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        let opened = ad is AppOpenAd
        Task { @MainActor in
            if opened { self.openAdClosed() } else { self.loadInterstitial() }
        }
    }

    nonisolated func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        let opened = ad is AppOpenAd
        Task { @MainActor in
            if opened { self.openAdClosed() } else { self.loadInterstitial() }
        }
    }
}

extension AdService {

    private static let openAdLife: TimeInterval = 4 * 60 * 60

    private static let openAdQuiet: TimeInterval = 30

    private var opens: Int {
        get { SharedStore.appDefaults.integer(forKey: Self.opensKey) }
        set { SharedStore.appDefaults.set(newValue, forKey: Self.opensKey) }
    }

    fileprivate func loadAppOpen() {
        if let at = appOpenLoadedAt, Date().timeIntervalSince(at) >= Self.openAdLife { appOpenAd = nil }
        guard canShow, opensPerAd > 0, appOpenAd == nil, !loadingAppOpen else { return }
        loadingAppOpen = true
        Task {
            defer { loadingAppOpen = false }
            if let ad = try? await AppOpenAd.load(with: Unit.appOpen, request: Request()) {
                ad.fullScreenContentDelegate = self
                appOpenAd = ad
                appOpenLoadedAt = Date()
                Self.openLog.notice("起動広告 読み込めた")
            } else {
                Self.openLog.notice("起動広告 読み込めず")
            }
        }
    }

    @discardableResult
    func noteAppOpened(busy: Bool) -> Bool {
        guard canShow, opensPerAd > 0 else { return false }
        if let t = openAdClosedAt, Date().timeIntervalSince(t) < Self.openAdQuiet { return false }
        opens = min(opens + 1, opensPerAd)
        guard opens >= opensPerAd else {
            Self.openLog.notice("起動広告 開いた回数 \(self.opens, privacy: .public)/\(self.opensPerAd, privacy: .public)")
            loadAppOpen()
            return false
        }
        if let at = appOpenLoadedAt, Date().timeIntervalSince(at) >= Self.openAdLife { appOpenAd = nil }
        guard !busy, !UIApplication.somethingPresented, let ad = appOpenAd else {
            Self.openLog.notice("起動広告 この回は出さない（窓・チュートリアル=\(busy || UIApplication.somethingPresented, privacy: .public) 読み込み済み=\(self.appOpenAd != nil, privacy: .public)）")
            loadAppOpen()
            return false
        }
        appOpenAd = nil
        opens = 0
        Self.openLog.notice("起動広告 出す")
        openAdShowing = true
        ad.present(from: UIApplication.topMostViewController)
        return true
    }

    fileprivate func openAdClosed() {
        openAdClosedAt = Date()
        openAdShowing = false
        loadAppOpen()
    }

    func beginColdStart() -> Bool {
        if let decided = coldStartDue { return decided }
        var due = false
        if !blocked, opensPerAd > 0, !inFirstDay, TrackingGate.shared.settled, TutorialCoach.hasCompleted {
            opens = min(opens + 1, opensPerAd)
            due = opens >= opensPerAd
        }
        coldStartDue = due
        Self.openLog.notice("起動広告 起動 出す回=\(due, privacy: .public) 開いた回数 \(self.opens, privacy: .public)/\(self.opensPerAd, privacy: .public)")
        return due
    }

    func showColdStartAd(limit: TimeInterval) async -> Bool {
        let began = Date()

        Task { await self.start() }
        while Date().timeIntervalSince(began) < limit {
            loadAppOpen()
            if let ad = appOpenAd, !UIApplication.somethingPresented {
                appOpenAd = nil
                opens = 0
                Self.openLog.notice("起動広告 起動の画面から出す（\(Date().timeIntervalSince(began), format: .fixed(precision: 2), privacy: .public) 秒）")
                openAdShowing = true
                ad.present(from: UIApplication.topMostViewController)
                return true
            }
            try? await Task.sleep(for: .milliseconds(100))
        }
        Self.openLog.notice("起動広告 起動の画面の間に読み込めず（\(limit, privacy: .public) 秒）")
        return false
    }

    private static let openLog = Logger(subsystem: "spider.ads", category: "open")
}

struct AdBanner: UIViewRepresentable {
    let width: CGFloat

    func makeUIView(context: Context) -> BannerView {
        let view = BannerView(adSize: currentOrientationAnchoredAdaptiveBanner(width: max(320, width)))
        view.adUnitID = AdService.Unit.banner
        view.rootViewController = UIApplication.topMostViewController
        view.load(Request())
        return view
    }

    func updateUIView(_: BannerView, context _: Context) {}
}

struct BannerSlot: View {
    @ObservedObject private var ads = AdService.shared
    @ObservedObject private var plus = PlusStore.shared

    var body: some View {
        if ads.canShow && !plus.isFull {
            GeometryReader { geo in
                AdBanner(width: geo.size.width)
                    .frame(width: geo.size.width, height: 50)
            }
            .frame(height: 50)
        }
    }
}

#else

@MainActor
final class AdService: ObservableObject {
    static let shared = AdService()
    private init() {}
    var canShow: Bool { false }
    func startIfDue() {}
    func noteEventCreated() {}
    func refreshFreeWindow() {}
    func refreshRemoteSettings() {}
    @Published var openAdShowing = false
    @discardableResult func noteAppOpened(busy: Bool) -> Bool { false }
    func beginColdStart() -> Bool { false }
    func showColdStartAd(limit: TimeInterval) async -> Bool { false }
}

struct BannerSlot: View {
    var body: some View { EmptyView() }
}

#endif

extension UIApplication {

    @MainActor
    static var topMostViewController: UIViewController? {
        let root = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }?
            .rootViewController
        return topMost(from: root)
    }

    @MainActor
    static var somethingPresented: Bool {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }?
            .rootViewController?.presentedViewController != nil
    }

    @MainActor
    private static func topMost(from vc: UIViewController?) -> UIViewController? {
        if let presented = vc?.presentedViewController, !presented.isBeingDismissed { return topMost(from: presented) }
        if let nav = vc as? UINavigationController { return topMost(from: nav.visibleViewController) }
        return vc
    }
}

enum SpiderATT {

    @MainActor static private(set) var askedThisLaunch = false

    @MainActor
    static func requestIfNeeded() async -> Bool {

        guard !SharedStore.isUITest else { return SharedStore.uiTestAds }
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else { return true }
        askedThisLaunch = true
        let s = await ATTrackingManager.requestTrackingAuthorization()
        TrackingGate.shared.refresh()
        return s != .notDetermined
    }
}

@MainActor
final class TrackingGate: ObservableObject {
    static let shared = TrackingGate()
    @Published private(set) var settled = TrackingGate.debugSettled || SharedStore.uiTestAds || ATTrackingManager.trackingAuthorizationStatus != .notDetermined
    func refresh() {
        settled = TrackingGate.debugSettled || SharedStore.uiTestAds || ATTrackingManager.trackingAuthorizationStatus != .notDetermined
    }

    static let debugSettled: Bool = {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "SpiderATTSettled")
        #else
        false
        #endif
    }()
}
