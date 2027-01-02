import Foundation
import SwiftUI
import UIKit

#if canImport(GoogleMobileAds)
import AppTrackingTransparency
import GoogleMobileAds

@MainActor
final class AdService: NSObject, ObservableObject {
    static let shared = AdService()

    private let launchedAt = Date()
    private static let firstLaunchSlack: TimeInterval = 60

    private var interstitial: InterstitialAd?
    private var isLoading = false
    private var rounds: Int {
        get { UserDefaults.standard.integer(forKey: Self.roundsKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.roundsKey) }
    }
    private static let roundsKey = "utakata.rounds"

    private static let adsKey = "utakata.adsEnabled"
    private static let everyKey = "utakata.adsEvery"
    @Published private(set) var isAdsEnabled = UserDefaults.standard.bool(forKey: "utakata.adsEnabled")
    private(set) var adsEvery = max(1, UserDefaults.standard.integer(forKey: "utakata.adsEvery"))

    var isFirstLaunch: Bool {
        guard let created = AuthService.shared.accountCreatedAt else { return true }
        return created >= launchedAt.addingTimeInterval(-Self.firstLaunchSlack)
    }

    var canShow: Bool {
        AppConfig.adsEnabled && hasStarted && isAdsEnabled && !isFirstLaunch
            && !WalletService.shared.isPlus
    }

    func refreshRemoteSettings() async {
        let url = AppConfig.relayHTTPURL.appendingPathComponent("health")
        var req = URLRequest(url: url)
        req.timeoutInterval = 5
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let ads = obj["ads"] as? Bool
        else { return }
        applyRemoteSettings(enabled: ads, every: obj["adsEvery"] as? Int ?? adsEvery)
    }

    func applyRemoteSettings(enabled: Bool, every: Int) {
        let n = max(1, every)
        if n != adsEvery {
            adsEvery = n
            UserDefaults.standard.set(n, forKey: Self.everyKey)
        }
        guard enabled != isAdsEnabled else { return }
        isAdsEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: Self.adsKey)
        if enabled {
            Task { await start() }
        } else {
            interstitial = nil
        }
    }
    @Published private(set) var hasStarted = false
    private(set) var loadError: Error?

    private override init() {
        super.init()
    }

    // MARK: - 起動

    func requestTrackingIfNeeded() async {
        await Self.requestTrackingAuthorizationIfNeeded()
    }

    func start() async {
        guard AppConfig.adsEnabled, isAdsEnabled, !hasStarted else { return }
        hasStarted = true

        await Self.requestTrackingAuthorizationIfNeeded()
        _ = await MobileAds.shared.start()
        await preload()
    }

    private static func requestTrackingAuthorizationIfNeeded() async {
        
    }

    // MARK: - 読み込みと表示

    private func preload() async {
        guard AppConfig.adsEnabled, isAdsEnabled, interstitial == nil, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        loadError = nil
        do {
            let ad = try await InterstitialAd.load(
                with: AppConfig.AdUnit.interstitial, request: Request()
            )
            ad.fullScreenContentDelegate = self
            interstitial = ad
        } catch {
            loadError = error
            interstitial = nil
        }
    }

    func callWillStart(then next: @escaping () -> Void) {
        guard !WalletService.shared.isPlus else { next(); return }
        bump()
        guard rounds >= adsEvery else { next(); return }
        rounds = 0
        if showInterstitial() {
            pendingAfterAd = next
        } else {
            next()
        }
    }

    private var pendingAfterAd: (() -> Void)?

    private func runPendingAfterAd() {
        let next = pendingAfterAd
        pendingAfterAd = nil
        next?()
    }

    func matchSkipped() {
        bump()
    }

    private func bump() {
        rounds = min(rounds + 1, adsEvery)
    }

    @discardableResult
    private func showInterstitial() -> Bool {
        guard AppConfig.adsEnabled, isAdsEnabled, !isFirstLaunch,
              let ad = interstitial,
              let presenter = UIApplication.topMostViewController
        else { return false }
        interstitial = nil
        ad.present(from: presenter)
        return true
    }

    // MARK: - リワードについて
}

extension AdService: FullScreenContentDelegate {
    nonisolated func adDidDismissFullScreenContent(_ ad: any FullScreenPresentingAd) {
        Task { @MainActor in
            interstitial = nil
            runPendingAfterAd()
            await preload()
        }
    }

    nonisolated func ad(_ ad: any FullScreenPresentingAd,
                        didFailToPresentFullScreenContentWithError error: Error) {
        Task { @MainActor in
            loadError = error
            interstitial = nil
            runPendingAfterAd()
            await preload()
        }
    }
}

// MARK: - 帯

struct AdBanner: View {
    @ObservedObject private var ads = AdService.shared
    @ObservedObject private var auth = AuthService.shared
    @ObservedObject private var wallet = WalletService.shared

    var body: some View {
        if ads.canShow {
            GeometryReader { geo in
                AdBannerBody(width: geo.size.width)
                    .frame(width: geo.size.width, height: 50)
            }
            .frame(height: 50)
            .accessibilityIdentifier("ad-banner")
        }
    }
}

private struct AdBannerBody: UIViewRepresentable {
    let width: CGFloat

    func makeUIView(context: Context) -> BannerView {
        let view = BannerView(
            adSize: currentOrientationAnchoredAdaptiveBanner(width: max(320, width))
        )
        view.adUnitID = AppConfig.AdUnit.banner
        view.rootViewController = UIApplication.topMostViewController
        view.delegate = context.coordinator
        view.load(Request())
        return view
    }

    func updateUIView(_: BannerView, context _: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, BannerViewDelegate {}
}

// MARK: - 表示元の ViewController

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
    private static func topMost(from vc: UIViewController?) -> UIViewController? {
        if let presented = vc?.presentedViewController {
            return topMost(from: presented)
        }
        if let nav = vc as? UINavigationController {
            return topMost(from: nav.visibleViewController)
        }
        if let tab = vc as? UITabBarController {
            return topMost(from: tab.selectedViewController)
        }
        return vc
    }
}

#else

@MainActor
final class AdService {
    static let shared = AdService()
    private(set) var loadError: Error?
    private init() {}
    func start() async {}
    func requestTrackingIfNeeded() async {}
    func refreshRemoteSettings() async {}
    func callWillStart(then next: @escaping () -> Void) { next() }
    func matchSkipped() {}
    func applyRemoteSettings(enabled: Bool, every: Int) {}
    var isAdsEnabled: Bool { false }
    var adsEvery: Int { 1 }
    var isFirstLaunch: Bool { true }
    var canShow: Bool { false }
}

struct AdBanner: View {
    var body: some View { EmptyView() }
}

#endif
