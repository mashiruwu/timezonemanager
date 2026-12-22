import SwiftUI

struct PlanView: View {
    @ObservedObject var viewModel: TimezoneViewModel
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var appData: AppDataStore
    @EnvironmentObject private var holidayManager: HolidayManager
    @State private var showBestTimeSheet: Bool = false

    var body: some View {
        NavigationStack {
            ZStack {
                background.ignoresSafeArea()
                VStack(spacing: 24) {
                    scrubberSection
                    ScrollView {
                    citiesPreview
                    }
                    bestTimeButton
                    
                    if !storeManager.hasAccess(to: .removeAds) {
                        AdBannerView()
                    }
                }
                .padding(.vertical)

            }
            .navigationTitle("Plan")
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

    private var background: Color {
        colorScheme == .dark ? .black : Color(.systemBackground)
    }

    private var panelFill: Color {
        colorScheme == .dark ? .white.opacity(0.06) : Color(.secondarySystemBackground)
    }

    private var panelStroke: Color {
        colorScheme == .dark ? .white.opacity(0.08) : Color(.separator).opacity(0.45)
    }

    private var selectedChipFill: Color {
        colorScheme == .dark ? .purple : .purple.opacity(0.16)
    }

    private var unselectedChipFill: Color {
        colorScheme == .dark ? .white.opacity(0.15) : Color(.tertiarySystemBackground)
    }

    static let maxPreviewOffset: TimeInterval = 48 * 3600

    /// "Now", "+30m", "+3h", "+3h 30m", "+1 day", "+1 day 2h"
    static func offsetLabel(for offset: TimeInterval) -> String {
        let totalMinutes = Int((offset / 60).rounded())
        guard totalMinutes > 0 else { return "Now" }
        let days = totalMinutes / (24 * 60)
        let hours = (totalMinutes % (24 * 60)) / 60
        let minutes = totalMinutes % 60
        var parts: [String] = []
        if days > 0 { parts.append(days == 1 ? "1 day" : "\(days) days") }
        if hours > 0 { parts.append("\(hours)h") }
        if minutes > 0 { parts.append("\(minutes)m") }
        return "+" + parts.joined(separator: " ")
    }

    private var scrubberSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(viewModel.isPreviewingTime ? "Previewing" : "Now")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if viewModel.isPreviewingTime {
                    Text(Self.offsetLabel(for: viewModel.timeOffset))
                        .font(.system(size: 20, weight: .semibold).monospacedDigit())
                        .foregroundStyle(Color.purple)
                        .contentTransition(.numericText())
                }
            }

            Text(TimeFormatterService.shared.suggestionTitleString(from: viewModel.displayNow, in: viewModel.baseTimeZone))
                .font(.headline)
                .foregroundStyle(.primary)

            VStack(spacing: 4) {
                Slider(value: clampedOffset, in: 0...Self.maxPreviewOffset, step: 1800)
                    .tint(.purple)
                    .accessibilityValue(Self.offsetLabel(for: viewModel.timeOffset))

                HStack {
                    ForEach(["Now", "+12h", "+24h", "+36h", "+48h"], id: \.self) { mark in
                        Text(mark)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                        if mark != "+48h" { Spacer(minLength: 0) }
                    }
                }
                .accessibilityHidden(true)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    quickChip("Now", offset: 0)
                    quickChip("+1h", offset: 3600)
                    quickChip("+3h", offset: 10800)
                    quickChip("+6h", offset: 21600)
                    quickChip("+12h", offset: 43200)
                    quickChip("Tomorrow", offset: 86400)
                }
                .padding(.horizontal, 16)
            }
            // Let the chips scroll to the panel's edges instead of being cut at the padding.
            .padding(.horizontal, -16)
        }
        .padding()
        .background(panelFill, in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(panelStroke, lineWidth: 1)
        )
        .padding(.horizontal)
    }

    private var clampedOffset: Binding<TimeInterval> {
        Binding(
            get: { min(max(viewModel.timeOffset, 0), Self.maxPreviewOffset) },
            set: { newValue in
                withAnimation(.snappy) { viewModel.timeOffset = newValue }
            }
        )
    }

    private var citiesPreview: some View {
        VStack(spacing: 0) {
            if appData.cities.isEmpty {
                ContentUnavailableView("No cities yet", systemImage: "globe", description: Text("Add cities on the World tab to preview time changes."))
                    .foregroundStyle(.primary, .secondary)
                    .padding()
            } else {
                ForEach(appData.cities) { city in
                    let holiday = holidayManager.holidayName(on: viewModel.displayNow, in: city.timeZoneId)
                
                    CityRowView(
                        now: viewModel.displayNow,
                        baseDate: viewModel.displayNow,
                        baseTimeZone: viewModel.baseTimeZone,
                        city: city,
                        holiday: holiday
                    )
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)

                    if city != appData.cities.last {
                        Divider()
                    }
                }
            }
        }
        .background(panelFill, in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(panelStroke, lineWidth: 1)
        )
        .padding(.horizontal)
    }

    private var bestTimeButton: some View {
        Button {
            showBestTimeSheet = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "person.3.fill")
                    .font(.system(size: 16, weight: .semibold))
                Text("Find best meeting time")
                    .font(.system(size: 17, weight: .semibold))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(.white)
            .padding()
            .background(Color.blue.opacity(0.8), in: RoundedRectangle(cornerRadius: 16))
        }
        .padding(.horizontal)
    }

    private func quickChip(_ title: String, offset: TimeInterval) -> some View {
        Button {
            withAnimation {
                viewModel.timeOffset = offset
            }
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(viewModel.timeOffset == offset && colorScheme == .dark ? .white : .primary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(viewModel.timeOffset == offset ? selectedChipFill : unselectedChipFill, in: Capsule())
        }
    }
}
