import Foundation

// MARK: - Zone Repository

@MainActor
@Observable
final class ZoneRepository {

    private(set) var zones: [Zone] = []
    private(set) var isLoading = false
    private(set) var currentPage = 1
    private(set) var totalPages = 1
    private(set) var error: Error?

    private let apiClient: CloudflareAPIClient
    private let cacheManager: CacheManager
    private(set) var cacheScopeKey: String?
    private(set) var allowedZoneIds: [String]?

    init(
        apiClient: CloudflareAPIClient,
        cacheManager: CacheManager,
        cacheScopeKey: String? = nil,
        allowedZoneIds: [String]? = nil
    ) {
        self.apiClient = apiClient
        self.cacheManager = cacheManager
        self.cacheScopeKey = cacheScopeKey
        self.allowedZoneIds = allowedZoneIds
    }

    func fetchZones(page: Int = 1, forceNetwork: Bool = false) async {
        if page == 1, !forceNetwork,
           let cached = cacheManager.loadZones(scope: cacheScopeKey),
           !cached.isEmpty {
            zones = cached
            currentPage = 1
            totalPages = 1
            syncWidgetZoneData()
            return
        }

        isLoading = true
        error = nil

        do {
            let response: APIResponse<[Zone]> = try await apiClient.request(
                .listZones(page: page, perPage: 50)
            )
            var fetchedZones = response.result
            // Filter zones by access scope
            if let allowed = allowedZoneIds, !allowed.isEmpty {
                // Fast path: use pre-resolved zone IDs from token introspection
                fetchedZones = fetchedZones.filter { allowed.contains($0.id) }
            } else if Self.shouldApplyDNSManageabilityFilter(allowedZoneIds: allowedZoneIds) {
                // Optional strict path: probe each zone's DNS endpoint to check actual access
                fetchedZones = await filterZonesByAccess(fetchedZones)
            }

            if page == 1 {
                zones = fetchedZones
                syncWidgetZoneData()
            } else {
                zones.append(contentsOf: fetchedZones)
            }
            currentPage = response.resultInfo?.page ?? page
            totalPages = response.resultInfo?.totalPages ?? 1
            if page == 1 {
                cacheManager.saveZones(zones, scope: cacheScopeKey)
            }
        } catch {
            if page == 1,
               let stale = cacheManager.loadZones(scope: cacheScopeKey, allowExpired: true),
               !stale.isEmpty {
                zones = stale
                currentPage = 1
                totalPages = 1
                self.error = nil
                syncWidgetZoneData()
            } else {
                self.error = error
                Task { await AppLogger.shared.error("zones", "fetch zones failed", details: error.localizedDescription) }
            }
        }

        isLoading = false
    }

    func refresh() async {
        currentPage = 1
        totalPages = 1
        await fetchZones(page: 1, forceNetwork: true)
    }

    func updateScope(_ newScope: String?, allowedZoneIds: [String]? = nil) {
        cacheScopeKey = newScope
        self.allowedZoneIds = allowedZoneIds
        zones = []
    }

    func loadNextPageIfNeeded(currentZone: Zone) async {
        guard let lastZone = zones.last,
              lastZone.id == currentZone.id,
              currentPage < totalPages,
              !isLoading else { return }
        await fetchZones(page: currentPage + 1)
    }

    func getZoneDetail(zoneId: String) async throws -> Zone {
        let response: APIResponse<Zone> = try await apiClient.request(.getZone(zoneId: zoneId))
        return response.result
    }

    func createZone(name: String, accountId: String) async throws {
        let body = ZoneCreateBody(
            name: name,
            account: ZoneCreateBody.AccountRef(id: accountId)
        )
        let _: APIResponse<Zone> = try await apiClient.request(.createZone(body: body))
        Task { await AppLogger.shared.info("zones", "zone created", details: name) }
        await refresh()
    }

    func fetchAccounts() async throws -> [Account] {
        let response: APIResponse<[Account]> = try await apiClient.request(.listAccounts)
        return response.result
    }

    func purgeCache(zoneId: String) async throws {
        let _: APIResponse<PurgeCacheResult> = try await apiClient.request(.purgeAllCache(zoneId: zoneId))
        Task { await AppLogger.shared.info("zones", "purge cache", details: zoneId) }
    }

    func purgeCacheByURLs(zoneId: String, urls: [String]) async throws {
        let _: APIResponse<PurgeCacheResult> = try await apiClient.request(.purgeCacheByURLs(zoneId: zoneId, urls: urls))
        Task { await AppLogger.shared.info("zones", "purge cache by URLs", details: "\(urls.count) URLs") }
    }

    /// Probe each zone with a DNS read to determine if the token has management access.
    /// Returns only zones where the DNS probe succeeds (HTTP 2xx).
    private nonisolated func filterZonesByAccess(_ zones: [Zone]) async -> [Zone] {
        guard !zones.isEmpty else { return [] }

        return await withTaskGroup(of: (String, Bool).self, returning: [Zone].self) { group in
            for zone in zones {
                group.addTask { [apiClient] in
                    do {
                        try await apiClient.requestProbe(
                            .listDNSRecords(zoneId: zone.id, page: 1, perPage: 1)
                        )
                        return (zone.id, true)
                    } catch {
                        return (zone.id, false)
                    }
                }
            }

            var accessibleIds = Set<String>()
            for await (zoneId, hasAccess) in group {
                if hasAccess {
                    accessibleIds.insert(zoneId)
                }
            }

            return zones.filter { accessibleIds.contains($0.id) }
        }
    }

    private func syncWidgetZoneData() {
        guard let accountId = cacheScopeKey ?? zones.first?.account.id else { return }
        let fallbackLabel = zones.first?.account.name ?? "Cloudflare"
        WidgetDataSync.syncZoneCatalog(accountId: accountId, accountLabel: fallbackLabel, zones: zones)
        WidgetDataSync.syncZoneStatus(accountId: accountId, zones: zones)
    }

    nonisolated static func shouldApplyDNSManageabilityFilter(allowedZoneIds: [String]?) -> Bool {
        guard allowedZoneIds == nil else { return false }
        return ZoneListPreferences.filterByDNSManageabilityEnabled
    }
}

// MARK: - Purge Cache Result

nonisolated struct PurgeCacheResult: Decodable, Sendable {
    let id: String
}
