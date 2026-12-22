import Foundation
import SwiftUI

/// One person or place. Two lines only:
///   Name ............................ Time
///   ● Status · City ........ Tomorrow · +3h
/// The 24h day bar is optional (shown on Plan, where comparing matters).
struct CityRowView: View {
    let now: Date
    let baseDate: Date
    let baseTimeZone: TimeZone
    let city: City
    var holiday: String? = nil
    var showsDayBar: Bool = false

    @EnvironmentObject private var storeManager: StoreManager
    @AppStorage("workStartHour") private var workStartHour: Int = 9
    @AppStorage("workEndHour") private var workEndHour: Int = 18

    var body: some View {
        let tz = TimeZone(identifier: city.timeZoneId) ?? .current
        let dayOffset = TimeFormatterService.shared.getDayOffset(
            baseDate: baseDate,
            baseTimeZone: baseTimeZone,
            targetDate: now,
            targetTimeZone: tz
        )
        let contactStatus = TimeFormatterService.shared.getContactStatus(date: now, timeZone: tz, isPro: storeManager.isPro)
        let statusColor = TZDesign.Colors.status(contactStatus.color)
        let flag = city.emoji ?? CountryService.shared.flag(for: city.timeZoneId)
        let displayHoliday = storeManager.isPro ? holiday : nil
        let hasPerson = !(city.personName ?? "").isEmpty
        let offset = Self.shortOffset(from: baseTimeZone, to: tz, at: now)
        let whenText = [dayOffset, offset].compactMap { $0 }.joined(separator: " · ")

        VStack(alignment: .leading, spacing: TZDesign.Spacing.s) {
            HStack(spacing: TZDesign.Spacing.s) {
                Text(flag)
                    .font(.system(size: 22))
                    .frame(width: 42, height: 42)
                    .background(TZDesign.Illustration.tint(for: city.id.uuidString),
                                in: RoundedRectangle(cornerRadius: TZDesign.Radius.tile, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(hasPerson ? city.personName! : city.name)
                        .font(TZDesign.Typography.headline)
                        .foregroundStyle(TZDesign.Colors.label)
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        Circle().fill(statusColor).frame(width: 7, height: 7)
                        Text(Self.shortStatus(displayHoliday ?? contactStatus.text))
                            .foregroundStyle(displayHoliday == nil ? statusColor : TZDesign.Colors.info)
                            .layoutPriority(1)
                        if hasPerson {
                            Text("· \(city.name)")
                                .foregroundStyle(TZDesign.Colors.labelTertiary)
                        }
                    }
                    .font(TZDesign.Typography.caption)
                    .lineLimit(1)
                }

                Spacer(minLength: TZDesign.Spacing.xs)

                VStack(alignment: .trailing, spacing: 3) {
                    Text(TimeFormatterService.shared.timeString(from: now, in: tz))
                        .font(TZDesign.Typography.clock)
                        .foregroundStyle(TZDesign.Colors.label)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                    if !whenText.isEmpty {
                        Text(whenText)
                            .font(TZDesign.Typography.caption)
                            .foregroundStyle(dayOffset == nil ? TZDesign.Colors.labelTertiary : TZDesign.Colors.primary)
                            .lineLimit(1)
                    }
                }
            }

            if showsDayBar {
                TZDayRuler(date: now, timeZone: tz, workStart: workStartHour, workEnd: workEndHour, height: 8)
                    .padding(.leading, 42 + TZDesign.Spacing.s)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(contactStatus.text)
    }

    /// "Likely sleeping • Avoid" → "Likely sleeping" (the advice is implied by the colour).
    static func shortStatus(_ text: String) -> String {
        let head = text.components(separatedBy: " • ").first ?? text
        switch head {
        case "Likely sleeping": return "Sleeping"
        case "Good work time": return "Working"
        case "Outside working hours": return "Off work"
        case "Personal time": return "Free time"
        default: return head
        }
    }

    /// "+3h", "−2h", "+5h 30m"; nil when it's the same time.
    static func shortOffset(from base: TimeZone, to target: TimeZone, at date: Date) -> String? {
        let diff = target.secondsFromGMT(for: date) - base.secondsFromGMT(for: date)
        guard diff != 0 else { return nil }
        let sign = diff > 0 ? "+" : "−"
        let minutes = abs(diff) / 60
        let h = minutes / 60, m = minutes % 60
        return m == 0 ? "\(sign)\(h)h" : "\(sign)\(h)h \(m)m"
    }
}
