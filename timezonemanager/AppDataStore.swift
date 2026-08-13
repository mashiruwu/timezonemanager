import SwiftUI
import Combine

@MainActor
class AppDataStore: ObservableObject {
    @Published var cities: [City] = []
    @Published var groups: [CityGroup] = []
    @Published var selectedGroupId: UUID? = nil

    private let citiesKey = "cities_v1"
    private let groupsKey = "groups_v1"

    var freeCityLimit: Int { 5 }
    
    var hasPinnedCities: Bool { cities.contains(where: \.isPinned) }

    init() {
        loadGroups()
        loadCities()
    }

    func canAddAnotherCity(storeManager: StoreManager) -> Bool {
        return storeManager.hasAccess(to: .unlimitedCities) || cities.count < freeCityLimit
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
    }

    func saveCities() {
        if let data = try? JSONEncoder().encode(cities) {
            UserDefaults.standard.set(data, forKey: citiesKey)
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
