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
                    // Gather consent and initialize Ads
                    AdConsentManager.shared.gatherConsent()
                }
                .onReceive(AdConsentManager.shared.$canRequestAds) { canRequestAds in
                    if canRequestAds {
                        GADMobileAds.sharedInstance().start(completionHandler: nil)
                    }
                }
        }
    }
}
