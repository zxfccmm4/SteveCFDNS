import SwiftUI

enum RulesetPhasePresentation {
    static func sortIndex(for phase: String) -> Int {
        RulesetPhase(rawValue: phase)?.executionOrder ?? 99
    }

    static func title(for phase: String) -> String {
        RulesetPhase(rawValue: phase)?.displayTitle ?? phase
    }

    static func subtitle(for phase: String) -> String {
        RulesetPhase(rawValue: phase)?.displaySubtitle ?? L10n.rulesetsPhaseGenericHint
    }

    static func icon(for phase: String) -> String {
        RulesetPhase(rawValue: phase)?.iconName ?? "line.3.horizontal.decrease.circle"
    }
}

enum RulesExecutionOrderPresentation {
    struct Step {
        let title: String
        let subtitle: String
    }

    static let steps: [Step] = [
        .init(title: L10n.rulesetsExecutionOrderSingleRedirects, subtitle: L10n.rulesetsExecutionOrderSingleRedirectsHint),
        .init(title: L10n.rulesetsExecutionOrderURLRewriteRules, subtitle: L10n.rulesetsExecutionOrderURLRewriteRulesHint),
        .init(title: L10n.rulesetsExecutionOrderConfigurationRules, subtitle: L10n.rulesetsExecutionOrderConfigurationRulesHint),
        .init(title: L10n.rulesetsExecutionOrderOriginRules, subtitle: L10n.rulesetsExecutionOrderOriginRulesHint),
        .init(title: L10n.rulesetsExecutionOrderBulkRedirects, subtitle: L10n.rulesetsExecutionOrderBulkRedirectsHint),
        .init(title: L10n.rulesetsExecutionOrderManagedTransforms, subtitle: L10n.rulesetsExecutionOrderManagedTransformsHint),
        .init(title: L10n.rulesetsExecutionOrderRequestHeaderTransformRules, subtitle: L10n.rulesetsExecutionOrderRequestHeaderTransformRulesHint),
        .init(title: L10n.rulesetsExecutionOrderCacheRules, subtitle: L10n.rulesetsExecutionOrderCacheRulesHint),
        .init(title: L10n.rulesetsExecutionOrderSnippets, subtitle: L10n.rulesetsExecutionOrderSnippetsHint),
        .init(title: L10n.rulesetsExecutionOrderCloudConnector, subtitle: L10n.rulesetsExecutionOrderCloudConnectorHint),
    ]

    static func orderText(for phase: String) -> String? {
        guard let p = RulesetPhase(rawValue: phase) else { return nil }
        return L10n.rulesetsExecutionOrderNumber(p.executionOrder + 1)
    }

    static func phaseContextText(for phase: String) -> String? {
        RulesetPhase(rawValue: phase)?.displaySubtitle
    }
}

struct RulesetChip: View {
    let text: String
    let tint: Color

    var body: some View {
        Label(text, systemImage: "tag.fill")
            .font(.caption.weight(.semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(tint.opacity(0.12), in: Capsule())
    }
}

enum RulesetActionPresentation {
    static func title(for action: String) -> String {
        switch action {
        case "block": return L10n.rulesetsActionBlock
        case "challenge": return L10n.rulesetsActionChallenge
        case "js_challenge": return L10n.rulesetsActionJSChallenge
        case "managed_challenge": return L10n.rulesetsActionManagedChallenge
        case "log": return L10n.rulesetsActionLog
        case "skip": return L10n.rulesetsActionSkip
        case "route": return L10n.rulesetsActionRoute
        case "rewrite": return L10n.rulesetsActionRewrite
        case "redirect": return L10n.rulesetsActionRedirect
        case "set_config": return L10n.rulesetsActionSetConfig
        case "set_cache_settings": return L10n.rulesetsActionSetCacheSettings
        case "compress_response": return L10n.rulesetsActionCompressResponse
        case "serve_error": return L10n.rulesetsActionServeError
        case "execute": return L10n.rulesetsActionExecute
        default: return action.uppercased()
        }
    }
}
