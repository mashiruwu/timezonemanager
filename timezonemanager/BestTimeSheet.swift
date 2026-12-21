import Foundation
import SwiftUI

struct BestTimeSheet: View {
    let now: Date
    let baseCityName: String
    let baseTimeZone: TimeZone
    let cities: [City]
    let cachedHolidays: [String: [Holiday]]

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var storeManager: StoreManager
    @State private var durationMinutes: Int = 60
    @State private var stepMinutes: Int = 30
    @State private var horizonHours: Int = 48
    @State private var includeWeekends: Bool = true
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
            VStack(spacing: 0) {
                header
                if participants.count <= 1 {
                    emptyState
                } else {
                    suggestionList
                }
            }
            .navigationTitle("Best Time")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "person.3.sequence.fill")
                    .foregroundStyle(.blue)
                Text("\(participants.count) participants")
                    .font(.subheadline)
                Spacer()
                participantMenu
            }
            .padding(.horizontal)

            Stepper(value: $durationMinutes, in: 15...180, step: 15) {
                Text("Duration: \(durationMinutes) min")
            }
            .padding(.horizontal)

            HStack(spacing: 16) {
                Picker("Range", selection: $horizonHours) {
                    Text("Next 24h").tag(24)
                    Text("Next 48h").tag(48)
                }
                .pickerStyle(.segmented)

                Toggle("Weekends", isOn: $includeWeekends)
                    .toggleStyle(SwitchToggleStyle(tint: .blue))
            }
            .padding(.horizontal)

            HStack {
                Text("Week starts \(startOfWeek.rawValue)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
        .padding(.top, 8)
    }

    private var participantMenu: some View {
        Menu {
            Button("Select all") {
                selectedCityIDs = Set(cities.map(\.id))
            }
            Button("Clear selection") {
                selectedCityIDs.removeAll()
            }
            Divider()
            ForEach(cities) { city in
                Button {
                    if selectedCityIDs.contains(city.id) {
                        selectedCityIDs.remove(city.id)
                    } else {
                        selectedCityIDs.insert(city.id)
                    }
                } label: {
                    Label(
                        city.personName ?? city.name,
                        systemImage: selectedCityIDs.contains(city.id) ? "checkmark.circle.fill" : "circle"
                    )
                }
            }
        } label: {
            Label("Choose", systemImage: "person.crop.circle.badge.checkmark")
                .font(.subheadline.weight(.semibold))
        }
        .disabled(cities.isEmpty)
        .accessibilityLabel("Choose meeting participants")
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("Add at least one city to find a time that works for everyone.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var suggestionList: some View {
        List {
            Section {
                ForEach(suggestions) { suggestion in
                    SuggestionRow(
                        suggestion: suggestion,
                        baseTimeZone: baseTimeZone,
                        baseCityName: baseCityName,
                        participants: participants,
                        cachedHolidays: cachedHolidays,
                        isPro: storeManager.isPro
                    )
                }
            } header: {
                HStack {
                    Text("Top suggestions")
                    Spacer()
                    Text("\(participants.count) participants")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .listStyle(.insetGrouped)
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
