import SwiftUI
import Combine

@MainActor
class TimezoneViewModel: ObservableObject {
    @Published var tick: Date = AppClock.now()
    @Published var timeOffset: TimeInterval = 0

    private var timer: Timer?
    private var tickInterval: TimeInterval = 0
    private var settingsCancellable: AnyCancellable?

    var displayNow: Date { tick.addingTimeInterval(timeOffset) }
    var isPreviewingTime: Bool { abs(timeOffset) > 1 }
    var baseTimeZone: TimeZone { .current }

    var baseCityName: String {
        CountryService.shared.location(for: TimeZone.current.identifier).city
    }

    init() {
        startTimer()
        observeTimeSettings()
    }

    deinit {
        timer?.invalidate()
    }

    private static var wantedInterval: TimeInterval {
        UserDefaults.standard.bool(forKey: "showSeconds") ? 1 : 60
    }

    /// Only the "Show seconds" setting changes the tick; other writes (saving cities,
    /// for example) must not restart the timer.
    private func observeTimeSettings() {
        settingsCancellable = NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .map { _ in Self.wantedInterval }
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] interval in
                guard let self, interval != self.tickInterval else { return }
                self.startTimer()
            }
    }

    /// Call when the app comes back to the foreground: timers don't fire while suspended.
    func refresh() {
        startTimer()
    }

    /// The first moment after `date` that sits on a whole `interval` (a whole minute or second),
    /// so the clock changes exactly when the minute does.
    nonisolated static func nextTickDate(after date: Date, interval: TimeInterval) -> Date {
        let t = date.timeIntervalSinceReferenceDate
        return Date(timeIntervalSinceReferenceDate: (floor(t / interval) + 1) * interval)
    }

    private func startTimer() {
        timer?.invalidate()
        tick = AppClock.now()

        let interval = Self.wantedInterval
        tickInterval = interval
        let timer = Timer(fire: Self.nextTickDate(after: Date(), interval: interval), interval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.tick = AppClock.now()
            }
        }
        timer.tolerance = interval >= 60 ? 0.3 : 0.05
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func resetTimeOffset() {
        timeOffset = 0
    }
}
