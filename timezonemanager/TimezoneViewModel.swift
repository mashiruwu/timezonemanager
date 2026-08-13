import SwiftUI
import Combine

@MainActor
class TimezoneViewModel: ObservableObject {
    @Published var tick: Date = Date()
    @Published var timeOffset: TimeInterval = 0

    private var timerCancellable: AnyCancellable?
    private var settingsCancellable: AnyCancellable?

    var displayNow: Date { tick.addingTimeInterval(timeOffset) }
    var isPreviewingTime: Bool { abs(timeOffset) > 1 }
    var baseTimeZone: TimeZone { .current }

    var baseCityName: String {
        if let city = TimeZone.current.localizedName(for: .generic, locale: .current) {
            return city
        }
        return TimeZone.current.identifier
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
        tick = Date()

        let interval: TimeInterval = UserDefaults.standard.bool(forKey: "showSeconds") ? 1 : 60
        timerCancellable = Timer.publish(every: interval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.tick = Date()
            }
    }

    func resetTimeOffset() {
        timeOffset = 0
    }
}
