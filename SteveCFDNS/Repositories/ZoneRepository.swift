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
    let cacheScopeKey: String?

    init(
        apiClient: CloudflareAPIClient,
        cacheManager: CacheManager,
        cacheScopeKey: String? = nil
    ) {
        self.apiClient = apiClient
        self.cacheManager = cacheManager
        self.cacheScopeKey = cacheScopeKey
    }

    func fetchZones(page: Int = 1) async {
        if page == 1,
           let cached = cacheManager.loadZones(scope: cacheScopeKey),
           !cached.isEmpty {
            zones = cached
            currentPage = 1
            totalPages = 1
            return
        }

        isLoading = true
        error = nil

        do {
            let response: APIResponse<[Zone]> = try await apiClient.request(
                .listZones(page: page, perPage: 50)
            )
            if page == 1 {
                zones = response.result
                WidgetDataSync.updateZoneSnapshot(from: zones)
            } else {
                zones.append(contentsOf: response.result)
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
        await fetchZones(page: 1)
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
}

// MARK: - Purge Cache Result

nonisolated struct PurgeCacheResult: Decodable, Sendable {
    let id: String
}
