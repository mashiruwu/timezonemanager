import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = TimezoneViewModel()
    @StateObject private var appData = AppDataStore()
    @StateObject private var holidayManager = HolidayManager()
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding: Bool = false
    @AppStorage("themePreference") private var themePreference: ThemePreference = .system

    var body: some View {
        Group {
            if !hasSeenOnboarding {
                OnboardingView(hasSeenOnboarding: $hasSeenOnboarding)
            } else {
                TabView {
                    WorldView(viewModel: viewModel)
                        .tabItem {
                            Label("World", systemImage: "globe")
                        }
                        .onAppear {
                            Task {
                                await holidayManager.fetchHolidays(for: Calendar.current.component(.year, from: Date()), cities: appData.cities)
                            }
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
                .tint(.purple)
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
}
