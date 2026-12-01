import AssistantKit
import AssistantUI
import Foundation
import Observation
import SwiftUI

// MARK: - Per-Conversation Cloudflare Target Scope

nonisolated enum CloudflareTargetScope: Codable, Equatable, Hashable, Sendable {
    case all
    case account(String)
    case zones(Set<String>)

    var isFiltered: Bool {
        if case .all = self { return false }
        return true
    }

    static let metadataKey = "cloudflareTargetScope"
}

// MARK: - Cloudflare Assistant Controller (Powered by AssistantKit)

@MainActor
@Observable
final class CloudflareAssistantController {
    static let shared = CloudflareAssistantController()

    let manager: AssistantManager
    let trustStore = CloudflareApprovalTrustStore()

    private(set) var apiClient: CloudflareAPIClient
    private(set) var availableZones: [Zone] = []
    private var isRefreshingZones = false

    static var appTheme: AssistantTheme {
        #if os(macOS)
        AssistantTheme(
            accentColor: .accentColor,
            composerCornerRadius: DesignTokens.Radius.card,
            composerSurfaceStyle: .frosted
        )
        #else
        AssistantTheme(
            accentColor: .accentColor,
            composerCornerRadius: DesignTokens.Radius.card,
            composerSurfaceStyle: .standard
        )
        #endif
    }

    init(
        apiClient: CloudflareAPIClient = CloudflareAPIClient(),
        defaults: UserDefaults = .standard,
        diskDirectoryURL: URL? = nil
    ) {
        self.apiClient = apiClient

        let configuration = Self.makeConfiguration(diskDirectoryURL: diskDirectoryURL)
        self.manager = AssistantManager(
            configuration: configuration,
            defaults: defaults
        )

        wireHooks()
    }

    // MARK: - Host Synchronization

    func configure(apiClient: CloudflareAPIClient, zones: [Zone]) {
        self.apiClient = apiClient
        if !zones.isEmpty {
            self.availableZones = zones
        }
    }

    func updateAvailableZones(_ zones: [Zone]) {
        self.availableZones = zones
    }

    func refreshAvailableZonesIfNeeded() async {
        guard availableZones.isEmpty, !isRefreshingZones else { return }
        isRefreshingZones = true
        defer { isRefreshingZones = false }
        if let fetched = try? await ZoneLookup.zones(apiClient: apiClient), !fetched.isEmpty {
            availableZones = fetched
        }
    }

    // MARK: - Convenience Accessors for Host Chrome

    var activeProviderLabel: String {
        manager.activeProviderLabel
    }

    var activeSelection: AIActiveSelection {
        manager.effectiveSelection()
    }

    // MARK: - Per-Conversation Cloudflare Domain Scope

    var distinctAccountNames: [String] {
        Set(availableZones.map(\.account.name).filter { !$0.isEmpty })
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    func targetScope(for conversationID: UUID? = nil) -> CloudflareTargetScope {
        let conv = conversationID.flatMap { manager.conversation(id: $0) } ?? manager.activeConversation
        let raw = conv.customMetadata[CloudflareTargetScope.metadataKey]?.decode(CloudflareTargetScope.self) ?? .all
        return sanitizedScope(raw)
    }

    func setTargetScope(_ scope: CloudflareTargetScope, for conversationID: UUID? = nil) {
        let cid = conversationID ?? manager.activeConversationID
        manager.updateMetadata(cid) { conv in
            if case .all = scope {
                conv.customMetadata.removeValue(forKey: CloudflareTargetScope.metadataKey)
            } else {
                conv.customMetadata[CloudflareTargetScope.metadataKey] = .from(scope)
            }
        }
    }

    func toggleScopedZone(_ zoneID: String, for conversationID: UUID? = nil) {
        let current = targetScope(for: conversationID)
        var selected: Set<String>
        switch current {
        case .zones(let ids):
            selected = ids
        case .account(let name):
            selected = Set(availableZones.filter { $0.account.name == name }.map(\.id))
        case .all:
            selected = []
        }
        if selected.contains(zoneID) {
            selected.remove(zoneID)
        } else {
            selected.insert(zoneID)
        }
        setTargetScope(selected.isEmpty ? .all : .zones(selected), for: conversationID)
    }

    func sanitizedScope(_ scope: CloudflareTargetScope) -> CloudflareTargetScope {
        guard !availableZones.isEmpty else { return scope }
        let validIDs = Set(availableZones.map(\.id))
        let validAccounts = Set(availableZones.map(\.account.name))
        switch scope {
        case .all:
            return .all
        case .account(let name):
            return validAccounts.contains(name) ? .account(name) : .all
        case .zones(let ids):
            let remaining = ids.intersection(validIDs)
            return remaining.isEmpty ? .all : .zones(remaining)
        }
    }

    func resolvedScopedZones(for conversationID: UUID? = nil) -> [Zone] {
        switch targetScope(for: conversationID) {
        case .all:
            return availableZones
        case .account(let name):
            return availableZones.filter { $0.account.name == name }
        case .zones(let ids):
            return availableZones.filter { ids.contains($0.id) }
        }
    }

    func scopedZoneIDs(for conversationID: UUID) -> Set<String>? {
        let scope = targetScope(for: conversationID)
        guard scope.isFiltered else { return nil }
        let ids = Set(resolvedScopedZones(for: conversationID).map(\.id))
        return ids.isEmpty ? nil : ids
    }

    func scopeDisplayLabel(for conversationID: UUID? = nil) -> String {
        switch targetScope(for: conversationID) {
        case .all:
            return String(localized: "assistant.scope.all", defaultValue: "全部域名")
        case .account(let name):
            return name
        case .zones(let ids):
            let matched = availableZones.filter { ids.contains($0.id) }
            if matched.count == 1, let single = matched.first {
                return single.name
            }
            return String(localized: "assistant.scope.selectedCount", defaultValue: "已选 \(matched.count) 个域名")
        }
    }

    // MARK: - Wiring AssistantManager Hooks

    private func wireHooks() {
        manager.dynamicToolsProvider = { [weak self] conversation, enabledGroups in
            guard let self else { return [] }
            let client = self.apiClient
            let scopedIDs = self.scopedZoneIDs(for: conversation.id)
            var tools: [any AssistantTool] = []

            if enabledGroups.contains(CloudflareAssistantToolGroup.read) {
                let readTools: [any AssistantTool] = [
                    CFListZonesTool(apiClient: client, scopedZoneIDs: scopedIDs),
                    CFGetZoneDetailTool(apiClient: client),
                    CFListDNSRecordsTool(apiClient: client),
                    CFGetZoneAnalyticsTool(apiClient: client, scopedZoneIDs: scopedIDs),
                    CFGetSSLSettingsTool(apiClient: client, scopedZoneIDs: scopedIDs),
                    CFListFirewallRulesTool(apiClient: client),
                    CFListPageRulesTool(apiClient: client),
                    CFListWorkersTool(apiClient: client),
                ]
                tools.append(contentsOf: readTools)
            }

            if enabledGroups.contains(CloudflareAssistantToolGroup.write) {
                let writeTools: [any AssistantTool] = [
                    CFCreateDNSRecordTool(apiClient: client, trustStore: self.trustStore),
                    CFUpdateDNSRecordTool(apiClient: client, trustStore: self.trustStore),
                    CFDeleteDNSRecordTool(apiClient: client, trustStore: self.trustStore),
                    CFPurgeCacheTool(apiClient: client, trustStore: self.trustStore),
                    CFUpdateSSLModeTool(apiClient: client, trustStore: self.trustStore),
                    CFToggleDevelopmentModeTool(apiClient: client, trustStore: self.trustStore),
                ]
                tools.append(contentsOf: writeTools)
            }

            return tools
        }

        manager.dynamicSystemContextProvider = { [weak self] conversation, compactForOnDevice in
            guard let self else { return "" }
            return self.buildScopeContext(for: conversation.id, compact: compactForOnDevice)
        }

        manager.onApprovalResolved = { [weak self] request, decision in
            guard let self else { return }
            if decision == .approveForOneHour {
                self.trustStore.grantOneHour(conversationID: request.conversationID)
            }
        }

        #if canImport(FoundationModels)
        if #available(macOS 26.0, iOS 26.0, *) {
            manager.setOnDeviceToolsProvider { [weak self] _ in
                guard let self else { return [] }
                let client = self.apiClient
                return [
                    OnDeviceListZonesTool(apiClient: client),
                    OnDeviceGetZoneDetailTool(apiClient: client),
                    OnDeviceListDNSRecordsTool(apiClient: client),
                    OnDeviceGetZoneAnalyticsTool(apiClient: client),
                    OnDeviceGetSSLSettingsTool(apiClient: client),
                ]
            }
        }
        #endif
    }

    private func buildScopeContext(for conversationID: UUID, compact: Bool) -> String {
        let scope = targetScope(for: conversationID)
        let scoped = resolvedScopedZones(for: conversationID)
        let limit = compact ? 10 : 25

        switch scope {
        case .all:
            if scoped.isEmpty {
                return "Active Cloudflare scope: ALL zones in the user's account (call `list_zones` first to inspect real domain names)."
            }
            let names = scoped.prefix(limit).map(\.name).joined(separator: ", ")
            return "Active Cloudflare scope: ALL zones (\(scoped.count) total: \(names)\(scoped.count > limit ? ", …" : ""))."
        case .account(let accountName):
            let names = scoped.prefix(limit).map(\.name).joined(separator: ", ")
            return "Active Cloudflare scope: account \"\(accountName)\" (\(scoped.count) zone(s): \(names)). Default queries and batch audits to these domains unless the user names another zone."
        case .zones:
            let names = scoped.prefix(limit).map(\.name).joined(separator: ", ")
            return "Active Cloudflare scope: selected \(scoped.count) zone(s): \(names). Default queries and operations to these exact domains unless the user names another zone."
        }
    }

    // MARK: - AssistantConfiguration Factory

    static func makeConfiguration(diskDirectoryURL: URL? = nil) -> AssistantConfiguration {
        AssistantConfiguration(
            appName: "SteveCFDNS",
            assistantName: String(localized: "assistant.title", defaultValue: "Cloudflare 助手"),
            storageNamespace: "com.surgeee.stevecfdns.assistant",
            keychainService: "com.surgeee.stevecfdns.assistant.apikeys",
            diskDirectoryName: "SteveCFDNSAssistant",
            diskDirectoryURL: diskDirectoryURL,
            defaultClientName: "SteveCFDNS Assistant",
            maxRemoteToolRounds: 24,
            askModeSystemPrompt: """
            You are SteveCFDNS AI in read-only Ask mode inside SteveCFDNS.

            Rules:
            1. Reply in the same language the user writes in (e.g. Simplified Chinese if the user writes in Chinese).
            2. Answer Cloudflare DNS, SSL/TLS, WAF, Cache, Page Rules, and Workers questions directly without modifying live resources.
            3. If answering accurately requires querying live Cloudflare data or making changes, call `request_agent_mode` with a concise reason so the user can approve switching to Agent mode.
            4. Keep answers crisp, structured, and scannable.
            """,
            agentModeSystemPrompt: """
            You are SteveCFDNS AI, the built-in Cloudflare operations assistant inside SteveCFDNS.

            Rules:
            1. Reply in the same language the user writes in (e.g. Simplified Chinese if the user writes in Chinese).
            2. Always query real data with tools before answering about zones, DNS records, traffic, cache, SSL/TLS, WAF, Page Rules, or Workers. Never fabricate domain names, IPs, or metrics, and never call tools with placeholder domains like `example.com`.
            3. All tools accept real domain names or record names directly — never ask the user for zone IDs or record IDs.
            4. When the user asks about all domains without naming one, leave `domain` empty for `get_zone_analytics` / `get_ssl_settings`, or call `list_zones` first before per-zone DNS/WAF/Page Rules checks.
            5. Every tool accepts a required `reason` field: write a crisp, natural phrase in the user's language explaining why you are making that call.
            6. Every write or high-risk action (`create_dns_record`, `update_dns_record`, `delete_dns_record`, `purge_cache`, `update_ssl_mode`, `toggle_development_mode`) pauses in-place for an inline approval card in the chat UI and executes immediately once approved. Report the exact outcome returned by the tool; if the user denies approval, acknowledge calmly and do not retry without being asked.
            7. Keep answers crisp and scannable: lead with a 1-sentence conclusion, then use clean Markdown tables or bullet lists with actionable next steps for any security or configuration risks.
            """,
            compressionSystemPrompt: """
            You are an expert Cloudflare DNS, SSL/TLS, WAF, Cache & Workers operations summarization assistant.
            Compress the previous Cloudflare operations conversation into a crisp, structured Markdown brief:
            1. Preserve every real domain/zone name, DNS record name/type/value, SSL/WAF finding, traffic metric, and confirmed change.
            2. List completed changes and open follow-up items clearly as bullet points.
            3. Drop redundant raw tables and chatter while keeping exact record values, error codes, and Wirefilter expressions.
            4. Reply in the same language as the original conversation. Do not wrap the whole reply in a markdown code fence.
            """,
            supportsAskMode: true,
            supportsAgentModeUpgrade: true,
            toolGroups: [
                AssistantToolGroupDescriptor(
                    id: CloudflareAssistantToolGroup.read,
                    displayName: String(localized: "assistant.toolGroup.read", defaultValue: "Cloudflare 只读查询"),
                    subtitle: String(localized: "assistant.toolGroup.read.desc", defaultValue: "查询域名、DNS、流量、SSL、WAF、Page Rules 与 Workers"),
                    systemImage: "magnifyingglass",
                    isReadOnly: true
                ),
                AssistantToolGroupDescriptor(
                    id: CloudflareAssistantToolGroup.write,
                    displayName: String(localized: "assistant.toolGroup.write", defaultValue: "Cloudflare 变更操作"),
                    subtitle: String(localized: "assistant.toolGroup.write.desc", defaultValue: "DNS 增删改、清缓存、SSL 模式与开发模式（均需审批）"),
                    systemImage: "checkmark.shield",
                    isReadOnly: false
                ),
                .skillsDefault,
            ],
            builtInSkills: builtInCloudflareSkills,
            skillCategories: cloudflareSkillCategories,
            defaultWelcomePrompts: defaultCloudflarePrompts,
            operationToolNames: [
                "create_dns_record",
                "update_dns_record",
                "delete_dns_record",
                "purge_cache",
                "update_ssl_mode",
                "toggle_development_mode",
            ]
        )
    }

    // MARK: - Skill Categories, Built-in Skills & Welcome Prompts

    static let cloudflareSkillCategories: [AssistantSkillCategoryDescriptor] = [
        AssistantSkillCategoryDescriptor(id: "dns", displayName: "DNS", systemImage: "globe"),
        AssistantSkillCategoryDescriptor(id: "ssl", displayName: "SSL/TLS", systemImage: "lock.shield"),
        AssistantSkillCategoryDescriptor(id: "cache", displayName: String(localized: "skills.category.cache", defaultValue: "缓存与规则"), systemImage: "bolt"),
        AssistantSkillCategoryDescriptor(id: "security", displayName: String(localized: "skills.category.security", defaultValue: "安全与 WAF"), systemImage: "shield.lefthalf.filled"),
        AssistantSkillCategoryDescriptor(id: "workers", displayName: "Workers", systemImage: "shippingbox"),
        .general,
    ]

    static let defaultCloudflarePrompts: [AssistantPromptPreset] = [
        AssistantPromptPreset(
            id: "cf-health-check",
            title: String(localized: "skill.builtin.accountHealth.name", defaultValue: "全账户域名健康巡检"),
            subtitle: String(localized: "assistant.sample.health.subtitle", defaultValue: "汇总所有域名的状态、SSL 基线与近 7 天流量"),
            systemImage: "heart.text.square",
            prompt: String(localized: "assistant.sample.health.prompt", defaultValue: "帮我做一次全账户域名健康巡检，汇总所有域名的状态、SSL/TLS 安全基线以及近 7 天流量和缓存情况")
        ),
        AssistantPromptPreset(
            id: "cf-dns-audit",
            title: String(localized: "skill.builtin.dnsAudit.name", defaultValue: "DNS 迁移与解析审计"),
            subtitle: String(localized: "assistant.sample.dns.subtitle", defaultValue: "排查重复记录、代理状态与邮件解析风险"),
            systemImage: "list.bullet.rectangle",
            prompt: String(localized: "assistant.sample.dns.prompt", defaultValue: "帮我审计账户下域名的 DNS 记录，检查重复记录、代理状态和邮件解析配置")
        ),
        AssistantPromptPreset(
            id: "cf-ssl-check",
            title: String(localized: "skill.builtin.sslHardening.name", defaultValue: "SSL/TLS 安全加固诊断"),
            subtitle: String(localized: "assistant.sample.ssl.subtitle", defaultValue: "检查加密模式与边缘证书状态"),
            systemImage: "lock.shield",
            prompt: String(localized: "assistant.sample.ssl.prompt", defaultValue: "检查我名下域名的 SSL/TLS 模式和边缘证书包是否正常")
        ),
        AssistantPromptPreset(
            id: "cf-traffic-cache",
            title: String(localized: "skill.builtin.cacheTuning.name", defaultValue: "缓存命中率分析与清理"),
            subtitle: String(localized: "assistant.sample.traffic.subtitle", defaultValue: "查看近 7 天请求、带宽与缓存优化机会"),
            systemImage: "chart.xyaxis.line",
            prompt: String(localized: "assistant.sample.traffic.prompt", defaultValue: "最近 7 天各个域名的流量趋势怎么样？有没有异常或可优化的缓存？")
        ),
    ]

    static let builtInCloudflareSkills: [AssistantSkill] = [
        AssistantSkill(
            id: "dns-audit-migration",
            name: String(localized: "skill.builtin.dnsAudit.name", defaultValue: "DNS 迁移与解析审计"),
            description: String(localized: "skill.builtin.dnsAudit.desc", defaultValue: "全面审计域名的 DNS 记录，排查重复/冲突解析、邮件记录（SPF/DKIM/DMARC）缺失及代理状态配置风险。"),
            version: "1.0.0",
            category: "dns",
            instructions: """
            # DNS Migration & Audit Runbook

            1. If the user did not specify a domain, call `list_zones` first to get real zones, then call `list_dns_records` for the target domain(s) (never use placeholder domains like example.com).
            2. Inspect and report concisely:
               - **Duplicate or conflicting records**: conflicting A/AAAA/CNAME on the same hostname or stale private IPs.
               - **Proxy status (Proxied vs DNS Only)**:
                 - Web hostnames (`@`, `www`, `api`) should normally be Proxied for CDN & DDoS protection.
                 - Mail hostnames (MX targets, `mail`, `smtp`, `imap`) and SSH/FTP hosts **must be DNS Only (`proxied = false`)**.
               - **Email security baseline**: verify `MX`, `TXT (v=spf1)`, and `_dmarc` records; suggest exact fixes when missing.
               - **Migration TTL advice**: recommend lowering TTL (60–300s or Auto) ahead of origin cutover.
            3. Any DNS create/update/delete calls trigger an inline approval card in chat before touching Cloudflare.
            """,
            quickPrompt: String(localized: "assistant.sample.dns.prompt", defaultValue: "帮我审计账户下域名的 DNS 记录，检查重复记录、代理状态和邮件解析配置"),
            isEnabled: true,
            isBuiltIn: true
        ),
        AssistantSkill(
            id: "ssl-tls-hardening",
            name: String(localized: "skill.builtin.sslHardening.name", defaultValue: "SSL/TLS 安全加固诊断"),
            description: String(localized: "skill.builtin.sslHardening.desc", defaultValue: "检查域名 SSL 加密模式与边缘证书状态，识别 Flexible 降级与混合内容风险，指导平滑升级至 Full (Strict)。"),
            version: "1.0.0",
            category: "ssl",
            instructions: """
            # SSL/TLS Hardening Runbook

            1. Call `get_ssl_settings` (leave `domain` empty to inspect all active zones at once unless a specific domain is targeted).
            2. Classify findings:
               - `off`: Critical risk (cleartext). Upgrade immediately.
               - `flexible`: Medium risk (cleartext origin leg, frequent ERR_TOO_MANY_REDIRECTS). Recommend origin certificate + `strict`.
               - `full`: Encrypted origin without validation; verify origin cert and upgrade to `strict`.
               - `strict`: Best practice.
            3. Check Edge Certificate Packs for `pending_validation` or `expired` status and point out CAA or TXT/HTTP validation blockers.
            4. When asked to change SSL mode, call `update_ssl_mode` (inline approval card) and remind the user the origin must serve valid HTTPS on port 443.
            """,
            quickPrompt: String(localized: "assistant.sample.ssl.prompt", defaultValue: "检查我名下域名的 SSL/TLS 模式和边缘证书包是否正常"),
            isEnabled: true,
            isBuiltIn: true
        ),
        AssistantSkill(
            id: "cache-performance-tuning",
            name: String(localized: "skill.builtin.cacheTuning.name", defaultValue: "缓存命中率分析与清理"),
            description: String(localized: "skill.builtin.cacheTuning.desc", defaultValue: "结合近 7 天流量数据分析缓存命中率与带宽回源比，指导精准 URL 清理缓存与开发模式排查。"),
            version: "1.0.0",
            category: "cache",
            instructions: """
            # Cache Performance & Purge Runbook

            1. Call `get_zone_analytics` (`range: "7d"`, leave `domain` empty for an all-zone summary). For a specific domain, also call `get_zone_detail` to check Development Mode.
            2. Evaluate key signals:
               - Flag if **Development Mode** is active (all caching bypassed for 3h).
               - Flag cache hit ratio below 50% and diagnose likely causes (API traffic, missing `Cache-Control`, unproxied static assets).
            3. Cache purge discipline:
               - Always prefer targeted URL purges over full-zone purge to prevent origin stampedes.
               - Only call full-zone `purge_cache` when the user explicitly requests it (gated by inline approval).
            """,
            quickPrompt: String(localized: "assistant.sample.traffic.prompt", defaultValue: "最近 7 天各个域名的流量趋势怎么样？有没有异常或可优化的缓存？"),
            isEnabled: true,
            isBuiltIn: true
        ),
        AssistantSkill(
            id: "waf-threat-triage",
            name: String(localized: "skill.builtin.wafTriage.name", defaultValue: "WAF 防火墙与异常流量排查"),
            description: String(localized: "skill.builtin.wafTriage.desc", defaultValue: "联合分析域名威胁流量与现有 WAF 自定义规则、页面规则，快速定位攻击面并给出防护建议。"),
            version: "1.0.0",
            category: "security",
            instructions: """
            # WAF & Threat Triage Runbook

            1. Call `get_zone_analytics` (24h and 7d) and `list_firewall_rules` for the target domain(s).
            2. Optionally call `list_page_rules` to spot rules that weaken security level.
            3. Report:
               - Threat trend summary (24h vs 7d threat ratio).
               - Active WAF custom rules and blind spots (unprotected login/admin paths, missing bot/geo controls).
               - Copy-ready Cloudflare Wirefilter expressions (e.g. `(http.request.uri.path contains "/wp-login.php")`).
            """,
            quickPrompt: String(localized: "skill.builtin.wafTriage.prompt", defaultValue: "排查我名下域名的异常威胁流量和现有 WAF 防火墙自定义规则，指出防护盲区并给出规则建议"),
            isEnabled: true,
            isBuiltIn: true
        ),
        AssistantSkill(
            id: "workers-overview-ops",
            name: String(localized: "skill.builtin.workersOps.name", defaultValue: "Workers 脚本巡检与排障"),
            description: String(localized: "skill.builtin.workersOps.desc", defaultValue: "盘点账户下 Cloudflare Workers 脚本与域名配置，协助排查边缘路由、绑定与响应异常。"),
            version: "1.0.0",
            category: "workers",
            instructions: """
            # Cloudflare Workers Ops Runbook

            1. Call `list_workers` to inventory all Workers scripts and recent update timestamps.
            2. When troubleshooting a domain route, verify via `list_zones` and `list_dns_records` that the routed hostname is Proxied (orange cloud).
            3. Summarize script count, recent deployments, and concrete triage steps for Worker errors (1101 exception, 1102 CPU limit).
            """,
            quickPrompt: String(localized: "skill.builtin.workersOps.prompt", defaultValue: "帮我盘点当前 Cloudflare 账户下所有 Workers 脚本及其最近更新时间，并检查相关域名路由代理状态"),
            isEnabled: true,
            isBuiltIn: true
        ),
        AssistantSkill(
            id: "account-health-check",
            name: String(localized: "skill.builtin.accountHealth.name", defaultValue: "全账户域名健康巡检"),
            description: String(localized: "skill.builtin.accountHealth.desc", defaultValue: "一次盘点账户下所有域名的活跃状态、近 7 天流量/缓存/威胁趋势与 SSL/TLS 安全基线，按高/中/低风险输出巡检报告。"),
            version: "1.0.0",
            category: "general",
            instructions: """
            # Full Account Domain Health Check Runbook

            1. Call `list_zones`, `get_zone_analytics` (`domain: ""`, `range: "7d"`), and `get_ssl_settings` (`domain: ""`) to build a complete account baseline.
            2. Output a concise risk-tiered Markdown table:
               - **Critical**: SSL `off`/`flexible`, non-active edge certs, `paused`/`pending` zones, forgotten Development Mode.
               - **Warning**: Active zones with cache hit ratio < 50% or threat spikes.
               - **Healthy**: Summary of compliant domains (`strict`, active certs, steady traffic).
            3. Offer actionable one-step fixes for high-risk findings.
            """,
            quickPrompt: String(localized: "assistant.sample.health.prompt", defaultValue: "帮我做一次全账户域名健康巡检，汇总所有域名的状态、SSL/TLS 安全基线以及近 7 天流量和缓存情况"),
            isEnabled: true,
            isBuiltIn: true
        ),
        AssistantSkill(
            id: "email-deliverability-audit",
            name: String(localized: "skill.builtin.emailAudit.name", defaultValue: "邮件解析与防伪造审计"),
            description: String(localized: "skill.builtin.emailAudit.desc", defaultValue: "专项检查域名的 MX、SPF、DKIM 与 DMARC 记录以及邮件主机代理状态，排查退信与域名被仿冒风险。"),
            version: "1.0.0",
            category: "dns",
            instructions: """
            # Email Deliverability & Anti-Spoofing Audit

            1. Resolve target domain(s) via `list_zones` if needed, then call `list_dns_records`.
            2. Check:
               - **MX records**: valid targets & priority; ensure MX target A/AAAA/CNAME hostnames are **DNS Only** (never proxied).
               - **SPF (`TXT v=spf1`)**: must exist and be unique (multiple SPF records cause PermError); check lookup depth (<= 10) and qualifier (`~all` / `-all`).
               - **DKIM**: check `._domainkey` TXT/CNAME records.
               - **DMARC (`_dmarc` TXT)**: verify policy (`p=none` vs `p=quarantine` / `p=reject`).
            3. Provide exact recommended DNS records; when requested, apply via `create_dns_record` / `update_dns_record` (inline approval).
            """,
            quickPrompt: String(localized: "skill.builtin.emailAudit.prompt", defaultValue: "专项审计我名下域名的 MX、SPF、DKIM 与 DMARC 邮件解析配置，排查退信与伪造风险"),
            isEnabled: true,
            isBuiltIn: true
        ),
        AssistantSkill(
            id: "page-rules-migration",
            name: String(localized: "skill.builtin.pageRulesMigration.name", defaultValue: "页面规则巡检与现代规则迁移"),
            description: String(localized: "skill.builtin.pageRulesMigration.desc", defaultValue: "审计旧版 Page Rules 的优先级冲突与过宽匹配，提供迁移至 Redirect / Cache / Configuration Rules 的对应方案。"),
            version: "1.0.0",
            category: "cache",
            instructions: """
            # Legacy Page Rules Audit & Modern Rules Migration

            1. Resolve real domains with `list_zones` if needed, then call `list_page_rules` (and `get_ssl_settings` if SSL overrides exist).
            2. Inspect:
               - **Shadowed priorities**: broad wildcard rules blocking narrower rules below them.
               - **Risky overrides**: whole-site `Cache Everything` or weakened SSL/security levels.
               - **Migration map**:
                 - `Forwarding URL` → **Single / Bulk Redirect Rules**
                 - `Cache Level / Edge Cache TTL / Browser Cache TTL` → **Cache Rules**
                 - `SSL / Automatic HTTPS Rewrites / Security Level / Rocket Loader` → **Configuration Rules**
            3. Present a prioritized cleanup & migration plan.
            """,
            quickPrompt: String(localized: "skill.builtin.pageRulesMigration.prompt", defaultValue: "检查我名下域名的旧版 Page Rules 是否存在优先级冲突或安全风险，并给出迁移至现代规则的方案"),
            isEnabled: true,
            isBuiltIn: true
        ),
    ]
}
