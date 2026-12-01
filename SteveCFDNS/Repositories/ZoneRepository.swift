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
    private(set) var isShowingStaleCache = false

    private let apiClient: CloudflareAPIClient
    private let cacheManager: CacheManager
    private(set) var cacheScopeKey: String?
    private(set) var allowedZoneIds: [String]?

    private var domainLifecycleAPIKey: String? {
        if let url = Bundle.main.url(forResource: "Secrets", withExtension: "plist"),
           let values = NSDictionary(contentsOf: url),
           let key = values["DomainLifecycleAPIKey"] as? String {
            let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty, !trimmed.hasPrefix("$(") {
                return trimmed
            }
        }
        return nil
    }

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
            isShowingStaleCache = false
            if page == 1 {
                cacheManager.saveZones(zones, scope: cacheScopeKey)
            }
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            if page == 1,
               let stale = cacheManager.loadZones(scope: cacheScopeKey, allowExpired: true),
               !stale.isEmpty {
                zones = stale
                currentPage = 1
                totalPages = 1
                self.error = nil
                isShowingStaleCache = true
                syncWidgetZoneData()
            } else {
                self.error = error
                isShowingStaleCache = false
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
        isShowingStaleCache = false
        error = nil
    }

    func getZoneDetail(zoneId: String) async throws -> Zone {
        let response: APIResponse<Zone> = try await apiClient.request(.getZone(zoneId: zoneId))
        return response.result
    }

    func getRegistrarDomain(accountId: String, domainName: String) async throws -> RegistrarDomain {
        let response: APIResponse<RegistrarDomain> = try await apiClient.request(
            .getRegistrarDomain(accountId: accountId, domainName: domainName)
        )
        return response.result
    }

    func listRegistrarDomains(accountId: String) async throws -> [RegistrarDomain] {
        let response: APIResponse<[RegistrarDomain]> = try await apiClient.request(
            .listRegistrarDomains(accountId: accountId, page: 1, perPage: 500)
        )
        return response.result
    }

    func getWhoisRecord(accountId: String, domainName: String) async throws -> WhoisRecord {
        let response: APIResponse<WhoisRecord> = try await apiClient.request(
            .getWhoisRecord(accountId: accountId, domainName: domainName)
        )
        return response.result
    }

    func getDomainLifecycle(domainName: String) async throws -> DomainLifecycleQueryResult {
        let normalizedDomain = domainName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalizedDomain.isEmpty else {
            throw APIError.invalidURL
        }

        let matchedAccountId = zones.first {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == normalizedDomain
        }?.account.id ?? zones.first?.account.id
        let apiKey = domainLifecycleAPIKey

        // 1. Race direct client-side RDAP against custom lifecycle Worker so RDAP-blocked Worker TLDs (e.g. .xyz)
        //    resolve immediately from the client, while non-RDAP WHOIS TLDs (e.g. .cn, .io) resolve via Worker.
        var lastError: Error?

        if let racedResult = await Self.raceLifecycleSources(
            domainName: normalizedDomain,
            apiKey: apiKey
        ) {
            return racedResult
        }

        // 2. Fallback to Cloudflare Registrar API / Cloudflare Intel WHOIS API if an account ID is available.
        if let accountId = matchedAccountId {
            if let registrar = try? await getRegistrarDomain(accountId: accountId, domainName: normalizedDomain),
               registrar.expiresAt != nil {
                return DomainLifecycleQueryResult(
                    domain: normalizedDomain,
                    registeredAt: registrar.createdAt,
                    expiresAt: registrar.expiresAt
                )
            }

            if let whois = try? await getWhoisRecord(accountId: accountId, domainName: normalizedDomain),
               whois.parsedExpiresAt != nil {
                return DomainLifecycleQueryResult(
                    domain: normalizedDomain,
                    registeredAt: whois.parsedCreatedAt,
                    expiresAt: whois.parsedExpiresAt
                )
            }
        }

        // 3. Final direct attempt via Worker to surface a specific error message if all sources failed.
        do {
            return try await Self.fetchWorkerDomainLifecycle(domainName: normalizedDomain, apiKey: apiKey)
        } catch {
            lastError = error
        }

        throw lastError ?? APIError.networkError(L10n.zoneLifecycleUnavailableError)
    }

    private nonisolated static func raceLifecycleSources(
        domainName: String,
        apiKey: String?
    ) async -> DomainLifecycleQueryResult? {
        await withTaskGroup(of: DomainLifecycleQueryResult?.self, returning: DomainLifecycleQueryResult?.self) { group in
            group.addTask {
                try? await fetchDirectRDAP(domainName: domainName)
            }
            group.addTask {
                try? await fetchWorkerDomainLifecycle(domainName: domainName, apiKey: apiKey)
            }

            var partialResult: DomainLifecycleQueryResult?
            for await candidate in group {
                guard let candidate else { continue }
                if candidate.expiresAt != nil {
                    group.cancelAll()
                    return candidate
                }
                if partialResult == nil {
                    partialResult = candidate
                }
            }
            return partialResult
        }
    }

    private nonisolated static func fetchDirectRDAP(domainName: String) async throws -> DomainLifecycleQueryResult {
        let urls = rdapCandidateURLs(for: domainName)
        var lastError: Error = APIError.invalidResponse

        for url in urls {
            do {
                var request = URLRequest(url: url)
                request.timeoutInterval = 8
                request.setValue("application/rdap+json, application/json", forHTTPHeaderField: "Accept")
                request.setValue("SteveCFDNS/1.0 (Apple; RDAP Client)", forHTTPHeaderField: "User-Agent")

                let (data, response) = try await URLSession.shared.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse,
                      (200...299).contains(httpResponse.statusCode) else {
                    continue
                }
                if let rdap = try? JSONDecoder().decode(RDAPDomainResponse.self, from: data),
                   let result = rdap.toLifecycleResult(fallbackDomain: domainName),
                   result.expiresAt != nil {
                    return result
                }
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    private nonisolated static func rdapCandidateURLs(for domainName: String) -> [URL] {
        let tld = domainName.split(separator: ".").last.map(String.init)?.lowercased() ?? ""
        var urls: [URL] = []

        let authoritativeBase: String? = switch tld {
        case "com", "net":
            "https://rdap.verisign.com/\(tld)/v1/domain/"
        case "cc", "tv":
            "https://tld-rdap.verisign.com/\(tld)/v1/domain/"
        case "org":
            "https://rdap.publicinterestregistry.org/rdap/domain/"
        case "xyz", "lol", "top", "site", "online", "tech", "store", "fun", "icu", " monster", "quest", "cfd", "sbs", "cyou", "bond":
            "https://rdap.centralnic.com/\(tld)/domain/"
        case "app", "dev", "page", "new", "day", "foo", "zip", "mov", "nexus", "dad", "phd", "prof", "esq":
            "https://pubapi.registry.google/rdap/domain/"
        case "info", "biz", "me", "pro", "mobi", "asia", "xxx", "IO", "io", "ai", "sh", "ac":
            "https://rdap.identitydigital.services/rdap/domain/"
        case "cloud", "club":
            "https://rdap.registry.cloud/rdap/domain/"
        case "uk":
            "https://rdap.nominet.uk/uk/domain/"
        case "nl":
            "https://rdap.sidn.nl/domain/"
        case "ca":
            "https://rdap.ca.fury.ca/rdap/domain/"
        default:
            nil
        }

        if let authoritativeBase,
           let encoded = domainName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
           let url = URL(string: authoritativeBase + encoded) {
            urls.append(url)
        }

        if let encoded = domainName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
           let fallbackURL = URL(string: "https://rdap.org/domain/" + encoded) {
            urls.append(fallbackURL)
        }

        return urls
    }

    private nonisolated static func fetchWorkerDomainLifecycle(
        domainName: String,
        apiKey: String?
    ) async throws -> DomainLifecycleQueryResult {
        guard let apiKey else {
            throw APIError.missingConfiguration("DomainLifecycleAPIKey")
        }

        var components = URLComponents(string: "https://stevecfdns.8437351.xyz/query")
        components?.queryItems = [URLQueryItem(name: "q", value: domainName)]

        guard let url = components?.url else {
            throw APIError.invalidURL
        }

        do {
            var request = URLRequest(url: url)
            request.timeoutInterval = 10
            request.setValue(apiKey, forHTTPHeaderField: "X-API-Key")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }
            guard (200...299).contains(httpResponse.statusCode) else {
                let code = httpResponse.statusCode
                let detail = (try? JSONDecoder().decode([String: String].self, from: data))?["error"]
                let message = detail ?? L10n.apiErrorServer(code)
                throw APIError.serverError(
                    statusCode: code,
                    errors: [APIErrorDetail(code: code, message: message)]
                )
            }

            do {
                return try JSONDecoder().decode(DomainLifecycleQueryResult.self, from: data)
            } catch {
                throw APIError.decodingFailed(error.localizedDescription)
            }
        } catch let apiError as APIError {
            throw apiError
        } catch {
            throw APIError.networkError(error.localizedDescription)
        }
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

    func purgeCacheSelective(zoneId: String, body: PurgeCacheSelectiveBody) async throws {
        let _: APIResponse<PurgeCacheResult> = try await apiClient.request(.purgeCacheSelective(zoneId: zoneId, body: body))
        Task { await AppLogger.shared.info("zones", "purge cache selective", details: zoneId) }
    }

    func deleteZone(zoneId: String) async throws {
        let _: APIResponseOptional<EmptyResult> = try await apiClient.requestOptional(.deleteZone(zoneId: zoneId))
        Task { await AppLogger.shared.warning("zones", "zone deleted", details: zoneId) }
        zones.removeAll { $0.id == zoneId }
        cacheManager.saveZones(zones, scope: cacheScopeKey)
        syncWidgetZoneData()
    }

    func setZonePaused(zoneId: String, paused: Bool) async throws -> Zone {
        let response: APIResponse<Zone> = try await apiClient.request(.patchZone(zoneId: zoneId, paused: paused))
        if let index = zones.firstIndex(where: { $0.id == zoneId }) {
            zones[index] = response.result
            cacheManager.saveZones(zones, scope: cacheScopeKey)
            syncWidgetZoneData()
        }
        Task { await AppLogger.shared.info("zones", "zone paused=\(paused)", details: zoneId) }
        return response.result
    }

    func triggerActivationCheck(zoneId: String) async throws {
        let _: APIResponse<ZoneActivationCheckResult> = try await apiClient.request(.activationCheckZone(zoneId: zoneId))
        Task { await AppLogger.shared.info("zones", "activation check triggered", details: zoneId) }
    }

    func getDevelopmentMode(zoneId: String) async throws -> ZoneStringSettingResult {
        let response: APIResponse<ZoneStringSettingResult> = try await apiClient.request(.getDevelopmentMode(zoneId: zoneId))
        return response.result
    }

    func setDevelopmentMode(zoneId: String, enabled: Bool) async throws -> ZoneStringSettingResult {
        let response: APIResponse<ZoneStringSettingResult> = try await apiClient.request(.updateDevelopmentMode(zoneId: zoneId, enabled: enabled))
        Task { await AppLogger.shared.info("zones", "development mode=\(enabled)", details: zoneId) }
        return response.result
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
        WidgetDataSync.reloadAllTimelines()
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
