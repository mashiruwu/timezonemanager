import Foundation
import UserNotifications

class NotificationService {
    static let shared = NotificationService()
    
    private init() {}
    
    func checkPermissionStatus() async -> UNAuthorizationStatus {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus
    }
    
    func requestAuthorization() async throws -> Bool {
        let status = await checkPermissionStatus()
        if status == .denied { return false }
        if status == .authorized { return true }
        
        return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }
    
    func cancelNotification(for cityId: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["availability_\(cityId.uuidString)"])
    }
    
    func scheduleAvailabilityNotification(for city: City, workStartHour: Int) async throws {
        // First cancel any existing notification for this city
        cancelNotification(for: city.id)
        
        guard city.notifyWhenAvailable else { return }
        
        let authorized = try await requestAuthorization()
        guard authorized else { return }
        
        let content = UNMutableNotificationContent()
        let name = city.personName ?? city.name
        content.title = "\(name) is available now"
        
        let formattedHour = workStartHour == 0 ? "12:00 AM" : (workStartHour == 12 ? "12:00 PM" : (workStartHour > 12 ? "\(workStartHour - 12):00 PM" : "\(workStartHour):00 AM"))
        content.body = "It's \(formattedHour) in \(city.name). Your working hours now overlap."
        content.sound = .default
        
        guard let tz = TimeZone(identifier: city.timeZoneId) else { return }
        
        // Use standard DateComponents on a Calendar for the trigger.
        // `UNCalendarNotificationTrigger` will automatically adjust for DST.
        var components = DateComponents()
        components.timeZone = tz
        components.hour = workStartHour
        components.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        
        let request = UNNotificationRequest(
            identifier: "availability_\(city.id.uuidString)",
            content: content,
            trigger: trigger
        )
        
        try await UNUserNotificationCenter.current().add(request)
    }
    
    func rescheduleAllNotifications(cities: [City], workStartHour: Int) {
        Task {
            // Bulk cancel all availability notifications
            let allIdentifiers = cities.map { "availability_\($0.id.uuidString)" }
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: allIdentifiers)
            
            // Avoid prompting for permissions on background sync if they never enabled it
            let hasAnyEnabled = cities.contains { $0.notifyWhenAvailable }
            guard hasAnyEnabled else { return }
            
            // Check auth status quietly
            let status = await checkPermissionStatus()
            guard status == .authorized || status == .provisional else { return }
            
            // Reschedule
            for city in cities where city.notifyWhenAvailable {
                try? await scheduleAvailabilityNotification(for: city, workStartHour: workStartHour)
            }
        }
    }
}
