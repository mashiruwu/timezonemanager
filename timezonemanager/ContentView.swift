import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = TimezoneViewModel()
    @StateObject private var appData = AppDataStore()
    @StateObject private var holidayManager = HolidayManager()
    @EnvironmentObject private var storeManager: StoreManager
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding: Bool = false
    @AppStorage("themePreference") private var themePreference: ThemePreference = .system
    @State private var selectedTab: Int = [.plan, .bestTime].contains(ScreenshotScene.current) ? 1 : 0

    var body: some View {
        Group {
            if !hasSeenOnboarding {
                OnboardingView(hasSeenOnboarding: $hasSeenOnboarding) {
                    appData.loadSampleCities()
                }
            } else {
                TabView(selection: $selectedTab) {
                    WorldView(viewModel: viewModel)
                        .tabItem {
                            Label("World", systemImage: "globe")
                        }
                        .tag(0)
                    
                    PlanView(viewModel: viewModel)
                        .tabItem {
                            Label("Plan", systemImage: "calendar.badge.clock")
                        }
                        .tag(1)
                    
                    SettingsView()
                        .tabItem {
                            Label("Settings", systemImage: "gear")
                        }
                        .tag(2)
                }
                .onAppear {
                    if ScreenshotScene.loadsSamples { appData.loadSampleCities() }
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
        .onChange(of: storeManager.isPro) { isPro in
            // Refunded or revoked: start-of-work alerts are a Pro feature.
            if !isPro && storeManager.entitlementsChecked {
                NotificationService.shared.cancelAll(cities: appData.cities)
            }
        }
        .onChange(of: selectedTab) { tab in
            // A Plan preview shouldn't silently shift the World clocks.
            if tab != 1 { viewModel.resetTimeOffset() }
        }
        .onChange(of: scenePhase) { phase in
            // Timers stop while the app is suspended; catch the clock up on return.
            if phase == .active { viewModel.refresh() }
            // Settings (24h, work hours, weekends) may have changed: refresh the widget.
            WidgetSync.push(cities: appData.cities)
        }
        .onAppear { WidgetSync.push(cities: appData.cities) }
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
