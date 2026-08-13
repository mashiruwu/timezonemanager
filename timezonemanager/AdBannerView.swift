import SwiftUI
import GoogleMobileAds
import Combine

struct AdBannerView: View {
    @State private var bannerHeight: CGFloat = 0
    @State private var adFailedToLoad: Bool = false
    
    var body: some View {
        if adFailedToLoad {
            EmptyView()
        } else {
            GeometryReader { geometry in
                let width = geometry.size.width
                AdBannerRepresentable(
                    width: width,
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
    @Binding var bannerHeight: CGFloat
    @Binding var adFailedToLoad: Bool

    func makeUIViewController(context: Context) -> AdBannerViewController {
        let viewController = AdBannerViewController()
        viewController.delegate = context.coordinator
        viewController.bannerWidth = width
        return viewController
    }

    func updateUIViewController(_ uiViewController: AdBannerViewController, context: Context) {
        // We only want to load the banner once. Avoid triggering a new ad load on standard SwiftUI passes.
        // View controller will handle its own adaptive size loading if width significantly changes.
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, GADBannerViewDelegate {
        var parent: AdBannerRepresentable

        init(_ parent: AdBannerRepresentable) {
            self.parent = parent
        }

        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) {
            parent.bannerHeight = bannerView.frame.height
            parent.adFailedToLoad = false
        }

        func bannerView(_ bannerView: GADBannerView, didFailToReceiveAdWithError error: Error) {
            #if DEBUG
            print("AdMob banner failed to load:", error)
            #endif
            parent.adFailedToLoad = true
        }
    }
}

private class AdBannerViewController: UIViewController {
    var bannerView: GADBannerView?
    var delegate: GADBannerViewDelegate?
    var bannerWidth: CGFloat = 320

    override func viewDidLoad() {
        super.viewDidLoad()
        
        let banner = GADBannerView(adSize: GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(bannerWidth))
        banner.adUnitID = AdMobConfig.bannerAdUnitID
        banner.rootViewController = self
        banner.delegate = delegate
        
        self.view.addSubview(banner)
        self.bannerView = banner
        
        loadAd()
    }
    
    private func loadAd() {
        if AdConsentManager.shared.canRequestAds {
            let request = GADRequest()
            bannerView?.load(request)
        }
    }
}
