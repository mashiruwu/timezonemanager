import Testing
import Foundation
@testable import timezonemanager

@MainActor
struct WidgetAndShareTests {
    private func defaults() -> UserDefaults {
        let name = "WidgetAndShareTests.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    @Test func snapshotPutsPinnedFirstAndFallsBackToCity() {
        let d = defaults()
        d.set(true, forKey: "is24HourFormat")
        d.set(8, forKey: "workStartHour")
        d.set(false, forKey: WorkWeek.weekendsOffKey)
        let cities = [
            City(name: "Lima", country: "Peru", timeZoneId: "America/Lima"),
            City(name: "Tokyo", country: "Japan", timeZoneId: "Asia/Tokyo", personName: "Yuki", emoji: "🗼", isPinned: true),
            City(name: "Oslo", country: "Norway", timeZoneId: "Europe/Oslo", personName: "  ")
        ]
        let snap = WidgetSync.makeSnapshot(cities: cities, defaults: d)
        #expect(snap.people.map(\.title) == ["Yuki", "Lima", "Oslo"])
        #expect(snap.people[0].emoji == "🗼")
        #expect(snap.is24Hour)
        #expect(snap.workStartHour == 8)
        #expect(snap.workEndHour == 18) // unset → default
        #expect(snap.weekendsOff == false)
    }

    @Test func snapshotRoundTripsThroughTheSharedStore() {
        let d = defaults()
        let snap = PeopleSnapshot.sample
        snap.save(to: d)
        #expect(PeopleSnapshot.load(from: d) == snap)
    }

    @Test func widgetStatusMatchesTheApp() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let tuesday10 = cal.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 10))!
        let tuesday20 = cal.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 20))!
        let saturday10 = cal.date(from: DateComponents(year: 2026, month: 12, day: 26, hour: 10))!
        let utc = TimeZone(identifier: "UTC")!
        #expect(PeopleStatus.at(tuesday10, in: utc, workStart: 9, workEnd: 18, weekendsOff: true) == .working)
        #expect(PeopleStatus.at(tuesday20, in: utc, workStart: 9, workEnd: 18, weekendsOff: true) == .freeTime)
        #expect(PeopleStatus.at(saturday10, in: utc, workStart: 9, workEnd: 18, weekendsOff: true) == .weekend)
        #expect(PeopleStatus.at(saturday10, in: utc, workStart: 9, workEnd: 18, weekendsOff: false) == .working)
        // Night shift until 6:00: four hours of free time, then sleep from 10:00.
        #expect(PeopleStatus.at(tuesday10.addingTimeInterval(-3600), in: utc, workStart: 22, workEnd: 6, weekendsOff: true) == .freeTime)
        #expect(PeopleStatus.at(tuesday10, in: utc, workStart: 22, workEnd: 6, weekendsOff: true) == .sleeping)
    }

    @Test func sharedTimeListsEveryone() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let date = cal.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 15))!
        let text = PlanView.shareText(at: date, baseCityName: "Lisbon", baseTimeZone: TimeZone(identifier: "Europe/Lisbon")!,
                                      cities: [City(name: "Tokyo", country: "Japan", timeZoneId: "Asia/Tokyo", personName: "Yuki")])
        let lines = text.split(separator: "\n")
        #expect(lines.count == 2)
        #expect(lines[0].hasPrefix("Lisbon"))
        #expect(lines[1].hasPrefix("Yuki · Tokyo: "))
    }
}
