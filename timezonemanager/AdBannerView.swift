import SwiftUI
import GoogleMobileAds
import Combine

struct AdBannerView: View {
    @ObservedObject private var consent = AdConsentManager.shared
    @State private var bannerHeight: CGFloat = 0
    @State private var adFailedToLoad: Bool = false
    
    var body: some View {
        if !AdMobConfig.isConfigured || adFailedToLoad {
            EmptyView()
        } else {
            GeometryReader { geometry in
                let width = geometry.size.width
                AdBannerRepresentable(
                    width: width,
                    canRequestAds: consent.canRequestAds,
                    bannerHeight: $bannerHeight,
                    adFailedToLoad: $adFailedToLoad
                )
            }
            .frame(height: bannerHeight > 0 ? bannerHeight : 50)
            .padding(.bottom, 8)
        }
    }
}

private struct AdBannerRepresentable: UIViewControllerRepresentable {
    let width: CGFloat
    let canRequestAds: Bool
    @Binding var bannerHeight: CGFloat
    @Binding var adFailedToLoad: Bool

    func makeUIViewController(context: Context) -> AdBannerViewController {
        let viewController = AdBannerViewController()
        viewController.delegate = context.coordinator
        viewController.bannerWidth = width
        viewController.canRequestAds = canRequestAds
        return viewController
    }

    func updateUIViewController(_ uiViewController: AdBannerViewController, context: Context) {
        // Consent can arrive after the banner is on screen (first launch); load then.
        uiViewController.canRequestAds = canRequestAds
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, BannerViewDelegate {
        var parent: AdBannerRepresentable

        init(_ parent: AdBannerRepresentable) {
            self.parent = parent
        }

        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            parent.bannerHeight = bannerView.frame.height
            parent.adFailedToLoad = false
        }

        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
            #if DEBUG
            print("AdMob banner failed to load:", error)
            #endif
            parent.adFailedToLoad = true
        }
    }
}

private class AdBannerViewController: UIViewController {
    var bannerView: BannerView?
    var delegate: BannerViewDelegate?
    var bannerWidth: CGFloat = 0
    var canRequestAds = false {
        didSet {
            if canRequestAds && !oldValue { loadedWidth = 0; view.setNeedsLayout() }
        }
    }
    private var loadedWidth: CGFloat = 0

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // SwiftUI can create the controller before it knows the width, so size and
        // load the banner from the real layout width, and reload if it changes (rotation).
        let width = view.bounds.width > 0 ? view.bounds.width : bannerWidth
        guard canRequestAds, width > 0, abs(width - loadedWidth) > 1 else { return }
        loadedWidth = width
        loadBanner(width: width)
    }

    private func loadBanner(width: CGFloat) {
        let banner = bannerView ?? makeBanner()
        banner.adSize = currentOrientationAnchoredAdaptiveBanner(width: width)
        banner.load(Request())
    }

    private func makeBanner() -> BannerView {
        let banner = BannerView(adSize: currentOrientationAnchoredAdaptiveBanner(width: max(bannerWidth, 320)))
        banner.adUnitID = AdMobConfig.bannerAdUnitID
        banner.rootViewController = self
        banner.delegate = delegate
        banner.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(banner)
        NSLayoutConstraint.activate([
            banner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            banner.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        bannerView = banner
        return banner
    }
}
