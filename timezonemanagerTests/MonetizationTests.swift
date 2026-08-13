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
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        
        // Test New Year
        let newYearDate = formatter.date(from: "2026-01-01")!
        let holiday1 = HolidayService.shared.getHoliday(for: "Europe/London", on: newYearDate)
        XCTAssertEqual(holiday1, "New Year's Day")
        
        // Test Halloween
        let halloweenDate = formatter.date(from: "2026-10-31")!
        let holiday2 = HolidayService.shared.getHoliday(for: "America/New_York", on: halloweenDate)
        XCTAssertEqual(holiday2, "Halloween")
        
        let holiday3 = HolidayService.shared.getHoliday(for: "Asia/Tokyo", on: halloweenDate)
        XCTAssertNil(holiday3) // Not defined for Tokyo
    }
}
