import Foundation
import Combine
import SwiftUI

@MainActor
class HolidayManager: ObservableObject {
    @Published var cachedHolidays: [String: [Holiday]] = [:]
    private let holidayProvider: HolidayProviding = LocalHolidayProvider()
    private var loadedYearsByTimeZone: [String: Set<Int>] = [:]
    
    func fetchHolidays(for year: Int, cities: [City]) async {
        let timeZoneIDs = Set(cities.map(\.timeZoneId))
        for timeZoneID in timeZoneIDs where loadedYearsByTimeZone[timeZoneID]?.contains(year) != true {
            do {
                let holidays = try await holidayProvider.holidays(for: timeZoneID, year: year)
                let existing = cachedHolidays[timeZoneID, default: []]
                cachedHolidays[timeZoneID] = Array(Set(existing + holidays)).sorted { $0.date < $1.date }
                loadedYearsByTimeZone[timeZoneID, default: []].insert(year)
            } catch {
                #if DEBUG
                print("Failed to fetch holidays for \(timeZoneID): \(error)")
                #endif
            }
        }
    }

    func holidayName(on date: Date, in timeZoneID: String) -> String? {
        guard let timeZone = TimeZone(identifier: timeZoneID) else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return cachedHolidays[timeZoneID]?.first { calendar.isDate($0.date, inSameDayAs: date) }?.name
    }
}
