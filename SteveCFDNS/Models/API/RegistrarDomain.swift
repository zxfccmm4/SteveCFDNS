import Foundation

// MARK: - Registrar Domain

nonisolated struct RegistrarDomain: Codable, Sendable, Hashable {
    let id: String?
    let name: String
    let createdAt: Date?
    let expiresAt: Date?
    let autoRenew: Bool?

    enum CodingKeys: String, CodingKey {
        case id, name
        case createdAt = "created_at"
        case expiresAt = "expires_at"
        case autoRenew = "auto_renew"
    }
}
