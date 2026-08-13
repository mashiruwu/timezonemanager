import Foundation
import UserNotifications

class NotificationService {
    static let shared = NotificationService()
    
    private init() {}
    
    func requestAuthorization() async throws -> Bool {
        return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }
    
    func scheduleAvailabilityNotification(for city: City, atLocalHour hour: Int) async throws {
        let authorized = try await requestAuthorization()
        guard authorized else { return }
        
        let content = UNMutableNotificationContent()
        let name = city.personName ?? city.name
        content.title = "\(name) is Available"
        content.body = "It's \(hour):00 in \(city.name)."
        content.sound = .default
        
        // Calculate the time when it will be `hour`:00 in the target timezone
        var calendar = Calendar.current
        guard let tz = TimeZone(identifier: city.timeZoneId) else { return }
        calendar.timeZone = tz
        
        let now = Date()
        var components = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: now)
        
        if let currentHour = components.hour, currentHour >= hour {
            // Schedule for tomorrow
            if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) {
                components = calendar.dateComponents([.year, .month, .day], from: tomorrow)
            }
        }
        
        components.hour = hour
        components.minute = 0
        components.second = 0
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        
        let request = UNNotificationRequest(
            identifier: "availability_\(city.id.uuidString)",
            content: content,
            trigger: trigger
        )
        
        try await UNUserNotificationCenter.current().add(request)
    }
}
