import AppIntents
import Foundation

private enum ShortcutIntentError: LocalizedError {
    case missingToken
    case proRequired

    var errorDescription: String? {
        switch self {
        case .missingToken:
            return String(localized: "shortcuts.missingToken", defaultValue: "未找到可用的 API Token，请先在 App 内登录账户")
        case .proRequired:
            return String(localized: "shortcuts.proRequired", defaultValue: "Siri 快捷指令需要 Pro 订阅，请先在 App 内订阅")
        }
    }
}

private struct ShortcutClientFactory {
    private static let appGroupID = "group.me.surgeee.SteveCFDNS.shared"

    static func makeAuthenticatedClient() async throws -> CloudflareAPIClient {
        let defaults = UserDefaults(suiteName: appGroupID)
        guard defaults?.bool(forKey: "isPro") == true else {
            throw ShortcutIntentError.proRequired
        }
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

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "DNS Record Type")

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
    static var title: LocalizedStringResource = "Purge Zone Cache"
    static var description = IntentDescription("Purge all cache for a specific Cloudflare zone")
    static var openAppWhenRun = false

    @Parameter(title: "Zone ID")
    var zoneId: String

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let client = try await ShortcutClientFactory.makeAuthenticatedClient()
        let _: APIResponse<PurgeCacheResult> = try await client.request(.purgeAllCache(zoneId: zoneId))
        let format = String(localized: "shortcuts.purge.success", defaultValue: "缓存清除成功：%@")
        return .result(dialog: IntentDialog("\(String(format: format, locale: .current, zoneId))"))
    }
}

struct ListZonesIntent: AppIntent {
    static var title: LocalizedStringResource = "List Zones"
    static var description = IntentDescription("List zones from Cloudflare account")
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
    static var title: LocalizedStringResource = "Create DNS Record"
    static var description = IntentDescription("Create a DNS record in a specific Cloudflare zone")
    static var openAppWhenRun = false

    @Parameter(title: "Zone ID")
    var zoneId: String

    @Parameter(title: "Record Type")
    var type: ShortcutDNSRecordType

    @Parameter(title: "Record Name")
    var name: String

    @Parameter(title: "Record Content")
    var content: String

    @Parameter(title: "TTL", default: 1)
    var ttl: Int

    @Parameter(title: "Proxied", default: false)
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
            comment: nil
        )
        let _: APIResponse<DNSRecord> = try await client.request(
            .createDNSRecord(zoneId: zoneId, record: body)
        )
        let format = String(localized: "shortcuts.dns.create.success", defaultValue: "DNS 记录创建成功：%@")
        let message = String(format: format, locale: .current, name)
        return .result(dialog: IntentDialog("\(message)"))
    }
}

struct SteveCFDNSShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: PurgeCacheIntent(),
            phrases: [
                "Purge cache in \(.applicationName)",
                "清除缓存 \(.applicationName)",
            ],
            shortTitle: "清除缓存",
            systemImageName: "trash"
        )

        AppShortcut(
            intent: ListZonesIntent(),
            phrases: [
                "List zones in \(.applicationName)",
                "列出域名 \(.applicationName)",
            ],
            shortTitle: "列出 Zone",
            systemImageName: "list.bullet"
        )

        AppShortcut(
            intent: CreateDNSRecordIntent(),
            phrases: [
                "Create DNS record in \(.applicationName)",
                "创建 DNS 记录 \(.applicationName)",
            ],
            shortTitle: "创建 DNS",
            systemImageName: "plus.circle"
        )
    }
}
