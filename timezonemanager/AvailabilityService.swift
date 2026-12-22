import Foundation

enum AvailabilityStatus: Equatable {
    case available(until: Date)
    case startsSoon(at: Date)
    case outsideWorkingHours
    case likelySleeping
    case weekend
}

/// Weekend days follow the user's region (Sat–Sun in most places), evaluated on the
/// other person's local date. Settings can turn this off for people who work weekends.
enum WorkWeek {
    static let weekendsOffKey = "weekendsOff"

    static var weekendsOff: Bool {
        UserDefaults.standard.object(forKey: weekendsOffKey) as? Bool ?? true
    }

    static func isWeekend(_ date: Date, in timeZone: TimeZone, locale: Locale = .current) -> Bool {
        var cal = Calendar(identifier: .gregorian)
        cal.locale = locale
        cal.timeZone = timeZone
        return cal.isDateInWeekend(date)
    }

    /// True when weekends count as time off and it is the weekend where the person is.
    static func isDayOff(_ date: Date, in timeZone: TimeZone) -> Bool {
        weekendsOff && isWeekend(date, in: timeZone)
    }
}

protocol AvailabilityProviding {
    func status(for date: Date, in timeZone: TimeZone) -> AvailabilityStatus
    func isWorkingHours(for date: Date, durationMinutes: Int, in timeZone: TimeZone) -> Bool
}

class DefaultAvailabilityProvider: AvailabilityProviding {
    static let shared = DefaultAvailabilityProvider()
    
    private init() {}
    
    // Reads directly from UserDefaults to match app architecture
    private var workStartHour: Int {
        let hour = UserDefaults.standard.integer(forKey: "workStartHour")
        return hour == 0 && UserDefaults.standard.object(forKey: "workStartHour") == nil ? 9 : hour
    }

    private var workEndHour: Int {
        let hour = UserDefaults.standard.integer(forKey: "workEndHour")
        return hour == 0 && UserDefaults.standard.object(forKey: "workEndHour") == nil ? 18 : hour
    }
    
    func status(for date: Date, in timeZone: TimeZone) -> AvailabilityStatus {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        
        let start = workStartHour
        let end = workEndHour
        let hour = cal.component(.hour, from: date)

        if WorkWeek.isDayOff(date, in: timeZone) {
            return (hour >= 23 || hour < 6) ? .likelySleeping : .weekend
        }

        if start == end {
            // Technically available all day
            let endOfDay = cal.date(bySettingHour: 23, minute: 59, second: 59, of: date)!
            return .available(until: endOfDay)
        }

        if isWorkingHours(for: date, durationMinutes: 1, in: timeZone) {
            // Find the end time for today's work block
            var endComponents = cal.dateComponents([.year, .month, .day], from: date)
            endComponents.hour = end
            endComponents.minute = 0
            
            // If work crosses midnight and we're before 'end' (e.g. 02:00 when end is 06:00)
            if start > end && hour < end {
                // it ends today
            } else if start > end && hour >= start {
                // it ends tomorrow
                if let nextDay = cal.date(byAdding: .day, value: 1, to: date) {
                    let nextDayComps = cal.dateComponents([.year, .month, .day], from: nextDay)
                    endComponents.year = nextDayComps.year
                    endComponents.month = nextDayComps.month
                    endComponents.day = nextDayComps.day
                }
            }
            
            if let endDate = cal.date(from: endComponents) {
                return .available(until: endDate)
            }
        }
        
        // If not working, are we starting soon? (within 3 hours)
        var startComponents = cal.dateComponents([.year, .month, .day], from: date)
        startComponents.hour = start
        startComponents.minute = 0
        
        // Find next start time
        var nextStartDate = cal.date(from: startComponents)!
        if nextStartDate <= date {
            nextStartDate = cal.date(byAdding: .day, value: 1, to: nextStartDate)!
        }
        // The next workday's start, not Saturday's.
        var guardDays = 0
        while WorkWeek.isDayOff(nextStartDate, in: timeZone) && guardDays < 7 {
            nextStartDate = cal.date(byAdding: .day, value: 1, to: nextStartDate)!
            guardDays += 1
        }
        
        let timeUntilStart = nextStartDate.timeIntervalSince(date)
        if timeUntilStart > 0 && timeUntilStart <= (3 * 3600) {
            return .startsSoon(at: nextStartDate)
        }
        
        // Likely sleeping heuristic: 23:00 to 06:00 local
        if hour >= 23 || hour < 6 {
            return .likelySleeping
        }
        
        return .outsideWorkingHours
    }
    
    func isWorkingHours(for date: Date, durationMinutes: Int, in timeZone: TimeZone) -> Bool {
        if workStartHour == workEndHour { return true }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        
        let localStart = date
        let localEnd = date.addingTimeInterval(TimeInterval(durationMinutes * 60))

        let startComponents = cal.dateComponents([.year, .month, .day, .hour, .minute], from: localStart)
        let endComponents = cal.dateComponents([.year, .month, .day, .hour, .minute], from: localEnd)
        
        guard let startHour = startComponents.hour,
              let startMinute = startComponents.minute,
              let endHour = endComponents.hour,
              let endMinute = endComponents.minute,
              let startDay = cal.date(from: DateComponents(year: startComponents.year, month: startComponents.month, day: startComponents.day)),
              let endDay = cal.date(from: DateComponents(year: endComponents.year, month: endComponents.month, day: endComponents.day)) else {
            return false
        }

        let startMin = startHour * 60 + startMinute
        let endMin = endHour * 60 + endMinute
        let workStart = workStartHour * 60
        let workEnd = workEndHour * 60

        if workStart < workEnd {
            return startDay == endDay && startMin >= workStart && endMin <= workEnd && endMin > startMin
        } else {
            return isWithinOvernightWorkHours(startMin: startMin, endMin: endMin, startDay: startDay, endDay: endDay, workStart: workStart, workEnd: workEnd)
        }
    }
    
    private func isWithinOvernightWorkHours(startMin: Int, endMin: Int, startDay: Date, endDay: Date, workStart: Int, workEnd: Int) -> Bool {
        if startDay == endDay {
            return startMin >= workStart || endMin <= workEnd
        }
        return startMin >= workStart && endMin <= workEnd
    }
}
