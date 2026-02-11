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
            return "不加密回源，不推荐用于生产。"
        case .flexible:
            return "客户端到 Cloudflare 加密，Cloudflare 到源站不加密。"
        case .full:
            return "全链路加密，但不验证源站证书有效性。"
        case .strict:
            return "全链路加密并验证源站证书。推荐。"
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
