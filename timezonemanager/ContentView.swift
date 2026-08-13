import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = TimezoneViewModel()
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
                    
                    PlanView(viewModel: viewModel)
                        .tabItem {
                            Label("Plan", systemImage: "calendar")
                        }
                    
                    SettingsView(viewModel: viewModel)
                        .tabItem {
                            Label("Settings", systemImage: "gearshape")
                        }
                }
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
