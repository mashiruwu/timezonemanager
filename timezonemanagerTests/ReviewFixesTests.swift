import Testing
import Foundation
@testable import timezonemanager

@MainActor
struct ReviewFixesTests {
    private func freshDefaults() -> UserDefaults {
        let name = "ReviewFixesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func samplePeopleDontUseFreeSlots() {
        let store = AppDataStore(defaults: freshDefaults())
        store.loadSampleCities()
        #expect(store.cities.count == 4)
        #expect(store.countedCities == 0)
        store.addCity(City(name: "Lima", country: "Peru", timeZoneId: "America/Lima"))
        #expect(store.countedCities == 1)
    }

    @Test func sampleFlagSurvivesSavingAndOldDataDecodes() throws {
        let city = City(name: "Tokyo", country: "Japan", timeZoneId: "Asia/Tokyo", isSample: true)
        let decoded = try JSONDecoder().decode(City.self, from: JSONEncoder().encode(city))
        #expect(decoded.isSample)
        let legacy = #"{"name":"Lima","country":"Peru","timeZoneId":"America/Lima"}"#.data(using: .utf8)!
        #expect(try JSONDecoder().decode(City.self, from: legacy).isSample == false)
    }

    @Test func valentinesIsNotAHolidayHintInBrazil() async throws {
        let provider = LocalHolidayProvider()
        let saoPaulo = try await provider.holidays(for: "America/Sao_Paulo", year: 2027)
        let london = try await provider.holidays(for: "Europe/London", year: 2027)
        let valentine = String(localized: "Valentine's Day")
        #expect(!saoPaulo.contains { $0.name == valentine })
        #expect(london.contains { $0.name == valentine })
    }

    @Test func meetingLengthLabels() {
        #expect(BestTimeSheet.durationLabel(30) == String(localized: "\(30) min"))
        #expect(BestTimeSheet.durationLabel(60) == String(localized: "\(1)h"))
        #expect(BestTimeSheet.durationLabel(90) == String(localized: "\(1)h \(30)m"))
    }
}
