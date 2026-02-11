import Foundation

// MARK: - User Profile

nonisolated struct UserProfile: Codable, Identifiable, Sendable {
    let id: String
    let email: String
    let username: String
    let firstName: String?
    let lastName: String?
    let telephone: String?
    let country: String?
    let zipcode: String?
    let suspended: Bool
    let twoFactorEnabled: Bool

    enum CodingKeys: String, CodingKey {
        case id, email, username, telephone, country, zipcode, suspended
        case firstName = "first_name"
        case lastName = "last_name"
        case twoFactorEnabled = "two_factor_authentication_enabled"
    }

    var displayName: String {
        if let first = firstName, let last = lastName, !first.isEmpty {
            return "\(first) \(last)"
        }
        return username
    }
}
