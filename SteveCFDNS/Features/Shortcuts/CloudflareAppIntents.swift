import AppIntents
import Foundation

private enum ShortcutIntentError: LocalizedError {
    case missingToken

    var errorDescription: String? {
        switch self {
        case .missingToken:
            return String(localized: "shortcuts.missingToken", defaultValue: "未找到可用的 API Token，请先在 App 内登录账户")
        }
    }
}

private struct ShortcutClientFactory {
    static func makeAuthenticatedClient() async throws -> CloudflareAPIClient {
        let authManager = AuthManager()
        guard let token = authManager.getTokenSync(), !token.isEmpty else {
            throw ShortcutIntentError.missingToken
        }
        let client = CloudflareAPIClient()
        await client.setToken(token)
        return client
    }
}

enum ShortcutDNSRecordType: String, AppEnum, CaseIterable {
    case a = "A"
    case aaaa = "AAAA"
    case cname = "CNAME"
    case mx = "MX"
    case txt = "TXT"
    case ns = "NS"

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: LocalizedStringResource("shortcuts.param.recordType", defaultValue: "DNS 记录类型"))

    static var caseDisplayRepresentations: [Self: DisplayRepresentation] {
        [
            .a: "A",
            .aaaa: "AAAA",
            .cname: "CNAME",
            .mx: "MX",
            .txt: "TXT",
            .ns: "NS",
        ]
    }

    var dnsRecordType: DNSRecordType {
        DNSRecordType(rawValue: rawValue)
    }
}

struct PurgeCacheIntent: AppIntent {
    static var title: LocalizedStringResource = LocalizedStringResource("shortcuts.purge.title", defaultValue: "清除 Zone 缓存")
    static var description = IntentDescription(LocalizedStringResource("shortcuts.purge.description", defaultValue: "清除指定 Cloudflare Zone 的全部缓存"))
    static var openAppWhenRun = false

    @Parameter(title: LocalizedStringResource("shortcuts.param.zoneId", defaultValue: "Zone ID"))
    var zoneId: String

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let client = try await ShortcutClientFactory.makeAuthenticatedClient()
        let _: APIResponse<PurgeCacheResult> = try await client.request(.purgeAllCache(zoneId: zoneId))
        let format = String(localized: "shortcuts.purge.success", defaultValue: "缓存清除成功：%@")
        return .result(dialog: IntentDialog("\(String(format: format, locale: .current, zoneId))"))
    }
}

struct ListZonesIntent: AppIntent {
    static var title: LocalizedStringResource = LocalizedStringResource("shortcuts.listZones.title", defaultValue: "列出 Zone")
    static var description = IntentDescription(LocalizedStringResource("shortcuts.listZones.description", defaultValue: "列出 Cloudflare 账户下的 Zone"))
    static var openAppWhenRun = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let client = try await ShortcutClientFactory.makeAuthenticatedClient()
        let response: APIResponse<[Zone]> = try await client.request(.listZones(page: 1, perPage: 50))
        let names = response.result.map(\.name)

        if names.isEmpty {
            let noZones = String(localized: "shortcuts.zone.none", defaultValue: "当前账户没有 Zone")
            return .result(dialog: IntentDialog("\(noZones)"))
        }

        let preview = names.prefix(5).joined(separator: ", ")
        let format = String(localized: "shortcuts.zone.list", defaultValue: "Zone 列表：%@（共 %lld 个）")
        let message = String(format: format, locale: .current, preview, names.count)
        return .result(dialog: IntentDialog("\(message)"))
    }
}

struct CreateDNSRecordIntent: AppIntent {
    static var title: LocalizedStringResource = LocalizedStringResource("shortcuts.createDNS.title", defaultValue: "创建 DNS 记录")
    static var description = IntentDescription(LocalizedStringResource("shortcuts.createDNS.description", defaultValue: "在指定 Cloudflare Zone 中创建一条 DNS 记录"))
    static var openAppWhenRun = false

    @Parameter(title: LocalizedStringResource("shortcuts.param.zoneId", defaultValue: "Zone ID"))
    var zoneId: String

    @Parameter(title: LocalizedStringResource("shortcuts.param.type", defaultValue: "记录类型"))
    var type: ShortcutDNSRecordType

    @Parameter(title: LocalizedStringResource("shortcuts.param.name", defaultValue: "记录名称"))
    var name: String

    @Parameter(title: LocalizedStringResource("shortcuts.param.content", defaultValue: "记录内容"))
    var content: String

    @Parameter(title: LocalizedStringResource("shortcuts.param.ttl", defaultValue: "TTL"), default: 1)
    var ttl: Int

    @Parameter(title: LocalizedStringResource("shortcuts.param.proxied", defaultValue: "开启代理"), default: false)
    var proxied: Bool

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let client = try await ShortcutClientFactory.makeAuthenticatedClient()
        let mappedType = type.dnsRecordType
        let body = DNSRecordCreate(
            type: mappedType,
            name: name,
            content: content,
            ttl: ttl,
            proxied: mappedType.supportsProxy ? proxied : nil,
            priority: nil,
            comment: nil,
            tags: nil
        )
        let _: APIResponse<DNSRecord> = try await client.request(
            .createDNSRecord(zoneId: zoneId, record: body)
        )
        let format = String(localized: "shortcuts.dns.create.success", defaultValue: "DNS 记录创建成功：%@")
        let message = String(format: format, locale: .current, name)
        return .result(dialog: IntentDialog("\(message)"))
    }
}

struct ToggleDevelopmentModeIntent: AppIntent {
    static var title: LocalizedStringResource = LocalizedStringResource("shortcuts.devmode.title", defaultValue: "切换开发模式")
    static var description = IntentDescription(LocalizedStringResource("shortcuts.devmode.description", defaultValue: "开启或关闭 Cloudflare 开发模式（绕过缓存 3 小时）"))
    static var openAppWhenRun = false

    @Parameter(title: LocalizedStringResource("shortcuts.param.zoneId", defaultValue: "Zone ID"))
    var zoneId: String

    @Parameter(title: LocalizedStringResource("shortcuts.param.enableDevMode", defaultValue: "开启开发模式"), default: true)
    var enabled: Bool

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let client = try await ShortcutClientFactory.makeAuthenticatedClient()
        let _: APIResponse<ZoneStringSettingResult> = try await client.request(
            .updateDevelopmentMode(zoneId: zoneId, enabled: enabled)
        )
        let message = enabled
            ? String(localized: "shortcuts.devmode.enabled", defaultValue: "开发模式已开启（3 小时后自动关闭）")
            : String(localized: "shortcuts.devmode.disabled", defaultValue: "开发模式已关闭")
        return .result(dialog: IntentDialog("\(message)"))
    }
}

struct SteveCFDNSShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: PurgeCacheIntent(),
            phrases: [
                "Purge cache in \(.applicationName)",
            ],
            shortTitle: LocalizedStringResource("shortcuts.purge.shortTitle", defaultValue: "清除缓存"),
            systemImageName: "trash"
        )

        AppShortcut(
            intent: ListZonesIntent(),
            phrases: [
                "List zones in \(.applicationName)",
            ],
            shortTitle: LocalizedStringResource("shortcuts.listZones.shortTitle", defaultValue: "列出 Zone"),
            systemImageName: "list.bullet"
        )

        AppShortcut(
            intent: CreateDNSRecordIntent(),
            phrases: [
                "Create DNS record in \(.applicationName)",
            ],
            shortTitle: LocalizedStringResource("shortcuts.createDNS.shortTitle", defaultValue: "创建 DNS"),
            systemImageName: "plus.circle"
        )

        AppShortcut(
            intent: ToggleDevelopmentModeIntent(),
            phrases: [
                "Toggle development mode in \(.applicationName)",
            ],
            shortTitle: LocalizedStringResource("shortcuts.devmode.shortTitle", defaultValue: "开发模式"),
            systemImageName: "hammer"
        )
    }
}
