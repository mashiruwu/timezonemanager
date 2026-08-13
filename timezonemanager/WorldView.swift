import SwiftUI

struct WorldView: View {
    @ObservedObject var viewModel: TimezoneViewModel
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var appData: AppDataStore
    @EnvironmentObject private var holidayManager: HolidayManager
    @State private var showAddSheet: Bool = false
    @State private var showPaywall: Bool = false
    @State private var searchText: String = ""
    @State private var cityToEdit: City? = nil
    @State private var showManageGroupsSheet: Bool = false
    @State private var showGroupsPaywall: Bool = false

    private var visibleCities: [City] {
        appData.visibleCities(matching: searchText)
    }

    private var canMoveRows: Bool {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !appData.hasPinnedCities && appData.selectedGroupId == nil
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                background.ignoresSafeArea()

                VStack(alignment: .leading, spacing: 14) {
                    header
                        .padding(.top, 14)
                        .padding(.horizontal, 16)

                    timezoneCard
                        .padding(.horizontal, 16)

                    HStack {
                        Text("Your cities")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(primaryText)
                            .padding(.horizontal, 16)
                            .padding(.top, 4)
                        Spacer()
                        floatingAddButton
                            .padding(.horizontal, 16)
                    }

                    groupSelector

                    cityList
                        .searchable(text: $searchText, prompt: "Search cities or people")

                    if !storeManager.hasAccess(to: .removeAds) {
                        AdBannerView()
                    }
                }
            }

        }
        .sheet(isPresented: $showAddSheet) {
            AddCitySheet { newCity in
                appData.addCity(newCity)
                Task {
                    await holidayManager.fetchHolidays(for: Calendar.current.component(.year, from: Date()), cities: appData.cities)
                }
            }
        }
        .sheet(isPresented: $showPaywall) {
            ProPaywallView(contextText: "Free supports up to 5 cities. Unlock Pro for unlimited cities and more.")
        }
        .sheet(isPresented: $showGroupsPaywall) {
            ProPaywallView(contextText: "Groups is a Pro feature. Unlock Pro to organize your cities.")
        }
        .sheet(item: $cityToEdit) { city in
            EditCitySheet(city: editBinding(for: city))
        }
        .sheet(isPresented: $showManageGroupsSheet) {
            ManageGroupsSheet()
        }
    }

    private var cityList: some View {
        List {
            ForEach(visibleCities) { city in
                let holiday = holidayManager.cachedHolidays[city.timeZoneId]?.first(where: {
                    Calendar.current.isDate($0.date, inSameDayAs: viewModel.displayNow)
                })?.name
                
                WorldCityListRow(
                    now: viewModel.displayNow,
                    baseTimeZone: viewModel.baseTimeZone,
                    city: city,
                    holiday: holiday,
                    onTogglePin: { appData.togglePin(for: city) },
                    onEdit: { cityToEdit = city }
                )
                .moveDisabled(!canMoveRows)
            }
            .onDelete(perform: deleteVisibleCities)
            .onMove(perform: moveVisibleCitiesIfAllowed)

            stateRow

            Color.clear
                .frame(height: 90)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    @ViewBuilder
    private var stateRow: some View {
        if appData.cities.isEmpty {
            WorldEmptyState(
                onAdd: { showAddSheet = true },
                onLoadSamples: { appData.loadSampleCities() }
            )
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
        } else if visibleCities.isEmpty {
            WorldNoResultsState()
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
        }
    }

    private func editBinding(for city: City) -> Binding<City> {
        Binding(
            get: {
                appData.cities.first(where: { $0.id == city.id }) ?? city
            },
            set: { updatedCity in
                cityToEdit = updatedCity
                appData.updateCity(updatedCity)
            }
        )
    }

    private func deleteVisibleCities(at offsets: IndexSet) {
        let cities = visibleCities
        let ids = offsets.compactMap { index in
            cities.indices.contains(index) ? cities[index].id : nil
        }
        appData.removeCities(withIDs: ids)
    }

    private func moveVisibleCitiesIfAllowed(from source: IndexSet, to destination: Int) {
        guard canMoveRows else { return }
        appData.moveCities(from: source, to: destination)
    }

    private var background: some View {
        ZStack {
            LinearGradient(
                colors: backgroundColors,
                startPoint: .top,
                endPoint: .bottom
            )

            RadialGradient(
                colors: [Color.purple.opacity(colorScheme == .dark ? 0.22 : 0.12), .clear],
                center: .topLeading,
                startRadius: 60,
                endRadius: 420
            )
            .blendMode(.screen)

            RadialGradient(
                colors: [Color.blue.opacity(colorScheme == .dark ? 0.18 : 0.1), .clear],
                center: .topTrailing,
                startRadius: 60,
                endRadius: 480
            )
            .blendMode(.screen)
        }
    }

    private var backgroundColors: [Color] {
        colorScheme == .dark
            ? [Color.black, Color.black.opacity(0.92), Color.black.opacity(0.86)]
            : [Color(.systemBackground), Color(.secondarySystemBackground), Color(.systemBackground)]
    }

    private var primaryText: Color {
        colorScheme == .dark ? .white : Color(.label)
    }

    private var secondaryText: Color {
        colorScheme == .dark ? .white.opacity(0.7) : Color(.secondaryLabel)
    }

    private var tertiaryText: Color {
        colorScheme == .dark ? .white.opacity(0.65) : Color(.tertiaryLabel)
    }

    private var accentGradient: LinearGradient {
        LinearGradient(
            colors: [Color.blue.opacity(0.95), Color.purple.opacity(0.95)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Welcome back")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(primaryText)
                .background(alignment: .bottomLeading) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(accentGradient)
                        .frame(width: 150, height: 4)
                        .offset(y: 8)
                }
        }
        .padding(.bottom, 14)
    }

    private var timezoneCard: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Your timezone")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(secondaryText)

                Text(viewModel.baseCityName)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(primaryText)

                Text(TimeFormatterService.shared.gmtOffsetString(timeZone: viewModel.baseTimeZone, at: viewModel.displayNow))
                    .font(.footnote)
                    .foregroundStyle(tertiaryText)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                Text(TimeFormatterService.shared.timeString(from: viewModel.displayNow, in: viewModel.baseTimeZone))
                    .font(.system(size: 32, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(primaryText)

                Text(TimeFormatterService.shared.dateString(from: viewModel.displayNow, in: viewModel.baseTimeZone))
                    .font(.footnote)
                    .foregroundStyle(tertiaryText)
            }
        }
        .padding(.bottom, 14)
    }

    private var floatingAddButton: some View {
        Button {
            if !appData.canAddAnotherCity(storeManager: storeManager) {
                showPaywall = true
            } else {
                showAddSheet = true
            }
        } label: {
            ZStack {
                Circle()
                    .fill(accentGradient)
                    .frame(width: 36, height: 36)


                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .accessibilityLabel("Add city")
    }

    private var groupSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                GroupChip(
                    title: "All",
                    emoji: nil,
                    isSelected: appData.selectedGroupId == nil,
                    action: { appData.selectedGroupId = nil }
                )

                let pinnedUUID = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!
                GroupChip(
                    title: "Pinned",
                    emoji: "📌",
                    isSelected: appData.selectedGroupId == pinnedUUID,
                    action: { appData.selectedGroupId = pinnedUUID }
                )
                
                ForEach(appData.groups) { group in
                    GroupChip(
                        title: group.name,
                        emoji: group.emoji,
                        isSelected: appData.selectedGroupId == group.id,
                        action: { appData.selectedGroupId = group.id }
                    )
                }

                Button {
                    if storeManager.hasAccess(to: .groups) {
                        showManageGroupsSheet = true
                    } else {
                        showGroupsPaywall = true
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .bold))
                        Text("Group")
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color(.secondarySystemBackground))
                    .foregroundColor(storeManager.hasAccess(to: .groups) ? .blue : .purple)
                    .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

private struct GroupChip: View {
    let title: String
    let emoji: String?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let emoji = emoji {
                    Text(emoji)
                }
                Text(title)
            }
            .font(.system(size: 14, weight: .semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(isSelected ? Color.blue : Color(.secondarySystemBackground))
            .foregroundColor(isSelected ? .white : .primary)
            .clipShape(Capsule())
        }
    }
}

private struct WorldCityListRow: View {
    let now: Date
    let baseTimeZone: TimeZone
    let city: City
    let holiday: String?
    let onTogglePin: () -> Void
    let onEdit: () -> Void

    var body: some View {
        CityRowView(
            now: now,
            baseDate: now,
            baseTimeZone: baseTimeZone,
            city: city,
            holiday: holiday
        )
        .contentShape(Rectangle())
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(rowFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(rowOverlay)
        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .swipeActions(edge: .leading) {
            Button {
                withAnimation {
                    onTogglePin()
                }
            } label: {
                Label(city.isPinned ? "Unpin" : "Pin", systemImage: city.isPinned ? "pin.slash" : "pin")
            }
            .tint(.orange)

            Button(action: onEdit) {
                Label("Edit", systemImage: "pencil")
            }
            .tint(.blue)
        }
    }

    private var rowOverlay: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(city.isPinned ? Color.orange.opacity(0.55) : rowStroke, lineWidth: city.isPinned ? 1.5 : 1)
            .overlay(alignment: .topTrailing) {
                if city.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.orange)
                        .padding(8)
                        .accessibilityLabel("Pinned")
                }
            }
    }

    private var rowFill: Color {
        Color(.secondarySystemBackground).opacity(0.82)
    }

    private var rowStroke: Color {
        Color(.separator).opacity(0.45)
    }
}

private struct WorldEmptyState: View {
    let onAdd: () -> Void
    let onLoadSamples: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color(.secondarySystemBackground))
                    .frame(width: 96, height: 96)

                Image(systemName: "globe")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(.secondary)
            }

            Text("Who do you want to keep in sync with?")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)

            Text("Add cities, friends, family, clients, or teammates and instantly know their local time.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)

            HStack {
                Button(action: onAdd) {
                    Text("Add a city")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color(.tertiarySystemBackground), in: Capsule())
                }

                Button(action: onLoadSamples) {
                    Text("Try sample cities")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.blue)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.blue.opacity(0.12), in: Capsule())
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color(.separator).opacity(0.45), lineWidth: 1)
        )
    }
}

private struct WorldNoResultsState: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.secondary)

            Text("No matching cities")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.primary)

            Text("Try a city, country, or person name.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color(.separator).opacity(0.45), lineWidth: 1)
        )
    }
}
