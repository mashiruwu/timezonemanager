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

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(storeManager)
                .onAppear {
                    guard AdMobConfig.isConfigured else { return }
                    AdConsentManager.shared.gatherConsent()
                }
                .onReceive(AdConsentManager.shared.$canRequestAds) { canRequestAds in
                    if AdMobConfig.isConfigured && canRequestAds {
                        MobileAds.shared.start(completionHandler: nil)
                    }
                }
        }
    }
}
