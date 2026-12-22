import SwiftUI
import Combine

@MainActor
class TimezoneViewModel: ObservableObject {
    @Published var tick: Date = AppClock.now()
    @Published var timeOffset: TimeInterval = 0

    private var timerCancellable: AnyCancellable?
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

    private func observeTimeSettings() {
        settingsCancellable = NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .sink { [weak self] _ in
                self?.startTimer()
            }
    }

    private func startTimer() {
        timerCancellable?.cancel()
        tick = AppClock.now()

        let interval: TimeInterval = UserDefaults.standard.bool(forKey: "showSeconds") ? 1 : 60
        timerCancellable = Timer.publish(every: interval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.tick = AppClock.now()
            }
    }

    func resetTimeOffset() {
        timeOffset = 0
    }
}
