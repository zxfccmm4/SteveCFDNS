import Foundation

nonisolated struct Ruleset: Codable, Identifiable, Sendable {
    let id: String
    let name: String
    let description: String?
    let kind: String
    let phase: String
    let rules: [RulesetRule]
    let lastUpdated: Date?

    enum CodingKeys: String, CodingKey {
        case id, name, description, kind, phase, rules
        case lastUpdated = "last_updated"
    }

    init(
        id: String,
        name: String,
        description: String?,
        kind: String,
        phase: String,
        rules: [RulesetRule],
        lastUpdated: Date?
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.kind = kind
        self.phase = phase
        self.rules = rules
        self.lastUpdated = lastUpdated
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        kind = try container.decode(String.self, forKey: .kind)
        phase = try container.decode(String.self, forKey: .phase)
        rules = try container.decodeIfPresent([RulesetRule].self, forKey: .rules) ?? []
        lastUpdated = try container.decodeIfPresent(Date.self, forKey: .lastUpdated)
    }

    var ruleCount: Int { rules.count }
}

nonisolated struct RulesetRule: Codable, Identifiable, Sendable {
    let id: String
    let action: String
    let expression: String
    let description: String?
    let enabled: Bool
    let actionParameters: [String: RulesetJSONValue]?
    let position: RulesetRulePosition?
    let lastUpdated: Date?

    enum CodingKeys: String, CodingKey {
        case id, action, expression, description, enabled, position
        case actionParameters = "action_parameters"
        case lastUpdated = "last_updated"
    }

    init(
        id: String,
        action: String,
        expression: String,
        description: String?,
        enabled: Bool,
        actionParameters: [String: RulesetJSONValue]?,
        position: RulesetRulePosition?,
        lastUpdated: Date?
    ) {
        self.id = id
        self.action = action
        self.expression = expression
        self.description = description
        self.enabled = enabled
        self.actionParameters = actionParameters
        self.position = position
        self.lastUpdated = lastUpdated
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        action = try container.decode(String.self, forKey: .action)
        expression = try container.decode(String.self, forKey: .expression)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        enabled = try container.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        actionParameters = try container.decodeIfPresent([String: RulesetJSONValue].self, forKey: .actionParameters)
        position = try container.decodeIfPresent(RulesetRulePosition.self, forKey: .position)
        lastUpdated = try container.decodeIfPresent(Date.self, forKey: .lastUpdated)
    }
}

nonisolated struct RulesetRulePosition: Codable, Sendable {
    let index: Int?
    let before: String?
    let after: String?
}

nonisolated enum RulesetJSONValue: Codable, Sendable {
    case string(String)
    case number(Double)
    case bool(Bool)
    case object([String: RulesetJSONValue])
    case array([RulesetJSONValue])
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
            return
        }
        if let value = try? container.decode(Bool.self) {
            self = .bool(value)
            return
        }
        if let value = try? container.decode(Double.self) {
            self = .number(value)
            return
        }
        if let value = try? container.decode(String.self) {
            self = .string(value)
            return
        }
        if let value = try? container.decode([RulesetJSONValue].self) {
            self = .array(value)
            return
        }
        if let value = try? container.decode([String: RulesetJSONValue].self) {
            self = .object(value)
            return
        }
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported JSON value")
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let value):
            try container.encode(value)
        case .number(let value):
            try container.encode(value)
        case .bool(let value):
            try container.encode(value)
        case .object(let value):
            try container.encode(value)
        case .array(let value):
            try container.encode(value)
        case .null:
            try container.encodeNil()
        }
    }
}

nonisolated struct RulesetCreateBody: Codable, Sendable {
    let name: String
    let description: String?
    let kind: String
    let phase: String
    let rules: [RulesetRuleCreateBody]
}

nonisolated struct RulesetRuleCreateBody: Codable, Sendable {
    let action: String
    let expression: String
    let description: String?
    let enabled: Bool
    let actionParameters: [String: RulesetJSONValue]?

    enum CodingKeys: String, CodingKey {
        case action, expression, description, enabled
        case actionParameters = "action_parameters"
    }
}

nonisolated struct RulesetRuleUpdateBody: Codable, Sendable {
    let action: String?
    let expression: String?
    let description: String?
    let enabled: Bool?
    let actionParameters: [String: RulesetJSONValue]?

    enum CodingKeys: String, CodingKey {
        case action, expression, description, enabled
        case actionParameters = "action_parameters"
    }
}
