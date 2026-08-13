//
//  TimezoneManagerApp.swift
//  timezonemanager
//
//  Created by Diego Henrick on 02/01/26.
//

import SwiftUI

@main
struct TimezoneManagerApp: App {
    @StateObject private var storeManager = StoreManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(storeManager)
        }
    }
}
