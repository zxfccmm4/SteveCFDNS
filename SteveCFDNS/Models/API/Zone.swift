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
    let expiresOn: Date?
    let account: ZoneAccount
    let plan: ZonePlan?

    enum CodingKeys: String, CodingKey {
        case id, name, status, paused, type
        case developmentMode = "development_mode"
        case nameServers = "name_servers"
        case originalNameServers = "original_name_servers"
        case modifiedOn = "modified_on"
        case createdOn = "created_on"
        case expiresOn = "expires_on"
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
        case .active: L10n.zoneStatusActive
        case .pending: L10n.zoneStatusPending
        case .initializing: L10n.zoneStatusInitializing
        case .moved: L10n.zoneStatusMoved
        case .deleted: L10n.zoneStatusDeleted
        case .deactivated: L10n.zoneStatusDeactivated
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

// MARK: - Selective Cache Purge Body

nonisolated struct PurgeCacheSelectiveBody: Encodable, Sendable {
    let files: [String]?
    let tags: [String]?
    let hosts: [String]?
    let prefixes: [String]?

    init(
        files: [String]? = nil,
        tags: [String]? = nil,
        hosts: [String]? = nil,
        prefixes: [String]? = nil
    ) {
        self.files = files
        self.tags = tags
        self.hosts = hosts
        self.prefixes = prefixes
    }
}

// MARK: - Zone String Setting Result

nonisolated struct ZoneStringSettingResult: Decodable, Sendable {
    let id: String
    let value: String
    let editable: Bool?
    let timeRemaining: Int?
    let modifiedOn: Date?

    enum CodingKeys: String, CodingKey {
        case id, value, editable
        case timeRemaining = "time_remaining"
        case modifiedOn = "modified_on"
    }
}

// MARK: - Activation Check Result

nonisolated struct ZoneActivationCheckResult: Decodable, Sendable {
    let id: String
}
