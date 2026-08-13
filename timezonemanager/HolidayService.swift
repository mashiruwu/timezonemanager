import Foundation

class HolidayService {
    static let shared = HolidayService()
    
    private init() {}
    
    func getHoliday(for timeZoneId: String, on date: Date) -> String? {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd"
        formatter.timeZone = TimeZone(identifier: timeZoneId)
        let dateString = formatter.string(from: date)
        
        // Mock holidays for demonstration
        let holidays: [String: [String: String]] = [
            "01-01": ["global": "New Year's Day"],
            "12-25": ["global": "Christmas Day"],
            "10-31": ["America/New_York": "Halloween", "America/Los_Angeles": "Halloween", "Europe/London": "Halloween"],
            "07-04": ["America/New_York": "Independence Day", "America/Los_Angeles": "Independence Day"],
            "09-07": ["America/Sao_Paulo": "Independence Day"],
            "02-14": ["global": "Valentine's Day"]
        ]
        
        if let dayHolidays = holidays[dateString] {
            if let specificHoliday = dayHolidays[timeZoneId] {
                return specificHoliday
            } else if let globalHoliday = dayHolidays["global"] {
                return globalHoliday
            }
        }
        
        return nil
    }
}
