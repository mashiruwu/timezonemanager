import Foundation
import SwiftUI
import Combine

struct TimeSuggestion: Identifiable, Equatable {
    var id = UUID()
    let start: Date
    let durationMinutes: Int
    let score: Int
    let inNames: [String]
    let outNames: [String]
    let totalParticipants: Int
    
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
    let participants: [(name: String, tz: TimeZone, city: City?)]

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
                    ForEach(participants, id: \.tz.identifier) { p in
                        let inWork = suggestion.inNames.contains(p.name)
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
}
