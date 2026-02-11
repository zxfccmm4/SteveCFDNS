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
        case "forwarding_url": "转发 URL"
        case "cache_level": "缓存级别"
        case "ssl": "SSL"
        case "always_use_https": "强制 HTTPS"
        case "browser_cache_ttl": "浏览器缓存 TTL"
        case "security_level": "安全级别"
        case "disable_security": "禁用安全"
        case "always_online": "始终在线"
        case "minify": "代码压缩"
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
        case .bool(let b): b ? "开" : "关"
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
