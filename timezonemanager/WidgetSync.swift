import Foundation
import WidgetKit

/// Keeps the widget's copy of the people list and time settings up to date.
enum WidgetSync {
    static func push(cities: [City], defaults: UserDefaults = .standard, store: UserDefaults? = PeopleSnapshot.store) {
        let snapshot = makeSnapshot(cities: cities, defaults: defaults)
        guard snapshot != PeopleSnapshot.load(from: store) else { return }
        snapshot.save(to: store)
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func makeSnapshot(cities: [City], defaults: UserDefaults = .standard) -> PeopleSnapshot {
        func hour(_ key: String, default value: Int) -> Int {
            defaults.object(forKey: key) == nil ? value : defaults.integer(forKey: key)
        }
        let people = cities.stablySortedWithPinnedFirst().map { city in
            let name = (city.personName ?? "").trimmingCharacters(in: .whitespaces)
            return PeopleSnapshot.Person(
                id: city.id,
                title: name.isEmpty ? city.name : name,
                city: city.name,
                emoji: city.emoji ?? CountryService.shared.flag(for: city.timeZoneId),
                timeZoneId: city.timeZoneId,
                isPinned: city.isPinned
            )
        }
        return PeopleSnapshot(
            people: people,
            is24Hour: defaults.object(forKey: "is24HourFormat") as? Bool ?? PeopleClock.localePrefers24Hour,
            workStartHour: hour("workStartHour", default: 9),
            workEndHour: hour("workEndHour", default: 18),
            weekendsOff: defaults.object(forKey: WorkWeek.weekendsOffKey) as? Bool ?? true
        )
    }
}
