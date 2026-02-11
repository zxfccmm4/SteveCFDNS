import Foundation

nonisolated enum TokenCapabilityStatus: String, Sendable {
    case granted
    case denied
    case skipped
    case failed
}

nonisolated struct TokenCapabilityResult: Identifiable, Sendable {
    let id: String
    let title: String
    let status: TokenCapabilityStatus
    let detail: String
    let suggestedPermission: String?
}

@MainActor
final class TokenPermissionRepository {

    private let apiClient: CloudflareAPIClient

    init(apiClient: CloudflareAPIClient) {
        self.apiClient = apiClient
    }

    func runChecks() async -> [TokenCapabilityResult] {
        var results: [TokenCapabilityResult] = []
        var firstZone: Zone?
        var accountId: String?

        do {
            let response: APIResponse<[Zone]> = try await apiClient.request(.listZones(page: 1, perPage: 1))
            firstZone = response.result.first
            accountId = firstZone?.account.id
            results.append(.init(
                id: "zones.read",
                title: "Zone 列表读取",
                status: .granted,
                detail: "可以读取 Zone 列表",
                suggestedPermission: "Zone - Zone - Read"
            ))
        } catch {
            results.append(mapError(
                id: "zones.read",
                title: "Zone 列表读取",
                error: error,
                suggestedPermission: "Zone - Zone - Read"
            ))
        }

        do {
            let response: APIResponse<[Account]> = try await apiClient.request(.listAccounts)
            if accountId == nil {
                accountId = response.result.first?.id
            }
            results.append(.init(
                id: "accounts.read",
                title: "Account 列表读取",
                status: .granted,
                detail: "可以读取账户列表",
                suggestedPermission: "Account - Account Settings - Read"
            ))
        } catch {
            results.append(mapError(
                id: "accounts.read",
                title: "Account 列表读取",
                error: error,
                suggestedPermission: "Account - Account Settings - Read"
            ))
        }

        guard let zone = firstZone else {
            results.append(contentsOf: skippedZoneScopedChecks())
            results.append(skippedWorkersCheck())
            return results
        }

        do {
            let _: APIResponse<[DNSRecord]> = try await apiClient.request(
                .listDNSRecords(zoneId: zone.id, page: 1, perPage: 1, type: nil)
            )
            results.append(.init(
                id: "dns.read",
                title: "DNS 记录读取",
                status: .granted,
                detail: "可以读取 DNS 记录",
                suggestedPermission: "Zone - DNS - Read"
            ))
        } catch {
            results.append(mapError(
                id: "dns.read",
                title: "DNS 记录读取",
                error: error,
                suggestedPermission: "Zone - DNS - Read"
            ))
        }

        do {
            let _: APIResponse<SSLSettingResult> = try await apiClient.request(.getSSLSetting(zoneId: zone.id))
            results.append(.init(
                id: "ssl.read",
                title: "SSL 设置读取",
                status: .granted,
                detail: "可以读取 SSL 设置",
                suggestedPermission: "Zone - SSL and Certificates - Read"
            ))
        } catch {
            results.append(mapError(
                id: "ssl.read",
                title: "SSL 设置读取",
                error: error,
                suggestedPermission: "Zone - SSL and Certificates - Read"
            ))
        }

        do {
            let _: APIResponse<[FirewallRule]> = try await apiClient.request(.listFirewallRules(zoneId: zone.id))
            results.append(.init(
                id: "firewall.read",
                title: "防火墙规则读取",
                status: .granted,
                detail: "可以读取防火墙规则",
                suggestedPermission: "Zone - Firewall Services - Read"
            ))
        } catch {
            results.append(mapError(
                id: "firewall.read",
                title: "防火墙规则读取",
                error: error,
                suggestedPermission: "Zone - Firewall Services - Read"
            ))
        }

        if let accountId {
            do {
                let _: APIResponse<[WorkerScript]> = try await apiClient.request(.listWorkers(accountId: accountId))
                results.append(.init(
                    id: "workers.read",
                    title: "Workers 脚本读取",
                    status: .granted,
                    detail: "可以读取 Workers 脚本",
                    suggestedPermission: "Account - Workers Scripts - Read"
                ))
            } catch {
                results.append(mapError(
                    id: "workers.read",
                    title: "Workers 脚本读取",
                    error: error,
                    suggestedPermission: "Account - Workers Scripts - Read"
                ))
            }
        } else {
            results.append(skippedWorkersCheck())
        }

        do {
            let summary = try await AnalyticsRepository(apiClient: apiClient, zoneId: zone.id).fetchSummary(rangeDays: 1)
            let value = Int(summary.requests)
            results.append(.init(
                id: "analytics.read",
                title: "Analytics 读取",
                status: .granted,
                detail: "可以读取流量数据（24h 请求: \(value)）",
                suggestedPermission: "Zone - Zone Analytics - Read"
            ))
        } catch {
            results.append(mapError(
                id: "analytics.read",
                title: "Analytics 读取",
                error: error,
                suggestedPermission: "Zone - Zone Analytics - Read"
            ))
        }

        return results
    }

    private func skippedZoneScopedChecks() -> [TokenCapabilityResult] {
        [
            .init(id: "dns.read", title: "DNS 记录读取", status: .skipped, detail: "当前账户下没有可用 Zone，无法检测该能力", suggestedPermission: "Zone - DNS - Read"),
            .init(id: "ssl.read", title: "SSL 设置读取", status: .skipped, detail: "当前账户下没有可用 Zone，无法检测该能力", suggestedPermission: "Zone - SSL and Certificates - Read"),
            .init(id: "firewall.read", title: "防火墙规则读取", status: .skipped, detail: "当前账户下没有可用 Zone，无法检测该能力", suggestedPermission: "Zone - Firewall Services - Read"),
            .init(id: "analytics.read", title: "Analytics 读取", status: .skipped, detail: "当前账户下没有可用 Zone，无法检测该能力", suggestedPermission: "Zone - Zone Analytics - Read"),
        ]
    }

    private func skippedWorkersCheck() -> TokenCapabilityResult {
        .init(
            id: "workers.read",
            title: "Workers 脚本读取",
            status: .skipped,
            detail: "未找到 Account ID，无法检测该能力",
            suggestedPermission: "Account - Workers Scripts - Read"
        )
    }

    private func mapError(
        id: String,
        title: String,
        error: Error,
        suggestedPermission: String
    ) -> TokenCapabilityResult {
        if let apiError = error as? APIError {
            switch apiError {
            case .forbidden:
                return .init(
                    id: id,
                    title: title,
                    status: .denied,
                    detail: "权限不足，请补充对应 API Token 权限",
                    suggestedPermission: suggestedPermission
                )
            case .unauthorized:
                return .init(
                    id: id,
                    title: title,
                    status: .failed,
                    detail: "Token 无效或已过期",
                    suggestedPermission: suggestedPermission
                )
            default:
                return .init(
                    id: id,
                    title: title,
                    status: .failed,
                    detail: apiError.localizedDescription,
                    suggestedPermission: suggestedPermission
                )
            }
        }

        return .init(
            id: id,
            title: title,
            status: .failed,
            detail: error.localizedDescription,
            suggestedPermission: suggestedPermission
        )
    }
}
