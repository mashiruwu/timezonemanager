import XCTest
@testable import timezonemanager

final class PlanAndGreetingTests: XCTestCase {
    func testOffsetLabels() {
        XCTAssertEqual(PlanView.offsetLabel(for: 0), "Now")
        XCTAssertEqual(PlanView.offsetLabel(for: -3600), "Now")
        XCTAssertEqual(PlanView.offsetLabel(for: 1800), "+30m")
        XCTAssertEqual(PlanView.offsetLabel(for: 3 * 3600), "+3h")
        XCTAssertEqual(PlanView.offsetLabel(for: 3.5 * 3600), "+3h 30m")
        XCTAssertEqual(PlanView.offsetLabel(for: 24 * 3600), "+1 day")
        XCTAssertEqual(PlanView.offsetLabel(for: 26 * 3600), "+1 day 2h")
        XCTAssertEqual(PlanView.offsetLabel(for: 48 * 3600), "+2 days")
    }

    func testGreetingFollowsTimeOfDay() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        func date(hour: Int) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: hour))!
        }
        XCTAssertEqual(WorldView.greeting(for: date(hour: 8), calendar: calendar), "Good morning")
        XCTAssertEqual(WorldView.greeting(for: date(hour: 14), calendar: calendar), "Good afternoon")
        XCTAssertEqual(WorldView.greeting(for: date(hour: 23), calendar: calendar), "Good evening")
        XCTAssertEqual(WorldView.greeting(for: date(hour: 3), calendar: calendar), "Good evening")
    }
}
