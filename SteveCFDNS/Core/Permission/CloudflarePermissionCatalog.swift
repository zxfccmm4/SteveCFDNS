import Foundation

nonisolated enum TokenCapabilityModule: String, Sendable, CaseIterable {
    case auth
    case account
    case user
    case zone
    case dns
    case ssl
    case rules
    case pageRules
    case workers
    case analytics
    case shortcuts
    case widget

    var displayTitle: String {
        switch self {
        case .auth: return String(localized: "permission.module.auth", defaultValue: "鉴权能力")
        case .account: return String(localized: "permission.module.account", defaultValue: "账号能力")
        case .user: return String(localized: "permission.module.user", defaultValue: "用户能力")
        case .zone: return String(localized: "permission.module.zone", defaultValue: "Zone 能力")
        case .dns: return String(localized: "permission.module.dns", defaultValue: "DNS 能力")
        case .ssl: return String(localized: "permission.module.ssl", defaultValue: "SSL 能力")
        case .rules: return String(localized: "permission.module.rules", defaultValue: "Rules 能力")
        case .pageRules: return String(localized: "permission.module.pageRules", defaultValue: "Page Rules 能力")
        case .workers: return String(localized: "permission.module.workers", defaultValue: "Workers 能力")
        case .analytics: return String(localized: "permission.module.analytics", defaultValue: "Analytics 能力")
        case .shortcuts: return String(localized: "permission.module.shortcuts", defaultValue: "快捷指令能力")
        case .widget: return String(localized: "permission.module.widget", defaultValue: "Widget 能力")
        }
    }
}

nonisolated enum CapabilityCheckMode: String, Sendable {
    case probe
    case tokenDetails
    case hybrid
}

nonisolated enum PermissionScope: String, Sendable, Codable {
    case user
    case account
    case zone
}

nonisolated struct CloudflarePermission: Hashable, Sendable, Codable {
    let displayName: String
    let humanReadable: String
    let key: String?
    let type: String
    let scope: PermissionScope
    let aliases: [String]
    let sourceURL: String

    func matches(permissionName: String) -> Bool {
        let incomingVariants = canonicalVariants(permissionName)
        guard !incomingVariants.isEmpty else { return false }

        let configuredNames = [displayName, humanReadable] + aliases
        for configuredName in configuredNames {
            let configuredVariants = canonicalVariants(configuredName)
            if !incomingVariants.isDisjoint(with: configuredVariants) {
                return true
            }
        }

        return false
    }

    private func canonicalVariants(_ raw: String) -> Set<String> {
        let canonical = canonicalize(raw)
        guard !canonical.isEmpty else { return [] }

        var variants: Set<String> = [canonical]

        // Accept both "Edit" and "Write" naming families from Cloudflare UI/API.
        variants.formUnion(replaceLastToken(in: canonical, from: "edit", to: "write"))
        variants.formUnion(replaceLastToken(in: canonical, from: "write", to: "edit"))
        // In Cloudflare permissions, edit/write generally implies read for the same scope.
        variants.formUnion(replaceLastToken(in: canonical, from: "read", to: "edit"))
        variants.formUnion(replaceLastToken(in: canonical, from: "read", to: "write"))

        // Accept scoped and unscoped forms, e.g. "zone dns edit" <-> "dns edit".
        if let dropped = dropKnownScopePrefix(from: canonical) {
            variants.insert(dropped)
            variants.formUnion(replaceLastToken(in: dropped, from: "edit", to: "write"))
            variants.formUnion(replaceLastToken(in: dropped, from: "write", to: "edit"))
            variants.formUnion(replaceLastToken(in: dropped, from: "read", to: "edit"))
            variants.formUnion(replaceLastToken(in: dropped, from: "read", to: "write"))
        }

        return variants
    }

    private func canonicalize(_ raw: String) -> String {
        let lowered = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        guard !lowered.isEmpty else { return "" }

        let normalizedScalars = lowered.unicodeScalars.map { scalar -> Character in
            if CharacterSet.alphanumerics.contains(scalar) {
                return Character(scalar)
            }
            return " "
        }

        let normalized = String(normalizedScalars)
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")

        return normalized
    }

    private func replaceLastToken(in canonical: String, from: String, to: String) -> Set<String> {
        var tokens = canonical.split(separator: " ").map(String.init)
        guard let last = tokens.last, last == from else { return [] }
        tokens[tokens.count - 1] = to
        return [tokens.joined(separator: " ")]
    }

    private func dropKnownScopePrefix(from canonical: String) -> String? {
        var tokens = canonical.split(separator: " ").map(String.init)
        guard let first = tokens.first else { return nil }

        if ["zone", "account", "user"].contains(first) {
            tokens.removeFirst()
            guard !tokens.isEmpty else { return nil }
            return tokens.joined(separator: " ")
        }

        if tokens.count >= 2 && tokens[0] == "all" && tokens[1] == "users" {
            tokens.removeFirst(2)
            guard !tokens.isEmpty else { return nil }
            return tokens.joined(separator: " ")
        }

        return nil
    }
}

nonisolated enum CapabilityProbe: Sendable {
    case verifyToken
    case listZones
    case listAccounts
    case getUserProfile
    case zoneDNSRead
    case zoneSSLRead
    case zoneRulesetsRead
    case zonePageRulesRead
    case zonePhaseRead(RulesetPhase)
    case accountWorkersRead
    case zoneAnalyticsRead
}

nonisolated struct CloudflareCapabilitySpec: Sendable {
    let id: String
    let title: String
    let module: TokenCapabilityModule
    let checkMode: CapabilityCheckMode
    let requiredAnyOf: [CloudflarePermission]
    let probe: CapabilityProbe?
    let sourceURL: String
    let description: String
}

nonisolated enum CloudflarePermissionCatalog {
    // MARK: User / Auth permissions

    static let apiTokensWrite = CloudflarePermission(
        displayName: "API Tokens Write",
        humanReadable: "User - API Tokens - Edit",
        key: "account_api_tokens",
        type: "edit",
        scope: .user,
        aliases: ["API Tokens Edit"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let apiTokensRead = CloudflarePermission(
        displayName: "API Tokens Read",
        humanReadable: "User - API Tokens - Read",
        key: "account_api_tokens",
        type: "read",
        scope: .user,
        aliases: [],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let membershipsRead = CloudflarePermission(
        displayName: "Memberships Read",
        humanReadable: "User - Memberships - Read",
        key: nil,
        type: "read",
        scope: .user,
        aliases: [],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let userDetailsRead = CloudflarePermission(
        displayName: "User Details Read",
        humanReadable: "User - User Details - Read",
        key: nil,
        type: "read",
        scope: .user,
        aliases: [],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    // MARK: Zone-level permissions

    static let zoneRead = CloudflarePermission(
        displayName: "Zone Read",
        humanReadable: "Zone - Zone - Read",
        key: "zone",
        type: "read",
        scope: .zone,
        aliases: [],
        sourceURL: "https://developers.cloudflare.com/api/resources/zones/methods/list/"
    )

    static let zoneWrite = CloudflarePermission(
        displayName: "Zone Write",
        humanReadable: "Zone - Zone - Edit",
        key: "zone",
        type: "edit",
        scope: .zone,
        aliases: ["Zone Edit"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let dnsRead = CloudflarePermission(
        displayName: "DNS Read",
        humanReadable: "Zone - DNS - Read",
        key: "zone_dns",
        type: "read",
        scope: .zone,
        aliases: [],
        sourceURL: "https://developers.cloudflare.com/api/resources/dns/subresources/records/methods/list/"
    )

    static let dnsWrite = CloudflarePermission(
        displayName: "DNS Write",
        humanReadable: "Zone - DNS - Edit",
        key: "zone_dns",
        type: "edit",
        scope: .zone,
        aliases: ["DNS Edit"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let cachePurge = CloudflarePermission(
        displayName: "Cache Purge",
        humanReadable: "Zone - Cache Purge - Purge",
        key: "cache_purge",
        type: "purge",
        scope: .zone,
        aliases: [],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let sslRead = CloudflarePermission(
        displayName: "SSL and Certificates Read",
        humanReadable: "Zone - SSL and Certificates - Read",
        key: nil,
        type: "read",
        scope: .zone,
        aliases: ["SSL and Certificates Read"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let sslWrite = CloudflarePermission(
        displayName: "SSL and Certificates Write",
        humanReadable: "Zone - SSL and Certificates - Edit",
        key: nil,
        type: "edit",
        scope: .zone,
        aliases: ["SSL and Certificates Edit"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let zoneSettingsRead = CloudflarePermission(
        displayName: "Zone Settings Read",
        humanReadable: "Zone - Zone Settings - Read",
        key: nil,
        type: "read",
        scope: .zone,
        aliases: [],
        sourceURL: "https://developers.cloudflare.com/api/resources/zones/subresources/settings/methods/get/"
    )

    static let zoneSettingsWrite = CloudflarePermission(
        displayName: "Zone Settings Write",
        humanReadable: "Zone - Zone Settings - Edit",
        key: nil,
        type: "edit",
        scope: .zone,
        aliases: [],
        sourceURL: "https://developers.cloudflare.com/api/resources/zones/subresources/settings/methods/edit/"
    )

    static let pageRulesRead = CloudflarePermission(
        displayName: "Page Rules Read",
        humanReadable: "Zone - Page Rules - Read",
        key: "page_rules",
        type: "read",
        scope: .zone,
        aliases: [],
        sourceURL: "https://developers.cloudflare.com/api/resources/page_rules/methods/list/"
    )

    static let pageRulesWrite = CloudflarePermission(
        displayName: "Page Rules Write",
        humanReadable: "Zone - Page Rules - Edit",
        key: "page_rules",
        type: "edit",
        scope: .zone,
        aliases: [],
        sourceURL: "https://developers.cloudflare.com/api/resources/page_rules/methods/list/"
    )

    static let analyticsRead = CloudflarePermission(
        displayName: "Analytics Read",
        humanReadable: "Zone - Analytics - Read",
        key: "analytics",
        type: "read",
        scope: .zone,
        aliases: ["Zone Analytics Read"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let workersScriptsRead = CloudflarePermission(
        displayName: "Workers Scripts Read",
        humanReadable: "Account - Workers Scripts - Read",
        key: "workers_scripts",
        type: "read",
        scope: .account,
        aliases: [],
        sourceURL: "https://developers.cloudflare.com/workers/api/"
    )

    static let originRulesRead = CloudflarePermission(
        displayName: "Origin Rules Read",
        humanReadable: "Zone - Origin Rules - Read",
        key: "zone_origin_rules",
        type: "read",
        scope: .zone,
        aliases: ["Origin Read"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let originRulesWrite = CloudflarePermission(
        displayName: "Origin Rules Write",
        humanReadable: "Zone - Origin Rules - Edit",
        key: "zone_origin_rules",
        type: "edit",
        scope: .zone,
        aliases: ["Origin Write"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let configRulesRead = CloudflarePermission(
        displayName: "Config Settings Read",
        humanReadable: "Zone - Config Rules - Read",
        key: "zone_config_rules",
        type: "read",
        scope: .zone,
        aliases: ["Config Rules Read", "Select Configuration Read"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let configRulesWrite = CloudflarePermission(
        displayName: "Config Settings Write",
        humanReadable: "Zone - Config Rules - Edit",
        key: "zone_config_rules",
        type: "edit",
        scope: .zone,
        aliases: ["Config Rules Write", "Select Configuration Write"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let transformRulesRead = CloudflarePermission(
        displayName: "Transform Rules Read",
        humanReadable: "Account - Transform Rules - Read",
        key: "transform_rules",
        type: "read",
        scope: .account,
        aliases: ["Zone Transform Rules Read"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let transformRulesWrite = CloudflarePermission(
        displayName: "Transform Rules Write",
        humanReadable: "Account - Transform Rules - Edit",
        key: "transform_rules",
        type: "edit",
        scope: .account,
        aliases: ["Zone Transform Rules Write"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let cacheRulesRead = CloudflarePermission(
        displayName: "Cache Settings Read",
        humanReadable: "Zone - Cache Rules - Read",
        key: "zone_cache_rules",
        type: "read",
        scope: .zone,
        aliases: ["Cache Rules Read"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let cacheRulesWrite = CloudflarePermission(
        displayName: "Cache Settings Write",
        humanReadable: "Zone - Cache Rules - Edit",
        key: "zone_cache_rules",
        type: "edit",
        scope: .zone,
        aliases: ["Cache Rules Write"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let compressionRulesRead = CloudflarePermission(
        displayName: "Response Compression Read",
        humanReadable: "Zone - Response Compression - Read",
        key: "zone_compression_rules",
        type: "read",
        scope: .zone,
        aliases: [],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let compressionRulesWrite = CloudflarePermission(
        displayName: "Response Compression Write",
        humanReadable: "Zone - Response Compression - Edit",
        key: "zone_compression_rules",
        type: "edit",
        scope: .zone,
        aliases: [],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let snippetsRead = CloudflarePermission(
        displayName: "Snippets Read",
        humanReadable: "Zone - Snippets - Read",
        key: "snippets",
        type: "read",
        scope: .zone,
        aliases: [],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let snippetsWrite = CloudflarePermission(
        displayName: "Snippets Write",
        humanReadable: "Zone - Snippets - Edit",
        key: "snippets",
        type: "edit",
        scope: .zone,
        aliases: [],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let zoneWAFRead = CloudflarePermission(
        displayName: "Zone WAF Read",
        humanReadable: "Zone - Zone WAF - Read",
        key: nil,
        type: "read",
        scope: .zone,
        aliases: ["Account WAF Read"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let zoneWAFWrite = CloudflarePermission(
        displayName: "Zone WAF Write",
        humanReadable: "Zone - Zone WAF - Edit",
        key: nil,
        type: "edit",
        scope: .zone,
        aliases: ["Account WAF Write"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let dynamicRedirectRead = CloudflarePermission(
        displayName: "Dynamic URL Redirects Read",
        humanReadable: "Zone - Single Redirect - Read",
        key: "zone_dynamic_redirect",
        type: "read",
        scope: .zone,
        aliases: ["Dynamic Redirect Read", "Single Redirect Read", "Single Redirects Read"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let dynamicRedirectWrite = CloudflarePermission(
        displayName: "Dynamic URL Redirects Write",
        humanReadable: "Zone - Single Redirect - Edit",
        key: "zone_dynamic_redirect",
        type: "edit",
        scope: .zone,
        aliases: ["Dynamic Redirect Write", "Single Redirect Edit", "Single Redirect Write", "Single Redirects Write"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let customErrorsRead = CloudflarePermission(
        displayName: "Custom Errors Read",
        humanReadable: "Zone - Custom Error Rules - Read",
        key: "zone_custom_errors",
        type: "read",
        scope: .zone,
        aliases: ["Custom Error Rules Read"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static let customErrorsWrite = CloudflarePermission(
        displayName: "Custom Errors Write",
        humanReadable: "Zone - Custom Error Rules - Edit",
        key: "zone_custom_errors",
        type: "edit",
        scope: .zone,
        aliases: ["Custom Error Rules Write"],
        sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/"
    )

    static var capabilities: [CloudflareCapabilitySpec] {
        [
            .init(
                id: "auth.token.verify",
                title: String(localized: "permission.cap.auth.token.verify.title", defaultValue: "Token 有效性验证"),
                module: .auth,
                checkMode: .probe,
                requiredAnyOf: [],
                probe: .verifyToken,
                sourceURL: "https://developers.cloudflare.com/fundamentals/api/",
                description: String(localized: "permission.cap.auth.token.verify.desc", defaultValue: "调用 /user/tokens/verify 验证当前 Token 状态。")
            ),
            .init(
                id: "auth.token.details",
                title: String(localized: "permission.cap.auth.token.details.title", defaultValue: "Token 明细读取（静态强校验前提）"),
                module: .auth,
                checkMode: .tokenDetails,
                requiredAnyOf: [apiTokensRead, apiTokensWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/user/subresources/tokens/subresources/value/methods/get/",
                description: String(localized: "permission.cap.auth.token.details.desc", defaultValue: "读取 token policies 与 permission groups。")
            ),
            .init(
                id: "user.profile.read",
                title: String(localized: "permission.cap.user.profile.read.title", defaultValue: "用户资料读取"),
                module: .user,
                checkMode: .hybrid,
                requiredAnyOf: [userDetailsRead],
                probe: .getUserProfile,
                sourceURL: "https://developers.cloudflare.com/api/resources/user/methods/get/",
                description: String(localized: "permission.cap.user.profile.read.desc", defaultValue: "设置页用户资料卡片。")
            ),
            .init(
                id: "accounts.read",
                title: String(localized: "permission.cap.accounts.read.title", defaultValue: "账户列表读取"),
                module: .account,
                checkMode: .hybrid,
                requiredAnyOf: [membershipsRead],
                probe: .listAccounts,
                sourceURL: "https://developers.cloudflare.com/api/resources/accounts/methods/list/",
                description: String(localized: "permission.cap.accounts.read.desc", defaultValue: "多账户切换与 account 上下文选择。")
            ),
            .init(
                id: "zones.read",
                title: String(localized: "permission.cap.zones.read.title", defaultValue: "Zone 列表读取"),
                module: .zone,
                checkMode: .hybrid,
                requiredAnyOf: [zoneRead],
                probe: .listZones,
                sourceURL: "https://developers.cloudflare.com/api/resources/zones/methods/list/",
                description: String(localized: "permission.cap.zones.read.desc", defaultValue: "Zone 列表与详情入口。")
            ),
            .init(
                id: "zones.write",
                title: String(localized: "permission.cap.zones.write.title", defaultValue: "Zone 创建能力"),
                module: .zone,
                checkMode: .tokenDetails,
                requiredAnyOf: [zoneWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/zones/methods/create/",
                description: String(localized: "permission.cap.zones.write.desc", defaultValue: "添加 Zone。")
            ),
            .init(
                id: "dns.read",
                title: String(localized: "permission.cap.dns.read.title", defaultValue: "DNS 记录读取"),
                module: .dns,
                checkMode: .hybrid,
                requiredAnyOf: [dnsRead],
                probe: .zoneDNSRead,
                sourceURL: "https://developers.cloudflare.com/api/resources/dns/subresources/records/methods/list/",
                description: String(localized: "permission.cap.dns.read.desc", defaultValue: "DNS 列表展示与筛选。")
            ),
            .init(
                id: "dns.write",
                title: String(localized: "permission.cap.dns.write.title", defaultValue: "DNS 写入能力"),
                module: .dns,
                checkMode: .tokenDetails,
                requiredAnyOf: [dnsWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/dns/subresources/records/methods/create/",
                description: String(localized: "permission.cap.dns.write.desc", defaultValue: "DNS 新增/编辑/删除/导入导出。")
            ),
            .init(
                id: "cache.purge",
                title: String(localized: "permission.cap.cache.purge.title", defaultValue: "缓存清理能力"),
                module: .zone,
                checkMode: .tokenDetails,
                requiredAnyOf: [cachePurge],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/cache/subresources/variants/methods/purge/",
                description: String(localized: "permission.cap.cache.purge.desc", defaultValue: "Zone 页面和快捷指令的缓存清理。")
            ),
            .init(
                id: "ssl.read",
                title: String(localized: "permission.cap.ssl.read.title", defaultValue: "SSL 设置读取"),
                module: .ssl,
                checkMode: .hybrid,
                requiredAnyOf: [zoneSettingsRead],
                probe: .zoneSSLRead,
                sourceURL: "https://developers.cloudflare.com/api/resources/zones/subresources/settings/models/ssl/",
                description: String(localized: "permission.cap.ssl.read.desc", defaultValue: "读取 SSL 模式设置（zones/{zone}/settings/ssl）。")
            ),
            .init(
                id: "ssl.write",
                title: String(localized: "permission.cap.ssl.write.title", defaultValue: "SSL 设置修改"),
                module: .ssl,
                checkMode: .tokenDetails,
                requiredAnyOf: [zoneSettingsWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/zones/subresources/settings/models/ssl/",
                description: String(localized: "permission.cap.ssl.write.desc", defaultValue: "修改 SSL 模式设置（zones/{zone}/settings/ssl）。")
            ),
            .init(
                id: "rulesets.read",
                title: String(localized: "permission.cap.rulesets.read.title", defaultValue: "Rulesets 列表读取"),
                module: .rules,
                checkMode: .hybrid,
                requiredAnyOf: [originRulesRead, configRulesRead, transformRulesRead, cacheRulesRead, compressionRulesRead, zoneWAFRead, dynamicRedirectRead, customErrorsRead],
                probe: .zoneRulesetsRead,
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/methods/list/",
                description: String(localized: "permission.cap.rulesets.read.desc", defaultValue: "Rules 总览页列表读取。")
            ),
            .init(
                id: "phase.origin.read",
                title: String(localized: "permission.cap.phase.origin.read.title", defaultValue: "Origin Rules 读取"),
                module: .rules,
                checkMode: .hybrid,
                requiredAnyOf: [originRulesRead],
                probe: .zonePhaseRead(.origin),
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/get/",
                description: String(localized: "permission.cap.phase.origin.read.desc", defaultValue: "读取 Origin phase entrypoint。")
            ),
            .init(
                id: "phase.origin.write",
                title: String(localized: "permission.cap.phase.origin.write.title", defaultValue: "Origin Rules 写入"),
                module: .rules,
                checkMode: .tokenDetails,
                requiredAnyOf: [originRulesWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/update/",
                description: String(localized: "permission.cap.phase.origin.write.desc", defaultValue: "Origin phase 规则写入。")
            ),
            .init(
                id: "phase.config.read",
                title: String(localized: "permission.cap.phase.config.read.title", defaultValue: "Configuration Rules 读取"),
                module: .rules,
                checkMode: .hybrid,
                requiredAnyOf: [configRulesRead],
                probe: .zonePhaseRead(.configSettings),
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/get/",
                description: String(localized: "permission.cap.phase.config.read.desc", defaultValue: "读取 Config Settings phase entrypoint。")
            ),
            .init(
                id: "phase.config.write",
                title: String(localized: "permission.cap.phase.config.write.title", defaultValue: "Configuration Rules 写入"),
                module: .rules,
                checkMode: .tokenDetails,
                requiredAnyOf: [configRulesWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/update/",
                description: String(localized: "permission.cap.phase.config.write.desc", defaultValue: "Config Settings phase 规则写入。")
            ),
            .init(
                id: "phase.transform.read",
                title: String(localized: "permission.cap.phase.transform.read.title", defaultValue: "Transform Rules 读取"),
                module: .rules,
                checkMode: .hybrid,
                requiredAnyOf: [transformRulesRead],
                probe: .zonePhaseRead(.requestTransform),
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/get/",
                description: String(localized: "permission.cap.phase.transform.read.desc", defaultValue: "读取 Request Transform phase entrypoint。")
            ),
            .init(
                id: "phase.transform.write",
                title: String(localized: "permission.cap.phase.transform.write.title", defaultValue: "Transform Rules 写入"),
                module: .rules,
                checkMode: .tokenDetails,
                requiredAnyOf: [transformRulesWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/update/",
                description: String(localized: "permission.cap.phase.transform.write.desc", defaultValue: "Request Transform phase 规则写入。")
            ),
            .init(
                id: "phase.lateTransform.read",
                title: String(localized: "permission.cap.phase.lateTransform.read.title", defaultValue: "Late Transform 读取"),
                module: .rules,
                checkMode: .hybrid,
                requiredAnyOf: [transformRulesRead],
                probe: .zonePhaseRead(.lateTransform),
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/get/",
                description: String(localized: "permission.cap.phase.lateTransform.read.desc", defaultValue: "读取 Late Transform phase entrypoint。")
            ),
            .init(
                id: "phase.lateTransform.write",
                title: String(localized: "permission.cap.phase.lateTransform.write.title", defaultValue: "Late Transform 写入"),
                module: .rules,
                checkMode: .tokenDetails,
                requiredAnyOf: [transformRulesWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/update/",
                description: String(localized: "permission.cap.phase.lateTransform.write.desc", defaultValue: "Late Transform phase 规则写入。")
            ),
            .init(
                id: "phase.cache.read",
                title: String(localized: "permission.cap.phase.cache.read.title", defaultValue: "Cache Rules 读取"),
                module: .rules,
                checkMode: .hybrid,
                requiredAnyOf: [cacheRulesRead],
                probe: .zonePhaseRead(.cacheSettings),
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/get/",
                description: String(localized: "permission.cap.phase.cache.read.desc", defaultValue: "读取 Cache Settings phase entrypoint。")
            ),
            .init(
                id: "phase.cache.write",
                title: String(localized: "permission.cap.phase.cache.write.title", defaultValue: "Cache Rules 写入"),
                module: .rules,
                checkMode: .tokenDetails,
                requiredAnyOf: [cacheRulesWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/update/",
                description: String(localized: "permission.cap.phase.cache.write.desc", defaultValue: "Cache Settings phase 规则写入。")
            ),
            .init(
                id: "phase.compression.read",
                title: String(localized: "permission.cap.phase.compression.read.title", defaultValue: "Compression Rules 读取"),
                module: .rules,
                checkMode: .hybrid,
                requiredAnyOf: [compressionRulesRead],
                probe: .zonePhaseRead(.responseCompression),
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/get/",
                description: String(localized: "permission.cap.phase.compression.read.desc", defaultValue: "读取 Response Compression phase entrypoint。")
            ),
            .init(
                id: "phase.compression.write",
                title: String(localized: "permission.cap.phase.compression.write.title", defaultValue: "Compression Rules 写入"),
                module: .rules,
                checkMode: .tokenDetails,
                requiredAnyOf: [compressionRulesWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/update/",
                description: String(localized: "permission.cap.phase.compression.write.desc", defaultValue: "Response Compression phase 规则写入。")
            ),
            .init(
                id: "phase.snippets.read",
                title: String(localized: "permission.cap.phase.snippets.read.title", defaultValue: "Snippets 读取"),
                module: .rules,
                checkMode: .hybrid,
                requiredAnyOf: [snippetsRead],
                probe: .zonePhaseRead(.snippets),
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/get/",
                description: String(localized: "permission.cap.phase.snippets.read.desc", defaultValue: "读取 Snippets phase entrypoint。")
            ),
            .init(
                id: "phase.snippets.write",
                title: String(localized: "permission.cap.phase.snippets.write.title", defaultValue: "Snippets 写入"),
                module: .rules,
                checkMode: .tokenDetails,
                requiredAnyOf: [snippetsWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/update/",
                description: String(localized: "permission.cap.phase.snippets.write.desc", defaultValue: "Snippets phase 规则写入。")
            ),
            .init(
                id: "phase.firewallCustom.read",
                title: String(localized: "permission.cap.phase.firewallCustom.read.title", defaultValue: "WAF 自定义规则读取"),
                module: .rules,
                checkMode: .hybrid,
                requiredAnyOf: [zoneWAFRead],
                probe: .zonePhaseRead(.firewallCustom),
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/get/",
                description: String(localized: "permission.cap.phase.firewallCustom.read.desc", defaultValue: "读取 WAF Custom phase entrypoint。")
            ),
            .init(
                id: "phase.firewallCustom.write",
                title: String(localized: "permission.cap.phase.firewallCustom.write.title", defaultValue: "WAF 自定义规则写入"),
                module: .rules,
                checkMode: .tokenDetails,
                requiredAnyOf: [zoneWAFWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/update/",
                description: String(localized: "permission.cap.phase.firewallCustom.write.desc", defaultValue: "WAF Custom phase 规则写入。")
            ),
            .init(
                id: "phase.rateLimit.read",
                title: String(localized: "permission.cap.phase.rateLimit.read.title", defaultValue: "速率限制规则读取"),
                module: .rules,
                checkMode: .hybrid,
                requiredAnyOf: [zoneWAFRead],
                probe: .zonePhaseRead(.rateLimit),
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/get/",
                description: String(localized: "permission.cap.phase.rateLimit.read.desc", defaultValue: "读取 Rate Limit phase entrypoint。")
            ),
            .init(
                id: "phase.rateLimit.write",
                title: String(localized: "permission.cap.phase.rateLimit.write.title", defaultValue: "速率限制规则写入"),
                module: .rules,
                checkMode: .tokenDetails,
                requiredAnyOf: [zoneWAFWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/update/",
                description: String(localized: "permission.cap.phase.rateLimit.write.desc", defaultValue: "Rate Limit phase 规则写入。")
            ),
            .init(
                id: "phase.redirect.read",
                title: String(localized: "permission.cap.phase.redirect.read.title", defaultValue: "重定向规则读取"),
                module: .rules,
                checkMode: .hybrid,
                requiredAnyOf: [dynamicRedirectRead],
                probe: .zonePhaseRead(.redirect),
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/get/",
                description: String(localized: "permission.cap.phase.redirect.read.desc", defaultValue: "读取 Redirect phase entrypoint。")
            ),
            .init(
                id: "phase.redirect.write",
                title: String(localized: "permission.cap.phase.redirect.write.title", defaultValue: "重定向规则写入"),
                module: .rules,
                checkMode: .tokenDetails,
                requiredAnyOf: [dynamicRedirectWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/update/",
                description: String(localized: "permission.cap.phase.redirect.write.desc", defaultValue: "Redirect phase 规则写入。")
            ),
            .init(
                id: "phase.customErrors.read",
                title: String(localized: "permission.cap.phase.customErrors.read.title", defaultValue: "自定义错误规则读取"),
                module: .rules,
                checkMode: .hybrid,
                requiredAnyOf: [customErrorsRead],
                probe: .zonePhaseRead(.customErrors),
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/get/",
                description: String(localized: "permission.cap.phase.customErrors.read.desc", defaultValue: "读取 Custom Errors phase entrypoint。")
            ),
            .init(
                id: "phase.customErrors.write",
                title: String(localized: "permission.cap.phase.customErrors.write.title", defaultValue: "自定义错误规则写入"),
                module: .rules,
                checkMode: .tokenDetails,
                requiredAnyOf: [customErrorsWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/rulesets/subresources/phases/subresources/entrypoint/methods/update/",
                description: String(localized: "permission.cap.phase.customErrors.write.desc", defaultValue: "Custom Errors phase 规则写入。")
            ),
            .init(
                id: "pagerules.read",
                title: String(localized: "permission.cap.pagerules.read.title", defaultValue: "Page Rules 读取"),
                module: .pageRules,
                checkMode: .hybrid,
                requiredAnyOf: [pageRulesRead, pageRulesWrite],
                probe: .zonePageRulesRead,
                sourceURL: "https://developers.cloudflare.com/api/resources/page_rules/methods/list/",
                description: String(localized: "permission.cap.pagerules.read.desc", defaultValue: "Page Rules 列表读取。")
            ),
            .init(
                id: "pagerules.write",
                title: String(localized: "permission.cap.pagerules.write.title", defaultValue: "Page Rules 写入"),
                module: .pageRules,
                checkMode: .tokenDetails,
                requiredAnyOf: [pageRulesWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/api/resources/page_rules/methods/create/",
                description: String(localized: "permission.cap.pagerules.write.desc", defaultValue: "Page Rules 新增与删除。")
            ),
            .init(
                id: "workers.read",
                title: String(localized: "permission.cap.workers.read.title", defaultValue: "Workers 脚本读取"),
                module: .workers,
                checkMode: .hybrid,
                requiredAnyOf: [workersScriptsRead],
                probe: .accountWorkersRead,
                sourceURL: "https://developers.cloudflare.com/workers/api/",
                description: String(localized: "permission.cap.workers.read.desc", defaultValue: "账户 Workers 脚本列表。")
            ),
            .init(
                id: "analytics.read",
                title: String(localized: "permission.cap.analytics.read.title", defaultValue: "Analytics 读取"),
                module: .analytics,
                checkMode: .hybrid,
                requiredAnyOf: [analyticsRead],
                probe: .zoneAnalyticsRead,
                sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/",
                description: String(localized: "permission.cap.analytics.read.desc", defaultValue: "Analytics 页面与 Widget 流量刷新。")
            ),
            .init(
                id: "shortcuts.zones.read",
                title: String(localized: "permission.cap.shortcuts.zones.read.title", defaultValue: "快捷指令 - Zone 列表"),
                module: .shortcuts,
                checkMode: .tokenDetails,
                requiredAnyOf: [zoneRead],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/",
                description: String(localized: "permission.cap.shortcuts.zones.read.desc", defaultValue: "List Zones 快捷指令。")
            ),
            .init(
                id: "shortcuts.cache.purge",
                title: String(localized: "permission.cap.shortcuts.cache.purge.title", defaultValue: "快捷指令 - 缓存清理"),
                module: .shortcuts,
                checkMode: .tokenDetails,
                requiredAnyOf: [cachePurge],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/",
                description: String(localized: "permission.cap.shortcuts.cache.purge.desc", defaultValue: "Purge Cache 快捷指令。")
            ),
            .init(
                id: "shortcuts.dns.write",
                title: String(localized: "permission.cap.shortcuts.dns.write.title", defaultValue: "快捷指令 - DNS 创建"),
                module: .shortcuts,
                checkMode: .tokenDetails,
                requiredAnyOf: [dnsWrite],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/",
                description: String(localized: "permission.cap.shortcuts.dns.write.desc", defaultValue: "Create DNS Record 快捷指令。")
            ),
            .init(
                id: "widget.zone.read",
                title: String(localized: "permission.cap.widget.zone.read.title", defaultValue: "Widget - Zone 目录同步"),
                module: .widget,
                checkMode: .tokenDetails,
                requiredAnyOf: [zoneRead],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/",
                description: String(localized: "permission.cap.widget.zone.read.desc", defaultValue: "Widget Zone catalog/status 同步。")
            ),
            .init(
                id: "widget.analytics.read",
                title: String(localized: "permission.cap.widget.analytics.read.title", defaultValue: "Widget - 流量摘要同步"),
                module: .widget,
                checkMode: .tokenDetails,
                requiredAnyOf: [analyticsRead],
                probe: nil,
                sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/",
                description: String(localized: "permission.cap.widget.analytics.read.desc", defaultValue: "Widget traffic snapshot 同步。")
            ),
        ]
    }
}
