import Foundation

struct City: Identifiable, Equatable, Codable {
    var id: UUID
    var name: String
    var country: String
    var timeZoneId: String
    var subtitle: String?
    var personName: String?
    var emoji: String?
    var isPinned: Bool
    var groupName: String?
    var notifyWhenAvailable: Bool

    init(id: UUID = UUID(), name: String, country: String, timeZoneId: String, subtitle: String? = nil, personName: String? = nil, emoji: String? = nil, isPinned: Bool = false, groupName: String? = nil, notifyWhenAvailable: Bool = false) {
        self.id = id
        self.name = name
        self.country = country
        self.timeZoneId = timeZoneId
        self.subtitle = subtitle
        self.personName = personName
        self.emoji = emoji
        self.isPinned = isPinned
        self.groupName = groupName
        self.notifyWhenAvailable = notifyWhenAvailable
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.name = try container.decode(String.self, forKey: .name)
        self.country = try container.decode(String.self, forKey: .country)
        self.timeZoneId = try container.decode(String.self, forKey: .timeZoneId)
        self.subtitle = try container.decodeIfPresent(String.self, forKey: .subtitle)
        self.personName = try container.decodeIfPresent(String.self, forKey: .personName)
        self.emoji = try container.decodeIfPresent(String.self, forKey: .emoji)
        self.isPinned = try container.decodeIfPresent(Bool.self, forKey: .isPinned) ?? false
        self.groupName = try container.decodeIfPresent(String.self, forKey: .groupName)
        self.notifyWhenAvailable = try container.decodeIfPresent(Bool.self, forKey: .notifyWhenAvailable) ?? false
    }
}
