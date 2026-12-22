import Foundation
import SwiftUI

struct CityRowView: View {
    let now: Date
    let baseDate: Date
    let baseTimeZone: TimeZone
    let city: City
    var holiday: String? = nil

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
        let hoursOffset = TimeFormatterService.shared.getHoursOffset(
            baseDate: baseDate,
            baseTimeZone: baseTimeZone,
            targetTimeZone: tz
        )
        let contactStatus = TimeFormatterService.shared.getContactStatus(date: now, timeZone: tz, isPro: storeManager.isPro)
        let statusColor = TZDesign.Colors.status(contactStatus.color)
        let flag = city.emoji ?? CountryService.shared.flag(for: city.timeZoneId)
        let displayHoliday = storeManager.isPro ? holiday : nil
        let hasPerson = !(city.personName ?? "").isEmpty
        let gmt = TimeFormatterService.shared.gmtOffsetString(timeZone: tz, at: now)

        VStack(alignment: .leading, spacing: TZDesign.Spacing.s) {
            HStack(alignment: .center, spacing: TZDesign.Spacing.s) {
                Text(flag)
                    .font(.system(size: 24))
                    .frame(width: 46, height: 46)
                    .background(TZDesign.Illustration.tint(for: city.id.uuidString),
                                in: RoundedRectangle(cornerRadius: TZDesign.Radius.tile, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(hasPerson ? city.personName! : city.name)
                        .font(TZDesign.Typography.headline)
                        .foregroundStyle(TZDesign.Colors.label)
                        .lineLimit(1)
                    Text(hasPerson ? "\(city.name), \(city.country)" : city.country)
                        .font(TZDesign.Typography.footnote)
                        .foregroundStyle(TZDesign.Colors.labelSecondary)
                        .lineLimit(1)
                }

                Spacer(minLength: TZDesign.Spacing.xs)

                VStack(alignment: .trailing, spacing: 2) {
                    Text(TimeFormatterService.shared.timeString(from: now, in: tz))
                        .font(TZDesign.Typography.clock)
                        .foregroundStyle(TZDesign.Colors.label)
                        .contentTransition(.numericText())
                    HStack(spacing: 4) {
                        Text(dayOffset ?? "Today")
                            .foregroundStyle(dayOffset == nil ? TZDesign.Colors.labelTertiary : TZDesign.Colors.primary)
                        if let short = Self.shortOffset(from: baseTimeZone, to: tz, at: now) {
                            Text("· \(short)")
                                .foregroundStyle(TZDesign.Colors.labelTertiary)
                        }
                    }
                    .font(TZDesign.Typography.caption)
                }
            }

            TZDayRuler(date: now, timeZone: tz, workStart: workStartHour, workEnd: workEndHour)

            HStack(spacing: TZDesign.Spacing.xs) {
                HStack(spacing: 6) {
                    Circle().fill(statusColor).frame(width: 7, height: 7)
                    Text(contactStatus.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                .font(TZDesign.Typography.caption)
                .foregroundStyle(statusColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(statusColor.opacity(0.12), in: Capsule())
                .layoutPriority(1)

                if let holiday = displayHoliday {
                    Label(holiday, systemImage: "party.popper.fill")
                        .font(TZDesign.Typography.caption)
                        .foregroundStyle(TZDesign.Colors.info)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                Text(gmt)
                    .accessibilityLabel("\(hoursOffset), \(gmt)")
                    .font(TZDesign.Typography.caption)
                    .foregroundStyle(TZDesign.Colors.labelTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .accessibilityElement(children: .combine)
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
