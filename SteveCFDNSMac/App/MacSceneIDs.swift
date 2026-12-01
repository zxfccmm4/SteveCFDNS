import Foundation

nonisolated enum MacSceneID {
    static let workspace = "workspace"
    static let zoneFocus = "zone-focus"
    static let assistant = "assistant"
    static let diagnostics = "diagnostics"
}

nonisolated enum MacPreferencesKey {
    static let defaultZonePanel = "mac.preferences.defaultZonePanel"
    static let autoRefreshZonesEnabled = "mac.preferences.autoRefreshZonesEnabled"
    static let showMenuBarExtra = "mac.preferences.showMenuBarExtra"
    static let zoneSortOrder = "mac.preferences.zoneSortOrder"
}

nonisolated enum MacZonePanel: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case overview
    case dns
    case rules
    case ssl
    case analytics

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview:
            return String(localized: "mac.panel.overview", defaultValue: "概览")
        case .dns:
            return L10n.dnsTitle
        case .rules:
            return L10n.zoneRulesTitle
        case .ssl:
            return L10n.zoneSSLTitle
        case .analytics:
            return L10n.zoneAnalyticsTitle
        }
    }

    var systemImage: String {
        switch self {
        case .overview: return "info.circle"
        case .dns: return "globe"
        case .rules: return "checklist"
        case .ssl: return "lock.shield"
        case .analytics: return "chart.xyaxis.line"
        }
    }

    var supportsWorkspaceSearch: Bool {
        switch self {
        case .dns, .rules: return true
        case .overview, .ssl, .analytics: return false
        }
    }
}

nonisolated enum MacSidebarDestination: Hashable, Codable, Sendable {
    case assistant
    case zone(String)
    case workers
}

nonisolated struct MacZoneWindowPayload: Codable, Hashable, Sendable {
    var zoneID: String
    var initialPanel: MacZonePanel = .dns
}
