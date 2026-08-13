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
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.name = try container.decode(String.self, forKey: .name)
        self.emoji = try container.decodeIfPresent(String.self, forKey: .emoji)
        self.cityIDs = try container.decodeIfPresent([UUID].self, forKey: .cityIDs) ?? []
    }
}
