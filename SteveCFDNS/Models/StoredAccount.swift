import Foundation

nonisolated struct StoredAccount: Codable, Identifiable, Hashable, Sendable {
    let id: String
    var label: String
    let createdAt: Date

    init(label: String) {
        self.id = UUID().uuidString
        self.label = label
        self.createdAt = Date()
    }
}
