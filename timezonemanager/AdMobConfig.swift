import Foundation

enum AdMobConfig {
    #if DEBUG
    // Official Google iOS test application and banner IDs.
    static let applicationID = "ca-app-pub-3940256099942544~1458002511"
    static let bannerAdUnitID = "ca-app-pub-3940256099942544/2435281174"
    #else
    // Add production IDs before enabling ads in an App Store build.
    static let applicationID = ""
    static let bannerAdUnitID = ""
    #endif

    static var isConfigured: Bool {
        applicationID.hasPrefix("ca-app-pub-") && bannerAdUnitID.hasPrefix("ca-app-pub-")
    }
}
