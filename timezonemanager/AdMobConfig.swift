import Foundation

enum AdMobConfig {
    // TODO: Replace with production AdMob application ID before App Store release
    static let applicationID = "ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY"
    
    #if DEBUG
    // Official Google iOS test banner ad unit ID
    static let bannerAdUnitID = "ca-app-pub-3940256099942544/2435281174"
    #else
    // TODO: Replace with production AdMob banner unit ID before App Store release
    static let bannerAdUnitID = "ca-app-pub-XXXXXXXXXXXXXXXX/ZZZZZZZZZZ"
    #endif
}
