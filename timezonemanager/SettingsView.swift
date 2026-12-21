import SwiftUI

enum ThemePreference: String, CaseIterable, Identifiable {
    case system = "System"
    case dark = "Dark"
    case light = "Light"
    var id: String { self.rawValue }
}

enum StartOfWeek: String, CaseIterable, Identifiable {
    case monday = "Monday"
    case sunday = "Sunday"
    var id: String { self.rawValue }
}

struct SettingsView: View {
    @AppStorage("is24HourFormat") private var is24HourFormat: Bool = false
    @AppStorage("showSeconds") private var showSeconds: Bool = false
    @AppStorage("themePreference") private var themePreference: ThemePreference = .system
    
    @AppStorage("workStartHour") private var workStartHour: Int = 9
    @AppStorage("workEndHour") private var workEndHour: Int = 18
    @AppStorage("startOfWeek") private var startOfWeek: StartOfWeek = .monday
    
    @EnvironmentObject var storeManager: StoreManager
    @EnvironmentObject var appData: AppDataStore
    @State private var showPaywall: Bool = false

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Time & Calendar")) {
                    Toggle("Use 24-hour format", isOn: $is24HourFormat)
                    Toggle("Show seconds", isOn: $showSeconds)
                    
                    Picker("Start of week", selection: $startOfWeek) {
                        ForEach(StartOfWeek.allCases) { day in
                            Text(day.rawValue).tag(day)
                        }
                    }
                }
                
                Section(header: Text("Default Meeting Hours"), footer: Text("These hours are used to calculate contact status and best meeting times.")) {
                    Stepper("Work starts at: \(formattedHour(workStartHour))", value: $workStartHour, in: 0...23)
                        .onChange(of: workStartHour) { newValue in
                            NotificationService.shared.rescheduleAllNotifications(cities: appData.cities, workStartHour: newValue)
                        }
                    Stepper("Work ends at: \(formattedHour(workEndHour))", value: $workEndHour, in: 0...23)
                }
                
                Section(header: Text("Appearance")) {
                    Picker("Theme", selection: $themePreference) {
                        ForEach(ThemePreference.allCases) { theme in
                            Text(theme.rawValue).tag(theme)
                        }
                    }
                }
                
                Section(header: Text("About")) {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(appVersion)
                            .foregroundStyle(.secondary)
                    }
                }
                
                Section(header: Text("Timezone Manager Pro")) {
                    if storeManager.isPro {
                        HStack {
                            Text("Pro unlocked")
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "checkmark")
                                .foregroundStyle(.green)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Unlimited cities, groups, holidays, smart notifications and no ads.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            
                            Button {
                                showPaywall = true
                            } label: {
                                Text("Unlock Pro")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.purple)
                        }
                        .padding(.vertical, 4)
                        
                        Button("Restore Purchases") {
                            Task {
                                await storeManager.restorePurchases()
                            }
                        }
                        .foregroundStyle(.purple)
                    }
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showPaywall) {
                ProPaywallView()
            }
        }
    }
    
    private func formattedHour(_ hour: Int) -> String {
        if is24HourFormat {
            return String(format: "%02d:00", hour)
        } else {
            let h = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour)
            let ampm = hour >= 12 ? "PM" : "AM"
            return "\(h):00 \(ampm)"
        }
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }
}
