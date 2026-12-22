import Foundation

class TimeFormatterService {
    static let shared = TimeFormatterService()
    private var formatterCache: [String: DateFormatter] = [:]

    private var is24HourFormat: Bool {
        UserDefaults.standard.bool(forKey: "is24HourFormat")
    }

    private var showSeconds: Bool {
        UserDefaults.standard.bool(forKey: "showSeconds")
    }

    private var workStartHour: Int {
        let hour = UserDefaults.standard.integer(forKey: "workStartHour")
        return hour == 0 && UserDefaults.standard.object(forKey: "workStartHour") == nil ? 9 : hour
    }

    private var workEndHour: Int {
        let hour = UserDefaults.standard.integer(forKey: "workEndHour")
        return hour == 0 && UserDefaults.standard.object(forKey: "workEndHour") == nil ? 18 : hour
    }

    func timeString(from date: Date, in timeZone: TimeZone) -> String {
        let format: String
        if showSeconds {
            format = is24HourFormat ? "HH:mm:ss" : "h:mm:ss a"
        } else {
            format = is24HourFormat ? "HH:mm" : "h:mm a"
        }
        return string(from: date, in: timeZone, format: format)
    }

    /// "Tue, 22 Dec 2026" in the user's language.
    func dateString(from date: Date, in timeZone: TimeZone) -> String {
        localizedString(from: date, in: timeZone, template: "EEEdMMMyyyy")
    }

    /// "Tue, 22 Dec 10:00 AM" in the user's language; the time follows the 12/24h setting.
    func suggestionTitleString(from date: Date, in timeZone: TimeZone) -> String {
        let day = localizedString(from: date, in: timeZone, template: "EEEdMMM")
        let time = string(from: date, in: timeZone, format: is24HourFormat ? "HH:mm" : "h:mm a")
        return "\(day) \(time)"
    }

    /// Whether the user's region writes times as 24h (used until they choose in Settings).
    static var localePrefers24Hour: Bool {
        !(DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .current) ?? "").contains("a")
    }

    func gmtOffsetString(timeZone: TimeZone, at date: Date) -> String {
        let seconds = timeZone.secondsFromGMT(for: date)
        let hours = seconds / 3600
        let minutes = abs(seconds / 60) % 60

        let sign = seconds >= 0 ? "+" : "-"
        let hh = String(format: "%02d", abs(hours))
        let mm = String(format: "%02d", minutes)

        if minutes == 0 {
            return "GMT\(sign)\(abs(hours))"
        }
        return "GMT\(sign)\(hh):\(mm)"
    }

    func getDayOffset(baseDate: Date, baseTimeZone: TimeZone, targetDate: Date, targetTimeZone: TimeZone) -> String? {
        var baseCal = Calendar(identifier: .gregorian)
        baseCal.timeZone = baseTimeZone

        var targetCal = Calendar(identifier: .gregorian)
        targetCal.timeZone = targetTimeZone

        var utcCal = Calendar(identifier: .gregorian)
        utcCal.timeZone = TimeZone(secondsFromGMT: 0)!

        let baseComps = baseCal.dateComponents([.year, .month, .day], from: baseDate)
        let targetComps = targetCal.dateComponents([.year, .month, .day], from: targetDate)

        guard let bDate = utcCal.date(from: baseComps),
              let tDate = utcCal.date(from: targetComps) else { return nil }

        let components = utcCal.dateComponents([.day], from: bDate, to: tDate)

        if let day = components.day {
            if day == 1 { return String(localized: "Tomorrow") }
            if day == -1 { return String(localized: "Yesterday") }
            if day > 1 { return String(localized: "+\(day) days") }
            if day < -1 { return String(localized: "\(day) days") }
        }
        return nil
    }

    func getHoursOffset(baseDate: Date, baseTimeZone: TimeZone, targetTimeZone: TimeZone) -> String {
        let baseOffset = baseTimeZone.secondsFromGMT(for: baseDate)
        let targetOffset = targetTimeZone.secondsFromGMT(for: baseDate)
        let diffMinutes = (targetOffset - baseOffset) / 60

        if diffMinutes > 0 {
            return String(localized: "\(formattedHourDifference(minutes: diffMinutes)) ahead")
        } else if diffMinutes < 0 {
            return String(localized: "\(formattedHourDifference(minutes: abs(diffMinutes))) behind")
        } else {
            return String(localized: "Same time as you")
        }
    }

    func getContactStatus(date: Date, timeZone: TimeZone, isPro: Bool = false) -> (text: String, color: String) {
        if isPro {
            let status = DefaultAvailabilityProvider.shared.status(for: date, in: timeZone)
            switch status {
            case .available(let until):
                let minutesLeft = max(1, Int((until.timeIntervalSince(date) / 60).rounded(.up)))
                if minutesLeft > 23 * 60 {
                    return (String(localized: "Available all day"), "green")
                } else if minutesLeft >= 60 {
                    return (String(localized: "Working · \(minutesLeft / 60)h left"), "green")
                } else {
                    return (String(localized: "Working · \(minutesLeft) min left"), "green")
                }
            case .startsSoon(let at):
                let minutesLeft = max(1, Int((at.timeIntervalSince(date) / 60).rounded(.up)))
                if minutesLeft >= 60 {
                    let h = minutesLeft / 60
                    let m = minutesLeft % 60
                    if m > 0 {
                        return (String(localized: "Starts in \(h)h \(m)m"), "orange")
                    } else {
                        return (String(localized: "Starts in \(h)h"), "orange")
                    }
                } else {
                    return (String(localized: "Starts in \(minutesLeft) min"), "orange")
                }
            case .outsideWorkingHours:
                return (String(localized: "Off work"), "blue")
            case .likelySleeping:
                return (String(localized: "Sleeping"), "red")
            case .weekend:
                return (String(localized: "Weekend"), "blue")
            }
        }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let hour = cal.component(.hour, from: date)

        let start = workStartHour
        let end = workEndHour
        if WorkWeek.isDayOff(date, in: timeZone) {
            return (hour >= 23 || hour < 6)
                ? (String(localized: "Sleeping"), "red")
                : (String(localized: "Weekend"), "blue")
        }
        if start == end {
            return (String(localized: "Available all day"), "green")
        }

        let personalEnd = (end + 4) % 24
        let earlyStart = (start - 4 + 24) % 24

        if isInRange(hour, from: start, to: end) {
            return (String(localized: "Working"), "green")
        } else if isInRange(hour, from: end, to: personalEnd) {
            return (String(localized: "Free time"), "blue")
        } else if isInRange(hour, from: earlyStart, to: start) {
            return (String(localized: "Early morning"), "orange")
        } else {
            return (String(localized: "Sleeping"), "red")
        }
    }

    /// The locale used for times and dates: the app's own language (so AM/PM and
    /// month names match the UI), built from an identifier so the user's 12/24h
    /// override can't rewrite the fixed patterns (QA1480). Tests can pin it.
    var localeOverride: Locale?

    private var locale: Locale {
        if let localeOverride { return localeOverride }
        let language = Bundle.main.preferredLocalizations.first ?? "en"
        if language.contains("-") { return Locale(identifier: language) } // "pt-BR"
        let region = Locale.current.region?.identifier
        return Locale(identifier: region.map { "\(language)_\($0)" } ?? language)
    }

    private func string(from date: Date, in timeZone: TimeZone, format: String) -> String {
        let key = "\(timeZone.identifier)|\(format)|\(locale.identifier)"
        if let formatter = formatterCache[key] {
            return formatter.string(from: date)
        }

        let formatter = DateFormatter()
        // A fixed pattern keeps the 12/24h choice; the locale gives "a. m.", "AM", etc.
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.dateFormat = format
        formatterCache[key] = formatter
        return formatter.string(from: date)
    }

    private func localizedString(from date: Date, in timeZone: TimeZone, template: String) -> String {
        let key = "\(timeZone.identifier)|t:\(template)|\(locale.identifier)"
        if let formatter = formatterCache[key] { return formatter.string(from: date) }
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate(template)
        formatterCache[key] = formatter
        return formatter.string(from: date)
    }

    private func isInRange(_ hour: Int, from: Int, to: Int) -> Bool {
        if from <= to {
            return hour >= from && hour < to
        } else {
            return hour >= from || hour < to
        }
    }

    private func formattedHourDifference(minutes: Int) -> String {
        let hours = minutes / 60
        let remainingMinutes = minutes % 60

        if remainingMinutes == 0 {
            return String(localized: "\(hours)h")
        }

        if hours == 0 {
            return String(localized: "\(remainingMinutes) min")
        }

        return String(localized: "\(hours)h \(remainingMinutes)m")
    }
}
