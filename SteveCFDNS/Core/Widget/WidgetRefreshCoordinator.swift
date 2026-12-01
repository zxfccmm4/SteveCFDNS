import Foundation

nonisolated struct WidgetRefreshAccount: Sendable {
    let id: String
    let label: String
    let token: String
}

actor WidgetRefreshCoordinator {
    static let shared = WidgetRefreshCoordinator()

    private let minRefreshInterval: TimeInterval
    private let zoneLoader: @Sendable (WidgetRefreshAccount) async throws -> [Zone]
    private let trafficLoader: @Sendable (WidgetRefreshAccount, String, Int) async throws -> ZoneAnalyticsSummary
    private var isRefreshing = false

    init(
        minRefreshInterval: TimeInterval = 30 * 60,
        zoneLoader: @escaping @Sendable (WidgetRefreshAccount) async throws -> [Zone] = WidgetRefreshCoordinator.liveZoneLoader,
        trafficLoader: @escaping @Sendable (WidgetRefreshAccount, String, Int) async throws -> ZoneAnalyticsSummary = WidgetRefreshCoordinator.liveTrafficLoader
    ) {
        self.minRefreshInterval = minRefreshInterval
        self.zoneLoader = zoneLoader
        self.trafficLoader = trafficLoader
    }

    func refreshAllAccountsIfNeeded(accounts: [WidgetRefreshAccount], force: Bool = false) async {
        guard !isRefreshing else { return }
        guard !accounts.isEmpty else { return }

        isRefreshing = true
        defer { isRefreshing = false }

        let targets = Array(Set(await WidgetDataSync.loadConfiguredTargets()))

        for account in accounts {
            if !force,
               !(await WidgetDataSync.shouldRefresh(accountId: account.id, minInterval: minRefreshInterval)) {
                continue
            }

            do {
                let zones = try await zoneLoader(account)
                await WidgetDataSync.syncZoneCatalog(accountId: account.id, accountLabel: account.label, zones: zones)
                await WidgetDataSync.syncZoneStatus(accountId: account.id, zones: zones)

                let zonesByID = Dictionary(uniqueKeysWithValues: zones.map { ($0.id, $0) })
                var trafficFailed = false

                for target in targets {
                    guard zonesByID[target.zoneId] != nil else { continue }
                    do {
                        let summary = try await trafficLoader(account, target.zoneId, target.rangeDays)
                        await WidgetDataSync.syncTraffic(
                            zoneId: target.zoneId,
                            rangeDays: target.rangeDays,
                            summary: summary
                        )
                    } catch {
                        trafficFailed = true
                        Task {
                            await AppLogger.shared.error(
                                "widget",
                                "traffic refresh failed",
                                details: "account=\(account.id), zone=\(target.zoneId), range=\(target.rangeDays)d, error=\(error.localizedDescription)"
                            )
                        }
                    }
                }

                if !trafficFailed {
                    await WidgetDataSync.touchRefreshTimestamp(accountId: account.id)
                }
                await WidgetDataSync.reloadAllTimelines()
            } catch {
                Task {
                    await AppLogger.shared.error(
                        "widget",
                        "zone refresh failed",
                        details: "account=\(account.id), error=\(error.localizedDescription)"
                    )
                }
            }
        }
    }

    private static func liveZoneLoader(account: WidgetRefreshAccount) async throws -> [Zone] {
        let client = CloudflareAPIClient()
        await client.setToken(account.token)
        return try await fetchAllZones(client: client)
    }

    private static func liveTrafficLoader(
        account: WidgetRefreshAccount,
        zoneId: String,
        rangeDays: Int
    ) async throws -> ZoneAnalyticsSummary {
        let client = CloudflareAPIClient()
        await client.setToken(account.token)
        return try await AnalyticsRepository(apiClient: client, zoneId: zoneId).fetchSummary(rangeDays: rangeDays)
    }

    private static func fetchAllZones(client: CloudflareAPIClient) async throws -> [Zone] {
        var page = 1
        var totalPages = 1
        var allZones: [Zone] = []

        repeat {
            let response: APIResponse<[Zone]> = try await client.request(.listZones(page: page, perPage: 50))
            allZones.append(contentsOf: response.result)
            totalPages = max(response.resultInfo?.totalPages ?? page, page)
            page += 1
        } while page <= totalPages

        var seenIDs = Set<String>()
        return allZones.filter { seenIDs.insert($0.id).inserted }
    }
}
