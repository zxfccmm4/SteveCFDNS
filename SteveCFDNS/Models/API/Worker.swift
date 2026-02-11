import Foundation

nonisolated struct WorkerScript: Codable, Identifiable, Sendable, Hashable {
    let id: String
    let name: String
    let createdOn: Date
    let modifiedOn: Date
    let etag: String?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case createdOn = "created_on"
        case modifiedOn = "modified_on"
        case etag
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let id = try container.decode(String.self, forKey: .id)

        self.id = id
        self.name = try container.decodeIfPresent(String.self, forKey: .name) ?? id
        self.createdOn = try container.decode(Date.self, forKey: .createdOn)
        self.modifiedOn = try container.decode(Date.self, forKey: .modifiedOn)
        self.etag = try container.decodeIfPresent(String.self, forKey: .etag)
    }
}
