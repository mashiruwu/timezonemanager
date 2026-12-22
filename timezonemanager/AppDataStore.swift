import SwiftUI
import Combine

@MainActor
class AppDataStore: ObservableObject {
    @Published var cities: [City] = []
    @Published var groups: [CityGroup] = []
    @Published var selectedGroupId: UUID? = nil

    private let citiesKey = "cities_v1"
    private let groupsKey = "groups_v1"
    private let defaults: UserDefaults

    var freeCityLimit: Int { 5 }
    
    var hasPinnedCities: Bool { cities.contains(where: \.isPinned) }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        loadGroups()
        loadCities()
    }

    func canAddAnotherCity(storeManager: StoreManager) -> Bool {
        return storeManager.hasAccess(to: .unlimitedCities) || countedCities < freeCityLimit
    }

    /// Cities that count toward the free limit: the sample people don't, so trying
    /// the samples never leaves a new user with a single free slot.
    var countedCities: Int {
        cities.filter { !$0.isSample }.count
    }

    private func loadGroups() {
        if let data = defaults.data(forKey: groupsKey),
           let decoded = try? JSONDecoder().decode([CityGroup].self, from: data) {
            groups = decoded
        } else {
            groups = []
        }
    }

    func saveGroups() {
        if let data = try? JSONEncoder().encode(groups) {
            defaults.set(data, forKey: groupsKey)
        }
    }

    private func loadCities() {
        var didMigrate = false
        
        if let data = defaults.data(forKey: citiesKey),
           let decoded = try? JSONDecoder().decode([City].self, from: data) {
            cities = decoded
        } else {
            cities = []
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
    }

    func saveCities() {
        if let data = try? JSONEncoder().encode(cities) {
            defaults.set(data, forKey: citiesKey)
        }
        // Only the real store feeds the widget (tests use their own defaults).
        if defaults === UserDefaults.standard {
            WidgetSync.push(cities: cities)
        }
    }

    func visibleCities(matching searchText: String) -> [City] {
        var sorted = cities.stablySortedWithPinnedFirst()
        
        if let groupId = selectedGroupId {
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
    }

    func removeCities(at offsets: IndexSet) {
        let ids = offsets.compactMap { cities.indices.contains($0) ? cities[$0].id : nil }
        removeCities(withIDs: ids)
    }

    func removeCities(withIDs ids: [City.ID]) {
        guard !ids.isEmpty else { return }
        for id in ids {
            NotificationService.shared.cancelNotification(for: id)
        }
        let idsToRemove = Set(ids)
        cities.removeAll { idsToRemove.contains($0.id) }
        removeCityReferencesFromGroups(idsToRemove)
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
                let hour = defaults.integer(forKey: "workStartHour")
                let workStartHour = hour == 0 && defaults.object(forKey: "workStartHour") == nil ? 9 : hour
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

    func loadSampleCities() {
        guard cities.isEmpty else { return }
        cities = [
            City(id: UUID(), name: String(localized: "São Paulo"), country: "Brazil", timeZoneId: "America/Sao_Paulo", personName: "Ana", emoji: "🇧🇷", isSample: true),
            City(id: UUID(), name: String(localized: "New York"), country: "United States", timeZoneId: "America/New_York", personName: "Alex", emoji: "🇺🇸", isSample: true),
            City(id: UUID(), name: String(localized: "London"), country: "United Kingdom", timeZoneId: "Europe/London", personName: "James", emoji: "🇬🇧", isSample: true),
            City(id: UUID(), name: String(localized: "Tokyo"), country: "Japan", timeZoneId: "Asia/Tokyo", personName: "Yuki", emoji: "🇯🇵", isSample: true)
        ]
        saveCities()
    }

    private func removeCityReferencesFromGroups(_ cityIDs: Set<City.ID>) {
        var changed = false
        for index in groups.indices {
            let originalCount = groups[index].cityIDs.count
            groups[index].cityIDs.removeAll { cityIDs.contains($0) }
            changed = changed || groups[index].cityIDs.count != originalCount
        }
        if changed {
            saveGroups()
        }
    }
}

extension Array where Element == City {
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
