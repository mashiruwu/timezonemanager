import Foundation

/// The list of people as the widget sees it. The app writes it into the shared
/// App Group whenever the list or a time setting changes; the widget only reads it.
nonisolated struct PeopleSnapshot: Codable, Equatable {
    struct Person: Codable, Equatable, Identifiable {
        var id: UUID
        /// The person's name, or the city when no name was given.
        var title: String
        var city: String
        var emoji: String
        var timeZoneId: String
        var isPinned: Bool
    }

    var people: [Person]
    var is24Hour: Bool
    var workStartHour: Int
    var workEndHour: Int
    var weekendsOff: Bool

    static let appGroup = "group.com.diegohenrick.gen.timezoneapp"
    private static let key = "peopleSnapshot_v1"

    static var store: UserDefaults? { UserDefaults(suiteName: appGroup) }

    static func load(from defaults: UserDefaults? = store) -> PeopleSnapshot? {
        guard let data = defaults?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(PeopleSnapshot.self, from: data)
    }

    func save(to defaults: UserDefaults? = PeopleSnapshot.store) {
        guard let data = try? JSONEncoder().encode(self) else { return }
        defaults?.set(data, forKey: Self.key)
    }

    /// Shown in the widget gallery and while the widget loads.
    static var sample: PeopleSnapshot {
        PeopleSnapshot(
            people: [
                Person(id: UUID(), title: "Ana", city: "São Paulo", emoji: "🇧🇷", timeZoneId: "America/Sao_Paulo", isPinned: true),
                Person(id: UUID(), title: "Yuki", city: "Tokyo", emoji: "🇯🇵", timeZoneId: "Asia/Tokyo", isPinned: false),
                Person(id: UUID(), title: "James", city: "London", emoji: "🇬🇧", timeZoneId: "Europe/London", isPinned: false),
                Person(id: UUID(), title: "Alex", city: "New York", emoji: "🇺🇸", timeZoneId: "America/New_York", isPinned: false)
            ],
            is24Hour: PeopleClock.localePrefers24Hour,
            workStartHour: 9,
            workEndHour: 18,
            weekendsOff: true
        )
    }
}

/// Where someone's day is, from the hour on their own clock.
nonisolated enum PeopleStatus: String, Codable, CaseIterable {
    case working, freeTime, earlyMorning, sleeping, weekend, allDay

    static func at(_ date: Date, in timeZone: TimeZone, workStart: Int, workEnd: Int,
                   weekendsOff: Bool, locale: Locale = .current) -> PeopleStatus {
        var cal = Calendar(identifier: .gregorian)
        cal.locale = locale
        cal.timeZone = timeZone
        let hour = cal.component(.hour, from: date)

        if weekendsOff && cal.isDateInWeekend(date) {
            return (hour >= 23 || hour < 6) ? .sleeping : .weekend
        }
        if workStart == workEnd { return .allDay }

        let personalEnd = (workEnd + 4) % 24
        let earlyStart = (workStart - 4 + 24) % 24
        if inRange(hour, from: workStart, to: workEnd) { return .working }
        if inRange(hour, from: workEnd, to: personalEnd) { return .freeTime }
        if inRange(hour, from: earlyStart, to: workStart) { return .earlyMorning }
        return .sleeping
    }

    var label: String {
        switch self {
        case .working: String(localized: "Working")
        case .freeTime: String(localized: "Free time")
        case .earlyMorning: String(localized: "Early morning")
        case .sleeping: String(localized: "Sleeping")
        case .weekend: String(localized: "Weekend")
        case .allDay: String(localized: "Available all day")
        }
    }

    /// Semantic colour name, as `TZDesign.Colors.status(_:)` reads it.
    var colorName: String {
        switch self {
        case .working, .allDay: "green"
        case .freeTime, .weekend: "blue"
        case .earlyMorning: "orange"
        case .sleeping: "red"
        }
    }

    private static func inRange(_ hour: Int, from: Int, to: Int) -> Bool {
        from <= to ? (hour >= from && hour < to) : (hour >= from || hour < to)
    }
}

/// Clock text shared by the app and the widget.
nonisolated enum PeopleClock {
    /// The app's own language (so "a. m." and month names match the UI), built from an
    /// identifier so the iOS 24-hour override can't rewrite fixed patterns (QA1480).
    static var appLocale: Locale {
        let language = Bundle.main.preferredLocalizations.first ?? "en"
        if language.contains("-") { return Locale(identifier: language) } // "pt-BR"
        let region = Locale.current.region?.identifier
        return Locale(identifier: region.map { "\(language)_\($0)" } ?? language)
    }

    /// Whether the user's region writes times as 24h (used until they choose in Settings).
    static var localePrefers24Hour: Bool {
        !(DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .current) ?? "").contains("a")
    }

    static func time(_ date: Date, in timeZone: TimeZone, is24Hour: Bool, locale: Locale = appLocale) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.dateFormat = is24Hour ? "HH:mm" : "h:mm a"
        return formatter.string(from: date)
    }

    /// "+3h", "−2h", "+5h 45m"; nil when it's the same time.
    static func shortOffset(from base: TimeZone, to target: TimeZone, at date: Date) -> String? {
        let diff = target.secondsFromGMT(for: date) - base.secondsFromGMT(for: date)
        guard diff != 0 else { return nil }
        let sign = diff > 0 ? "+" : "−"
        let minutes = abs(diff) / 60
        let h = minutes / 60, m = minutes % 60
        return sign + (m == 0 ? String(localized: "\(h)h") : String(localized: "\(h)h \(m)m"))
    }

    /// Whole calendar days between your date and theirs: 1 is tomorrow, -1 yesterday.
    static func dayDifference(at date: Date, base: TimeZone, target: TimeZone) -> Int {
        var baseCal = Calendar(identifier: .gregorian)
        baseCal.timeZone = base
        var targetCal = Calendar(identifier: .gregorian)
        targetCal.timeZone = target
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        guard let b = utc.date(from: baseCal.dateComponents([.year, .month, .day], from: date)),
              let t = utc.date(from: targetCal.dateComponents([.year, .month, .day], from: date)) else { return 0 }
        return utc.dateComponents([.day], from: b, to: t).day ?? 0
    }
}
