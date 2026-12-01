import Foundation

nonisolated enum RulesetPhase: String, CaseIterable, Codable, Sendable, Identifiable {

    // Configuration & Behavior
    case configSettings = "http_config_settings"

    // Transform
    case requestTransform = "http_request_transform"
    case lateTransform = "http_request_late_transform"
    case responseCompression = "http_response_compression"

    // Traffic Routing
    case origin = "http_request_origin"
    case redirect = "http_request_dynamic_redirect"

    // Security (WAF)
    case firewallCustom = "http_request_firewall_custom"
    case rateLimit = "http_ratelimit"

    // Cache
    case cacheSettings = "http_request_cache_settings"

    // Custom Errors
    case customErrors = "http_custom_errors"

    // Advanced
    case snippets = "http_request_snippets"

    var id: String { rawValue }
}

// MARK: - Presentation

extension RulesetPhase {

    nonisolated var displayTitle: String {
        switch self {
        case .configSettings: L10n.rulesPhaseConfigSettings
        case .requestTransform: L10n.rulesPhaseRequestTransform
        case .lateTransform: L10n.rulesPhaseLateTransform
        case .responseCompression: L10n.rulesPhaseResponseCompression
        case .origin: L10n.rulesPhaseOrigin
        case .redirect: L10n.rulesPhaseRedirect
        case .firewallCustom: L10n.rulesPhaseFirewallCustom
        case .rateLimit: L10n.rulesPhaseRateLimit
        case .cacheSettings: L10n.rulesPhaseCacheSettings
        case .customErrors: L10n.rulesPhaseCustomErrors
        case .snippets: L10n.rulesPhaseSnippets
        }
    }

    nonisolated var displaySubtitle: String {
        switch self {
        case .configSettings: L10n.rulesPhaseConfigSettingsHint
        case .requestTransform: L10n.rulesPhaseRequestTransformHint
        case .lateTransform: L10n.rulesPhaseLateTransformHint
        case .responseCompression: L10n.rulesPhaseResponseCompressionHint
        case .origin: L10n.rulesPhaseOriginHint
        case .redirect: L10n.rulesPhaseRedirectHint
        case .firewallCustom: L10n.rulesPhaseFirewallCustomHint
        case .rateLimit: L10n.rulesPhaseRateLimitHint
        case .cacheSettings: L10n.rulesPhaseCacheSettingsHint
        case .customErrors: L10n.rulesPhaseCustomErrorsHint
        case .snippets: L10n.rulesPhaseSnippetsHint
        }
    }

    nonisolated var iconName: String {
        switch self {
        case .configSettings: "gearshape.2"
        case .requestTransform: "wand.and.rays"
        case .lateTransform: "arrow.up.doc"
        case .responseCompression: "archivebox"
        case .origin: "point.3.connected.trianglepath.dotted"
        case .redirect: "arrow.uturn.right"
        case .firewallCustom: "shield.lefthalf.filled"
        case .rateLimit: "speedometer"
        case .cacheSettings: "internaldrive"
        case .customErrors: "exclamationmark.triangle"
        case .snippets: "curlybraces"
        }
    }

    nonisolated var executionOrder: Int {
        switch self {
        case .redirect: 0
        case .configSettings: 1
        case .origin: 2
        case .requestTransform: 3
        case .firewallCustom: 4
        case .rateLimit: 5
        case .cacheSettings: 6
        case .lateTransform: 7
        case .responseCompression: 8
        case .customErrors: 9
        case .snippets: 10
        }
    }

    nonisolated var category: RulesetPhaseCategory {
        switch self {
        case .firewallCustom, .rateLimit: .security
        case .origin, .redirect: .traffic
        case .requestTransform, .lateTransform, .responseCompression: .transform
        case .configSettings, .customErrors: .settings
        case .cacheSettings: .cache
        case .snippets: .advanced
        }
    }

    nonisolated var availableActions: [String] {
        switch self {
        case .firewallCustom:
            ["block", "challenge", "js_challenge", "managed_challenge", "log", "skip"]
        case .rateLimit:
            ["block", "challenge", "log"]
        case .origin:
            ["route"]
        case .requestTransform, .lateTransform:
            ["rewrite"]
        case .redirect:
            ["redirect"]
        case .configSettings:
            ["set_config"]
        case .cacheSettings:
            ["set_cache_settings"]
        case .responseCompression:
            ["compress_response"]
        case .customErrors:
            ["serve_error"]
        case .snippets:
            ["execute"]
        }
    }
}

// MARK: - Category

nonisolated enum RulesetPhaseCategory: String, CaseIterable, Identifiable, Hashable, Sendable {
    case security
    case traffic
    case transform
    case settings
    case cache
    case advanced

    var id: String { rawValue }

    nonisolated var displayTitle: String {
        switch self {
        case .security: L10n.rulesCategorySecurity
        case .traffic: L10n.rulesCategoryTraffic
        case .transform: L10n.rulesCategoryTransform
        case .settings: L10n.rulesCategorySettings
        case .cache: L10n.rulesCategoryCache
        case .advanced: L10n.rulesCategoryAdvanced
        }
    }

    nonisolated var iconName: String {
        switch self {
        case .security: "shield.lefthalf.filled"
        case .traffic: "point.3.connected.trianglepath.dotted"
        case .transform: "wand.and.rays"
        case .settings: "gearshape"
        case .cache: "internaldrive"
        case .advanced: "curlybraces"
        }
    }

    nonisolated var phases: [RulesetPhase] {
        RulesetPhase.allCases
            .filter { $0.category == self }
            .sorted { $0.executionOrder < $1.executionOrder }
    }
}

// MARK: - Phase-level API body

nonisolated struct PhaseRulesetUpdateBody: Codable, Sendable {
    let rules: [RulesetRuleCreateBody]
}
