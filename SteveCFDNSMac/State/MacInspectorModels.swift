import Foundation

nonisolated enum MacRulesSurface: String, CaseIterable, Identifiable, Hashable, Sendable {
    case rulesets
    case pageRules

    var id: String { rawValue }

    var title: String {
        switch self {
        case .rulesets: return L10n.rulesetsTitle
        case .pageRules: return L10n.pageRulesTitle
        }
    }
}

nonisolated enum MacSearchScope: String, CaseIterable, Identifiable, Hashable, Sendable {
    case currentWorkspace
    case allDomains

    var id: String { rawValue }

    var title: String {
        switch self {
        case .currentWorkspace:
            return String(localized: "mac.search.scope.workspace", defaultValue: "当前工作区")
        case .allDomains:
            return String(localized: "mac.search.scope.domains", defaultValue: "全部域名")
        }
    }
}

nonisolated enum MacDNSProxyFilter: String, CaseIterable, Identifiable, Hashable, Sendable {
    case all
    case proxied
    case dnsOnly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return L10n.all
        case .proxied: return L10n.dnsProxyOn
        case .dnsOnly: return L10n.dnsProxyOff
        }
    }
}

enum MacInspectorSubject {
    case empty
    case zone(Zone)
    case dnsSingle(zone: Zone, record: DNSRecord)
    case dnsMultiple(zone: Zone, records: [DNSRecord])
    case phaseRule(zone: Zone, phase: RulesetPhase, rule: RulesetRule)
    case pageRule(zone: Zone, rule: PageRule)
    case worker(WorkerScript)
}

enum MacWindowSheet: Identifiable {
    case addZone
    case addAccount
    case quickSwitcher
    case selectivePurge(Zone)
    case dnsEditor(zone: Zone, record: DNSRecord?)
    case phaseRuleEditor(zone: Zone, phase: RulesetPhase, rule: RulesetRule?)
    case phaseRuleReorder(zone: Zone, phase: RulesetPhase)
    case pageRuleEditor(zone: Zone, rule: PageRule?)

    var id: String {
        switch self {
        case .addZone: return "addZone"
        case .addAccount: return "addAccount"
        case .quickSwitcher: return "quickSwitcher"
        case .selectivePurge(let zone): return "selectivePurge-\(zone.id)"
        case .dnsEditor(let zone, let record): return "dnsEditor-\(zone.id)-\(record?.id ?? "new")"
        case .phaseRuleEditor(let zone, let phase, let rule): return "phaseRule-\(zone.id)-\(phase.rawValue)-\(rule?.id ?? "new")"
        case .phaseRuleReorder(let zone, let phase): return "phaseReorder-\(zone.id)-\(phase.rawValue)"
        case .pageRuleEditor(let zone, let rule): return "pageRule-\(zone.id)-\(rule?.id ?? "new")"
        }
    }
}

struct MacToastState: Equatable {
    let id = UUID()
    let message: String
    let systemImage: String
    let tone: MacStatusPalette.Tone

    static func == (lhs: MacToastState, rhs: MacToastState) -> Bool {
        lhs.id == rhs.id
    }
}

/// Computes stable revision tokens for inline inspector editors so external refreshes
/// update clean forms without overwriting unsaved user edits.
enum MacInspectorRevision {
    static func dnsRecordKey(_ record: DNSRecord) -> String {
        "\(record.id)|\(record.type.rawValue)|\(record.name)|\(record.content)|\(record.ttl)|\(record.proxied)|\(record.priority ?? -1)|\(record.comment ?? "")|\(record.modifiedOn.timeIntervalSince1970)"
    }

    static func phaseRuleKey(_ rule: RulesetRule) -> String {
        "\(rule.id)|\(rule.action)|\(rule.expression)|\(rule.description ?? "")|\(rule.enabled)|\(rule.lastUpdated?.timeIntervalSince1970 ?? 0)"
    }

    static func pageRuleKey(_ rule: PageRule) -> String {
        "\(rule.id)|\(rule.targetURL)|\(rule.status)|\(rule.priority)|\(rule.modifiedOn.timeIntervalSince1970)"
    }
}
