import Foundation

struct Holiday: Identifiable, Codable, Hashable {
    var id: String { name + date.description }
    var name: String
    var date: Date
}

protocol HolidayProviding {
    /// Fetches holidays for a specific timezone and year.
    func holidays(for timeZoneId: String, year: Int) async throws -> [Holiday]
}

class LocalHolidayProvider: HolidayProviding {
    func holidays(for timeZoneId: String, year: Int) async throws -> [Holiday] {
        // Mock holidays for demonstration, serving as an offline/local-first MVP
        let holidaysMap: [String: [String: String]] = [
            "01-01": ["global": String(localized: "New Year's Day")],
            "12-25": ["global": String(localized: "Christmas Day")],
            "10-31": ["America/New_York": "Halloween", "America/Los_Angeles": "Halloween", "Europe/London": "Halloween"],
            "07-04": ["America/New_York": String(localized: "Independence Day"), "America/Los_Angeles": String(localized: "Independence Day")],
            "09-07": ["America/Sao_Paulo": String(localized: "Independence Day")],
            // Brazil celebrates lovers on 12 June, not 14 February.
            "02-14": ["global": String(localized: "Valentine's Day"), "America/Sao_Paulo": ""]
        ]
        
        var results: [Holiday] = []
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: timeZoneId) ?? .current
        
        for (mmdd, locations) in holidaysMap {
            if let specificHoliday = locations[timeZoneId] ?? locations["global"], !specificHoliday.isEmpty {
                if let date = formatter.date(from: "\(year)-\(mmdd)") {
                    results.append(Holiday(name: specificHoliday, date: date))
                }
            }
        }
        
        return results
    }
}
