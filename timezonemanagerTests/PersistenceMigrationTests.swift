import Testing
import Foundation
@testable import timezonemanager

@MainActor
struct PersistenceMigrationTests {

    @Test func testLegacyCityDecoding() throws {
        // A JSON payload representing an old V1 City model before we added `emoji`, `notifyWhenAvailable`, etc.
        let legacyJSON = """
        {
            "id": "550e8400-e29b-41d4-a716-446655440000",
            "name": "Old City",
            "country": "Old Country",
            "timeZoneId": "Europe/London",
            "isPinned": true,
            "groupName": "Legacy Group"
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        let city = try decoder.decode(City.self, from: legacyJSON)

        #expect(city.id.uuidString == "550E8400-E29B-41D4-A716-446655440000")
        #expect(city.name == "Old City")
        #expect(city.country == "Old Country")
        #expect(city.timeZoneId == "Europe/London")
        #expect(city.isPinned == true)
        #expect(city.groupName == "Legacy Group")
        
        // Ensure new properties decode to defaults safely
        #expect(city.emoji == nil)
        #expect(city.subtitle == nil)
        #expect(city.personName == nil)
        #expect(city.notifyWhenAvailable == false)
    }
    
    @Test func testLegacyCityGroupDecoding() throws {
        // A JSON payload representing a group without `emoji`
        let legacyJSON = """
        {
            "id": "11111111-2222-3333-4444-555555555555",
            "name": "Test Group",
            "cityIDs": ["550e8400-e29b-41d4-a716-446655440000"]
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        let group = try decoder.decode(CityGroup.self, from: legacyJSON)

        #expect(group.id.uuidString == "11111111-2222-3333-4444-555555555555")
        #expect(group.name == "Test Group")
        #expect(group.cityIDs.count == 1)
        
        // Ensure new properties decode to defaults safely
        #expect(group.emoji == nil)
    }

}
