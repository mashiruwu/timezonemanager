import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = TimezoneViewModel()
    @StateObject private var appData = AppDataStore()
    @StateObject private var holidayManager = HolidayManager()
    @EnvironmentObject private var storeManager: StoreManager
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding: Bool = false
    @AppStorage("themePreference") private var themePreference: ThemePreference = .system

    var body: some View {
        Group {
            if !hasSeenOnboarding {
                OnboardingView(hasSeenOnboarding: $hasSeenOnboarding) {
                    appData.loadSampleCities()
                }
            } else {
                TabView {
                    WorldView(viewModel: viewModel)
                        .tabItem {
                            Label("World", systemImage: "globe")
                        }
                    
                    PlanView(viewModel: viewModel)
                        .tabItem {
                            Label("Plan", systemImage: "calendar.badge.clock")
                        }
                    
                    SettingsView()
                        .tabItem {
                            Label("Settings", systemImage: "gear")
                        }
                }
                .environmentObject(appData)
                .environmentObject(holidayManager)
                .tint(TZDesign.Colors.primary)
                .task(id: holidayCacheKey) {
                    guard storeManager.hasAccess(to: .holidays) else { return }
                    let year = Calendar.current.component(.year, from: Date())
                    await holidayManager.fetchHolidays(for: year, cities: appData.cities)
                    await holidayManager.fetchHolidays(for: year + 1, cities: appData.cities)
                }
            }
        }
        .preferredColorScheme(colorScheme)
    }
    
    private var colorScheme: ColorScheme? {
        switch themePreference {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }

    private var holidayCacheKey: String {
        let timeZones = Set(appData.cities.map(\.timeZoneId)).sorted().joined(separator: ",")
        let year = Calendar.current.component(.year, from: Date())
        return "\(storeManager.isPro)-\(year)-\(timeZones)"
    }
}
