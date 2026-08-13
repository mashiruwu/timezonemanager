import Foundation
import SwiftUI

struct CityRowView: View {
    let now: Date
    let baseDate: Date
    let baseTimeZone: TimeZone
    let city: City
    var holiday: String? = nil
    
    @EnvironmentObject private var storeManager: StoreManager

    var body: some View {
        let tz = TimeZone(identifier: city.timeZoneId) ?? .current
        let dayOffset = TimeFormatterService.shared.getDayOffset(
            baseDate: baseDate,
            baseTimeZone: baseTimeZone,
            targetDate: now,
            targetTimeZone: tz
        )
        let hoursOffset = TimeFormatterService.shared.getHoursOffset(
            baseDate: baseDate,
            baseTimeZone: baseTimeZone,
            targetTimeZone: tz
        )
        let contactStatus = TimeFormatterService.shared.getContactStatus(date: now, timeZone: tz, isPro: storeManager.isPro)
        let statusColor = color(for: contactStatus.color)
        let flag = city.emoji ?? CountryService.shared.flag(for: city.timeZoneId)
        let displayHoliday = storeManager.isPro ? holiday : nil

        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                if let person = city.personName, !person.isEmpty {
                    HStack(spacing: 6) {
                        Text(flag)
                        Text(person)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.primary)
                    }
                    Text("\(city.name), \(city.country)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    HStack(spacing: 6) {
                        Text(flag)
                        Text("\(city.name), \(city.country)")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.primary)
                    }
                }

                Text(contactStatus.text)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(statusColor)
                    .padding(.top, 2)
                    
                if let holiday = displayHoliday {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar.badge.exclamationmark")
                        Text(holiday)
                    }
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.purple)
                }
            }

            Spacer(minLength: 16)

            VStack(alignment: .trailing, spacing: 6) {
                Text(TimeFormatterService.shared.timeString(from: now, in: tz))
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.primary)

                let gmt = TimeFormatterService.shared.gmtOffsetString(timeZone: tz, at: now)
                Text("\(gmt) • \(dayOffset ?? "Today")")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(hoursOffset)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 8)
    }

    private func color(for name: String) -> Color {
        switch name {
        case "green": return .green
        case "blue": return .blue
        case "orange": return .orange
        case "red": return .red
        default: return .secondary
        }
    }
}
