import Foundation

nonisolated enum SSLMode: String, Codable, CaseIterable, Sendable, Identifiable {
    case off
    case flexible
    case full
    case strict = "strict"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .off: return "Off"
        case .flexible: return "Flexible"
        case .full: return "Full"
        case .strict: return "Full (Strict)"
        }
    }

    var descriptionText: String {
        switch self {
        case .off:
            return L10n.sslModeOffDescription
        case .flexible:
            return L10n.sslModeFlexibleDescription
        case .full:
            return L10n.sslModeFullDescription
        case .strict:
            return L10n.sslModeStrictDescription
        }
    }
}

nonisolated struct SSLSettingResult: Decodable, Sendable {
    let id: String
    let value: SSLMode
    let editable: Bool
    let modifiedOn: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case value
        case editable
        case modifiedOn = "modified_on"
    }
}
