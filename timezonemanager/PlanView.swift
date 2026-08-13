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

    private var scrubberSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            let offsetHours = viewModel.timeOffset / 3600
            Text("Previewing: \(TimeFormatterService.shared.suggestionTitleString(from: viewModel.displayNow, in: viewModel.baseTimeZone))")
                .font(.headline)
                .foregroundStyle(.primary)

            Slider(value: $viewModel.timeOffset, in: -86400...86400, step: 1800)
                .tint(.purple)

            Text("\(offsetHours > 0 ? "+" : "")\(String(format: "%.1f", offsetHours)) hours")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.primary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    quickChip("Now", offset: 0)
                    quickChip("+1h", offset: 3600)
                    quickChip("+3h", offset: 10800)
                    quickChip("+6h", offset: 21600)
                    quickChip("Tomorrow", offset: 86400)
                }
            }
        }
        .padding()
        .background(panelFill, in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(panelStroke, lineWidth: 1)
        )
        .padding(.horizontal)
    }

    private var citiesPreview: some View {
        VStack(spacing: 0) {
            if appData.cities.isEmpty {
                ContentUnavailableView("No cities yet", systemImage: "globe", description: Text("Add cities on the World tab to preview time changes."))
                    .foregroundStyle(.primary, .secondary)
                    .padding()
            } else {
                ForEach(appData.cities) { city in
                    let holiday = holidayManager.cachedHolidays[city.timeZoneId]?.first(where: {
                        Calendar.current.isDate($0.date, inSameDayAs: viewModel.displayNow)
                    })?.name
                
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
