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
    var isTopPick: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: TZDesign.Spacing.s) {
            HStack(alignment: .top, spacing: TZDesign.Spacing.xs) {
                VStack(alignment: .leading, spacing: 2) {
                    if isTopPick {
                        Label("Top pick", systemImage: "sparkles")
                            .font(TZDesign.Typography.sectionCaption)
                            .foregroundStyle(TZDesign.Colors.primary)
                            .textCase(.uppercase)
                    }
                    Text(titleForSuggestion())
                        .font(TZDesign.Typography.headline)
                        .foregroundStyle(TZDesign.Colors.label)
                    Text("Your time · \(baseCityName)")
                        .font(TZDesign.Typography.caption)
                        .foregroundStyle(TZDesign.Colors.labelTertiary)
                }
                Spacer()
                Text(LocalizedStringKey(suggestion.matchQuality))
                    .font(TZDesign.Typography.caption)
                    .foregroundStyle(qualityColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(qualityColor.opacity(0.12), in: Capsule())
            }

            VStack(spacing: 6) {
                ForEach(participants) { p in
                    let inWork = suggestion.inParticipantIDs.contains(p.id)
                    HStack(spacing: TZDesign.Spacing.xs) {
                        Image(systemName: inWork ? "checkmark.circle.fill" : "moon.zzz.fill")
                            .foregroundStyle(inWork ? TZDesign.Colors.success : TZDesign.Colors.warning)
                            .font(.system(size: 14))
                        Text(p.id == "base" ? String(localized: "You") : (p.city?.personName ?? p.name))
                            .font(p.id == "base" ? TZDesign.Typography.subheadlineBold : TZDesign.Typography.subheadline)
                            .foregroundStyle(TZDesign.Colors.label)
                            .lineLimit(1)
                        Spacer()
                        Text(timeRangeString(date: suggestion.start, duration: suggestion.durationMinutes, in: p.tz))
                            .font(TZDesign.Typography.subheadline.monospacedDigit())
                            .foregroundStyle(TZDesign.Colors.labelSecondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(inWork ? "in working hours" : "outside working hours")
                }
            }
            .padding(TZDesign.Spacing.s)
            .background(TZDesign.Colors.surfaceSecondary, in: RoundedRectangle(cornerRadius: TZDesign.Radius.tile, style: .continuous))

            if isPro {
                let overlappingHolidays = getHolidaysForSuggestion()
                ForEach(overlappingHolidays, id: \.name) { holiday in
                    Label("Holiday for \(holiday.location): \(holiday.name)", systemImage: "party.popper.fill")
                        .font(TZDesign.Typography.caption)
                        .foregroundStyle(TZDesign.Colors.info)
                }
            }

            ShareLink(item: generateShareText()) {
                Label("Share this time", systemImage: "square.and.arrow.up")
                    .font(TZDesign.Typography.subheadlineBold)
                    .foregroundStyle(TZDesign.Colors.primary)
                    .frame(maxWidth: .infinity, minHeight: TZDesign.Spacing.minTap)
                    .background(TZDesign.Colors.primarySoft, in: RoundedRectangle(cornerRadius: TZDesign.Radius.tile, style: .continuous))
            }
        }
        .tzCard()
        .overlay(
            RoundedRectangle(cornerRadius: TZDesign.Radius.card, style: .continuous)
                .stroke(isTopPick ? TZDesign.Colors.primary : .clear, lineWidth: TZDesign.Border.selected)
        )
    }

    private var qualityColor: Color {
        if suggestion.matchQuality == "Great match" { return TZDesign.Colors.success }
        if suggestion.matchQuality == "Good match" { return TZDesign.Colors.warning }
        return TZDesign.Colors.error
    }

    private func titleForSuggestion() -> String {
        let startStr = TimeFormatterService.shared.suggestionTitleString(from: suggestion.start, in: baseTimeZone)
        let endStr = TimeFormatterService.shared.timeString(from: suggestion.start.addingTimeInterval(TimeInterval(suggestion.durationMinutes * 60)), in: baseTimeZone)
        return "\(startStr) – \(endStr)"
    }

    private func timeRangeString(date: Date, duration: Int, in tz: TimeZone) -> String {
        let start = TimeFormatterService.shared.timeString(from: date, in: tz)
        let end = TimeFormatterService.shared.timeString(from: date.addingTimeInterval(TimeInterval(duration * 60)), in: tz)
        return "\(start)-\(end)"
    }
    
    private func generateShareText() -> String {
        var text = String(localized: "Suggested time:") + "\n\n"
        for p in participants {
            let label = p.city?.personName ?? p.name
            let timeStr = TimeFormatterService.shared.suggestionTitleString(from: suggestion.start, in: p.tz)
            text += "\(label): \(timeStr)\n"
        }
        text += "\n" + String(localized: "Planned with Timezone Easy")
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
