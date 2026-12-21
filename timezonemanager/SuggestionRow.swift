import Foundation
import SwiftUI
import Combine

struct MeetingParticipant: Identifiable {
    let id: String
    let name: String
    let tz: TimeZone
    let city: City?
}

struct TimeSuggestion: Identifiable, Equatable {
    let start: Date
    let durationMinutes: Int
    let score: Int
    let inParticipantIDs: Set<String>
    let totalParticipants: Int

    var id: String { "\(start.timeIntervalSinceReferenceDate)-\(durationMinutes)" }
    
    var matchQuality: String {
        let ratio = Double(score) / Double(totalParticipants)
        if ratio == 1.0 { return "Great match" }
        if ratio >= 0.5 { return "Good match" }
        return "Not ideal"
    }
}

struct SuggestionRow: View {
    let suggestion: TimeSuggestion
    let baseTimeZone: TimeZone
    let baseCityName: String
    let participants: [MeetingParticipant]
    let cachedHolidays: [String: [Holiday]]
    let isPro: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(titleForSuggestion())
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.primary)
                Spacer()
                
                Text(suggestion.matchQuality)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(qualityColor)
            }
            Text("In working hours for \(suggestion.score)/\(participants.count)")
                .font(.caption)
                .foregroundStyle(.secondary)

            // Compact participant times row
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(participants) { p in
                        let inWork = suggestion.inParticipantIDs.contains(p.id)
                        HStack(spacing: 6) {
                            Circle()
                                .fill(inWork ? Color.green : Color.orange)
                                .frame(width: 6, height: 6)
                            Text("\(p.city?.personName ?? p.name): \(timeRangeString(date: suggestion.start, duration: suggestion.durationMinutes, in: p.tz))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(Color.gray.opacity(0.08), in: Capsule())
                    }
                }
                .padding(.top, 2)
            }
            
            if isPro {
                let overlappingHolidays = getHolidaysForSuggestion()
                if !overlappingHolidays.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(overlappingHolidays, id: \.name) { holiday in
                            HStack(spacing: 4) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                Text("Holiday in \(holiday.location): \(holiday.name)")
                            }
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.purple)
                        }
                    }
                    .padding(.top, 2)
                }
            }
            
            ShareLink(item: generateShareText()) {
                HStack {
                    Image(systemName: "square.and.arrow.up")
                    Text("Share this time")
                }
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.blue.opacity(0.1), in: Capsule())
                .foregroundStyle(.blue)
            }
            .padding(.top, 4)
        }
        .padding(.vertical, 6)
    }

    private var qualityColor: Color {
        if suggestion.matchQuality == "Great match" { return .green }
        if suggestion.matchQuality == "Good match" { return .orange }
        return .red
    }

    private func titleForSuggestion() -> String {
        let startStr = TimeFormatterService.shared.suggestionTitleString(from: suggestion.start, in: baseTimeZone)
        let endStr = TimeFormatterService.shared.timeString(from: suggestion.start.addingTimeInterval(TimeInterval(suggestion.durationMinutes * 60)), in: baseTimeZone)
        return "\(startStr) - \(endStr) (\(baseCityName))"
    }

    private func timeRangeString(date: Date, duration: Int, in tz: TimeZone) -> String {
        let start = TimeFormatterService.shared.timeString(from: date, in: tz)
        let end = TimeFormatterService.shared.timeString(from: date.addingTimeInterval(TimeInterval(duration * 60)), in: tz)
        return "\(start)-\(end)"
    }
    
    private func generateShareText() -> String {
        var text = "Suggested time:\n\n"
        for p in participants {
            let label = p.city?.personName ?? p.name
            let timeStr = TimeFormatterService.shared.suggestionTitleString(from: suggestion.start, in: p.tz)
            text += "\(label): \(timeStr)\n"
        }
        text += "\nGenerated with TimezoneManager"
        return text
    }

    private func getHolidaysForSuggestion() -> [(name: String, location: String)] {
        var foundHolidays: [(name: String, location: String)] = []
        let calendar = Calendar.current
        
        for p in participants {
            if let cityHolidays = cachedHolidays[p.tz.identifier] {
                // Calculate participant's local date for the suggestion start
                let localStart = p.tz.secondsFromGMT(for: suggestion.start)
                let localDate = suggestion.start.addingTimeInterval(TimeInterval(localStart))
                
                if let holiday = cityHolidays.first(where: {
                    // Check if holiday matches year, month, day (it's safe to compare the Date objects if they are standard yyyy-MM-dd)
                    calendar.isDate($0.date, inSameDayAs: suggestion.start) || 
                    // Fallback to string comparison for robustness since timezones differ
                    isSameDay(date1: $0.date, date2: suggestion.start, in: p.tz)
                }) {
                    foundHolidays.append((name: holiday.name, location: p.city?.personName ?? p.name))
                }
            }
        }
        
        return foundHolidays
    }
    
    private func isSameDay(date1: Date, date2: Date, in tz: TimeZone) -> Bool {
        var cal = Calendar.current
        cal.timeZone = tz
        let comp1 = cal.dateComponents([.year, .month, .day], from: date1)
        let comp2 = cal.dateComponents([.year, .month, .day], from: date2)
        return comp1.year == comp2.year && comp1.month == comp2.month && comp1.day == comp2.day
    }
}
