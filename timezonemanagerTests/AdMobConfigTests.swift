import XCTest
@testable import timezonemanager

final class AdMobConfigTests: XCTestCase {
    private let testApp = "ca-app-pub-3940256099942544~1458002511"
    private let testBanner = "ca-app-pub-3940256099942544/2435281174"
    private let realApp = "ca-app-pub-1111111111111111~2222222222"
    private let realBanner = "ca-app-pub-1111111111111111/3333333333"

    func testEmptyBannerKeepsAdsOff() {
        XCTAssertFalse(AdMobConfig.isConfigured(applicationID: testApp, bannerAdUnitID: "", allowTestIDs: false))
    }

    func testGoogleTestIDsAreRejectedInRelease() {
        XCTAssertFalse(AdMobConfig.isConfigured(applicationID: testApp, bannerAdUnitID: testBanner, allowTestIDs: false))
        XCTAssertFalse(AdMobConfig.isConfigured(applicationID: testApp, bannerAdUnitID: realBanner, allowTestIDs: false))
    }

    func testGoogleTestIDsAreAllowedInDebug() {
        XCTAssertTrue(AdMobConfig.isConfigured(applicationID: testApp, bannerAdUnitID: testBanner, allowTestIDs: true))
    }

    func testProductionIDsTurnAdsOn() {
        XCTAssertTrue(AdMobConfig.isConfigured(applicationID: realApp, bannerAdUnitID: realBanner, allowTestIDs: false))
    }

    func testSwappedIDsAreRejected() {
        XCTAssertFalse(AdMobConfig.isConfigured(applicationID: realBanner, bannerAdUnitID: realApp, allowTestIDs: false))
    }

    func testInfoPlistCarriesBothKeys() {
        XCTAssertTrue(AdMobConfig.applicationID.hasPrefix("ca-app-pub-"))
        XCTAssertNotNil(Bundle.main.object(forInfoDictionaryKey: "GADBannerAdUnitID"))
        let networks = Bundle.main.object(forInfoDictionaryKey: "SKAdNetworkItems") as? [[String: String]]
        XCTAssertEqual(networks?.count, 50)
    }
}
