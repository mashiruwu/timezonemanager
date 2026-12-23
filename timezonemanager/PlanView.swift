import SwiftUI

struct PlanView: View {
    @ObservedObject var viewModel: TimezoneViewModel
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var appData: AppDataStore
    @EnvironmentObject private var holidayManager: HolidayManager
    @State private var showBestTimeSheet: Bool = false
    @State private var showPickTime: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: TZDesign.Spacing.section) {
                        TZScreenHeader(title: "Plan", subtitle: "Slide forward to see everyone's time later.")
                        scrubberSection
                        citiesPreview
                    }
                    .padding(.horizontal, TZDesign.Spacing.screen)
                    .padding(.top, TZDesign.Spacing.xs)
                    .padding(.bottom, TZDesign.Spacing.l)
                }

                bestTimeButton
                    .padding(.horizontal, TZDesign.Spacing.screen)
                    .padding(.vertical, TZDesign.Spacing.s)

                if storeManager.showsAds && AdMobConfig.isConfigured {
                    AdBannerView()
                }
            }
            .background(TZDesign.Colors.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                switch ScreenshotScene.current {
                case .plan: viewModel.timeOffset = 3 * 3600
                case .bestTime: showBestTimeSheet = true
                default: break
                }
            }
            .sheet(isPresented: $showPickTime) {
                PickTimeSheet(
                    now: viewModel.tick,
                    start: viewModel.displayNow,
                    baseTimeZone: viewModel.baseTimeZone,
                    cities: appData.cities
                ) { date in
                    withAnimation(TZDesign.Motion.standard) {
                        viewModel.timeOffset = date.timeIntervalSince(viewModel.tick)
                    }
                }
            }
            .sheet(isPresented: $showBestTimeSheet) {
                BestTimeSheet(
                    now: viewModel.displayNow,
                    baseCityName: viewModel.baseCityName,
                    baseTimeZone: viewModel.baseTimeZone,
                    cities: appData.cities,
                    cachedHolidays: holidayManager.cachedHolidays
                )
            }
        }
    }

    static let maxPreviewOffset: TimeInterval = 48 * 3600

    /// "Now", "+30m", "+3h", "+3h 30m", "+1 day", "+1 day 2h", "−2h" (a picked time can be in the past)
    static func offsetLabel(for offset: TimeInterval) -> String {
        let signedMinutes = Int((offset / 60).rounded())
        guard signedMinutes != 0 else { return String(localized: "Now") }
        let totalMinutes = abs(signedMinutes)
        let days = totalMinutes / (24 * 60)
        let hours = (totalMinutes % (24 * 60)) / 60
        let minutes = totalMinutes % 60
        var parts: [String] = []
        if days > 0 { parts.append(days == 1 ? String(localized: "1 day") : String(localized: "\(days) days")) }
        if hours > 0 { parts.append(String(localized: "\(hours)h")) }
        if minutes > 0 { parts.append(String(localized: "\(minutes)m")) }
        return (signedMinutes > 0 ? "+" : "−") + parts.joined(separator: " ")
    }

    private var scrubberSection: some View {
        VStack(alignment: .leading, spacing: TZDesign.Spacing.m) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.isPreviewingTime ? "Previewing" : "Right now")
                        .font(TZDesign.Typography.sectionCaption)
                        .foregroundStyle(TZDesign.Colors.labelTertiary)
                        .textCase(.uppercase)
                    Text(TimeFormatterService.shared.suggestionTitleString(from: viewModel.displayNow, in: viewModel.baseTimeZone))
                        .font(TZDesign.Typography.headline)
                        .foregroundStyle(TZDesign.Colors.label)
                        .contentTransition(.numericText())
                }
                Spacer()
                Text(Self.offsetLabel(for: viewModel.timeOffset))
                    .font(TZDesign.Typography.headline.monospacedDigit())
                    .foregroundStyle(viewModel.isPreviewingTime ? TZDesign.Colors.onPrimary : TZDesign.Colors.labelSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(viewModel.isPreviewingTime ? TZDesign.Colors.primary : TZDesign.Colors.fill, in: Capsule())
                    .contentTransition(.numericText())
            }

            VStack(spacing: TZDesign.Spacing.xxs) {
                Slider(value: clampedOffset, in: 0...Self.maxPreviewOffset, step: 1800)
                    .tint(TZDesign.Colors.primary)
                    .accessibilityLabel("Preview time")
                    .accessibilityValue("\(Self.offsetLabel(for: viewModel.timeOffset)), \(TimeFormatterService.shared.suggestionTitleString(from: viewModel.displayNow, in: viewModel.baseTimeZone))")

                HStack {
                    ForEach([0, 12, 24, 36, 48], id: \.self) { hours in
                        Text(verbatim: hours == 0 ? String(localized: "Now") : "+" + String(localized: "\(hours)h"))
                            .font(TZDesign.Typography.caption)
                            .foregroundStyle(TZDesign.Colors.labelTertiary)
                        if hours != 48 { Spacer(minLength: 0) }
                    }
                }
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge) // five labels share one line
                .accessibilityHidden(true)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: TZDesign.Spacing.xs) {
                        TZPill(title: "Pick a time", systemImage: "clock", isSelected: false) {
                        showPickTime = true
                    }
                    ForEach(Self.quickOffsets, id: \.1) { item in
                        TZPill(title: item.0, isSelected: viewModel.timeOffset == item.1) {
                            withAnimation(TZDesign.Motion.standard) { viewModel.timeOffset = item.1 }
                        }
                    }
                }
                .padding(.horizontal, TZDesign.Spacing.m)
            }
            // Let the pills scroll to the card's edges instead of being cut at the padding.
            .padding(.horizontal, -TZDesign.Spacing.m)

            if viewModel.isPreviewingTime && !appData.cities.isEmpty {
                ShareLink(item: Self.shareText(at: viewModel.displayNow, baseCityName: viewModel.baseCityName,
                                               baseTimeZone: viewModel.baseTimeZone, cities: appData.cities)) {
                    Label("Share this time", systemImage: "square.and.arrow.up")
                        .font(TZDesign.Typography.subheadlineBold)
                        .foregroundStyle(TZDesign.Colors.primary)
                        .frame(maxWidth: .infinity, minHeight: TZDesign.Spacing.minTap)
                }
                .transition(.opacity)
            }
        }
        .tzCard()
    }

    static let quickOffsets: [(LocalizedStringKey, TimeInterval)] = [
        ("Now", 0), ("+1h", 3600), ("+3h", 10800), ("+6h", 21600), ("+12h", 43200), ("Tomorrow", 86400)
    ]

    private var clampedOffset: Binding<TimeInterval> {
        Binding(
            get: { min(max(viewModel.timeOffset, 0), Self.maxPreviewOffset) },
            set: { newValue in
                withAnimation(TZDesign.Motion.quick) { viewModel.timeOffset = newValue }
            }
        )
    }

    @ViewBuilder
    private var citiesPreview: some View {
        if appData.cities.isEmpty {
            TZStateView(
                title: "No cities yet",
                message: "Add people and places on the World tab, then come back to plan."
            ) {
                TZMascot(mood: .thinking, size: 90, animated: false)
            }
        } else {
            VStack(alignment: .leading, spacing: TZDesign.Spacing.s) {
                TZSectionHeader(title: "At that time")
                ForEach(appData.cities) { city in
                    let holiday = holidayManager.holidayName(on: viewModel.displayNow, in: city.timeZoneId)
                    CityRowView(
                        now: viewModel.displayNow,
                        baseDate: viewModel.displayNow,
                        baseTimeZone: viewModel.baseTimeZone,
                        city: city,
                        holiday: holiday,
                        showsDayBar: true
                    )
                    .tzCard()
                }
            }
        }
    }

    private var bestTimeButton: some View {
        Button {
            showBestTimeSheet = true
        } label: {
            Label("Find the best meeting time", systemImage: "sparkles")
        }
        .buttonStyle(TZPrimaryButtonStyle())
        .disabled(appData.cities.isEmpty)
    }
}
