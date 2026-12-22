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
    @ScaledMetric(relativeTo: .largeTitle) private var heroClockSize: CGFloat = 44

    private var visibleCities: [City] {
        appData.visibleCities(matching: searchText)
    }

    private var canMoveRows: Bool {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !appData.hasPinnedCities && appData.selectedGroupId == nil
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                cityList
                    .dragDismissesKeyboard()
                    .searchable(text: $searchText, prompt: "Search cities or people")

                if storeManager.showsAds && AdMobConfig.isConfigured {
                    AdBannerView()
                }
            }
            .background(TZDesign.Colors.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear {
            switch ScreenshotScene.current {
            case .addCity: showAddSheet = true
            case .paywall: showPaywall = true
            default: break
            }
        }
        .sheet(isPresented: $showAddSheet) {
            AddCitySheet { newCity in
                appData.addCity(newCity)
            }
        }
        .sheet(isPresented: $showPaywall) {
            ProPaywallView(contextText: "Free supports up to 5 cities. Unlock Pro for unlimited cities and more.")
        }
        .sheet(isPresented: $showGroupsPaywall) {
            ProPaywallView(contextText: "Groups is a Pro feature. Unlock Pro to organize your cities.")
        }
        .sheet(item: $cityToEdit) { city in
            EditCitySheet(city: city) { updatedCity in
                appData.updateCity(updatedCity)
            }
        }
        .sheet(isPresented: $showManageGroupsSheet) {
            ManageGroupsSheet()
        }
    }

    private func plainRow<Content: View>(_ content: Content, top: CGFloat = 0, bottom: CGFloat = 0) -> some View {
        content
            .listRowInsets(EdgeInsets(top: top, leading: TZDesign.Spacing.screen, bottom: bottom, trailing: TZDesign.Spacing.screen))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }

    private var cityList: some View {
        List {
            plainRow(header, top: TZDesign.Spacing.xs, bottom: TZDesign.Spacing.m)
            plainRow(heroCard, bottom: TZDesign.Spacing.section)
            plainRow(citiesHeader, bottom: TZDesign.Spacing.s)
            groupSelector
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: TZDesign.Spacing.s, trailing: 0))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

            ForEach(visibleCities) { city in
                let holiday = holidayManager.holidayName(on: viewModel.displayNow, in: city.timeZoneId)
                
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
                .frame(height: 24)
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
            .listRowInsets(EdgeInsets(top: 4, leading: TZDesign.Spacing.screen, bottom: 10, trailing: TZDesign.Spacing.screen))
        } else if visibleCities.isEmpty {
            WorldNoResultsState()
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 4, leading: TZDesign.Spacing.screen, bottom: 10, trailing: TZDesign.Spacing.screen))
        }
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

    private var header: some View {
        VStack(alignment: .leading, spacing: TZDesign.Spacing.xxs) {
            Text(Self.greeting(for: viewModel.tick))
                .font(TZDesign.Typography.largeTitle)
                .foregroundStyle(TZDesign.Colors.label)
                .accessibilityAddTraits(.isHeader)
            Text(TimeFormatterService.shared.dateString(from: viewModel.tick, in: viewModel.baseTimeZone))
                .font(TZDesign.Typography.subheadline)
                .foregroundStyle(TZDesign.Colors.labelSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    static func greeting(for date: Date, calendar: Calendar = .current) -> String {
        switch calendar.component(.hour, from: date) {
        case 5..<12: return String(localized: "Good morning")
        case 12..<18: return String(localized: "Good afternoon")
        default: return String(localized: "Good evening")
        }
    }

    private var heroCard: some View {
        let hour = TZDayRuler.localHour(date: viewModel.displayNow, timeZone: viewModel.baseTimeZone)
        let isNight = DayPhase(hour: hour).isDark
        let ink: Color = (isNight || colorScheme == .dark) ? .white : Color(UIColor(hex: 0x13151A))

        return ZStack(alignment: .topLeading) {
            TZSkyArtwork(hour: hour)

            VStack(alignment: .leading, spacing: TZDesign.Spacing.xxs) {
                Label(viewModel.baseCityName, systemImage: "location.fill")
                    .font(TZDesign.Typography.subheadlineBold)
                    .foregroundStyle(ink.opacity(0.75))
                Text(TimeFormatterService.shared.timeString(from: viewModel.displayNow, in: viewModel.baseTimeZone))
                    .font(.system(size: heroClockSize, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(ink)
                    .contentTransition(.numericText())
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text(TimeFormatterService.shared.gmtOffsetString(timeZone: viewModel.baseTimeZone, at: viewModel.displayNow))
                    .font(TZDesign.Typography.caption)
                    .foregroundStyle(ink.opacity(0.7))
            }
            .padding(TZDesign.Spacing.l)
        }
        .frame(maxWidth: .infinity, minHeight: 170, alignment: .topLeading)
        .clipShape(RoundedRectangle(cornerRadius: TZDesign.Radius.largeTile, style: .continuous))
        .tzElevation()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Your time in \(viewModel.baseCityName): \(TimeFormatterService.shared.timeString(from: viewModel.displayNow, in: viewModel.baseTimeZone))")
    }

    private var citiesHeader: some View {
        HStack {
            Text("Your people & places")
                .font(TZDesign.Typography.screenTitle)
                .foregroundStyle(TZDesign.Colors.label)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            TZIconButton(systemImage: "plus", accessibilityLabel: "Add city") {
                if !appData.canAddAnotherCity(storeManager: storeManager) {
                    showPaywall = true
                } else {
                    showAddSheet = true
                }
            }
        }
    }

    private var groupSelector: some View {
        let pinnedUUID = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: TZDesign.Spacing.xs) {
                TZPill(title: "All", isSelected: appData.selectedGroupId == nil) {
                    appData.selectedGroupId = nil
                }
                TZPill(title: "Pinned", systemImage: "pin.fill", isSelected: appData.selectedGroupId == pinnedUUID) {
                    appData.selectedGroupId = pinnedUUID
                }
                ForEach(appData.groups) { group in
                    TZPill(verbatimTitle: group.name, emoji: group.emoji, isSelected: appData.selectedGroupId == group.id) {
                        appData.selectedGroupId = group.id
                    }
                }
                Button {
                    if storeManager.hasAccess(to: .groups) {
                        showManageGroupsSheet = true
                    } else {
                        showGroupsPaywall = true
                    }
                } label: {
                    HStack(spacing: TZDesign.Spacing.xxs) {
                        Image(systemName: "plus").font(.system(size: 12, weight: .bold))
                        Text("Group")
                        if !storeManager.hasAccess(to: .groups) { TZProBadge() }
                    }
                    .font(TZDesign.Typography.subheadlineBold)
                    .foregroundStyle(TZDesign.Colors.primary)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 36)
                    .overlay(Capsule().strokeBorder(TZDesign.Colors.primary.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, TZDesign.Spacing.screen)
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
        .padding(TZDesign.Spacing.m)
        .contentShape(RoundedRectangle(cornerRadius: TZDesign.Radius.card, style: .continuous))
        // Tap a card to edit it (swipe still works for pin and edit).
        .onTapGesture(perform: onEdit)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(Text("Opens details"))
        .accessibilityAction(named: "Edit", onEdit)
        .background(TZDesign.Colors.surface, in: RoundedRectangle(cornerRadius: TZDesign.Radius.card, style: .continuous))
        .overlay(rowOverlay)
        .tzElevation()
        .tzEntrance()
        .listRowInsets(EdgeInsets(top: 6, leading: TZDesign.Spacing.screen, bottom: 6, trailing: TZDesign.Spacing.screen))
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
            .tint(TZDesign.Colors.warning)

            Button(action: onEdit) {
                Label("Edit", systemImage: "pencil")
            }
            .tint(TZDesign.Colors.primary)
        }
    }

    private var rowOverlay: some View {
        RoundedRectangle(cornerRadius: TZDesign.Radius.card, style: .continuous)
            .stroke(city.isPinned ? TZDesign.Colors.warning.opacity(0.6) : TZDesign.Colors.separator,
                    lineWidth: city.isPinned ? TZDesign.Border.selected : TZDesign.Border.hairline)
            .overlay(alignment: .topTrailing) {
                if city.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(TZDesign.Colors.onPrimary)
                        .padding(5)
                        .background(TZDesign.Colors.warning, in: Circle())
                        .offset(x: 6, y: -6)
                        .accessibilityLabel("Pinned")
                }
            }
    }
}

private struct WorldEmptyState: View {
    let onAdd: () -> Void
    let onLoadSamples: () -> Void

    var body: some View {
        TZStateView(
            title: "Who do you want to keep in sync with?",
            message: "Add friends, family, clients or teammates and always know their local time.",
            primaryTitle: "Add a city",
            primaryAction: onAdd,
            secondaryTitle: "Try sample cities",
            secondaryAction: onLoadSamples
        ) {
            TZEmptyWorldArtwork()
        }
        // Inside a List row, borderless keeps each button's tap separate.
        .buttonStyle(.borderless)
    }
}

private struct WorldNoResultsState: View {
    var body: some View {
        TZStateView(
            title: "No matches",
            message: "Try a city, a country or a person's name."
        ) {
            TZMascot(mood: .thinking, size: 84, animated: false)
        }
    }
}
