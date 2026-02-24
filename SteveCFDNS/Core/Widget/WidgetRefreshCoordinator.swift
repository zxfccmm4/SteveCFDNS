import Foundation

nonisolated struct WidgetRefreshAccount: Sendable {
    let id: String
    let label: String
    let token: String
}

actor WidgetRefreshCoordinator {
    static let shared = WidgetRefreshCoordinator()
    private static let supportedRanges = [1, 7, 30]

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

        for account in accounts {
            if !force,
               !(await WidgetDataSync.shouldRefresh(accountId: account.id, minInterval: minRefreshInterval)) {
                continue
            }

            do {
                let zones = try await zoneLoader(account)
                await WidgetDataSync.syncZoneCatalog(accountId: account.id, accountLabel: account.label, zones: zones)
                await WidgetDataSync.syncZoneStatus(accountId: account.id, zones: zones)

                let targetZoneIDs = Set(zones.map(\.id))

                for zone in zones where targetZoneIDs.contains(zone.id) {
                    for rangeDays in Self.supportedRanges {
                        do {
                            let summary = try await trafficLoader(account, zone.id, rangeDays)
                            await WidgetDataSync.syncTraffic(zoneId: zone.id, rangeDays: rangeDays, summary: summary)
                        } catch {
                            Task {
                                await AppLogger.shared.error(
                                    "widget",
                                    "traffic refresh failed",
                                    details: "account=\(account.id), zone=\(zone.id), range=\(rangeDays)d, error=\(error.localizedDescription)"
                                )
                            }
                        }
                    }
                }

                await WidgetDataSync.touchRefreshTimestamp(accountId: account.id)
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
