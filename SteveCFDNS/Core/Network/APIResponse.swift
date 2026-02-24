import Foundation

// MARK: - Standard Cloudflare API Response Envelope

nonisolated struct APIResponse<T: Decodable & Sendable>: Decodable, Sendable {
    let success: Bool
    let errors: [APIErrorDetail]
    let messages: [APIMessage]
    let result: T
    let resultInfo: ResultInfo?

    enum CodingKeys: String, CodingKey {
        case success, errors, messages, result
        case resultInfo = "result_info"
    }
}

// MARK: - Optional Result Variant (for delete operations that return null result)

nonisolated struct APIResponseOptional<T: Decodable & Sendable>: Decodable, Sendable {
    let success: Bool
    let errors: [APIErrorDetail]
    let messages: [APIMessage]
    let result: T?
    let resultInfo: ResultInfo?

    enum CodingKeys: String, CodingKey {
        case success, errors, messages, result
        case resultInfo = "result_info"
    }
}

// MARK: - Message

nonisolated struct APIMessage: Decodable, Sendable {
    let code: Int
    let message: String
    let type: String?
}

// MARK: - Pagination Info

nonisolated struct ResultInfo: Decodable, Sendable {
    let page: Int
    let perPage: Int
    let count: Int
    let totalCount: Int
    let totalPages: Int

    enum CodingKeys: String, CodingKey {
        case page
        case perPage = "per_page"
        case count
        case totalCount = "total_count"
        case totalPages = "total_pages"
    }
}

// MARK: - Empty Result (for delete responses)

nonisolated struct EmptyResult: Decodable, Sendable {}

// MARK: - Token Verify Result

nonisolated struct TokenVerifyResult: Decodable, Sendable {
    let id: String
    let status: String
}


// MARK: - Token Details (for introspecting token policies)

nonisolated struct TokenDetails: Decodable, Sendable {
    let id: String
    let name: String?
    let status: String
    let policies: [TokenPolicy]?
}

nonisolated struct TokenPolicy: Decodable, Sendable {
    let id: String?
    let effect: String?
    let permissionGroups: [TokenPermissionGroup]?
    let resources: [String: String]?

    init(
        id: String?,
        effect: String?,
        permissionGroups: [TokenPermissionGroup]?,
        resources: [String: String]?
    ) {
        self.id = id
        self.effect = effect
        self.permissionGroups = permissionGroups
        self.resources = resources
    }

    enum CodingKeys: String, CodingKey {
        case id, effect, resources
        case permissionGroups = "permission_groups"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id)
        effect = try container.decodeIfPresent(String.self, forKey: .effect)
        permissionGroups = try container.decodeIfPresent([TokenPermissionGroup].self, forKey: .permissionGroups)

        if let flat = try? container.decode([String: String].self, forKey: .resources) {
            resources = flat
            return
        }

        if let nested = try? container.decode([String: TokenResourceNode].self, forKey: .resources) {
            resources = TokenPolicy.flattenResources(nested)
            return
        }

        resources = nil
    }

    private static func flattenResources(_ input: [String: TokenResourceNode]) -> [String: String] {
        var flattened: [String: String] = [:]
        for (key, value) in input {
            switch value {
            case .wildcard(let marker):
                flattened[key] = marker
            case .nested(let children):
                flattened[key] = "*"
                for (childKey, childValue) in flattenResources(children) {
                    flattened[childKey] = childValue
                }
            }
        }
        return flattened
    }
}

private nonisolated enum TokenResourceNode: Decodable, Sendable {
    case wildcard(String)
    case nested([String: TokenResourceNode])

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let marker = try? container.decode(String.self) {
            self = .wildcard(marker)
            return
        }
        if let dictionary = try? container.decode([String: TokenResourceNode].self) {
            self = .nested(dictionary)
            return
        }

        throw DecodingError.typeMismatch(
            TokenResourceNode.self,
            .init(codingPath: decoder.codingPath, debugDescription: "Unsupported token resource node")
        )
    }
}

nonisolated struct TokenPermissionGroup: Decodable, Sendable {
    let id: String
    let name: String?
}
