import Foundation

// MARK: - Zone

nonisolated struct Zone: Codable, Identifiable, Sendable, Hashable {
    let id: String
    let name: String
    let status: ZoneStatus
    let paused: Bool
    let type: String
    let developmentMode: Int
    let nameServers: [String]
    let originalNameServers: [String]?
    let modifiedOn: Date
    let createdOn: Date
    let account: ZoneAccount
    let plan: ZonePlan?

    enum CodingKeys: String, CodingKey {
        case id, name, status, paused, type
        case developmentMode = "development_mode"
        case nameServers = "name_servers"
        case originalNameServers = "original_name_servers"
        case modifiedOn = "modified_on"
        case createdOn = "created_on"
        case account, plan
    }
}

// MARK: - Zone Status

nonisolated enum ZoneStatus: String, Codable, Sendable, Hashable {
    case active
    case pending
    case initializing
    case moved
    case deleted
    case deactivated

    var displayName: String {
        switch self {
        case .active: "Active"
        case .pending: "Pending"
        case .initializing: "Initializing"
        case .moved: "Moved"
        case .deleted: "Deleted"
        case .deactivated: "Deactivated"
        }
    }

    var iconName: String {
        switch self {
        case .active: "checkmark.circle.fill"
        case .pending: "clock.fill"
        case .initializing: "arrow.triangle.2.circlepath"
        case .moved: "arrow.right.circle.fill"
        case .deleted: "trash.circle.fill"
        case .deactivated: "xmark.circle.fill"
        }
    }
}

// MARK: - Zone Account (embedded)

nonisolated struct ZoneAccount: Codable, Sendable, Hashable {
    let id: String
    let name: String
}

// MARK: - Zone Plan (embedded)

nonisolated struct ZonePlan: Codable, Sendable, Hashable {
    let id: String
    let name: String
    let price: Double?
    let currency: String?
    let frequency: String?
    let isSubscribed: Bool?
    let canSubscribe: Bool?
    let legacyId: String?

    enum CodingKeys: String, CodingKey {
        case id, name, price, currency, frequency
        case isSubscribed = "is_subscribed"
        case canSubscribe = "can_subscribe"
        case legacyId = "legacy_id"
    }
}

// MARK: - Zone Create Body

nonisolated struct ZoneCreateBody: Encodable, Sendable {
    let name: String
    let account: AccountRef

    nonisolated struct AccountRef: Encodable, Sendable {
        let id: String
    }
}
