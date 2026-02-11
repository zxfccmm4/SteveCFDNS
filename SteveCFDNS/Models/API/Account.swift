import Foundation

// MARK: - Account

nonisolated struct Account: Codable, Identifiable, Sendable, Hashable {
    let id: String
    let name: String
    let type: String?
    let settings: AccountSettings?
}

// MARK: - Account Settings

nonisolated struct AccountSettings: Codable, Sendable, Hashable {
    let enforceTwofactor: Bool?
    let accessApprovalExpiry: String?

    enum CodingKeys: String, CodingKey {
        case enforceTwofactor = "enforce_twofactor"
        case accessApprovalExpiry = "access_approval_expiry"
    }
}
