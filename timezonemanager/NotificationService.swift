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
        if status == .authorized || status == .provisional { return true }
        
        return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }
    
    func cancelNotification(for cityId: UUID) {
        let baseIdentifier = "availability_\(cityId.uuidString)"
        let identifiers = [baseIdentifier] + (2...6).map { "\(baseIdentifier)_weekday_\($0)" }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
    }
    
    func scheduleAvailabilityNotification(for city: City, workStartHour: Int) async throws {
        // First cancel any existing notification for this city
        cancelNotification(for: city.id)
        
        guard city.notifyWhenAvailable else { return }
        
        let authorized = try await requestAuthorization()
        guard authorized else { return }
        
        let content = UNMutableNotificationContent()
        let name = city.personName ?? city.name
        content.title = String(localized: "\(name) is starting work")
        
        guard let tz = TimeZone(identifier: city.timeZoneId) else { return }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        let startDate = cal.date(bySettingHour: workStartHour, minute: 0, second: 0, of: Date()) ?? Date()
        // Follows the 12/24h setting and the app language ("9:00 a. m.", "09:00").
        let formattedHour = TimeFormatterService.shared.shortTimeString(from: startDate, in: tz)
        content.body = String(localized: "It's \(formattedHour) in \(city.name), so their workday is starting.")
        content.sound = .default
        
        // Use standard DateComponents on a Calendar for the trigger.
        // `UNCalendarNotificationTrigger` will automatically adjust for DST.
        for weekday in 2...6 {
            var components = DateComponents()
            components.timeZone = tz
            components.weekday = weekday
            components.hour = workStartHour
            components.minute = 0

            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            let request = UNNotificationRequest(
                identifier: "availability_\(city.id.uuidString)_weekday_\(weekday)",
                content: content,
                trigger: trigger
            )
            try await UNUserNotificationCenter.current().add(request)
        }
    }
    
    private var rescheduleTask: Task<Void, Never>?

    /// Cancels every start-of-work alert (e.g. when Pro is refunded).
    func cancelAll(cities: [City]) {
        rescheduleTask?.cancel()
        for city in cities { cancelNotification(for: city.id) }
    }

    /// Debounced: rapid stepper taps end with one reschedule for the last value.
    func rescheduleAllNotifications(cities: [City], workStartHour: Int, isPro: Bool = true) {
        rescheduleTask?.cancel()
        guard isPro else {
            cancelAll(cities: cities)
            return
        }
        rescheduleTask = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            // Bulk cancel all availability notifications
            let allIdentifiers = cities.flatMap { city in
                let baseIdentifier = "availability_\(city.id.uuidString)"
                return [baseIdentifier] + (2...6).map { "\(baseIdentifier)_weekday_\($0)" }
            }
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: allIdentifiers)
            
            // Avoid prompting for permissions on background sync if they never enabled it
            let hasAnyEnabled = cities.contains { $0.notifyWhenAvailable }
            guard hasAnyEnabled else { return }
            
            // Check auth status quietly
            let status = await checkPermissionStatus()
            guard status == .authorized || status == .provisional else { return }
            
            // Reschedule
            for city in cities where city.notifyWhenAvailable {
                guard !Task.isCancelled else { return }
                try? await scheduleAvailabilityNotification(for: city, workStartHour: workStartHour)
            }
        }
    }
}
