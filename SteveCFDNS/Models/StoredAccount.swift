import Foundation

nonisolated struct StoredAccount: Codable, Identifiable, Hashable, Sendable {
    let id: String
    var label: String
    let createdAt: Date
    var allowedZoneIds: [String]?

    init(label: String, allowedZoneIds: [String]? = nil) {
        self.id = UUID().uuidString
        self.label = label
        self.createdAt = Date()
        self.allowedZoneIds = allowedZoneIds
    }
}
