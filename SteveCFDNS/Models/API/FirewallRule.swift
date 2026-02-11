import Foundation

nonisolated struct FirewallRule: Codable, Identifiable, Sendable {
    let id: String
    let description: String?
    let action: String
    let filter: FirewallFilter
    let priority: Int?
    let paused: Bool
    let createdOn: Date?
    let modifiedOn: Date?

    enum CodingKeys: String, CodingKey {
        case id, description, action, filter, priority, paused
        case createdOn = "created_on"
        case modifiedOn = "modified_on"
    }

    var actionDisplayName: String {
        switch action {
        case "block": "拦截"
        case "challenge": "质询"
        case "js_challenge": "JS 质询"
        case "managed_challenge": "托管质询"
        case "allow": "允许"
        case "log": "日志"
        case "bypass": "绕过"
        default: action
        }
    }

    var actionColor: String {
        switch action {
        case "block": "red"
        case "challenge", "js_challenge", "managed_challenge": "orange"
        case "allow": "green"
        case "log": "blue"
        case "bypass": "purple"
        default: "secondary"
        }
    }
}

nonisolated struct FirewallFilter: Codable, Sendable {
    let id: String
    let expression: String
    let paused: Bool?
}
