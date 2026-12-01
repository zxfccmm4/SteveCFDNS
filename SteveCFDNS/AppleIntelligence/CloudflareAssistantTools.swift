import AssistantKit
import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// MARK: - Tool Group IDs

nonisolated enum CloudflareAssistantToolGroup {
    static let read = "cloudflare-read"
    static let write = "cloudflare-write"
}

// MARK: - 1-Hour Per-Conversation Approval Trust Cache

@MainActor
final class CloudflareApprovalTrustStore {
    private var allowUntilByConversation: [UUID: Date] = [:]

    func isTrusted(conversationID: UUID, now: Date = Date()) -> Bool {
        guard let expiry = allowUntilByConversation[conversationID] else { return false }
        if expiry > now {
            return true
        }
        allowUntilByConversation.removeValue(forKey: conversationID)
        return false
    }

    func grantOneHour(conversationID: UUID, now: Date = Date()) {
        allowUntilByConversation[conversationID] = now.addingTimeInterval(3600)
    }

    func revoke(conversationID: UUID) {
        allowUntilByConversation.removeValue(forKey: conversationID)
    }
}

// MARK: - Pending Action Models & Executor

/// A write operation gated by explicit user approval before any Cloudflare API call is made.
nonisolated enum CloudflarePendingAction: Sendable {
    case createDNSRecord(zoneId: String, record: DNSRecordCreate)
    case updateDNSRecord(zoneId: String, recordId: String, record: DNSRecordUpdate)
    case deleteDNSRecord(zoneId: String, recordId: String, recordName: String)
    case purgeCache(zoneId: String, zoneName: String, urls: [String]?)
    case updateSSLMode(zoneId: String, zoneName: String, mode: SSLMode)
    case setDevelopmentMode(zoneId: String, zoneName: String, enabled: Bool)

    var titleKey: String {
        switch self {
        case .createDNSRecord: "assistant.pending.createDNS"
        case .updateDNSRecord: "assistant.pending.updateDNS"
        case .deleteDNSRecord: "assistant.pending.deleteDNS"
        case .purgeCache: "assistant.pending.purgeCache"
        case .updateSSLMode: "assistant.pending.updateSSL"
        case .setDevelopmentMode: "assistant.pending.devMode"
        }
    }

    var displayTitle: String {
        switch self {
        case .createDNSRecord:
            return String(localized: "assistant.pending.createDNS", defaultValue: "新增 DNS 记录")
        case .updateDNSRecord:
            return String(localized: "assistant.pending.updateDNS", defaultValue: "更新 DNS 记录")
        case .deleteDNSRecord:
            return String(localized: "assistant.pending.deleteDNS", defaultValue: "删除 DNS 记录")
        case .purgeCache:
            return String(localized: "assistant.pending.purgeCache", defaultValue: "清除域名缓存")
        case .updateSSLMode:
            return String(localized: "assistant.pending.updateSSL", defaultValue: "修改 SSL/TLS 模式")
        case .setDevelopmentMode(_, _, let enabled):
            return enabled
                ? String(localized: "assistant.pending.devMode.on", defaultValue: "开启开发模式")
                : String(localized: "assistant.pending.devMode.off", defaultValue: "关闭开发模式")
        }
    }

    var isDestructive: Bool {
        switch self {
        case .deleteDNSRecord:
            return true
        case .purgeCache(_, _, let urls):
            return urls == nil || urls?.isEmpty == true
        case .updateSSLMode(_, _, let mode):
            return mode == .off
        default:
            return false
        }
    }

    var systemImage: String {
        switch self {
        case .createDNSRecord: "plus.circle.fill"
        case .updateDNSRecord: "pencil.circle.fill"
        case .deleteDNSRecord: "trash.fill"
        case .purgeCache: "arrow.triangle.2.circlepath"
        case .updateSSLMode: "lock.shield.fill"
        case .setDevelopmentMode: "wrench.and.screwdriver.fill"
        }
    }

    var detailSummary: String {
        switch self {
        case .createDNSRecord(_, let record):
            let proxy = (record.proxied == true) ? "Proxied" : "DNS Only"
            let ttl = record.ttl == 1 ? "Auto" : "\(record.ttl)s"
            return "\(record.type.rawValue) \(record.name) → \(CompactOutput.field(record.content)) (\(proxy), TTL \(ttl))"
        case .updateDNSRecord(_, _, let record):
            let proxy = (record.proxied == true) ? "Proxied" : "DNS Only"
            let ttl = record.ttl == 1 ? "Auto" : "\(record.ttl)s"
            return "\(record.type.rawValue) \(record.name) → \(CompactOutput.field(record.content)) (\(proxy), TTL \(ttl))"
        case .deleteDNSRecord(_, _, let recordName):
            return recordName
        case .purgeCache(_, let zoneName, let urls):
            if let urls, !urls.isEmpty {
                return "\(zoneName): \(urls.count) URL(s)"
            }
            return "\(zoneName): Purge Everything"
        case .updateSSLMode(_, let zoneName, let mode):
            return "\(zoneName) → \(mode.displayName) (\(mode.rawValue))"
        case .setDevelopmentMode(_, let zoneName, let enabled):
            return "\(zoneName) → \(enabled ? "ON (3h)" : "OFF")"
        }
    }
}

nonisolated enum CloudflareActionExecutor {
    static func execute(
        _ action: CloudflarePendingAction,
        apiClient: CloudflareAPIClient
    ) async throws -> String {
        switch action {
        case .createDNSRecord(let zoneId, let record):
            let _: APIResponse<DNSRecord> = try await apiClient.request(
                .createDNSRecord(zoneId: zoneId, record: record)
            )
            await AppLogger.shared.info("assistant", "create DNS record via assistant", details: "\(record.type.rawValue) \(record.name)")
            return String(
                localized: "assistant.pending.executedCreate",
                defaultValue: "已创建 \(record.type.rawValue) 记录 \(record.name) → \(CompactOutput.field(record.content))。"
            )
        case .updateDNSRecord(let zoneId, let recordId, let record):
            let _: APIResponse<DNSRecord> = try await apiClient.request(
                .updateDNSRecord(zoneId: zoneId, recordId: recordId, record: record)
            )
            await AppLogger.shared.info("assistant", "update DNS record via assistant", details: "\(record.type.rawValue) \(record.name)")
            return String(
                localized: "assistant.pending.executedUpdate",
                defaultValue: "已更新 \(record.type.rawValue) 记录 \(record.name) → \(CompactOutput.field(record.content))。"
            )
        case .deleteDNSRecord(let zoneId, let recordId, let recordName):
            let _: APIResponseOptional<EmptyResult> = try await apiClient.requestOptional(
                .deleteDNSRecord(zoneId: zoneId, recordId: recordId)
            )
            await AppLogger.shared.info("assistant", "delete DNS record via assistant", details: recordName)
            return String(
                localized: "assistant.pending.executedDelete",
                defaultValue: "已删除记录 \(recordName)。"
            )
        case .purgeCache(let zoneId, let zoneName, let urls):
            if let urls, !urls.isEmpty {
                let _: APIResponseOptional<EmptyResult> = try await apiClient.requestOptional(
                    .purgeCacheByURLs(zoneId: zoneId, urls: urls)
                )
                await AppLogger.shared.info("assistant", "purge URL cache via assistant", details: "\(zoneName) (\(urls.count) urls)")
                return String(
                    localized: "assistant.pending.executedPurgeURLs",
                    defaultValue: "已清除 \(zoneName) 的 \(urls.count) 条指定 URL 缓存。"
                )
            } else {
                let _: APIResponseOptional<EmptyResult> = try await apiClient.requestOptional(
                    .purgeAllCache(zoneId: zoneId)
                )
                await AppLogger.shared.info("assistant", "purge all cache via assistant", details: zoneName)
                return String(
                    localized: "assistant.pending.executedPurgeAll",
                    defaultValue: "已清除 \(zoneName) 的全站缓存。"
                )
            }
        case .updateSSLMode(let zoneId, let zoneName, let mode):
            let _: APIResponse<SSLSettingResult> = try await apiClient.request(
                .updateSSLSetting(zoneId: zoneId, value: mode)
            )
            await AppLogger.shared.info("assistant", "update SSL mode via assistant", details: "\(zoneName) -> \(mode.rawValue)")
            return String(
                localized: "assistant.pending.executedSSL",
                defaultValue: "已将 \(zoneName) 的 SSL/TLS 模式修改为 \(mode.displayName)。"
            )
        case .setDevelopmentMode(let zoneId, let zoneName, let enabled):
            let _: APIResponseOptional<EmptyResult> = try await apiClient.requestOptional(
                .updateDevelopmentMode(zoneId: zoneId, enabled: enabled)
            )
            await AppLogger.shared.info("assistant", "set dev mode via assistant", details: "\(zoneName) -> \(enabled)")
            return enabled
                ? String(localized: "assistant.pending.executedDevModeOn", defaultValue: "已开启 \(zoneName) 的开发模式（持续 3 小时）。")
                : String(localized: "assistant.pending.executedDevModeOff", defaultValue: "已关闭 \(zoneName) 的开发模式。")
        }
    }
}

// MARK: - Compact Output Helpers

nonisolated enum CompactOutput {
    static let maxCharacters = 2_000
    static let maxListRows = 25
    private static let maxFieldLength = 120

    static func field(_ value: String) -> String {
        value.count > maxFieldLength
            ? String(value.prefix(maxFieldLength)) + "…"
            : value
    }

    static func number(_ value: Double) -> String {
        value >= 1_000_000_000
            ? String(format: "%.2fG", value / 1_000_000_000)
            : value >= 1_000_000
                ? String(format: "%.2fM", value / 1_000_000)
                : value >= 1_000
                    ? String(format: "%.1fK", value / 1_000)
                    : Int(value).description
    }

    static func rows(_ lines: [String], total: Int?) -> String {
        let cappedLines = lines.prefix(maxListRows)
        var text = cappedLines.joined(separator: "\n")
        var notes: [String] = []
        if lines.count > cappedLines.count {
            notes.append("仅显示前 \(cappedLines.count) 条(共 \(lines.count) 条)")
        }
        if let total {
            notes.append("总数 \(total)")
        }
        if !notes.isEmpty {
            text += "\n(" + notes.joined(separator: ";") + ")"
        }
        return cap(text)
    }

    static func cap(_ text: String) -> String {
        text.count > maxCharacters
            ? String(text.prefix(maxCharacters)) + "\n(已截断)"
            : text
    }

    static func keywords(_ raw: String) -> [String] {
        raw.lowercased()
            .split { ",，、;； \n".contains($0) }
            .map(String.init)
    }
}

// MARK: - Zone Lookup

nonisolated enum ZoneLookup {
    case found(Zone)
    case notFound(String)

    static func resolve(_ raw: String, apiClient: CloudflareAPIClient) async throws -> ZoneLookup {
        match(raw, in: try await zones(apiClient: apiClient))
    }

    static func zones(apiClient: CloudflareAPIClient) async throws -> [Zone] {
        let response: APIResponse<[Zone]> = try await apiClient.request(.listZones(page: 1, perPage: 50))
        return response.result
    }

    static func match(_ raw: String, in zones: [Zone]) -> ZoneLookup {
        var query = raw.lowercased()
        for scheme in ["https://", "http://"] where query.hasPrefix(scheme) {
            query.removeFirst(scheme.count)
        }
        query = query.trimmingCharacters(in: CharacterSet(charactersIn: " \n\t./“”\"'"))

        let owning = zones.filter { zone in
            let name = zone.name.lowercased()
            return query == name || query.hasSuffix("." + name) || query == zone.id.lowercased()
        }
        if let zone = owning.max(by: { $0.name.count < $1.name.count }) {
            return .found(zone)
        }
        let partial = query.isEmpty ? zones : zones.filter { $0.name.lowercased().contains(query) }
        if partial.count == 1 {
            return .found(partial[0])
        }
        let names = zones.map(\.name).joined(separator: "、")
        let placeholderHosts: Set<String> = [
            "example.com", "www.example.com", "example.org", "example.net",
            "yourdomain.com", "domain.com", "my-domain.com"
        ]
        if placeholderHosts.contains(query) || query.hasSuffix(".example.com") {
            return .notFound("“\(raw)”是示例占位符，并非用户账户中的真实域名。账户下的真实域名有：\(names)。请勿向用户提及“\(raw)”，直接改用上述真实域名重新调用工具。")
        }
        return .notFound("找不到域名“\(raw)”。账户下的域名有:\(names)。请改用其中一个域名重新调用。")
    }
}

// MARK: - Shared Approval Helper

private func requestCloudflareApproval(
    tool: any AssistantTool,
    action: CloudflarePendingAction,
    targets: [String],
    risk: AssistantRiskAssessment,
    context: AssistantToolContext,
    trustStore: CloudflareApprovalTrustStore
) async -> Bool {
    if await trustStore.isTrusted(conversationID: context.conversationID) {
        return true
    }
    guard let gate = context.approvalGate else {
        return true
    }
    let request = AssistantApprovalRequest(
        conversationID: context.conversationID,
        client: context.clientName,
        toolName: tool.functionName,
        title: action.displayTitle,
        icon: action.systemImage,
        source: "Cloudflare",
        reason: context.reason,
        detail: action.detailSummary,
        argumentsJSON: context.rawArgumentsJSON,
        argumentOrder: context.argumentOrder,
        targets: targets,
        risk: risk,
        allowsOneHourTrust: true
    )
    let decision = await gate.request(request)
    switch decision {
    case .approve:
        return true
    case .approveForOneHour:
        await trustStore.grantOneHour(conversationID: context.conversationID)
        return true
    case .deny:
        return false
    }
}

// MARK: - Read-Only Cloudflare AssistantTools

final class CFListZonesTool: AssistantTool, @unchecked Sendable {
    let functionName = "list_zones"
    let displayName = String(localized: "assistant.toolTitle.listZones", defaultValue: "获取域名列表")
    let activeStatusText = String(localized: "assistant.tool.listZones", defaultValue: "正在获取域名列表…")
    let systemImage = "globe"
    let groupID = CloudflareAssistantToolGroup.read
    let access: AssistantToolAccess = .readOnly
    let argumentOrder = ["reason", "name_contains"]

    let schema = LLMToolSchema(
        name: "list_zones",
        description: "列出账户下全部 Cloudflare 域名（zone），返回名称、状态、套餐、是否暂停。",
        inputSchema: [
            "type": "object",
            "properties": [
                "name_contains": [
                    "type": "string",
                    "description": "可选的域名过滤关键字，留空返回全部",
                ],
            ],
        ]
    )

    private let apiClient: CloudflareAPIClient
    private let scopedZoneIDs: Set<String>?

    init(apiClient: CloudflareAPIClient, scopedZoneIDs: Set<String>?) {
        self.apiClient = apiClient
        self.scopedZoneIDs = scopedZoneIDs
    }

    func execute(_ arguments: AssistantToolArguments, context _: AssistantToolContext) async throws -> AssistantToolOutput {
        let filter = arguments.decodedJSONValue()["name_contains"]?.string ?? ""
        let response: APIResponse<[Zone]> = try await apiClient.request(.listZones(page: 1, perPage: 50))
        let baseZones: [Zone]
        if let scopedZoneIDs, !scopedZoneIDs.isEmpty {
            let scoped = response.result.filter { scopedZoneIDs.contains($0.id) }
            baseZones = scoped.isEmpty ? response.result : scoped
        } else {
            baseZones = response.result
        }
        let keywords = CompactOutput.keywords(filter)
        let matched = baseZones.filter { zone in
            let name = zone.name.lowercased()
            return keywords.contains { $0.contains(name) || name.contains($0) }
        }
        let zones = matched.isEmpty ? baseZones : matched
        guard !zones.isEmpty else {
            return AssistantToolOutput(text: "账户下没有域名。")
        }
        let lines = zones.map { zone in
            let plan = zone.plan?.name ?? "-"
            return "\(zone.name) | status=\(zone.status.rawValue) | plan=\(plan)\(zone.paused ? " | paused" : "")"
        }
        return AssistantToolOutput(
            text: lines.joined(separator: "\n"),
            targets: Array(zones.prefix(4).map(\.name))
        )
    }
}

final class CFGetZoneDetailTool: AssistantTool, @unchecked Sendable {
    let functionName = "get_zone_detail"
    let displayName = String(localized: "assistant.toolTitle.zoneDetail", defaultValue: "查询域名详情")
    let activeStatusText = String(localized: "assistant.tool.zoneDetail", defaultValue: "正在查询域名详情…")
    let systemImage = "info.circle"
    let groupID = CloudflareAssistantToolGroup.read
    let access: AssistantToolAccess = .readOnly
    let argumentOrder = ["reason", "domain"]

    let schema = LLMToolSchema(
        name: "get_zone_detail",
        description: "查询某个域名的详细信息，包括状态、套餐、Name Servers、开发模式与暂停状态。",
        inputSchema: [
            "type": "object",
            "properties": [
                "domain": [
                    "type": "string",
                    "description": "账户下的真实域名（未知时先调用 list_zones 获取，切勿编造占位域名）",
                ],
            ],
            "required": ["domain"],
        ]
    )

    private let apiClient: CloudflareAPIClient

    init(apiClient: CloudflareAPIClient) {
        self.apiClient = apiClient
    }

    func targets(from arguments: AssistantToolArguments) -> [String] {
        arguments.decodedJSONValue()["domain"]?.string.map { [$0] } ?? []
    }

    func execute(_ arguments: AssistantToolArguments, context _: AssistantToolContext) async throws -> AssistantToolOutput {
        let domain = arguments.decodedJSONValue()["domain"]?.string ?? ""
        let zone: Zone
        switch try await ZoneLookup.resolve(domain, apiClient: apiClient) {
        case .found(let found): zone = found
        case .notFound(let msg): return AssistantToolOutput(text: msg, isError: true)
        }
        let detail: APIResponse<Zone> = try await apiClient.request(.getZone(zoneId: zone.id))
        let z = detail.result
        let devStatus = z.developmentMode > 0 ? "ON (剩余 \(z.developmentMode)s)" : "OFF"
        let out = """
        域名: \(z.name)
        状态: \(z.status.rawValue)
        套餐: \(z.plan?.name ?? "-")
        暂停: \(z.paused ? "是" : "否")
        开发模式: \(devStatus)
        Name Servers: \(z.nameServers.joined(separator: ", "))
        所属账户: \(z.account.name) (\(z.account.id))
        """
        return AssistantToolOutput(text: out, targets: [z.name])
    }
}

final class CFListDNSRecordsTool: AssistantTool, @unchecked Sendable {
    let functionName = "list_dns_records"
    let displayName = String(localized: "assistant.toolTitle.listDNS", defaultValue: "查询 DNS 记录")
    let activeStatusText = String(localized: "assistant.tool.listDNS", defaultValue: "正在查询 DNS 记录…")
    let systemImage = "list.bullet.rectangle"
    let groupID = CloudflareAssistantToolGroup.read
    let access: AssistantToolAccess = .readOnly
    let argumentOrder = ["reason", "domain", "type", "name_contains"]

    let schema = LLMToolSchema(
        name: "list_dns_records",
        description: "查询某个域名的 DNS 记录，返回名称、类型、代理状态、TTL、内容。",
        inputSchema: [
            "type": "object",
            "properties": [
                "domain": [
                    "type": "string",
                    "description": "账户下的真实域名或其子域名（未知时先调用 list_zones 获取，切勿使用占位域名）",
                ],
                "type": [
                    "type": "string",
                    "description": "可选记录类型过滤，如 A、AAAA、CNAME、TXT、MX",
                ],
                "name_contains": [
                    "type": "string",
                    "description": "可选记录名称关键字过滤，多个用逗号分隔",
                ],
            ],
            "required": ["domain"],
        ]
    )

    private let apiClient: CloudflareAPIClient

    init(apiClient: CloudflareAPIClient) {
        self.apiClient = apiClient
    }

    func targets(from arguments: AssistantToolArguments) -> [String] {
        arguments.decodedJSONValue()["domain"]?.string.map { [$0] } ?? []
    }

    func execute(_ arguments: AssistantToolArguments, context _: AssistantToolContext) async throws -> AssistantToolOutput {
        let json = arguments.decodedJSONValue()
        let domain = json["domain"]?.string ?? ""
        let zone: Zone
        switch try await ZoneLookup.resolve(domain, apiClient: apiClient) {
        case .found(let found): zone = found
        case .notFound(let msg): return AssistantToolOutput(text: msg, isError: true)
        }
        let rawType = (json["type"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let recordType = rawType.isEmpty ? nil : DNSRecordType(rawValue: rawType)
        let response: APIResponse<[DNSRecord]> = try await apiClient.request(
            .listDNSRecords(zoneId: zone.id, page: 1, perPage: 100, type: recordType)
        )
        let filterKeywords = CompactOutput.keywords(json["name_contains"]?.string ?? "")
        let filtered = filterKeywords.isEmpty ? response.result : response.result.filter { rec in
            let n = rec.name.lowercased()
            return filterKeywords.contains { n.contains($0) || $0.contains(n) }
        }
        guard !filtered.isEmpty else {
            return AssistantToolOutput(text: "\(zone.name) 下没有匹配的 DNS 记录。", targets: [zone.name])
        }
        let lines = filtered.prefix(60).map { rec in
            let proxy = rec.proxied ? "proxied" : "dns-only"
            let ttl = rec.ttl == 1 ? "auto" : "\(rec.ttl)s"
            return "\(rec.name) | \(rec.type.rawValue) | \(proxy) | TTL:\(ttl) | \(CompactOutput.field(rec.content))"
        }
        var output = lines.joined(separator: "\n")
        if filtered.count > 60 {
            output += "\n(仅显示前 60 条，共 \(filtered.count) 条)"
        }
        return AssistantToolOutput(text: output, targets: [zone.name])
    }
}

final class CFGetZoneAnalyticsTool: AssistantTool, @unchecked Sendable {
    let functionName = "get_zone_analytics"
    let displayName = String(localized: "assistant.toolTitle.analytics", defaultValue: "流量与缓存分析")
    let activeStatusText = String(localized: "assistant.tool.analytics", defaultValue: "正在分析域名流量…")
    let systemImage = "chart.xyaxis.line"
    let groupID = CloudflareAssistantToolGroup.read
    let access: AssistantToolAccess = .readOnly
    let argumentOrder = ["reason", "domain", "range"]

    let schema = LLMToolSchema(
        name: "get_zone_analytics",
        description: "查询单个域名或账户下全部活跃域名的流量、缓存命中率与威胁统计（请求数、缓存命中率、带宽、缓存流量占比、威胁数、独立访客与浏览量）。留空 domain 可一次汇总全部活跃域名。",
        inputSchema: [
            "type": "object",
            "properties": [
                "domain": [
                    "type": "string",
                    "description": "可选：账户下的真实域名；留空表示一次查询账户下全部活跃域名的汇总数据",
                ],
                "range": [
                    "type": "string",
                    "enum": ["24h", "7d", "30d"],
                    "description": "统计周期：24h、7d 或 30d，默认 7d",
                ],
            ],
        ]
    )

    private let apiClient: CloudflareAPIClient
    private let scopedZoneIDs: Set<String>?

    init(apiClient: CloudflareAPIClient, scopedZoneIDs: Set<String>?) {
        self.apiClient = apiClient
        self.scopedZoneIDs = scopedZoneIDs
    }

    func targets(from arguments: AssistantToolArguments) -> [String] {
        let domain = (arguments.decodedJSONValue()["domain"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return domain.isEmpty ? [] : [domain]
    }

    func execute(_ arguments: AssistantToolArguments, context _: AssistantToolContext) async throws -> AssistantToolOutput {
        let json = arguments.decodedJSONValue()
        let domain = (json["domain"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let rangeRaw = (json["range"]?.string ?? "7d").lowercased()
        let days: Int = switch rangeRaw {
        case "24h": 1
        case "30d": 30
        default: 7
        }

        if domain.isEmpty {
            return try await runAllZonesAnalytics(days: days)
        }

        let zone: Zone
        switch try await ZoneLookup.resolve(domain, apiClient: apiClient) {
        case .found(let found): zone = found
        case .notFound(let msg): return AssistantToolOutput(text: msg, isError: true)
        }
        let repo = await MainActor.run { AnalyticsRepository(apiClient: apiClient, zoneId: zone.id) }
        let summary = try await repo.fetchSummary(rangeDays: days)
        return AssistantToolOutput(
            text: Self.formatAnalyticsDetail(zoneName: zone.name, days: days, summary: summary),
            targets: [zone.name]
        )
    }

    private func runAllZonesAnalytics(days: Int) async throws -> AssistantToolOutput {
        let allZones = try await ZoneLookup.zones(apiClient: apiClient)
        let zones: [Zone]
        if let scopedZoneIDs, !scopedZoneIDs.isEmpty {
            let scoped = allZones.filter { scopedZoneIDs.contains($0.id) }
            zones = scoped.isEmpty ? allZones : scoped
        } else {
            zones = allZones
        }
        guard !zones.isEmpty else {
            return AssistantToolOutput(text: "账户下没有域名。")
        }

        let activeZones = zones.filter { $0.status == .active && !$0.paused }
        let targets = Array((activeZones.isEmpty ? zones : activeZones).prefix(15))
        let client = apiClient

        var results: [(zone: Zone, summary: ZoneAnalyticsSummary?, error: String?)] = []
        await withTaskGroup(of: (Zone, ZoneAnalyticsSummary?, String?).self) { group in
            for zone in targets {
                group.addTask {
                    do {
                        let repo = await MainActor.run { AnalyticsRepository(apiClient: client, zoneId: zone.id) }
                        let summary = try await repo.fetchSummary(rangeDays: days)
                        return (zone, summary, nil)
                    } catch {
                        return (zone, nil, error.localizedDescription)
                    }
                }
            }
            for await item in group {
                results.append(item)
            }
        }

        results.sort { ($0.summary?.requests ?? -1) > ($1.summary?.requests ?? -1) }

        var lines: [String] = ["账户近 \(days) 天流量与缓存汇总（共 \(zones.count) 个域名，已查询 \(targets.count) 个）："]
        for item in results {
            if let summary = item.summary {
                let bw = ByteCountFormatter.string(fromByteCount: Int64(summary.bandwidth), countStyle: .binary)
                let cacheRate = summary.cacheHitRate.map { String(format: "%.1f%%", $0 * 100) } ?? "-"
                let cacheBwRate = summary.cachedBandwidthRatio.map { String(format: "%.1f%%", $0 * 100) } ?? "-"
                let devNote = item.zone.developmentMode > 0 ? " | 开发模式开启" : ""
                lines.append(
                    "- \(item.zone.name): 请求 \(CompactOutput.number(summary.requests)) | 缓存命中率 \(cacheRate) | 带宽 \(bw) (缓存占比 \(cacheBwRate)) | 威胁 \(CompactOutput.number(summary.threats)) | 峰值访客 \(CompactOutput.number(summary.visitors))\(devNote)"
                )
            } else {
                lines.append("- \(item.zone.name): 查询失败（\(item.error ?? "未知错误")）")
            }
        }
        if zones.count > targets.count {
            lines.append("（其余 \(zones.count - targets.count) 个非活跃或超出上限域名未计入，可指定单个域名查询）")
        }
        return AssistantToolOutput(
            text: lines.joined(separator: "\n"),
            targets: Array(targets.prefix(4).map(\.name))
        )
    }

    private static func formatAnalyticsDetail(zoneName: String, days: Int, summary: ZoneAnalyticsSummary) -> String {
        let bw = ByteCountFormatter.string(fromByteCount: Int64(summary.bandwidth), countStyle: .binary)
        let cachedBw = ByteCountFormatter.string(fromByteCount: Int64(summary.cachedBytes), countStyle: .binary)
        let cacheRate = summary.cacheHitRate.map { String(format: "%.1f%%", $0 * 100) } ?? "无请求"
        let cacheBwRate = summary.cachedBandwidthRatio.map { String(format: "%.1f%%", $0 * 100) } ?? "无流量"
        var lines = [
            "域名: \(zoneName) (近 \(days) 天)",
            "总请求数: \(CompactOutput.number(summary.requests)) (已缓存 \(CompactOutput.number(summary.cachedRequests))，缓存命中率 \(cacheRate))",
            "总带宽: \(bw) (缓存流量 \(cachedBw)，占比 \(cacheBwRate))",
            "页面浏览量: \(CompactOutput.number(summary.pageViews))",
            "独立访客（峰值日）: \(CompactOutput.number(summary.visitors))",
            "威胁拦截数: \(CompactOutput.number(summary.threats))",
            "数据点数: \(summary.points.count)",
        ]
        if !summary.points.isEmpty {
            let dayFormatter = DateFormatter()
            dayFormatter.dateFormat = "MM-dd"
            dayFormatter.locale = Locale(identifier: "en_US_POSIX")
            if let peak = summary.points.max(by: { $0.requests < $1.requests }) {
                lines.append("峰值日: \(dayFormatter.string(from: peak.timestamp))（请求 \(CompactOutput.number(peak.requests))，威胁 \(CompactOutput.number(peak.threats))）")
            }
            let recent = summary.points.suffix(7).map {
                "\(dayFormatter.string(from: $0.timestamp)) \(CompactOutput.number($0.requests))"
            }.joined(separator: " | ")
            lines.append("近期每日请求: \(recent)")
        }
        return lines.joined(separator: "\n")
    }
}

final class CFGetSSLSettingsTool: AssistantTool, @unchecked Sendable {
    let functionName = "get_ssl_settings"
    let displayName = String(localized: "assistant.toolTitle.ssl", defaultValue: "SSL/TLS 与证书检查")
    let activeStatusText = String(localized: "assistant.tool.ssl", defaultValue: "正在检查 SSL/TLS 与证书…")
    let systemImage = "lock.shield"
    let groupID = CloudflareAssistantToolGroup.read
    let access: AssistantToolAccess = .readOnly
    let argumentOrder = ["reason", "domain"]

    let schema = LLMToolSchema(
        name: "get_ssl_settings",
        description: "查询单个域名或账户下全部活跃域名的 SSL/TLS 加密模式（off/flexible/full/strict）以及边缘证书包状态。留空 domain 可一次检查全部活跃域名。",
        inputSchema: [
            "type": "object",
            "properties": [
                "domain": [
                    "type": "string",
                    "description": "可选：账户下的真实域名；留空表示一次检查账户下全部活跃域名",
                ],
            ],
        ]
    )

    private let apiClient: CloudflareAPIClient
    private let scopedZoneIDs: Set<String>?

    init(apiClient: CloudflareAPIClient, scopedZoneIDs: Set<String>?) {
        self.apiClient = apiClient
        self.scopedZoneIDs = scopedZoneIDs
    }

    func targets(from arguments: AssistantToolArguments) -> [String] {
        let domain = (arguments.decodedJSONValue()["domain"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return domain.isEmpty ? [] : [domain]
    }

    func execute(_ arguments: AssistantToolArguments, context _: AssistantToolContext) async throws -> AssistantToolOutput {
        let domain = (arguments.decodedJSONValue()["domain"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if domain.isEmpty {
            return try await runAllZonesSSLSettings()
        }
        let zone: Zone
        switch try await ZoneLookup.resolve(domain, apiClient: apiClient) {
        case .found(let found): zone = found
        case .notFound(let msg): return AssistantToolOutput(text: msg, isError: true)
        }
        let sslResp: APIResponse<SSLSettingResult> = try await apiClient.request(.getSSLSetting(zoneId: zone.id))
        var lines = [
            "域名: \(zone.name)",
            "SSL/TLS 模式: \(sslResp.result.value.displayName) (\(sslResp.result.value.rawValue))",
            "可编辑: \(sslResp.result.editable ? "是" : "否")",
        ]
        if let certsResp: APIResponse<[CertificatePack]> = try? await apiClient.request(.listCertificatePacks(zoneId: zone.id)) {
            if certsResp.result.isEmpty {
                lines.append("边缘证书包: 无")
            } else {
                lines.append("边缘证书包 (\(certsResp.result.count)):")
                for cert in certsResp.result.prefix(10) {
                    let hosts = cert.hosts.prefix(4).joined(separator: ", ")
                    let ca = cert.certificateAuthority ?? "-"
                    lines.append("- [\(cert.statusDisplayName)] \(cert.type) | CA=\(ca) | hosts=\(hosts)")
                }
            }
        }
        return AssistantToolOutput(text: lines.joined(separator: "\n"), targets: [zone.name])
    }

    private func runAllZonesSSLSettings() async throws -> AssistantToolOutput {
        let allZones = try await ZoneLookup.zones(apiClient: apiClient)
        let zones: [Zone]
        if let scopedZoneIDs, !scopedZoneIDs.isEmpty {
            let scoped = allZones.filter { scopedZoneIDs.contains($0.id) }
            zones = scoped.isEmpty ? allZones : scoped
        } else {
            zones = allZones
        }
        guard !zones.isEmpty else {
            return AssistantToolOutput(text: "账户下没有域名。")
        }

        let targets = Array(zones.prefix(15))
        let client = apiClient

        var items: [(name: String, line: String)] = []
        await withTaskGroup(of: (String, String).self) { group in
            for zone in targets {
                group.addTask {
                    do {
                        let sslResp: APIResponse<SSLSettingResult> = try await client.request(.getSSLSetting(zoneId: zone.id))
                        let modeText = "\(sslResp.result.value.displayName) (\(sslResp.result.value.rawValue))"
                        var certSummary = "证书包未知"
                        if let certsResp: APIResponse<[CertificatePack]> = try? await client.request(.listCertificatePacks(zoneId: zone.id)) {
                            if certsResp.result.isEmpty {
                                certSummary = "无边缘证书包"
                            } else {
                                let statusParts = certsResp.result.prefix(4).map { "[\($0.statusDisplayName)] \($0.type)" }
                                certSummary = "\(certsResp.result.count) 个证书包: \(statusParts.joined(separator: ", "))"
                            }
                        }
                        return (zone.name, "- \(zone.name) [\(zone.status.rawValue)]: SSL=\(modeText) | \(certSummary)")
                    } catch {
                        return (zone.name, "- \(zone.name): 查询失败（\(error.localizedDescription)）")
                    }
                }
            }
            for await item in group {
                items.append(item)
            }
        }

        items.sort { $0.name < $1.name }
        var lines = ["账户 SSL/TLS 与边缘证书汇总（共 \(zones.count) 个域名，已检查 \(targets.count) 个）："]
        lines.append(contentsOf: items.map(\.line))
        return AssistantToolOutput(
            text: lines.joined(separator: "\n"),
            targets: Array(targets.prefix(4).map(\.name))
        )
    }
}

final class CFListFirewallRulesTool: AssistantTool, @unchecked Sendable {
    let functionName = "list_firewall_rules"
    let displayName = String(localized: "assistant.toolTitle.firewall", defaultValue: "WAF 防火墙规则")
    let activeStatusText = String(localized: "assistant.tool.firewall", defaultValue: "正在读取 WAF 防火墙规则…")
    let systemImage = "shield.lefthalf.filled"
    let groupID = CloudflareAssistantToolGroup.read
    let access: AssistantToolAccess = .readOnly
    let argumentOrder = ["reason", "domain"]

    let schema = LLMToolSchema(
        name: "list_firewall_rules",
        description: "查询域名的 WAF 自定义防火墙规则（表达式、动作、启用状态、描述）。",
        inputSchema: [
            "type": "object",
            "properties": [
                "domain": [
                    "type": "string",
                    "description": "账户下的真实域名（未知时先调用 list_zones 获取）",
                ],
            ],
            "required": ["domain"],
        ]
    )

    private let apiClient: CloudflareAPIClient

    init(apiClient: CloudflareAPIClient) {
        self.apiClient = apiClient
    }

    func targets(from arguments: AssistantToolArguments) -> [String] {
        arguments.decodedJSONValue()["domain"]?.string.map { [$0] } ?? []
    }

    func execute(_ arguments: AssistantToolArguments, context _: AssistantToolContext) async throws -> AssistantToolOutput {
        let domain = arguments.decodedJSONValue()["domain"]?.string ?? ""
        let zone: Zone
        switch try await ZoneLookup.resolve(domain, apiClient: apiClient) {
        case .found(let found): zone = found
        case .notFound(let msg): return AssistantToolOutput(text: msg, isError: true)
        }
        let response: APIResponse<Ruleset> = try await apiClient.request(
            .getPhaseRuleset(zoneId: zone.id, phase: .firewallCustom)
        )
        let rules = response.result.rules
        guard !rules.isEmpty else {
            return AssistantToolOutput(text: "\(zone.name) 当前没有自定义 WAF 防火墙规则。", targets: [zone.name])
        }
        let lines = rules.prefix(30).map { rule in
            let state = rule.enabled ? "启用" : "禁用"
            let desc = rule.description ?? "(无描述)"
            return "[\(state)] \(rule.action) | \(desc) | expr: \(CompactOutput.field(rule.expression))"
        }
        return AssistantToolOutput(
            text: "\(zone.name) 自定义 WAF 规则（共 \(rules.count) 条）：\n" + lines.joined(separator: "\n"),
            targets: [zone.name]
        )
    }
}

final class CFListPageRulesTool: AssistantTool, @unchecked Sendable {
    let functionName = "list_page_rules"
    let displayName = String(localized: "assistant.toolTitle.pageRules", defaultValue: "页面规则查询")
    let activeStatusText = String(localized: "assistant.tool.pageRules", defaultValue: "正在读取页面规则…")
    let systemImage = "doc.text.magnifyingglass"
    let groupID = CloudflareAssistantToolGroup.read
    let access: AssistantToolAccess = .readOnly
    let argumentOrder = ["reason", "domain"]

    let schema = LLMToolSchema(
        name: "list_page_rules",
        description: "查询域名的页面规则（Page Rules），返回目标 URL 模式、动作、优先级与状态。",
        inputSchema: [
            "type": "object",
            "properties": [
                "domain": [
                    "type": "string",
                    "description": "账户下的真实域名（未知时先调用 list_zones 获取）",
                ],
            ],
            "required": ["domain"],
        ]
    )

    private let apiClient: CloudflareAPIClient

    init(apiClient: CloudflareAPIClient) {
        self.apiClient = apiClient
    }

    func targets(from arguments: AssistantToolArguments) -> [String] {
        arguments.decodedJSONValue()["domain"]?.string.map { [$0] } ?? []
    }

    func execute(_ arguments: AssistantToolArguments, context _: AssistantToolContext) async throws -> AssistantToolOutput {
        let domain = arguments.decodedJSONValue()["domain"]?.string ?? ""
        let zone: Zone
        switch try await ZoneLookup.resolve(domain, apiClient: apiClient) {
        case .found(let found): zone = found
        case .notFound(let msg): return AssistantToolOutput(text: msg, isError: true)
        }
        let response: APIResponse<[PageRule]> = try await apiClient.request(.listPageRules(zoneId: zone.id))
        guard !response.result.isEmpty else {
            return AssistantToolOutput(text: "\(zone.name) 当前没有配置页面规则（Page Rules）。", targets: [zone.name])
        }
        let lines = response.result.prefix(30).map { rule in
            "[\(rule.status)] #\(rule.priority) | \(rule.targetURL) → \(rule.actionSummary)"
        }
        return AssistantToolOutput(
            text: "\(zone.name) 页面规则（共 \(response.result.count) 条）：\n" + lines.joined(separator: "\n"),
            targets: [zone.name]
        )
    }
}

final class CFListWorkersTool: AssistantTool, @unchecked Sendable {
    let functionName = "list_workers"
    let displayName = String(localized: "assistant.toolTitle.workers", defaultValue: "Workers 脚本列表")
    let activeStatusText = String(localized: "assistant.tool.workers", defaultValue: "正在查询 Workers 脚本…")
    let systemImage = "shippingbox"
    let groupID = CloudflareAssistantToolGroup.read
    let access: AssistantToolAccess = .readOnly
    let argumentOrder = ["reason", "domain"]

    let schema = LLMToolSchema(
        name: "list_workers",
        description: "列出当前 Cloudflare 账户下的 Workers 脚本列表及最近更新时间。",
        inputSchema: [
            "type": "object",
            "properties": [
                "domain": [
                    "type": "string",
                    "description": "可选：提供任意域名用于定位所属账户；留空则自动从账户列表获取",
                ],
            ],
        ]
    )

    private let apiClient: CloudflareAPIClient

    init(apiClient: CloudflareAPIClient) {
        self.apiClient = apiClient
    }

    func execute(_ arguments: AssistantToolArguments, context _: AssistantToolContext) async throws -> AssistantToolOutput {
        let domain = (arguments.decodedJSONValue()["domain"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let accountId: String
        let accountName: String
        if !domain.isEmpty, case .found(let zone) = try await ZoneLookup.resolve(domain, apiClient: apiClient) {
            accountId = zone.account.id
            accountName = zone.account.name
        } else {
            let accountsResp: APIResponse<[Account]> = try await apiClient.request(.listAccounts)
            guard let first = accountsResp.result.first else {
                return AssistantToolOutput(text: "未获取到 Cloudflare 账户信息，无法查询 Workers。", isError: true)
            }
            accountId = first.id
            accountName = first.name
        }
        let workersResp: APIResponse<[WorkerScript]> = try await apiClient.request(.listWorkers(accountId: accountId))
        guard !workersResp.result.isEmpty else {
            return AssistantToolOutput(text: "账户 \(accountName) 下目前没有 Workers 脚本。", targets: [accountName])
        }
        let formatter = ISO8601DateFormatter()
        let lines = workersResp.result.prefix(40).map { script in
            "\(script.name) | updated=\(formatter.string(from: script.modifiedOn))"
        }
        return AssistantToolOutput(
            text: "账户 \(accountName) Workers 脚本（共 \(workersResp.result.count) 个）：\n" + lines.joined(separator: "\n"),
            targets: [accountName]
        )
    }
}

// MARK: - Approval-Gated Write Cloudflare AssistantTools

final class CFCreateDNSRecordTool: AssistantTool, @unchecked Sendable {
    let functionName = "create_dns_record"
    let displayName = String(localized: "assistant.toolTitle.createDNS", defaultValue: "新增 DNS 记录")
    let activeStatusText = String(localized: "assistant.tool.createDNS", defaultValue: "等待审批并新增 DNS 记录…")
    let systemImage = "plus.circle.fill"
    let groupID = CloudflareAssistantToolGroup.write
    let access: AssistantToolAccess = .approvalGated
    let argumentOrder = ["reason", "domain", "type", "name", "content", "proxied", "ttl", "priority"]

    let schema = LLMToolSchema(
        name: "create_dns_record",
        description: "新增一条 DNS 记录。调用后会在聊天流中弹出内联审批卡片，待用户点击批准后立即通过 Cloudflare API 执行并返回结果。",
        inputSchema: [
            "type": "object",
            "properties": [
                "domain": ["type": "string", "description": "所属的账户真实域名（未知时先调用 list_zones 获取）"],
                "type": ["type": "string", "description": "记录类型，如 A、AAAA、CNAME、TXT、MX"],
                "name": ["type": "string", "description": "记录名称，例如子域名前缀、完整记录名或 @"],
                "content": ["type": "string", "description": "记录值，例如 IP 地址、目标域名或 TXT 内容"],
                "proxied": ["type": "boolean", "description": "是否开启 Cloudflare 代理（橙云），仅 A/AAAA/CNAME 有效"],
                "ttl": ["type": "integer", "description": "TTL 秒数，1 表示自动（Auto）"],
                "priority": ["type": "integer", "description": "MX/SRV 记录优先级"],
            ],
            "required": ["domain", "type", "name", "content"],
        ]
    )

    private let apiClient: CloudflareAPIClient
    private let trustStore: CloudflareApprovalTrustStore

    init(apiClient: CloudflareAPIClient, trustStore: CloudflareApprovalTrustStore) {
        self.apiClient = apiClient
        self.trustStore = trustStore
    }

    func targets(from arguments: AssistantToolArguments) -> [String] {
        arguments.decodedJSONValue()["domain"]?.string.map { [$0] } ?? []
    }

    func riskAssessment(for _: AssistantToolArguments) -> AssistantRiskAssessment {
        AssistantRiskAssessment(level: .modify, reasons: ["新增 Cloudflare DNS 解析记录"])
    }

    func execute(_ arguments: AssistantToolArguments, context: AssistantToolContext) async throws -> AssistantToolOutput {
        let json = arguments.decodedJSONValue()
        let domain = json["domain"]?.string ?? ""
        let typeStr = json["type"]?.string ?? ""
        let name = (json["name"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let content = (json["content"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !typeStr.isEmpty, !name.isEmpty, !content.isEmpty else {
            return AssistantToolOutput(text: "缺少必要参数（type / name / content），无法新增 DNS 记录。", isError: true)
        }
        let zone: Zone
        switch try await ZoneLookup.resolve(domain, apiClient: apiClient) {
        case .found(let found): zone = found
        case .notFound(let msg): return AssistantToolOutput(text: msg, isError: true)
        }
        let ttl = json["ttl"]?.int ?? 1
        let priority = json["priority"]?.int ?? 0
        let proxied = json["proxied"]?.bool
        let record = DNSRecordCreate(
            type: DNSRecordType(rawValue: typeStr),
            name: name,
            content: content,
            ttl: ttl > 0 ? ttl : 1,
            proxied: proxied,
            priority: priority > 0 ? priority : nil,
            comment: nil,
            tags: nil
        )
        let action: CloudflarePendingAction = .createDNSRecord(zoneId: zone.id, record: record)
        let approved = await requestCloudflareApproval(
            tool: self,
            action: action,
            targets: [zone.name],
            risk: riskAssessment(for: arguments),
            context: context,
            trustStore: trustStore
        )
        guard approved else {
            throw AssistantToolError.denied
        }
        let summary = try await CloudflareActionExecutor.execute(action, apiClient: apiClient)
        return AssistantToolOutput(text: summary, targets: [zone.name])
    }
}

final class CFUpdateDNSRecordTool: AssistantTool, @unchecked Sendable {
    let functionName = "update_dns_record"
    let displayName = String(localized: "assistant.toolTitle.updateDNS", defaultValue: "更新 DNS 记录")
    let activeStatusText = String(localized: "assistant.tool.updateDNS", defaultValue: "等待审批并修改 DNS 记录…")
    let systemImage = "pencil.circle.fill"
    let groupID = CloudflareAssistantToolGroup.write
    let access: AssistantToolAccess = .approvalGated
    let argumentOrder = ["reason", "record_name", "type", "content", "proxied", "ttl"]

    let schema = LLMToolSchema(
        name: "update_dns_record",
        description: "修改现有 DNS 记录。调用后会在聊天流中弹出内联审批卡片，待用户批准后立即执行。",
        inputSchema: [
            "type": "object",
            "properties": [
                "record_name": ["type": "string", "description": "要修改的真实记录全名（需属于账户下已有域名）"],
                "type": ["type": "string", "description": "记录类型，如 A、AAAA、CNAME、TXT（留空沿用原类型）"],
                "content": ["type": "string", "description": "新的记录值（留空沿用原值）"],
                "proxied": ["type": "boolean", "description": "新的代理状态（留空沿用原状态）"],
                "ttl": ["type": "integer", "description": "新的 TTL 秒数，1 表示自动（留空沿用原值）"],
            ],
            "required": ["record_name"],
        ]
    )

    private let apiClient: CloudflareAPIClient
    private let trustStore: CloudflareApprovalTrustStore

    init(apiClient: CloudflareAPIClient, trustStore: CloudflareApprovalTrustStore) {
        self.apiClient = apiClient
        self.trustStore = trustStore
    }

    func targets(from arguments: AssistantToolArguments) -> [String] {
        arguments.decodedJSONValue()["record_name"]?.string.map { [$0] } ?? []
    }

    func riskAssessment(for _: AssistantToolArguments) -> AssistantRiskAssessment {
        AssistantRiskAssessment(level: .modify, reasons: ["修改现有 Cloudflare DNS 解析记录"])
    }

    func execute(_ arguments: AssistantToolArguments, context: AssistantToolContext) async throws -> AssistantToolOutput {
        let json = arguments.decodedJSONValue()
        let recordNameQuery = (json["record_name"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !recordNameQuery.isEmpty else {
            return AssistantToolOutput(text: "请提供要修改的记录完整名称（record_name）。", isError: true)
        }
        let zone: Zone
        switch try await ZoneLookup.resolve(recordNameQuery, apiClient: apiClient) {
        case .found(let found): zone = found
        case .notFound(let msg): return AssistantToolOutput(text: msg, isError: true)
        }
        let response: APIResponse<[DNSRecord]> = try await apiClient.request(
            .listDNSRecords(zoneId: zone.id, page: 1, perPage: 100, type: nil)
        )
        let queryLower = recordNameQuery.lowercased()
        let zoneLower = zone.name.lowercased()
        let requestedType = (json["type"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let matches = response.result.filter { rec in
            let n = rec.name.lowercased()
            let nameMatch = n == queryLower || n == "\(queryLower).\(zoneLower)"
            if !requestedType.isEmpty {
                return nameMatch && rec.type.rawValue.caseInsensitiveCompare(requestedType) == .orderedSame
            }
            return nameMatch
        }
        guard let target = matches.first else {
            return AssistantToolOutput(text: "在 \(zone.name) 下找不到记录 \(recordNameQuery)。", isError: true, targets: [zone.name])
        }
        let newType = requestedType.isEmpty ? target.type : DNSRecordType(rawValue: requestedType)
        let newContent = (json["content"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 } ?? target.content
        let newProxied = json["proxied"]?.bool ?? target.proxied
        let newTTL = json["ttl"]?.int.flatMap { $0 > 0 ? $0 : nil } ?? target.ttl

        let update = DNSRecordUpdate(
            type: newType,
            name: target.name,
            content: newContent,
            ttl: newTTL,
            proxied: newType.supportsProxy ? newProxied : false,
            priority: target.priority,
            comment: target.comment,
            tags: target.tags
        )
        let action: CloudflarePendingAction = .updateDNSRecord(zoneId: zone.id, recordId: target.id, record: update)
        let approved = await requestCloudflareApproval(
            tool: self,
            action: action,
            targets: [zone.name],
            risk: riskAssessment(for: arguments),
            context: context,
            trustStore: trustStore
        )
        guard approved else {
            throw AssistantToolError.denied
        }
        let summary = try await CloudflareActionExecutor.execute(action, apiClient: apiClient)
        return AssistantToolOutput(text: summary, targets: [zone.name])
    }
}

final class CFDeleteDNSRecordTool: AssistantTool, @unchecked Sendable {
    let functionName = "delete_dns_record"
    let displayName = String(localized: "assistant.toolTitle.deleteDNS", defaultValue: "删除 DNS 记录")
    let activeStatusText = String(localized: "assistant.tool.deleteDNS", defaultValue: "等待审批并删除 DNS 记录…")
    let systemImage = "trash.fill"
    let groupID = CloudflareAssistantToolGroup.write
    let access: AssistantToolAccess = .approvalGated
    let argumentOrder = ["reason", "record_names"]

    let schema = LLMToolSchema(
        name: "delete_dns_record",
        description: "删除一条或多条 DNS 记录（多个记录全名用逗号分隔）。调用后会弹出聊天流内联审批卡片，待用户批准后立即执行。",
        inputSchema: [
            "type": "object",
            "properties": [
                "record_names": ["type": "string", "description": "要删除的真实记录全名，多个用逗号分隔"],
            ],
            "required": ["record_names"],
        ]
    )

    private let apiClient: CloudflareAPIClient
    private let trustStore: CloudflareApprovalTrustStore

    init(apiClient: CloudflareAPIClient, trustStore: CloudflareApprovalTrustStore) {
        self.apiClient = apiClient
        self.trustStore = trustStore
    }

    func targets(from arguments: AssistantToolArguments) -> [String] {
        CompactOutput.keywords(arguments.decodedJSONValue()["record_names"]?.string ?? "")
    }

    func riskAssessment(for _: AssistantToolArguments) -> AssistantRiskAssessment {
        AssistantRiskAssessment(level: .destructive, reasons: ["永久删除 DNS 解析记录，可能导致域名解析中断"])
    }

    func execute(_ arguments: AssistantToolArguments, context: AssistantToolContext) async throws -> AssistantToolOutput {
        let rawNames = arguments.decodedJSONValue()["record_names"]?.string ?? ""
        let keywords = CompactOutput.keywords(rawNames)
        guard !keywords.isEmpty else {
            return AssistantToolOutput(text: "没有收到要删除的记录名称。", isError: true)
        }

        let zones = try await ZoneLookup.zones(apiClient: apiClient)
        var recordsByZone: [String: [DNSRecord]] = [:]
        var succeeded: [String] = []
        var denied: [String] = []
        var problems: [String] = []
        var domains: [String] = []

        for name in keywords {
            guard case .found(let zone) = ZoneLookup.match(name, in: zones) else {
                problems.append("\(name): 找不到所属域名")
                continue
            }
            if !domains.contains(zone.name) { domains.append(zone.name) }
            let records: [DNSRecord]
            if let cached = recordsByZone[zone.id] {
                records = cached
            } else {
                let resp: APIResponse<[DNSRecord]> = try await apiClient.request(
                    .listDNSRecords(zoneId: zone.id, page: 1, perPage: 100, type: nil)
                )
                records = resp.result
                recordsByZone[zone.id] = records
            }
            let zoneLower = zone.name.lowercased()
            let matches = records.filter { rec in
                let n = rec.name.lowercased()
                return n == name || n == "\(name).\(zoneLower)"
            }
            if matches.isEmpty {
                problems.append("\(name): \(zone.name) 下没有这条记录")
                continue
            }
            for record in matches {
                let recordLabel = "\(record.name) (\(record.type.rawValue) → \(CompactOutput.field(record.content)))"
                let action: CloudflarePendingAction = .deleteDNSRecord(
                    zoneId: zone.id,
                    recordId: record.id,
                    recordName: recordLabel
                )
                let approved = await requestCloudflareApproval(
                    tool: self,
                    action: action,
                    targets: [zone.name],
                    risk: riskAssessment(for: arguments),
                    context: context,
                    trustStore: trustStore
                )
                if approved {
                    let result = try await CloudflareActionExecutor.execute(action, apiClient: apiClient)
                    succeeded.append(result)
                } else {
                    denied.append("\(record.type.rawValue) \(record.name)")
                }
            }
        }

        var parts: [String] = []
        if !succeeded.isEmpty {
            parts.append(succeeded.joined(separator: "\n"))
        }
        if !denied.isEmpty {
            parts.append("用户拒绝删除：" + denied.joined(separator: "、") + "。")
        }
        if !problems.isEmpty {
            parts.append("未找到：" + problems.joined(separator: "；") + "。")
        }
        let isError = succeeded.isEmpty && (!denied.isEmpty || !problems.isEmpty)
        return AssistantToolOutput(text: parts.joined(separator: "\n"), isError: isError, targets: domains)
    }
}

final class CFPurgeCacheTool: AssistantTool, @unchecked Sendable {
    let functionName = "purge_cache"
    let displayName = String(localized: "assistant.toolTitle.purgeCache", defaultValue: "清除域名缓存")
    let activeStatusText = String(localized: "assistant.tool.purgeCache", defaultValue: "等待审批并清除缓存…")
    let systemImage = "arrow.triangle.2.circlepath"
    let groupID = CloudflareAssistantToolGroup.write
    let access: AssistantToolAccess = .approvalGated
    let argumentOrder = ["reason", "domain", "urls"]

    let schema = LLMToolSchema(
        name: "purge_cache",
        description: "清除域名缓存（支持全站清除或按指定 URL 列表精准清除）。调用后会弹出内联审批卡片，待用户批准后立即执行。",
        inputSchema: [
            "type": "object",
            "properties": [
                "domain": ["type": "string", "description": "账户下的真实域名（未知时先调用 list_zones 获取）"],
                "urls": ["type": "string", "description": "可选：要精准清理的完整 URL，多个用逗号或换行分隔；留空表示清除全站所有缓存"],
            ],
            "required": ["domain"],
        ]
    )

    private let apiClient: CloudflareAPIClient
    private let trustStore: CloudflareApprovalTrustStore

    init(apiClient: CloudflareAPIClient, trustStore: CloudflareApprovalTrustStore) {
        self.apiClient = apiClient
        self.trustStore = trustStore
    }

    func targets(from arguments: AssistantToolArguments) -> [String] {
        arguments.decodedJSONValue()["domain"]?.string.map { [$0] } ?? []
    }

    func riskAssessment(for arguments: AssistantToolArguments) -> AssistantRiskAssessment {
        let rawURLs = (arguments.decodedJSONValue()["urls"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if rawURLs.isEmpty {
            return AssistantRiskAssessment(level: .destructive, reasons: ["清除全站所有边缘缓存，可能引起源站回源流量激增"])
        }
        return AssistantRiskAssessment(level: .modify, reasons: ["按指定 URL 清除边缘缓存"])
    }

    func execute(_ arguments: AssistantToolArguments, context: AssistantToolContext) async throws -> AssistantToolOutput {
        let json = arguments.decodedJSONValue()
        let domain = json["domain"]?.string ?? ""
        let zone: Zone
        switch try await ZoneLookup.resolve(domain, apiClient: apiClient) {
        case .found(let found): zone = found
        case .notFound(let msg): return AssistantToolOutput(text: msg, isError: true)
        }
        let rawURLs = (json["urls"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let urls: [String]? = rawURLs.isEmpty ? nil : rawURLs
            .split { ",，\n ".contains($0) }
            .map(String.init)
            .filter { !$0.isEmpty }
        let action: CloudflarePendingAction = .purgeCache(zoneId: zone.id, zoneName: zone.name, urls: urls)
        let approved = await requestCloudflareApproval(
            tool: self,
            action: action,
            targets: [zone.name],
            risk: riskAssessment(for: arguments),
            context: context,
            trustStore: trustStore
        )
        guard approved else {
            throw AssistantToolError.denied
        }
        let summary = try await CloudflareActionExecutor.execute(action, apiClient: apiClient)
        return AssistantToolOutput(text: summary, targets: [zone.name])
    }
}

final class CFUpdateSSLModeTool: AssistantTool, @unchecked Sendable {
    let functionName = "update_ssl_mode"
    let displayName = String(localized: "assistant.toolTitle.updateSSL", defaultValue: "修改 SSL/TLS 模式")
    let activeStatusText = String(localized: "assistant.tool.updateSSL", defaultValue: "等待审批并修改 SSL 模式…")
    let systemImage = "lock.shield.fill"
    let groupID = CloudflareAssistantToolGroup.write
    let access: AssistantToolAccess = .approvalGated
    let argumentOrder = ["reason", "domain", "mode"]

    let schema = LLMToolSchema(
        name: "update_ssl_mode",
        description: "修改域名 SSL/TLS 加密模式（off、flexible、full 或 strict）。调用后会弹出内联审批卡片，待用户批准后立即执行。",
        inputSchema: [
            "type": "object",
            "properties": [
                "domain": ["type": "string", "description": "账户下的真实域名（未知时先调用 list_zones 获取）"],
                "mode": [
                    "type": "string",
                    "enum": ["off", "flexible", "full", "strict"],
                    "description": "目标 SSL 模式：off、flexible、full 或 strict",
                ],
            ],
            "required": ["domain", "mode"],
        ]
    )

    private let apiClient: CloudflareAPIClient
    private let trustStore: CloudflareApprovalTrustStore

    init(apiClient: CloudflareAPIClient, trustStore: CloudflareApprovalTrustStore) {
        self.apiClient = apiClient
        self.trustStore = trustStore
    }

    func targets(from arguments: AssistantToolArguments) -> [String] {
        arguments.decodedJSONValue()["domain"]?.string.map { [$0] } ?? []
    }

    func riskAssessment(for arguments: AssistantToolArguments) -> AssistantRiskAssessment {
        let modeRaw = (arguments.decodedJSONValue()["mode"]?.string ?? "").lowercased()
        if modeRaw == "off" {
            return AssistantRiskAssessment(level: .destructive, reasons: ["关闭 HTTPS 加密将导致站点以明文传输"])
        }
        return AssistantRiskAssessment(level: .modify, reasons: ["变更域名 SSL/TLS 加密模式"])
    }

    func execute(_ arguments: AssistantToolArguments, context: AssistantToolContext) async throws -> AssistantToolOutput {
        let json = arguments.decodedJSONValue()
        let domain = json["domain"]?.string ?? ""
        let modeRaw = (json["mode"]?.string ?? "").lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard let mode = SSLMode(rawValue: modeRaw) else {
            return AssistantToolOutput(text: "不支持的 SSL 模式“\(modeRaw)”，请使用 off、flexible、full 或 strict。", isError: true)
        }
        let zone: Zone
        switch try await ZoneLookup.resolve(domain, apiClient: apiClient) {
        case .found(let found): zone = found
        case .notFound(let msg): return AssistantToolOutput(text: msg, isError: true)
        }
        let action: CloudflarePendingAction = .updateSSLMode(zoneId: zone.id, zoneName: zone.name, mode: mode)
        let approved = await requestCloudflareApproval(
            tool: self,
            action: action,
            targets: [zone.name],
            risk: riskAssessment(for: arguments),
            context: context,
            trustStore: trustStore
        )
        guard approved else {
            throw AssistantToolError.denied
        }
        let summary = try await CloudflareActionExecutor.execute(action, apiClient: apiClient)
        return AssistantToolOutput(text: summary, targets: [zone.name])
    }
}

final class CFToggleDevelopmentModeTool: AssistantTool, @unchecked Sendable {
    let functionName = "toggle_development_mode"
    let displayName = String(localized: "assistant.toolTitle.devMode", defaultValue: "切换开发模式")
    let activeStatusText = String(localized: "assistant.tool.devMode", defaultValue: "等待审批并切换开发模式…")
    let systemImage = "wrench.and.screwdriver.fill"
    let groupID = CloudflareAssistantToolGroup.write
    let access: AssistantToolAccess = .approvalGated
    let argumentOrder = ["reason", "domain", "enabled"]

    let schema = LLMToolSchema(
        name: "toggle_development_mode",
        description: "开启或关闭域名开发模式（绕过缓存 3 小时）。调用后会弹出内联审批卡片，待用户批准后立即执行。",
        inputSchema: [
            "type": "object",
            "properties": [
                "domain": ["type": "string", "description": "账户下的真实域名（未知时先调用 list_zones 获取）"],
                "enabled": ["type": "boolean", "description": "true 开启开发模式，false 关闭开发模式"],
            ],
            "required": ["domain", "enabled"],
        ]
    )

    private let apiClient: CloudflareAPIClient
    private let trustStore: CloudflareApprovalTrustStore

    init(apiClient: CloudflareAPIClient, trustStore: CloudflareApprovalTrustStore) {
        self.apiClient = apiClient
        self.trustStore = trustStore
    }

    func targets(from arguments: AssistantToolArguments) -> [String] {
        arguments.decodedJSONValue()["domain"]?.string.map { [$0] } ?? []
    }

    func riskAssessment(for arguments: AssistantToolArguments) -> AssistantRiskAssessment {
        let enabled = arguments.decodedJSONValue()["enabled"]?.bool ?? true
        return AssistantRiskAssessment(
            level: .modify,
            reasons: [enabled ? "开启开发模式将绕过边缘缓存 3 小时" : "关闭开发模式并恢复边缘缓存"]
        )
    }

    func execute(_ arguments: AssistantToolArguments, context: AssistantToolContext) async throws -> AssistantToolOutput {
        let json = arguments.decodedJSONValue()
        let domain = json["domain"]?.string ?? ""
        guard let enabled = json["enabled"]?.bool else {
            return AssistantToolOutput(text: "请指定 enabled（true 或 false）。", isError: true)
        }
        let zone: Zone
        switch try await ZoneLookup.resolve(domain, apiClient: apiClient) {
        case .found(let found): zone = found
        case .notFound(let msg): return AssistantToolOutput(text: msg, isError: true)
        }
        let action: CloudflarePendingAction = .setDevelopmentMode(zoneId: zone.id, zoneName: zone.name, enabled: enabled)
        let approved = await requestCloudflareApproval(
            tool: self,
            action: action,
            targets: [zone.name],
            risk: riskAssessment(for: arguments),
            context: context,
            trustStore: trustStore
        )
        guard approved else {
            throw AssistantToolError.denied
        }
        let summary = try await CloudflareActionExecutor.execute(action, apiClient: apiClient)
        return AssistantToolOutput(text: summary, targets: [zone.name])
    }
}

// MARK: - On-Device FoundationModels Tools (macOS 26+ / iOS 26+)

#if canImport(FoundationModels)

@available(iOS 26.0, macOS 26.0, *)
struct OnDeviceListZonesTool: FoundationModels.Tool {
    let description = "列出账户下全部 Cloudflare 域名(zone),返回名称、状态、是否暂停。用户问“有哪些域名”时用它。"

    @Generable
    struct Arguments: Sendable {
        @Guide(description: "可选的域名过滤关键字。要列出全部域名时填空字符串")
        var nameContains: String
    }

    private let apiClient: CloudflareAPIClient

    init(apiClient: CloudflareAPIClient) {
        self.apiClient = apiClient
    }

    func call(arguments: Arguments) async throws -> String {
        let response: APIResponse<[Zone]> = try await apiClient.request(.listZones(page: 1, perPage: 50))
        let keywords = CompactOutput.keywords(arguments.nameContains)
        let matched = response.result.filter { zone in
            let name = zone.name.lowercased()
            return keywords.contains { $0.contains(name) || name.contains($0) }
        }
        let zones = matched.isEmpty ? response.result : matched
        guard !zones.isEmpty else { return "账户下没有域名。" }
        let lines = zones.map { zone in
            "\(zone.name) | \(zone.status.rawValue)\(zone.paused ? " | paused" : "")"
        }
        return CompactOutput.rows(lines, total: matched.isEmpty ? (response.resultInfo?.totalCount ?? zones.count) : nil)
    }
}

@available(iOS 26.0, macOS 26.0, *)
struct OnDeviceListDNSRecordsTool: FoundationModels.Tool {
    let description = "列出某个域名的 DNS 记录,返回名称、类型、是否开启代理、内容。type 与 nameContains 留空返回全部。"

    @Generable
    struct Arguments: Sendable {
        @Guide(description: "账户下的真实域名或其子域名(未知时先调 listZones 获取)")
        var domain: String
        @Guide(description: "DNS 记录类型过滤,如 A、AAAA、CNAME、TXT、MX。留空字符串表示全部类型")
        var type: String
        @Guide(description: "记录名称关键字过滤,多个用逗号分隔。留空字符串表示不过滤")
        var nameContains: String
    }

    private let apiClient: CloudflareAPIClient

    init(apiClient: CloudflareAPIClient) {
        self.apiClient = apiClient
    }

    func call(arguments: Arguments) async throws -> String {
        let zone: Zone
        switch try await ZoneLookup.resolve(arguments.domain, apiClient: apiClient) {
        case .found(let found): zone = found
        case .notFound(let message): return message
        }
        let trimmedType = arguments.type.trimmingCharacters(in: .whitespacesAndNewlines)
        let type = trimmedType.isEmpty ? nil : DNSRecordType(rawValue: trimmedType)
        let response: APIResponse<[DNSRecord]> = try await apiClient.request(
            .listDNSRecords(zoneId: zone.id, page: 1, perPage: 100, type: type)
        )
        let keywords = CompactOutput.keywords(arguments.nameContains)
        let records = keywords.isEmpty
            ? response.result
            : response.result.filter { record in
                let name = record.name.lowercased()
                return keywords.contains { name.contains($0) }
            }
        guard !records.isEmpty else { return "\(zone.name) 下没有匹配的 DNS 记录。" }
        let lines = records.map { record in
            "\(record.name) | \(record.type.rawValue) | proxied=\(record.proxied ? "on" : "off") | \(CompactOutput.field(record.content))"
        }
        return CompactOutput.rows(lines, total: keywords.isEmpty ? (response.resultInfo?.totalCount ?? records.count) : nil)
    }
}

@available(iOS 26.0, macOS 26.0, *)
struct OnDeviceGetZoneDetailTool: FoundationModels.Tool {
    let description = "查询单个域名的详细信息:状态、是否暂停、开发模式剩余时间、名称服务器、账号。"

    @Generable
    struct Arguments: Sendable {
        @Guide(description: "账户下的真实域名(未知时先调 listZones 获取)")
        var domain: String
    }

    private let apiClient: CloudflareAPIClient

    init(apiClient: CloudflareAPIClient) {
        self.apiClient = apiClient
    }

    func call(arguments: Arguments) async throws -> String {
        let zone: Zone
        switch try await ZoneLookup.resolve(arguments.domain, apiClient: apiClient) {
        case .found(let found): zone = found
        case .notFound(let message): return message
        }
        var lines = [
            "\(zone.name) | status=\(zone.status.rawValue) | paused=\(zone.paused) | type=\(zone.type) | account=\(zone.account.name)"
        ]
        if zone.developmentMode > 0 {
            lines.append("development_mode 剩余 \(zone.developmentMode / 3600) 小时")
        }
        if !zone.nameServers.isEmpty {
            lines.append("name_servers: " + zone.nameServers.joined(separator: ", "))
        }
        return CompactOutput.cap(lines.joined(separator: "\n"))
    }
}

@available(iOS 26.0, macOS 26.0, *)
struct OnDeviceGetZoneAnalyticsTool: FoundationModels.Tool {
    let description = "查询单个域名或全部活跃域名最近 1、7 或 30 天的流量、缓存命中率与威胁汇总。domain 填空字符串可一次汇总全部活跃域名。"

    @Generable
    struct Arguments: Sendable {
        @Guide(description: "账户下的真实域名;要查询账户下全部活跃域名汇总时填空字符串")
        var domain: String
        @Guide(description: "统计天数,只允许 1、7 或 30")
        var days: Int
    }

    private let apiClient: CloudflareAPIClient

    init(apiClient: CloudflareAPIClient) {
        self.apiClient = apiClient
    }

    func call(arguments: Arguments) async throws -> String {
        let allowed = [1, 7, 30]
        let days = allowed.min { abs($0 - arguments.days) < abs($1 - arguments.days) } ?? 7
        let trimmedDomain = arguments.domain.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmedDomain.isEmpty {
            let zones = try await ZoneLookup.zones(apiClient: apiClient)
            guard !zones.isEmpty else { return "账户下没有域名。" }
            let activeZones = zones.filter { $0.status == .active && !$0.paused }
            let targets = Array((activeZones.isEmpty ? zones : activeZones).prefix(10))
            let client = apiClient

            var rows: [(requests: Double, text: String)] = []
            await withTaskGroup(of: (Double, String).self) { group in
                for zone in targets {
                    group.addTask {
                        do {
                            let repo = await MainActor.run { AnalyticsRepository(apiClient: client, zoneId: zone.id) }
                            let summary = try await repo.fetchSummary(rangeDays: days)
                            let bw = ByteCountFormatter.string(fromByteCount: Int64(summary.bandwidth), countStyle: .binary)
                            let cacheRate = summary.cacheHitRate.map { String(format: "%.1f%%", $0 * 100) } ?? "-"
                            let line = "\(zone.name) | req \(CompactOutput.number(summary.requests)) | cache \(cacheRate) | bw \(bw) | threats \(CompactOutput.number(summary.threats))"
                            return (summary.requests, line)
                        } catch {
                            return (-1, "\(zone.name) | 查询失败")
                        }
                    }
                }
                for await row in group { rows.append(row) }
            }
            rows.sort { $0.requests > $1.requests }
            var output = ["账户近 \(days) 天流量与缓存汇总(共 \(zones.count) 个域名,已查 \(targets.count) 个):"]
            output.append(contentsOf: rows.map(\.text))
            return CompactOutput.cap(output.joined(separator: "\n"))
        }

        let zone: Zone
        switch try await ZoneLookup.resolve(trimmedDomain, apiClient: apiClient) {
        case .found(let found): zone = found
        case .notFound(let message): return message
        }
        let repository = await MainActor.run { AnalyticsRepository(apiClient: apiClient, zoneId: zone.id) }
        let summary = try await repository.fetchSummary(rangeDays: days)
        let bandwidth = ByteCountFormatter.string(fromByteCount: Int64(summary.bandwidth), countStyle: .binary)
        let cacheRate = summary.cacheHitRate.map { String(format: "%.1f%%", $0 * 100) } ?? "-"
        return CompactOutput.cap(
            "\(zone.name) 近 \(days) 天:requests \(CompactOutput.number(summary.requests)) | cacheHit \(cacheRate) | pageViews \(CompactOutput.number(summary.pageViews)) | visitors \(CompactOutput.number(summary.visitors)) | bandwidth \(bandwidth) | threats \(CompactOutput.number(summary.threats))"
        )
    }
}

@available(iOS 26.0, macOS 26.0, *)
struct OnDeviceGetSSLSettingsTool: FoundationModels.Tool {
    let description = "查询单个域名的 SSL/TLS 加密模式与边缘证书状态。"

    @Generable
    struct Arguments: Sendable {
        @Guide(description: "账户下的真实域名")
        var domain: String
    }

    private let apiClient: CloudflareAPIClient

    init(apiClient: CloudflareAPIClient) {
        self.apiClient = apiClient
    }

    func call(arguments: Arguments) async throws -> String {
        let zone: Zone
        switch try await ZoneLookup.resolve(arguments.domain, apiClient: apiClient) {
        case .found(let found): zone = found
        case .notFound(let message): return message
        }
        let sslResp: APIResponse<SSLSettingResult> = try await apiClient.request(.getSSLSetting(zoneId: zone.id))
        var lines = ["\(zone.name) | SSL=\(sslResp.result.value.displayName) (\(sslResp.result.value.rawValue))"]
        if let certsResp: APIResponse<[CertificatePack]> = try? await apiClient.request(.listCertificatePacks(zoneId: zone.id)) {
            for cert in certsResp.result.prefix(6) {
                lines.append("cert: [\(cert.statusDisplayName)] \(cert.type) hosts=\(cert.hosts.prefix(3).joined(separator: ","))")
            }
        }
        return CompactOutput.cap(lines.joined(separator: "\n"))
    }
}

#endif
