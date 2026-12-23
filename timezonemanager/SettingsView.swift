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
    @AppStorage(WorkWeek.weekendsOffKey) private var weekendsOff: Bool = true
    
    @EnvironmentObject var storeManager: StoreManager
    @EnvironmentObject var appData: AppDataStore
    @State private var showPaywall: Bool = false
    @State private var showRestoreResult: Bool = false

    private var restoreAlertTitle: LocalizedStringKey {
        storeManager.isPro ? "Purchase restored." : "Restore purchases"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    proCard
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }

                Section {
                    Toggle(isOn: $is24HourFormat) {
                        Label { Text("24-hour clock") } icon: { TZRowIcon(systemImage: "clock", tint: TZDesign.Illustration.lavender) }
                    }
                    Toggle(isOn: $showSeconds) {
                        Label { Text("Show seconds") } icon: { TZRowIcon(systemImage: "timer", tint: TZDesign.Illustration.mint) }
                    }
                    Picker(selection: $startOfWeek) {
                        ForEach(StartOfWeek.allCases) { day in
                            Text(LocalizedStringKey(day.rawValue)).tag(day)
                        }
                    } label: {
                        Label { Text("Week starts on") } icon: { TZRowIcon(systemImage: "calendar", tint: TZDesign.Illustration.peach) }
                    }
                } header: {
                    TZSectionHeader(title: "Time & calendar")
                }

                Section {
                    Stepper(value: $workStartHour, in: 0...23) {
                        Label { Text("Starts at \(formattedHour(workStartHour))") } icon: { TZRowIcon(systemImage: "sunrise.fill", tint: TZDesign.Illustration.butter) }
                    }
                    .onChange(of: workStartHour) { newValue in
                        NotificationService.shared.rescheduleAllNotifications(cities: appData.cities, workStartHour: newValue, isPro: storeManager.hasAccess(to: .availabilityNotifications))
                    }
                    Stepper(value: $workEndHour, in: 0...23) {
                        Label { Text("Ends at \(formattedHour(workEndHour))") } icon: { TZRowIcon(systemImage: "sunset.fill", tint: TZDesign.Illustration.peach) }
                    }
                    Toggle(isOn: $weekendsOff) {
                        Label { Text("Weekends off") } icon: { TZRowIcon(systemImage: "beach.umbrella.fill", tint: TZDesign.Illustration.mint) }
                    }
                } header: {
                    TZSectionHeader(title: "Working hours")
                } footer: {
                    Text("Used for the green band on each day bar, contact status and meeting suggestions.")
                        .font(TZDesign.Typography.footnote)
                }

                Section {
                    Picker(selection: $themePreference) {
                        ForEach(ThemePreference.allCases) { theme in
                            Text(LocalizedStringKey(theme.rawValue)).tag(theme)
                        }
                    } label: {
                        Label { Text("Theme") } icon: { TZRowIcon(systemImage: "circle.lefthalf.filled", tint: TZDesign.Illustration.lavender) }
                    }
                } header: {
                    TZSectionHeader(title: "Appearance")
                }

                Section {
                    if !storeManager.isPro {
                        Button {
                            guard !storeManager.isPurchasing else { return }
                            Task {
                                await storeManager.restorePurchases()
                                showRestoreResult = true
                            }
                        } label: {
                            Label { Text("Restore purchases").foregroundStyle(TZDesign.Colors.label) } icon: { TZRowIcon(systemImage: "arrow.clockwise", tint: TZDesign.Illustration.mint) }
                        }
                    }
                    Link(destination: URL(string: "https://github.com/mashiruwu/timezonemanager/blob/main/PRIVACY.md")!) {
                        Label { Text("Privacy policy").foregroundStyle(TZDesign.Colors.label) } icon: { TZRowIcon(systemImage: "hand.raised.fill", tint: TZDesign.Illustration.lavender) }
                    }
                    HStack {
                        Label { Text("Version") } icon: { TZRowIcon(systemImage: "info", tint: TZDesign.Illustration.butter) }
                        Spacer()
                        Text(appVersion)
                            .foregroundStyle(TZDesign.Colors.labelSecondary)
                    }
                } header: {
                    TZSectionHeader(title: "About")
                }
            }
            .font(TZDesign.Typography.body)
            .tint(TZDesign.Colors.primary)
            .scrollContentBackground(.hidden)
            .background(TZDesign.Colors.background.ignoresSafeArea())
            .navigationTitle("Settings")
            .sheet(isPresented: $showPaywall) {
                ProPaywallView()
            }
            .alert(restoreAlertTitle, isPresented: Binding(
                get: { showRestoreResult && !storeManager.isPurchasing },
                set: { if !$0 { showRestoreResult = false; storeManager.clearMessages() } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(verbatim: storeManager.restoreMessage ?? storeManager.purchaseError ?? "")
            }
        }
    }

    @ViewBuilder
    private var proCard: some View {
        if storeManager.isPro {
            HStack(spacing: TZDesign.Spacing.m) {
                TZMascot(mood: .celebrating, size: 72)
                VStack(alignment: .leading, spacing: TZDesign.Spacing.xxs) {
                    Text("You're Pro")
                        .font(TZDesign.Typography.headline)
                        .foregroundStyle(TZDesign.Colors.label)
                    Text("Thanks for supporting Timezone Easy. Everything is unlocked.")
                        .font(TZDesign.Typography.footnote)
                        .foregroundStyle(TZDesign.Colors.labelSecondary)
                }
                Spacer(minLength: 0)
            }
            .tzCard()
        } else {
            VStack(alignment: .leading, spacing: TZDesign.Spacing.m) {
                HStack(alignment: .top, spacing: TZDesign.Spacing.s) {
                    VStack(alignment: .leading, spacing: TZDesign.Spacing.xs) {
                        HStack(spacing: 6) {
                            Text("Timezone Easy")
                                .font(TZDesign.Typography.headline)
                                .foregroundStyle(TZDesign.Colors.label)
                            TZProBadge()
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            proPerk("Unlimited people & places")
                            proPerk("Groups, holidays and smart alerts")
                            proPerk(AdMobConfig.isConfigured ? "Live availability and no ads" : "Live availability")
                        }
                    }
                    Spacer(minLength: 0)
                    TZMascot(mood: .greeting, size: 70)
                }
                Button("Unlock Pro") { showPaywall = true }
                    .buttonStyle(TZPrimaryButtonStyle())
            }
            .tzCard(padding: TZDesign.Spacing.l)
        }
    }

    private func proPerk(_ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(TZDesign.Colors.success)
                .font(.system(size: 13, weight: .bold))
            Text(text)
                .font(TZDesign.Typography.footnote)
                .foregroundStyle(TZDesign.Colors.labelSecondary)
        }
    }

    private func formattedHour(_ hour: Int) -> String {
        _ = is24HourFormat // redraw when the setting changes
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
        return TimeFormatterService.shared.shortTimeString(from: date, in: .current)
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }
}
