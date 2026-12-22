import Testing
import Foundation
@testable import timezonemanager

/// Time math: odd offsets, the date line, DST, weekends and the clock tick.
@MainActor
@Suite(.serialized)
struct TimeMathTests {
    private let defaults = UserDefaults.standard
    private let keys = ["workStartHour", "workEndHour", "is24HourFormat", "showSeconds", WorkWeek.weekendsOffKey]

    private func withSettings(start: Int = 9, end: Int = 18, is24h: Bool = true, weekendsOff: Bool = true, _ body: () -> Void) {
        let saved = keys.map { defaults.object(forKey: $0) }
        defaults.set(start, forKey: "workStartHour")
        defaults.set(end, forKey: "workEndHour")
        defaults.set(is24h, forKey: "is24HourFormat")
        defaults.set(false, forKey: "showSeconds")
        defaults.set(weekendsOff, forKey: WorkWeek.weekendsOffKey)
        body()
        for (key, value) in zip(keys, saved) {
            if let value { defaults.set(value, forKey: key) } else { defaults.removeObject(forKey: key) }
        }
    }

    private func date(_ y: Int, _ mo: Int, _ d: Int, _ h: Int, _ mi: Int = 0, in tz: String = "UTC") -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: tz)!
        return cal.date(from: DateComponents(year: y, month: mo, day: d, hour: h, minute: mi))!
    }

    private func tz(_ id: String) -> TimeZone { TimeZone(identifier: id)! }

    // MARK: Clock tick

    @Test func tickLandsOnTheNextWholeMinute() {
        let t = date(2026, 12, 22, 10, 41).addingTimeInterval(17.4)
        let next = TimezoneViewModel.nextTickDate(after: t, interval: 60)
        #expect(next == date(2026, 12, 22, 10, 42))
        // Exactly on a minute: the following minute, never the same instant.
        #expect(TimezoneViewModel.nextTickDate(after: next, interval: 60) == date(2026, 12, 22, 10, 43))
        #expect(TimezoneViewModel.nextTickDate(after: t, interval: 1) == date(2026, 12, 22, 10, 41).addingTimeInterval(18))
    }

    // MARK: Odd offsets

    @Test func gmtLabelsForHalfAndQuarterHourZones() {
        let now = date(2026, 7, 1, 12)
        let f = TimeFormatterService.shared
        #expect(f.gmtOffsetString(timeZone: tz("Asia/Kathmandu"), at: now) == "GMT+05:45")
        #expect(f.gmtOffsetString(timeZone: tz("Asia/Kolkata"), at: now) == "GMT+05:30")
        #expect(f.gmtOffsetString(timeZone: tz("America/St_Johns"), at: now) == "GMT-02:30") // NDT in July
        #expect(f.gmtOffsetString(timeZone: tz("America/St_Johns"), at: date(2026, 1, 15, 12)) == "GMT-03:30")
        #expect(f.gmtOffsetString(timeZone: tz("Pacific/Chatham"), at: date(2026, 1, 15, 12)) == "GMT+13:45")
        #expect(f.gmtOffsetString(timeZone: tz("Pacific/Kiritimati"), at: now) == "GMT+14")
        #expect(f.gmtOffsetString(timeZone: TimeZone(secondsFromGMT: -12 * 3600)!, at: now) == "GMT-12")
    }

    @Test func shortOffsetsKeepTheMinutes() {
        let now = date(2026, 7, 1, 12)
        #expect(CityRowView.shortOffset(from: tz("UTC"), to: tz("Asia/Kathmandu"), at: now) == "+5h 45m")
        #expect(CityRowView.shortOffset(from: tz("UTC"), to: tz("America/St_Johns"), at: date(2026, 1, 15, 12)) == "−3h 30m")
        #expect(CityRowView.shortOffset(from: tz("Asia/Kolkata"), to: tz("Asia/Kathmandu"), at: now) == "+0h 15m")
        #expect(CityRowView.shortOffset(from: tz("Europe/Lisbon"), to: tz("Europe/London"), at: now) == nil)
    }

    // MARK: Date line

    @Test func kiribatiIsAlwaysADayAheadOfHonolulu() {
        let f = TimeFormatterService.shared
        for hour in stride(from: 0, to: 24, by: 3) {
            let now = date(2026, 12, 22, hour)
            let label = f.getDayOffset(baseDate: now, baseTimeZone: tz("Pacific/Honolulu"), targetDate: now, targetTimeZone: tz("Pacific/Kiritimati"))
            #expect(label == String(localized: "Tomorrow"), "at \(hour):00 UTC")
        }
        let now = date(2026, 12, 22, 12)
        #expect(f.getDayOffset(baseDate: now, baseTimeZone: tz("Pacific/Kiritimati"), targetDate: now, targetTimeZone: tz("Pacific/Pago_Pago")) == String(localized: "Yesterday"))
        #expect(f.getDayOffset(baseDate: now, baseTimeZone: tz("Europe/Lisbon"), targetDate: now, targetTimeZone: tz("Europe/Madrid")) == nil)
    }

    // MARK: DST

    @Test func offsetsFollowEachSidesDaylightSaving() {
        let f = TimeFormatterService.shared
        // US moves on 8 March 2026, the UK on 29 March: three weeks of a 4-hour gap.
        #expect(f.getHoursOffset(baseDate: date(2026, 3, 1, 12), baseTimeZone: tz("America/New_York"), targetTimeZone: tz("Europe/London")) == String(localized: "\(String(localized: "5h")) ahead"))
        #expect(f.getHoursOffset(baseDate: date(2026, 3, 15, 12), baseTimeZone: tz("America/New_York"), targetTimeZone: tz("Europe/London")) == String(localized: "\(String(localized: "4h")) ahead"))
        #expect(f.getHoursOffset(baseDate: date(2026, 4, 5, 12), baseTimeZone: tz("America/New_York"), targetTimeZone: tz("Europe/London")) == String(localized: "\(String(localized: "5h")) ahead"))
        // Southern hemisphere: São Paulo has no DST, Sydney does.
        #expect(CityRowView.shortOffset(from: tz("America/Sao_Paulo"), to: tz("Australia/Sydney"), at: date(2026, 1, 15, 12)) == "+14h")
        #expect(CityRowView.shortOffset(from: tz("America/Sao_Paulo"), to: tz("Australia/Sydney"), at: date(2026, 7, 15, 12)) == "+13h")
        // Lord Howe shifts by 30 minutes.
        #expect(CityRowView.shortOffset(from: tz("Australia/Sydney"), to: tz("Australia/Lord_Howe"), at: date(2026, 7, 15, 12)) == "+0h 30m")
        #expect(CityRowView.shortOffset(from: tz("Australia/Sydney"), to: tz("Australia/Lord_Howe"), at: date(2026, 1, 15, 12)) == nil)
    }

    @Test func workdayEndIsRightOnSpringForwardDay() {
        withSettings {
            // 8 March 2026, New York loses 02:00–03:00. It's a Sunday, so test Monday the 9th too.
            let ny = tz("America/New_York")
            #expect(DefaultAvailabilityProvider.shared.status(for: date(2026, 3, 9, 10, in: "America/New_York"), in: ny)
                    == .available(until: date(2026, 3, 9, 18, in: "America/New_York")))
            // London on its change day (Sunday 29 March) is the weekend.
            #expect(DefaultAvailabilityProvider.shared.status(for: date(2026, 3, 29, 12, in: "Europe/London"), in: tz("Europe/London")) == .weekend)
        }
    }

    // MARK: Weekends

    @Test func weekendIsOffWhereThePersonIs() {
        withSettings {
            let p = DefaultAvailabilityProvider.shared
            let utc = tz("UTC")
            // 26 Dec 2026 is a Saturday.
            #expect(p.status(for: date(2026, 12, 26, 10), in: utc) == .weekend)
            #expect(p.status(for: date(2026, 12, 26, 3), in: utc) == .likelySleeping)
            // Sunday 07:30 is not "starts soon"; Monday 07:30 is.
            #expect(p.status(for: date(2026, 12, 27, 7, 30), in: utc) == .weekend)
            #expect(p.status(for: date(2026, 12, 28, 7, 30), in: utc) == .startsSoon(at: date(2026, 12, 28, 9)))
            // Friday 23:00 UTC is already Saturday morning in Tokyo.
            #expect(p.status(for: date(2026, 12, 25, 23), in: tz("Asia/Tokyo")) == .weekend)
            #expect(TimeFormatterService.shared.getContactStatus(date: date(2026, 12, 26, 11), timeZone: utc).text == String(localized: "Weekend"))
            #expect(TimeFormatterService.shared.getContactStatus(date: date(2026, 12, 26, 11), timeZone: utc, isPro: true).text == String(localized: "Weekend"))
        }
        withSettings(weekendsOff: false) {
            #expect(DefaultAvailabilityProvider.shared.status(for: date(2026, 12, 26, 10), in: tz("UTC")) == .available(until: date(2026, 12, 26, 18)))
        }
    }

    @Test func overnightShiftEndsTheNextMorning() {
        withSettings(start: 22, end: 6) {
            let utc = tz("UTC")
            #expect(DefaultAvailabilityProvider.shared.status(for: date(2026, 12, 22, 23), in: utc) == .available(until: date(2026, 12, 23, 6)))
            #expect(DefaultAvailabilityProvider.shared.status(for: date(2026, 12, 23, 2), in: utc) == .available(until: date(2026, 12, 23, 6)))
        }
    }

    // MARK: Status text

    @Test func countdownsRoundSensibly() {
        withSettings {
            let utc = tz("UTC")
            let f = TimeFormatterService.shared
            // Exactly an hour left reads "1h", not "60 min".
            #expect(f.getContactStatus(date: date(2026, 12, 22, 17), timeZone: utc, isPro: true).text == String(localized: "Working · \(1)h left"))
            #expect(f.getContactStatus(date: date(2026, 12, 22, 17, 30), timeZone: utc, isPro: true).text == String(localized: "Working · \(30) min left"))
            #expect(f.getContactStatus(date: date(2026, 12, 22, 7, 30), timeZone: utc, isPro: true).text == String(localized: "Starts in \(1)h \(30)m"))
            #expect(f.getContactStatus(date: date(2026, 12, 22, 8, 15), timeZone: utc, isPro: true).text == String(localized: "Starts in \(45) min"))
        }
    }

    // MARK: Formatting

    @Test func twelveHourTimesUseTheLanguagesDayPeriod() {
        let f = TimeFormatterService.shared
        let afternoon = date(2026, 12, 22, 15, 5)
        let utc = tz("UTC")
        defer { f.localeOverride = nil }
        withSettings(is24h: false) {
            f.localeOverride = Locale(identifier: "en_US")
            #expect(f.timeString(from: afternoon, in: utc) == "3:05 PM")
            f.localeOverride = Locale(identifier: "es_ES")
            #expect(f.timeString(from: afternoon, in: utc).hasPrefix("3:05 p"))
            #expect(!f.timeString(from: afternoon, in: utc).contains("PM"))
        }
        withSettings(is24h: true) {
            f.localeOverride = Locale(identifier: "pt_BR")
            #expect(f.timeString(from: afternoon, in: utc) == "15:05")
            f.localeOverride = Locale(identifier: "en_US")
            #expect(f.timeString(from: date(2026, 12, 22, 0, 5), in: utc) == "00:05")
        }
    }
}
