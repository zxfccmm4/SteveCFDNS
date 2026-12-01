import Foundation

nonisolated enum RuleConditionFieldGroup: CaseIterable {
    case recommended
    case request
    case client
    case geography
    case all
}

nonisolated struct RuleConditionRow: Identifiable {
    let id: UUID
    var join: String
    var field: String
    var op: String
    var value: String

    init(
        id: UUID = UUID(),
        join: String = "and",
        field: String = RuleConditionField.host.rawValue,
        op: String = RuleConditionOperator.eq.rawValue,
        value: String = ""
    ) {
        self.id = id
        self.join = join
        self.field = field
        self.op = op
        self.value = value
    }
}

nonisolated enum RuleConditionField: String, CaseIterable {
    case host = "http.host"
    case uri = "http.request.uri"
    case path = "http.request.uri.path"
    case method = "http.request.method"
    case query = "http.request.uri.query"
    case country = "ip.geoip.country"
    case sourceIP = "ip.src"
    case userAgent = "http.user_agent"

    var expressionField: String { rawValue }

    static func availableFields(for phase: String?) -> [RuleConditionField] {
        groupedFields(for: phase)
            .flatMap(\.fields)
    }

    static func groupedFields(for phase: String?) -> [(group: RuleConditionFieldGroup, fields: [RuleConditionField])] {
        switch phase {
        case "http_request_firewall_custom":
            return [
                (.recommended, [.path, .host, .method, .sourceIP]),
                (.request, [.query, .uri, .userAgent]),
                (.geography, [.country]),
            ]
        case "http_ratelimit":
            return [
                (.recommended, [.path, .host, .method, .sourceIP]),
                (.geography, [.country]),
                (.request, [.query]),
            ]
        default:
            return [
                (.all, [.path, .host, .method, .query, .sourceIP, .country, .userAgent, .uri]),
            ]
        }
    }
}

nonisolated enum RuleConditionOperator: String, CaseIterable {
    case eq = "eq"
    case ne = "ne"
    case `in` = "in"
    case contains = "contains"
    case startsWith = "starts_with"
    case endsWith = "ends_with"
    case matches = "matches"

    static func options(for fieldRawValue: String) -> [RuleConditionOperator] {
        guard let field = RuleConditionField(rawValue: fieldRawValue) else {
            return [.eq, .ne]
        }

        switch field {
        case .method, .country, .sourceIP:
            return [.eq, .ne, .in]
        case .host, .uri, .path, .query, .userAgent:
            return [.eq, .ne, .contains, .startsWith, .endsWith, .matches]
        }
    }

}

nonisolated enum RuleConditionValueOptions {
    static let methodOptions = ["GET", "POST", "PUT", "PATCH", "DELETE", "HEAD", "OPTIONS"]
    static let commonCountryCodes = ["US", "CN", "GB", "DE", "JP", "SG"]

    struct CountryOption: Identifiable {
        let code: String
        let name: String
        var id: String { code }
    }

    static let countryOptions: [CountryOption] = {
        Locale.Region.isoRegions
            .map(\.identifier)
            .sorted()
            .map { code in
                let name = Locale.current.localizedString(forRegionCode: code) ?? code
                return CountryOption(code: code, name: name)
            }
    }()

    static let countryOptionsByCode: [String: CountryOption] = {
        var map: [String: CountryOption] = [:]
        map.reserveCapacity(countryOptions.count)
        for item in countryOptions {
            map[item.code] = item
        }
        return map
    }()
}
