import XCTest
@testable import timezonemanager

final class MonetizationTests: XCTestCase {

    // MARK: - Step 1: StoreKit Integration
    func testStoreManagerInitialization() async {
        let storeManager = await StoreManager()
        let isPro = await storeManager.isPro
        XCTAssertFalse(isPro, "StoreManager should default to false for isPro")
    }

    // MARK: - Step 4: Groups Feature
    func testCityGroupNameEncodingDecoding() throws {
        let city = City(name: "Test", country: "TestCountry", timeZoneId: "UTC", groupName: "Work")
        let encoder = JSONEncoder()
        let data = try encoder.encode(city)
        
        let decoder = JSONDecoder()
        let decodedCity = try decoder.decode(City.self, from: data)
        
        XCTAssertEqual(decodedCity.groupName, "Work")
    }

    // MARK: - Step 5: Local Holidays
    func testHolidayService() async throws {
        let provider = LocalHolidayProvider()
        
        let londonHolidays = try await provider.holidays(for: "Europe/London", year: 2026)
        XCTAssertTrue(londonHolidays.contains(where: { $0.name == "New Year's Day" }))
        XCTAssertTrue(londonHolidays.contains(where: { $0.name == "Halloween" }))
        
        let newYorkHolidays = try await provider.holidays(for: "America/New_York", year: 2026)
        XCTAssertTrue(newYorkHolidays.contains(where: { $0.name == "Halloween" }))
        XCTAssertTrue(newYorkHolidays.contains(where: { $0.name == "Independence Day" }))
        
        let tokyoHolidays = try await provider.holidays(for: "Asia/Tokyo", year: 2026)
        // Tokyo only gets the global holidays (New Year's, Christmas, Valentine's)
        XCTAssertTrue(tokyoHolidays.contains(where: { $0.name == "New Year's Day" }))
        XCTAssertFalse(tokyoHolidays.contains(where: { $0.name == "Halloween" }))
        XCTAssertFalse(tokyoHolidays.contains(where: { $0.name == "Independence Day" }))
    }

    // MARK: - Step 7: Smart Availability
    func testAvailabilityService() {
        // Set standard work hours to 09:00 - 18:00
        UserDefaults.standard.set(9, forKey: "workStartHour")
        UserDefaults.standard.set(18, forKey: "workEndHour")
        
        let provider = DefaultAvailabilityProvider.shared
        let tz = TimeZone(identifier: "UTC")!
        
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        
        let dateWorking = cal.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: 10, minute: 0))! // 10:00 AM
        let statusWorking = provider.status(for: dateWorking, in: tz)
        if case .available(let until) = statusWorking {
            let untilHour = cal.component(.hour, from: until)
            XCTAssertEqual(untilHour, 18)
        } else {
            XCTFail("Should be available")
        }
        
        let dateStartsSoon = cal.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: 7, minute: 30))! // 07:30 AM
        let statusStartsSoon = provider.status(for: dateStartsSoon, in: tz)
        if case .startsSoon(let at) = statusStartsSoon {
            let atHour = cal.component(.hour, from: at)
            XCTAssertEqual(atHour, 9)
        } else {
            XCTFail("Should be starting soon")
        }
        
        let dateSleeping = cal.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: 23, minute: 30))! // 23:30
        XCTAssertEqual(provider.status(for: dateSleeping, in: tz), .likelySleeping)
        
        let dateOutside = cal.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: 20, minute: 0))! // 20:00
        XCTAssertEqual(provider.status(for: dateOutside, in: tz), .outsideWorkingHours)
    }
    
    // MARK: - Step 8: Notifications
    func testNotificationModelToggle() {
        let city = City(name: "Test", country: "Test", timeZoneId: "UTC", notifyWhenAvailable: true)
        XCTAssertTrue(city.notifyWhenAvailable)
    }

    // MARK: - Step 4: City Limit
    @MainActor
    func testCityLimitEnforcement() async {
        let appData = AppDataStore(defaults: makeIsolatedDefaults())
        let storeManager = await StoreManager()
        appData.cities = []
        
        // 0-4 cities -> can add
        XCTAssertTrue(appData.canAddAnotherCity(storeManager: storeManager))
        
        // Add 4 cities
        for i in 0..<4 {
            appData.addCity(City(name: "City \(i)", country: "Country", timeZoneId: "UTC"))
        }
        XCTAssertTrue(appData.canAddAnotherCity(storeManager: storeManager)) // 4 cities -> can add
        
        // Add 5th city
        appData.addCity(City(name: "City 4", country: "Country", timeZoneId: "UTC"))
        
        // Free user with 5 cities should not be able to add more
        // In test context StoreManager defaults to isPro = false, so hasAccess will be false.
        XCTAssertFalse(appData.canAddAnotherCity(storeManager: storeManager))
        
        // Grandfathered free user with 6 cities should not be able to add more, but cities should remain
        appData.addCity(City(name: "City 5", country: "Country", timeZoneId: "UTC"))
        XCTAssertEqual(appData.cities.count, 6)
        XCTAssertFalse(appData.canAddAnotherCity(storeManager: storeManager))
        
        // Mock a Pro state (we can just manually toggle it for the test if it wasn't private, but we can't directly since it's published.
        // However, StoreManager.hasAccess(to: .unlimitedCities) is what matters, so we'll trust the architecture here.)
    }

    // MARK: - Step 5: Groups
    @MainActor
    func testGroupCRUDOperations() {
        let appData = AppDataStore(defaults: makeIsolatedDefaults())
        appData.groups = []
        appData.cities = []
        
        let city = City(name: "City", country: "Country", timeZoneId: "UTC")
        appData.addCity(city)
        
        let newGroup = CityGroup(name: "Test Group", emoji: "🧪", cityIDs: [city.id])
        appData.addGroup(newGroup)
        XCTAssertEqual(appData.groups.count, 1)
        XCTAssertEqual(appData.groups.first?.name, "Test Group")
        XCTAssertTrue(appData.groups.first!.cityIDs.contains(city.id))
        
        var updatedGroup = newGroup
        updatedGroup.name = "Updated Group"
        appData.updateGroup(updatedGroup)
        XCTAssertEqual(appData.groups.first?.name, "Updated Group")
        
        // Test deleting a city removes stale references
        appData.removeCities(withIDs: [city.id])
        XCTAssertFalse(appData.groups.first!.cityIDs.contains(city.id))
        
        appData.deleteGroup(id: newGroup.id)
        XCTAssertTrue(appData.groups.isEmpty)
    }

    private func makeIsolatedDefaults() -> UserDefaults {
        UserDefaults(suiteName: "MonetizationTests.\(UUID().uuidString)")!
    }
}
