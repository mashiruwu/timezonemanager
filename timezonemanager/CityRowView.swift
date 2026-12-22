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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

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
        // At accessibility text sizes the two lines stack, so nothing shrinks to "Ana…".
        let isAX = dynamicTypeSize.isAccessibilitySize
        let lines = isAX ? 3 : 1
        let layout = isAX
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: TZDesign.Spacing.xs))
            : AnyLayout(HStackLayout(spacing: TZDesign.Spacing.s))

        VStack(alignment: .leading, spacing: TZDesign.Spacing.s) {
            layout {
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
                        .lineLimit(lines)

                    HStack(spacing: 6) {
                        Circle().fill(statusColor).frame(width: 7, height: 7)
                        Text(verbatim: displayHoliday ?? contactStatus.text)
                            .foregroundStyle(displayHoliday == nil ? statusColor : TZDesign.Colors.info)
                            .layoutPriority(1)
                        if hasPerson {
                            Text("· \(city.name)")
                                .foregroundStyle(TZDesign.Colors.labelTertiary)
                        }
                    }
                    .font(TZDesign.Typography.caption)
                    .lineLimit(lines)
                }

                if !isAX { Spacer(minLength: TZDesign.Spacing.xs) }

                VStack(alignment: isAX ? .leading : .trailing, spacing: 3) {
                    Text(TimeFormatterService.shared.timeString(from: now, in: tz))
                        .font(TZDesign.Typography.clock)
                        .foregroundStyle(TZDesign.Colors.label)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                    if !whenText.isEmpty {
                        Text(whenText)
                            .font(TZDesign.Typography.caption)
                            .foregroundStyle(dayOffset == nil ? TZDesign.Colors.labelTertiary : TZDesign.Colors.primary)
                            .lineLimit(lines)
                    }
                }
            }

            if showsDayBar {
                TZDayRuler(date: now, timeZone: tz, workStart: workStartHour, workEnd: workEndHour, height: 8)
                    .padding(.leading, 42 + TZDesign.Spacing.s)
            }
        }
        // Combined children already read the status; no extra value (it was read twice).
        .accessibilityElement(children: .combine)
    }

    /// "+3h", "−2h", "+5h 30m"; nil when it's the same time.
    static func shortOffset(from base: TimeZone, to target: TimeZone, at date: Date) -> String? {
        PeopleClock.shortOffset(from: base, to: target, at: date)
    }
}
