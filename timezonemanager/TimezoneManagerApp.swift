//
//  TimezoneManagerApp.swift
//  timezonemanager
//
//  Created by Diego Henrick on 02/01/26.
//

import SwiftUI
import GoogleMobileAds
import Combine

@main
struct TimezoneManagerApp: App {
    @StateObject private var storeManager = StoreManager()

    init() {
        // Until the user picks in Settings, show times the way their region writes them.
        UserDefaults.standard.register(defaults: [
            "is24HourFormat": TimeFormatterService.localePrefers24Hour,
            WorkWeek.weekendsOffKey: true
        ])
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(storeManager)
                // Short screens stay still; only content that doesn't fit scrolls.
                .scrollBounceBehavior(.basedOnSize)
                .onAppear {
                    // Pro users never see ads, so skip the consent form and the ads SDK.
                    guard AdMobConfig.isConfigured, !StoreManager.launchProHint else { return }
                    AdConsentManager.shared.gatherConsent()
                }
                .onReceive(AdConsentManager.shared.$canRequestAds) { canRequestAds in
                    if AdMobConfig.isConfigured && canRequestAds && !StoreManager.launchProHint {
                        MobileAds.shared.start(completionHandler: nil)
                    }
                }
        }
    }
}
