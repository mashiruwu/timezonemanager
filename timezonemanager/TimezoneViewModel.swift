import SwiftUI
import Combine

@MainActor
class TimezoneViewModel: ObservableObject {
    @Published var cities: [City] = []
    @Published var tick: Date = Date()
    @Published var timeOffset: TimeInterval = 0

    private var timerCancellable: AnyCancellable?
    private var settingsCancellable: AnyCancellable?
    private let citiesKey = "cities_v1"

    var displayNow: Date { tick.addingTimeInterval(timeOffset) }
    var isPreviewingTime: Bool { abs(timeOffset) > 1 }
    var baseTimeZone: TimeZone { .current }
    var hasPinnedCities: Bool { cities.contains(where: \.isPinned) }

    var baseCityName: String {
        if let city = TimeZone.current.localizedName(for: .generic, locale: .current) {
            return city
        }
        return TimeZone.current.identifier
    }

    var freeCityLimit: Int { 5 }
    
    func canAddAnotherCity(isPro: Bool) -> Bool {
        return isPro || cities.count < freeCityLimit
    }

    init() {
        loadCities()
        startTimer()
        observeTimeSettings()
    }

    private func loadCities() {
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: citiesKey),
           let decoded = try? JSONDecoder().decode([City].self, from: data) {
            cities = decoded
        } else {
            cities = [
                City(name: "Bamenda", country: "Cameroon", timeZoneId: "Africa/Douala", subtitle: "National Day"),
                City(name: "Tokyo", country: "Japan", timeZoneId: "Asia/Tokyo", subtitle: nil),
                City(name: "Curitiba", country: "Brazil", timeZoneId: "America/Sao_Paulo", subtitle: nil)
            ]
        }
    }

    func saveCities() {
        if let data = try? JSONEncoder().encode(cities) {
            UserDefaults.standard.set(data, forKey: citiesKey)
        }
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

    func visibleCities(matching searchText: String) -> [City] {
        let sorted = cities.stablySortedWithPinnedFirst()
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return sorted }

        return sorted.filter { city in
            city.name.lowercased().contains(query) ||
            city.country.lowercased().contains(query) ||
            (city.personName?.lowercased().contains(query) ?? false)
        }
    }

    func addCity(_ city: City) {
        cities.append(city)
        saveCities()
    }

    func removeCities(at offsets: IndexSet) {
        cities.remove(atOffsets: offsets)
        saveCities()
    }

    func removeCities(withIDs ids: [City.ID]) {
        guard !ids.isEmpty else { return }
        let idsToRemove = Set(ids)
        cities.removeAll { idsToRemove.contains($0.id) }
        saveCities()
    }

    func moveCities(from source: IndexSet, to destination: Int) {
        cities.move(fromOffsets: source, toOffset: destination)
        saveCities()
    }

    func updateCity(_ city: City) {
        if let index = cities.firstIndex(where: { $0.id == city.id }) {
            cities[index] = city
            saveCities()
        }
    }

    func togglePin(for city: City) {
        if let index = cities.firstIndex(where: { $0.id == city.id }) {
            cities[index].isPinned.toggle()
            saveCities()
        }
    }

    func resetTimeOffset() {
        timeOffset = 0
    }

    func loadSampleCities() {
        cities = [
            City(id: UUID(), name: "São Paulo", country: "Brazil", timeZoneId: "America/Sao_Paulo", personName: "Ana", emoji: "🇧🇷"),
            City(id: UUID(), name: "New York", country: "United States", timeZoneId: "America/New_York", personName: "Alex", emoji: "🇺🇸"),
            City(id: UUID(), name: "London", country: "United Kingdom", timeZoneId: "Europe/London", personName: "James", emoji: "🇬🇧"),
            City(id: UUID(), name: "Tokyo", country: "Japan", timeZoneId: "Asia/Tokyo", personName: "Yuki", emoji: "🇯🇵")
        ]
        saveCities()
    }
}

private extension Array where Element == City {
    func stablySortedWithPinnedFirst() -> [City] {
        enumerated()
            .sorted { lhs, rhs in
                if lhs.element.isPinned != rhs.element.isPinned {
                    return lhs.element.isPinned && !rhs.element.isPinned
                }
                return lhs.offset < rhs.offset
            }
            .map(\.element)
    }
}

