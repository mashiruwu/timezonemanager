import Foundation
import SwiftUI

struct BestTimeSheet: View {
    /// Fixed when the sheet opens, so clock ticks don't redo the search.
    private let now: Date
    let baseCityName: String
    let baseTimeZone: TimeZone
    let cities: [City]
    let cachedHolidays: [String: [Holiday]]

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var storeManager: StoreManager
    @State private var durationMinutes: Int = 60
    @State private var stepMinutes: Int = 30
    @State private var horizonHours: Int = 48
    @State private var includeWeekends: Bool = !WorkWeek.weekendsOff
    @State private var selectedCityIDs: Set<City.ID>

    @AppStorage("workStartHour") private var workStartHour: Int = 9
    @AppStorage("workEndHour") private var workEndHour: Int = 18
    @AppStorage("startOfWeek") private var startOfWeek: StartOfWeek = .monday

    init(now: Date, baseCityName: String, baseTimeZone: TimeZone, cities: [City], cachedHolidays: [String: [Holiday]]) {
        self.now = now
        self.baseCityName = baseCityName
        self.baseTimeZone = baseTimeZone
        self.cities = cities
        self.cachedHolidays = cachedHolidays
        self._selectedCityIDs = State(initialValue: Set(cities.map(\.id)))
    }

    private var participants: [MeetingParticipant] {
        let base = MeetingParticipant(id: "base", name: baseCityName, tz: baseTimeZone, city: nil)
        let selected = cities.compactMap { city -> MeetingParticipant? in
            guard selectedCityIDs.contains(city.id), let timeZone = TimeZone(identifier: city.timeZoneId) else { return nil }
            return MeetingParticipant(id: city.id.uuidString, name: city.personName ?? city.name, tz: timeZone, city: city)
        }
        .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        return [base] + selected
    }

    private var totalParticipants: Int { participants.count }

    private var suggestions: [TimeSuggestion] {
        let participants = self.participants
        let totalParticipants = participants.count
        guard totalParticipants > 0 else { return [] }
        let start = nextAligned(date: now, stepMinutes: stepMinutes)
        let end = start.addingTimeInterval(TimeInterval(horizonHours * 3600))

        var all: [TimeSuggestion] = []
        var cursor = start
        while cursor < end {
            if !includeWeekends && participants.contains(where: { isWeekend(cursor, in: $0.tz) }) {
                cursor = cursor.addingTimeInterval(TimeInterval(stepMinutes * 60))
                continue
            }

            let eval = evaluate(date: cursor, duration: durationMinutes, participants: participants)
            all.append(
                TimeSuggestion(
                    start: cursor,
                    durationMinutes: durationMinutes,
                    score: eval.score,
                    inParticipantIDs: eval.inParticipantIDs,
                    totalParticipants: totalParticipants
                )
            )
            cursor = cursor.addingTimeInterval(TimeInterval(stepMinutes * 60))
        }

        return pickBestSuggestions(from: all)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: TZDesign.Spacing.section) {
                    controls
                    if participants.count <= 1 {
                        emptyState
                    } else {
                        suggestionList
                    }
                }
                .padding(.horizontal, TZDesign.Spacing.screen)
                .padding(.vertical, TZDesign.Spacing.m)
            }
            .background(TZDesign.Colors.background.ignoresSafeArea())
            .navigationTitle("Best meeting time")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: TZDesign.Spacing.m) {
            TZSectionHeader(title: "Who's joining")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: TZDesign.Spacing.xs) {
                    // You're always in the meeting.
                    TZPill(title: "You", systemImage: "location.fill", isSelected: true) {}
                        .allowsHitTesting(false)
                    ForEach(cities) { city in
                        TZPill(
                            verbatimTitle: city.personName ?? city.name,
                            emoji: city.emoji ?? CountryService.shared.flag(for: city.timeZoneId),
                            isSelected: selectedCityIDs.contains(city.id)
                        ) {
                            if selectedCityIDs.contains(city.id) {
                                selectedCityIDs.remove(city.id)
                            } else {
                                selectedCityIDs.insert(city.id)
                            }
                        }
                    }
                }
                .padding(.horizontal, TZDesign.Spacing.m)
            }
            .padding(.horizontal, -TZDesign.Spacing.m)

            Divider()

            Stepper(value: $durationMinutes, in: 15...180, step: 15) {
                Label { Text("Length: \(Self.durationLabel(durationMinutes))") } icon: {
                    TZRowIcon(systemImage: "hourglass", tint: TZDesign.Illustration.lavender)
                }
            }

            Picker("Range", selection: $horizonHours) {
                Text("Next 24 hours").tag(24)
                Text("Next 48 hours").tag(48)
            }
            .pickerStyle(.segmented)

            Toggle(isOn: $includeWeekends) {
                Label { Text("Include weekends") } icon: {
                    TZRowIcon(systemImage: "sun.max.fill", tint: TZDesign.Illustration.butter)
                }
            }
        }
        .font(TZDesign.Typography.body)
        .tint(TZDesign.Colors.primary)
        .tzCard()
    }

    static func durationLabel(_ minutes: Int) -> String {
        let h = minutes / 60, m = minutes % 60
        if h == 0 { return String(localized: "\(m) min") }
        return m == 0 ? String(localized: "\(h)h") : String(localized: "\(h)h \(m)m")
    }

    private var emptyState: some View {
        TZStateView(
            title: "Pick at least one person",
            message: "Choose who's joining above and we'll find times inside everyone's working hours."
        ) {
            TZMascot(mood: .thinking, size: 90, animated: false)
        }
    }

    private var suggestionList: some View {
        VStack(alignment: .leading, spacing: TZDesign.Spacing.s) {
            TZSectionHeader(title: "Suggestions")
            ForEach(Array(suggestions.enumerated()), id: \.element.id) { index, suggestion in
                SuggestionRow(
                    suggestion: suggestion,
                    baseTimeZone: baseTimeZone,
                    baseCityName: baseCityName,
                    participants: participants,
                    cachedHolidays: cachedHolidays,
                    isPro: storeManager.isPro,
                    isTopPick: index == 0
                )
                .tzEntrance(delay: Double(min(index, 5)) * 0.04)
            }
        }
    }

    private func nextAligned(date: Date, stepMinutes: Int) -> Date {
        let interval = TimeInterval(stepMinutes * 60)
        let time = date.timeIntervalSinceReferenceDate
        let rounded = ceil(time / interval) * interval
        return Date(timeIntervalSinceReferenceDate: rounded)
    }

    private func evaluate(date: Date, duration: Int, participants: [MeetingParticipant]) -> (score: Int, inParticipantIDs: Set<String>) {
        var inParticipantIDs: Set<String> = []
        for participant in participants {
            if DefaultAvailabilityProvider.shared.isWorkingHours(for: date, durationMinutes: duration, in: participant.tz) {
                inParticipantIDs.insert(participant.id)
            }
        }
        return (inParticipantIDs.count, inParticipantIDs)
    }

    private func pickBestSuggestions(from suggestions: [TimeSuggestion]) -> [TimeSuggestion] {
        let sorted = suggestions.sorted { lhs, rhs in
            if lhs.score != rhs.score { return lhs.score > rhs.score }
            return lhs.start < rhs.start
        }

        var picked: [TimeSuggestion] = []
        let minSpacing: TimeInterval = 90 * 60
        for suggestion in sorted {
            if picked.count >= 8 { break }
            if picked.first(where: { abs($0.start.timeIntervalSince(suggestion.start)) < minSpacing }) == nil {
                picked.append(suggestion)
            }
        }
        return picked
    }

    private func isWeekend(_ date: Date, in timeZone: TimeZone) -> Bool {
        var calendar = preferredCalendar(timeZone: timeZone)
        return calendar.isDateInWeekend(date)
    }

    private func preferredCalendar(timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.firstWeekday = startOfWeek == .sunday ? 1 : 2
        return calendar
    }
}
