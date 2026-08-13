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
