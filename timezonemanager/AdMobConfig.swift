import Foundation

/// AdMob IDs come from the app target's build settings, through Info.plist:
/// - GAD_APPLICATION_IDENTIFIER → GADApplicationIdentifier (app ID, contains "~")
/// - GAD_BANNER_AD_UNIT_ID → GADBannerAdUnitID (banner unit ID, contains "/")
///
/// Debug uses Google's official test IDs. Release keeps the test app ID and an empty
/// banner ID until the production IDs are set, so ads stay off in App Store builds
/// until then.
enum AdMobConfig {
    static let googleTestPublisherPrefix = "ca-app-pub-3940256099942544"

    static var applicationID: String { infoValue("GADApplicationIdentifier") }
    static var bannerAdUnitID: String { infoValue("GADBannerAdUnitID") }

    static var isConfigured: Bool {
        // No ads in App Store screenshots (Debug-only launch argument).
        if ScreenshotScene.loadsSamples { return false }
        return isConfigured(applicationID: applicationID, bannerAdUnitID: bannerAdUnitID, allowTestIDs: allowsTestIDs)
    }

    static func isConfigured(applicationID: String, bannerAdUnitID: String, allowTestIDs: Bool) -> Bool {
        guard applicationID.hasPrefix("ca-app-pub-"), applicationID.contains("~"),
              bannerAdUnitID.hasPrefix("ca-app-pub-"), bannerAdUnitID.contains("/") else {
            return false
        }
        if allowTestIDs { return true }
        return !applicationID.hasPrefix(googleTestPublisherPrefix)
            && !bannerAdUnitID.hasPrefix(googleTestPublisherPrefix)
    }

    private static var allowsTestIDs: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }

    private static func infoValue(_ key: String) -> String {
        (Bundle.main.object(forInfoDictionaryKey: key) as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
}
