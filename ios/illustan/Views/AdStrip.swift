import GoogleMobileAds
import SwiftUI

/// The strip right above the tab bar. Without Plus only.
struct AdStrip: View {
    @Environment(Ads.self) private var ads
    @State private var width: CGFloat = 0
    /// With Plus the banner is thrown away, so nothing is asked of Google any more.
    static func drop() { Strip.Place.banner?.removeFromSuperview(); Strip.Place.banner = nil; Strip.Place.ads?.filled = false }
    private static func size(_ width: CGFloat) -> AdSize { currentOrientationAnchoredAdaptiveBanner(width: max(320, width)) }
    /// What the strip takes from a page this wide.
    static func height(_ width: CGFloat) -> CGFloat { size(width).size.height }
    var body: some View {
        if ads.canShow {
            let size = Self.size(width)
            ZStack { if width > 0 { Strip(size: size, ads: ads).frame(width: size.size.width, height: size.size.height).id(Int(width)) } }
                .frame(maxWidth: .infinity).frame(height: ads.filled ? size.size.height : 0, alignment: .top).clipped().background(Color.paper, ignoresSafeAreaEdges: [])  // not below the tab bar
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
                .accessibilityIdentifier("ad-strip")
        }
    }
}

/// Every tab has its own place for the strip, but there is one banner: it moves to the tab that is on the screen, so changing the tab loads nothing.
private struct Strip: UIViewRepresentable {
    let size: AdSize, ads: Ads
    func makeUIView(context: Context) -> Place { Place.ads = ads; return Place(size) }
    func updateUIView(_ v: Place, context: Context) {}

    final class Place: UIView {
        fileprivate static weak var ads: Ads?
        fileprivate static var banner: BannerView?
        private static let ear = Ear()
        /// Outlives the places, as the banner does.
        private final class Ear: NSObject, BannerViewDelegate {
            func bannerViewDidReceiveAd(_ v: BannerView) { if v === Place.banner { Place.ads?.filled = true } }
        }
        private let size: AdSize
        init(_ size: AdSize) { self.size = size; super.init(frame: CGRect(origin: .zero, size: size.size)) }
        required init?(coder: NSCoder) { fatalError("not used") }
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil else { return }
            let b: BannerView
            if let old = Self.banner, old.adSize.size == size.size { b = old } else {
                Self.banner?.removeFromSuperview()
                b = BannerView(adSize: size)
                b.adUnitID = Ads.Unit.banner
                b.rootViewController = Ads.root
                b.delegate = Self.ear
                b.load(Request())
                Self.banner = b
            }
            b.frame = CGRect(origin: .zero, size: size.size)
            addSubview(b)
        }
    }
}
