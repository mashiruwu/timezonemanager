import Foundation
import Combine
import SwiftUI

@MainActor
class HolidayManager: ObservableObject {
    @Published var cachedHolidays: [String: [Holiday]] = [:]
    private let holidayProvider: HolidayProviding = LocalHolidayProvider()
    
    func fetchHolidays(for year: Int, cities: [City]) async {
        var newCache: [String: [Holiday]] = [:]
        for city in cities {
            if newCache[city.timeZoneId] == nil {
                do {
                    let holidays = try await holidayProvider.holidays(for: city.timeZoneId, year: year)
                    newCache[city.timeZoneId] = holidays
                } catch {
                    print("Failed to fetch holidays for \(city.timeZoneId): \(error)")
                }
            }
        }
        
        await MainActor.run {
            self.cachedHolidays = newCache
        }
    }
}
