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
    func testHolidayService() {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        formatter.timeZone = TimeZone(identifier: "UTC")
        
        // Use noon UTC to avoid date shifting in local timezones like New York (UTC-4/5)
        let newYearDate = formatter.date(from: "2026-01-01 12:00:00")!
        let holiday1 = HolidayService.shared.getHoliday(for: "Europe/London", on: newYearDate)
        XCTAssertEqual(holiday1, "New Year's Day")
        
        let halloweenDate = formatter.date(from: "2026-10-31 12:00:00")!
        let holiday2 = HolidayService.shared.getHoliday(for: "America/New_York", on: halloweenDate)
        XCTAssertEqual(holiday2, "Halloween")
        
        let holiday3 = HolidayService.shared.getHoliday(for: "Asia/Tokyo", on: halloweenDate)
        XCTAssertNil(holiday3) // Not defined for Tokyo
    }

    // MARK: - Step 4: City Limit
    @MainActor
    func testCityLimitEnforcement() {
        let viewModel = TimezoneViewModel()
        viewModel.cities = []
        
        // Add 5 cities
        for i in 0..<5 {
            viewModel.addCity(City(name: "City \(i)", country: "Country", timeZoneId: "UTC"))
        }
        
        // Free user with 5 cities should not be able to add more
        XCTAssertFalse(viewModel.canAddAnotherCity(isPro: false))
        
        // Pro user with 5 cities should be able to add more
        XCTAssertTrue(viewModel.canAddAnotherCity(isPro: true))
        
        // Grandfathered free user with 6 cities should not be able to add more, but cities should remain
        viewModel.addCity(City(name: "City 5", country: "Country", timeZoneId: "UTC"))
        XCTAssertEqual(viewModel.cities.count, 6)
        XCTAssertFalse(viewModel.canAddAnotherCity(isPro: false))
    }

    // MARK: - Step 5: Groups
    @MainActor
    func testGroupCRUDOperations() {
        let viewModel = TimezoneViewModel()
        viewModel.groups = []
        
        let newGroup = CityGroup(name: "Test Group", emoji: "🧪", cityIDs: [])
        viewModel.addGroup(newGroup)
        XCTAssertEqual(viewModel.groups.count, 1)
        XCTAssertEqual(viewModel.groups.first?.name, "Test Group")
        
        var updatedGroup = newGroup
        updatedGroup.name = "Updated Group"
        viewModel.updateGroup(updatedGroup)
        XCTAssertEqual(viewModel.groups.first?.name, "Updated Group")
        
        viewModel.deleteGroup(id: newGroup.id)
        XCTAssertTrue(viewModel.groups.isEmpty)
    }
}
