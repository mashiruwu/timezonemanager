//
//  TimezoneManagerTests.swift
//  timezonemanagerTests
//
//  Created by Diego Henrick on 29/06/26.
//

import Testing
import Foundation
@testable import timezonemanager

@MainActor
struct TimezoneManagerTests {

    @Test func testCountryServiceFlag() {
        let flagBrazil = CountryService.shared.getFlag(country: "Brazil")
        #expect(flagBrazil == "🇧🇷")

        let flagJapan = CountryService.shared.getFlag(country: "Japan")
        #expect(flagJapan == "🇯🇵")

        let flagUnknown = CountryService.shared.getFlag(country: "Atlantis")
        #expect(flagUnknown == "🏳️")
    }

    @Test func testTimeZoneLocationMetadata() {
        let newYork = CountryService.shared.location(for: "America/New_York")
        #expect(newYork.city == "New York")
        #expect(newYork.country == "United States")
        #expect(CountryService.shared.flag(for: "America/New_York") == "🇺🇸")

        let saoPaulo = CountryService.shared.location(for: "America/Sao_Paulo")
        #expect(saoPaulo.city == "São Paulo")
        #expect(saoPaulo.country == "Brazil")
    }

    @Test func testTimeFormatterGMTString() {
        let timeZonePositive = TimeZone(secondsFromGMT: 3600)! // GMT+1
        let timeZoneNegative = TimeZone(secondsFromGMT: -10800)! // GMT-3
        let timeZoneFractional = TimeZone(secondsFromGMT: 19800)! // GMT+5:30 (India)

        let now = Date()

        let strPositive = TimeFormatterService.shared.gmtOffsetString(timeZone: timeZonePositive, at: now)
        #expect(strPositive == "GMT+1")

        let strNegative = TimeFormatterService.shared.gmtOffsetString(timeZone: timeZoneNegative, at: now)
        #expect(strNegative == "GMT-3")

        let strFractional = TimeFormatterService.shared.gmtOffsetString(timeZone: timeZoneFractional, at: now)
        #expect(strFractional == "GMT+05:30")
    }

    @Test func testFractionalHoursOffset() {
        let utc = TimeZone(secondsFromGMT: 0)!
        let india = TimeZone(secondsFromGMT: 19800)!
        let now = Date()

        let offset = TimeFormatterService.shared.getHoursOffset(baseDate: now, baseTimeZone: utc, targetTimeZone: india)
        #expect(offset == "5h 30m ahead")
    }

    @Test func testDayOffset() {
        let utc = TimeZone(secondsFromGMT: 0)!
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = utc
        // Both sides are always read at the same instant, as the city rows do.
        func offset(hour: Int, _ zone: String) -> String? {
            let now = cal.date(from: DateComponents(year: 2026, month: 6, day: 29, hour: hour))!
            return TimeFormatterService.shared.getDayOffset(baseDate: now, baseTimeZone: utc, targetDate: now, targetTimeZone: TimeZone(identifier: zone)!)
        }
        #expect(offset(hour: 20, "Asia/Tokyo") == String(localized: "Tomorrow"))
        #expect(offset(hour: 5, "Pacific/Honolulu") == String(localized: "Yesterday"))
        #expect(offset(hour: 12, "Asia/Tokyo") == nil)
    }

    @Test func testAppDataStoreCityManagement() {
        let appData = AppDataStore(defaults: makeIsolatedDefaults())
        let initialCount = appData.cities.count

        let newCity = City(name: "TestCity", country: "TestCountry", timeZoneId: "UTC")
        appData.addCity(newCity)

        #expect(appData.cities.count == initialCount + 1)
        #expect(appData.cities.last?.name == "TestCity")

        appData.removeCities(withIDs: [newCity.id])
        #expect(appData.cities.count == initialCount)
    }

    @Test func testVisibleCitiesPinsFirstStably() {
        let appData = AppDataStore(defaults: makeIsolatedDefaults())
        let tokyo = City(name: "Tokyo", country: "Japan", timeZoneId: "Asia/Tokyo")
        let london = City(name: "London", country: "United Kingdom", timeZoneId: "Europe/London", isPinned: true)
        let newYork = City(name: "New York", country: "United States", timeZoneId: "America/New_York")
        appData.cities = [tokyo, london, newYork]

        let visible = appData.visibleCities(matching: "")
        #expect(visible.map(\.name) == ["London", "Tokyo", "New York"])
    }

    private func makeIsolatedDefaults() -> UserDefaults {
        UserDefaults(suiteName: "TimezoneManagerTests.\(UUID().uuidString)")!
    }
}
