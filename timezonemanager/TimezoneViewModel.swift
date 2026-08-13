import SwiftUI
import Combine

@MainActor
class TimezoneViewModel: ObservableObject {
    @Published var cities: [City] = []
    @Published var groups: [CityGroup] = []
    @Published var tick: Date = Date()
    @Published var timeOffset: TimeInterval = 0
    @Published var selectedGroupId: UUID? = nil
    @Published var cachedHolidays: [String: [Holiday]] = [:]

    let holidayProvider: HolidayProviding = LocalHolidayProvider()
    private var timerCancellable: AnyCancellable?
    private var settingsCancellable: AnyCancellable?
    private let citiesKey = "cities_v1"
    private let groupsKey = "groups_v1"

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
        loadGroups()
        loadCities()
        startTimer()
        observeTimeSettings()
        
        Task {
            await fetchHolidays(for: Calendar.current.component(.year, from: Date()))
        }
    }

    private func loadGroups() {
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: groupsKey),
           let decoded = try? JSONDecoder().decode([CityGroup].self, from: data) {
            groups = decoded
        } else {
            groups = []
        }
    }

    func saveGroups() {
        if let data = try? JSONEncoder().encode(groups) {
            UserDefaults.standard.set(data, forKey: groupsKey)
        }
    }

    private func loadCities() {
        let defaults = UserDefaults.standard
        var didMigrate = false
        
        if let data = defaults.data(forKey: citiesKey),
           let decoded = try? JSONDecoder().decode([City].self, from: data) {
            cities = decoded
        } else {
            cities = [
                City(name: "Bamenda", country: "Cameroon", timeZoneId: "Africa/Douala", subtitle: "National Day"),
                City(name: "Tokyo", country: "Japan", timeZoneId: "Asia/Tokyo", subtitle: nil),
                City(name: "Curitiba", country: "Brazil", timeZoneId: "America/Sao_Paulo", subtitle: nil)
            ]
            didMigrate = true
        }
        
        // Migrate legacy `groupName` to `CityGroup`
        for index in cities.indices {
            if let oldGroupName = cities[index].groupName, !oldGroupName.isEmpty {
                // Find or create group
                if let groupIndex = groups.firstIndex(where: { $0.name == oldGroupName }) {
                    if !groups[groupIndex].cityIDs.contains(cities[index].id) {
                        groups[groupIndex].cityIDs.append(cities[index].id)
                    }
                } else {
                    let newGroup = CityGroup(name: oldGroupName, cityIDs: [cities[index].id])
                    groups.append(newGroup)
                }
                
                // Clear legacy groupName
                cities[index].groupName = nil
                didMigrate = true
            }
        }
        
        if didMigrate {
            saveCities()
            saveGroups()
        }
        
        Task {
            await fetchHolidays(for: Calendar.current.component(.year, from: Date()))
        }
    }

    func saveCities() {
        if let data = try? JSONEncoder().encode(cities) {
            UserDefaults.standard.set(data, forKey: citiesKey)
        }
    }

    // MARK: - Holiday Management
    func fetchHolidays(for year: Int) async {
        var newCache: [String: [Holiday]] = [:]
        for city in cities {
            if newCache[city.timeZoneId] == nil {
                do {
                    let holidays = try await holidayProvider.holidays(for: city.timeZoneId, year: year)
                    newCache[city.timeZoneId] = holidays
                } catch {
                    print("Failed to fetch holidays for \(city.timeZoneId): \(error)")
                }
            }
        }
        
        await MainActor.run {
            self.cachedHolidays = newCache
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
        var sorted = cities.stablySortedWithPinnedFirst()
        
        if let groupId = selectedGroupId {
            // "Pinned" special group UUID could be handled, but let's assume UUID() for real groups.
            // Actually, if we want a "Pinned" chip, we can use a static UUID. 
            // For now, let's just filter by group if it exists.
            if let group = groups.first(where: { $0.id == groupId }) {
                sorted = sorted.filter { group.cityIDs.contains($0.id) }
            } else if groupId.uuidString == "00000000-0000-0000-0000-000000000000" { // Pinned pseudo-group
                sorted = sorted.filter { $0.isPinned }
            }
        }
        
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return sorted }

        return sorted.filter { city in
            city.name.lowercased().contains(query) ||
            city.country.lowercased().contains(query) ||
            (city.personName?.lowercased().contains(query) ?? false)
        }
    }

    // MARK: - Group Management
    func addGroup(_ group: CityGroup) {
        groups.append(group)
        saveGroups()
    }

    func updateGroup(_ group: CityGroup) {
        if let index = groups.firstIndex(where: { $0.id == group.id }) {
            groups[index] = group
            saveGroups()
        }
    }

    func deleteGroup(id: UUID) {
        groups.removeAll { $0.id == id }
        if selectedGroupId == id {
            selectedGroupId = nil
        }
        saveGroups()
    }
    
    // MARK: - City Management

    func addCity(_ city: City) {
        cities.append(city)
        saveCities()
        Task { await fetchHolidays(for: Calendar.current.component(.year, from: Date())) }
    }

    func removeCities(at offsets: IndexSet) {
        for index in offsets {
            NotificationService.shared.cancelNotification(for: cities[index].id)
        }
        cities.remove(atOffsets: offsets)
        saveCities()
    }

    func removeCities(withIDs ids: [City.ID]) {
        guard !ids.isEmpty else { return }
        for id in ids {
            NotificationService.shared.cancelNotification(for: id)
        }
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
            
            if city.notifyWhenAvailable {
                let hour = UserDefaults.standard.integer(forKey: "workStartHour")
                let workStartHour = hour == 0 && UserDefaults.standard.object(forKey: "workStartHour") == nil ? 9 : hour
                Task {
                    try? await NotificationService.shared.scheduleAvailabilityNotification(for: city, workStartHour: workStartHour)
                }
            } else {
                NotificationService.shared.cancelNotification(for: city.id)
            }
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

