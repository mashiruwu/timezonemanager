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

    @AppStorage("workStartHour") private var workStartHour: Int = 9
    @AppStorage("workEndHour") private var workEndHour: Int = 18
    @AppStorage("startOfWeek") private var startOfWeek: StartOfWeek = .monday

    private var participants: [(name: String, tz: TimeZone, city: City?)] {
        var map: [String: (String, TimeZone, City?)] = [:]
        map[baseTimeZone.identifier] = (baseCityName, baseTimeZone, nil)

        for city in cities {
            guard let tz = TimeZone(identifier: city.timeZoneId), map[tz.identifier] == nil else { continue }
            map[tz.identifier] = (city.personName ?? city.name, tz, city)
        }
        let values: [(name: String, tz: TimeZone, city: City?)] = map.values.map { $0 }
        return values.sorted { lhs, rhs in lhs.name < rhs.name }
    }

    private var totalParticipants: Int { participants.count }

    private var suggestions: [TimeSuggestion] {
        guard totalParticipants > 0 else { return [] }
        let start = nextAligned(date: now, stepMinutes: stepMinutes)
        let end = start.addingTimeInterval(TimeInterval(horizonHours * 3600))

        var all: [TimeSuggestion] = []
        var cursor = start
        while cursor < end {
            if !includeWeekends && isWeekend(cursor, in: baseTimeZone) {
                cursor = cursor.addingTimeInterval(TimeInterval(stepMinutes * 60))
                continue
            }

            let eval = evaluate(date: cursor, duration: durationMinutes, participants: participants)
            all.append(
                TimeSuggestion(
                    start: cursor,
                    durationMinutes: durationMinutes,
                    score: eval.score,
                    inNames: eval.inNames,
                    outNames: eval.outNames,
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

    private func evaluate(date: Date, duration: Int, participants: [(name: String, tz: TimeZone, city: City?)]) -> (score: Int, inNames: [String], outNames: [String]) {
        var inNames: [String] = []
        var outNames: [String] = []
        for participant in participants {
            if isWithinWorkHours(date: date, durationMinutes: duration, timeZone: participant.tz) {
                inNames.append(participant.name)
            } else {
                outNames.append(participant.name)
            }
        }
        return (inNames.count, inNames, outNames)
    }

    private func isWithinWorkHours(date: Date, durationMinutes: Int, timeZone: TimeZone) -> Bool {
        if workStartHour == workEndHour { return true }

        var cal = preferredCalendar(timeZone: timeZone)
        let localStart = date
        let localEnd = date.addingTimeInterval(TimeInterval(durationMinutes * 60))

        let startComponents = cal.dateComponents([.year, .month, .day, .hour, .minute], from: localStart)
        let endComponents = cal.dateComponents([.year, .month, .day, .hour, .minute], from: localEnd)
        guard let startHour = startComponents.hour,
              let startMinute = startComponents.minute,
              let endHour = endComponents.hour,
              let endMinute = endComponents.minute,
              let startDay = cal.date(from: DateComponents(year: startComponents.year, month: startComponents.month, day: startComponents.day)),
              let endDay = cal.date(from: DateComponents(year: endComponents.year, month: endComponents.month, day: endComponents.day)) else {
            return false
        }

        let startMin = startHour * 60 + startMinute
        let endMin = endHour * 60 + endMinute
        let workStart = workStartHour * 60
        let workEnd = workEndHour * 60

        if workStart < workEnd {
            return startDay == endDay && startMin >= workStart && endMin <= workEnd && endMin > startMin
        } else {
            return isWithinOvernightWorkHours(startMin: startMin, endMin: endMin, startDay: startDay, endDay: endDay, workStart: workStart, workEnd: workEnd)
        }
    }

    private func isWithinOvernightWorkHours(startMin: Int, endMin: Int, startDay: Date, endDay: Date, workStart: Int, workEnd: Int) -> Bool {
        if startDay == endDay {
            return startMin >= workStart || endMin <= workEnd
        }
        return startMin >= workStart && endMin <= workEnd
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
