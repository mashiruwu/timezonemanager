import Foundation

/// The app's "now". Debug builds can pin it for App Store screenshots:
/// launch with `-screenshotTime 09:41` to freeze the clock at 9:41 today in the device's time zone.
enum AppClock {
    static func now() -> Date {
        #if DEBUG
        if let pinned = pinnedDate { return pinned }
        #endif
        return Date()
    }

    #if DEBUG
    private static let pinnedDate: Date? = {
        guard let value = UserDefaults.standard.string(forKey: "screenshotTime") else { return nil }
        let parts = value.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return nil }
        return Calendar.current.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: Date())
    }()
    #endif
}

/// Debug builds only: `-screenshotScene plan|bestTime|addCity|paywall` opens that screen on launch.
enum ScreenshotScene: String {
    case world, plan, bestTime, addCity, paywall

    /// `-screenshotSamples YES` fills an empty list with the sample people.
    static var loadsSamples: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "screenshotSamples")
        #else
        return false
        #endif
    }

    static var current: ScreenshotScene {
        #if DEBUG
        return UserDefaults.standard.string(forKey: "screenshotScene").flatMap(ScreenshotScene.init) ?? .world
        #else
        return .world
        #endif
    }
}
