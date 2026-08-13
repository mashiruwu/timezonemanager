import Foundation

struct CityGroup: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var emoji: String?
    var cityIDs: [UUID]
    
    init(id: UUID = UUID(), name: String, emoji: String? = nil, cityIDs: [UUID] = []) {
        self.id = id
        self.name = name
        self.emoji = emoji
        self.cityIDs = cityIDs
    }
}
