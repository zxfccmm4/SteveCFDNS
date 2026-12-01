import Foundation

nonisolated struct PageRule: Codable, Identifiable, Sendable {
    let id: String
    let targets: [PageRuleTarget]
    let actions: [PageRuleAction]
    let status: String
    let priority: Int
    let createdOn: Date
    let modifiedOn: Date

    enum CodingKeys: String, CodingKey {
        case id, targets, actions, status, priority
        case createdOn = "created_on"
        case modifiedOn = "modified_on"
    }

    var isActive: Bool { status == "active" }

    var targetURL: String {
        targets.first?.constraint.value ?? ""
    }

    var actionSummary: String {
        actions.map { $0.displayName }.joined(separator: ", ")
    }
}

nonisolated struct PageRuleTarget: Codable, Sendable {
    let target: String
    let constraint: PageRuleConstraint
}

nonisolated struct PageRuleConstraint: Codable, Sendable {
    let type: String
    let value: String

    enum CodingKeys: String, CodingKey {
        case type = "operator"
        case value
    }
}

nonisolated struct PageRuleAction: Codable, Sendable {
    let id: String
    let value: PageRuleActionValue?

    var displayName: String {
        switch id {
        case "forwarding_url": L10n.actionForwardURL
        case "cache_level": L10n.actionCacheLevel
        case "ssl": "SSL"
        case "always_use_https": L10n.actionAlwaysHTTPS
        case "browser_cache_ttl": L10n.actionBrowserTTL
        case "security_level": L10n.actionSecurityLevel
        case "disable_security": L10n.actionDisableSecurity
        case "always_online": L10n.actionAlwaysOnline
        case "minify": L10n.actionMinify
        case "rocket_loader": "Rocket Loader"
        default: id
        }
    }
}

nonisolated enum PageRuleActionValue: Codable, Sendable {
    case string(String)
    case int(Int)
    case bool(Bool)
    case forwarding(ForwardingValue)
    case dictionary([String: String])

    nonisolated struct ForwardingValue: Codable, Sendable {
        let url: String
        let statusCode: Int

        enum CodingKeys: String, CodingKey {
            case url
            case statusCode = "status_code"
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let s = try? container.decode(String.self) { self = .string(s); return }
        if let i = try? container.decode(Int.self) { self = .int(i); return }
        if let b = try? container.decode(Bool.self) { self = .bool(b); return }
        if let f = try? container.decode(ForwardingValue.self) { self = .forwarding(f); return }
        if let d = try? container.decode([String: String].self) { self = .dictionary(d); return }
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported PageRule action value")
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let s): try container.encode(s)
        case .int(let i): try container.encode(i)
        case .bool(let b): try container.encode(b)
        case .forwarding(let f): try container.encode(f)
        case .dictionary(let d): try container.encode(d)
        }
    }

    var displayValue: String {
        switch self {
        case .string(let s): s
        case .int(let i): "\(i)"
        case .bool(let b): b ? L10n.commonOn : L10n.commonOff
        case .forwarding(let f): "\(f.statusCode) → \(f.url)"
        case .dictionary(let d): d.values.joined(separator: ", ")
        }
    }
}

nonisolated struct PageRuleCreateBody: Codable, Sendable {
    let targets: [PageRuleTarget]
    let actions: [PageRuleAction]
    let status: String
    let priority: Int
}
