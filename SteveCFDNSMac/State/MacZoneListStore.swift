import Foundation

nonisolated enum MacZoneSmartFilter: String, CaseIterable, Identifiable, Hashable, Sendable {
    case all
    case needsAttention
    case expiringSoon
    case paused

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all:
            return L10n.all
        case .needsAttention:
            return String(localized: "mac.filter.needsAttention", defaultValue: "需关注")
        case .expiringSoon:
            return String(localized: "mac.filter.expiringSoon", defaultValue: "将到期")
        case .paused:
            return L10n.zonePaused
        }
    }

    var systemImage: String {
        switch self {
        case .all: return "tray.full"
        case .needsAttention: return "exclamationmark.circle"
        case .expiringSoon: return "calendar.badge.exclamationmark"
        case .paused: return "pause.circle"
        }
    }
}

nonisolated enum MacZoneSortOrder: String, CaseIterable, Identifiable, Hashable, Sendable {
    case attentionFirst
    case nameAscending
    case expirationSoonest
    case modifiedNewest

    var id: String { rawValue }

    var title: String {
        switch self {
        case .attentionFirst:
            return String(localized: "mac.sort.attentionFirst", defaultValue: "优先关注")
        case .nameAscending:
            return String(localized: "mac.sort.nameAscending", defaultValue: "域名 A–Z")
        case .expirationSoonest:
            return String(localized: "mac.sort.expirationSoonest", defaultValue: "最早到期")
        case .modifiedNewest:
            return String(localized: "mac.sort.modifiedNewest", defaultValue: "最近更新")
        }
    }
}

nonisolated struct MacZoneFilterCounts: Equatable, Sendable {
    var all: Int = 0
    var needsAttention: Int = 0
    var expiringSoon: Int = 0
    var paused: Int = 0

    func count(for filter: MacZoneSmartFilter) -> Int {
        switch filter {
        case .all: return all
        case .needsAttention: return needsAttention
        case .expiringSoon: return expiringSoon
        case .paused: return paused
        }
    }
}

/// Shared cross-window store for Cloudflare zones, smart filter counts, sorting, and cached domain lifecycles.
@MainActor
@Observable
final class MacZoneListStore {

    private let cacheManager: CacheManager
    private let userDefaults: UserDefaults
    private var repository: ZoneRepository?
    private var hasLoadedOnce = false

    private(set) var zones: [Zone] = []
    private(set) var isLoading = false
    private(set) var error: Error?
    private(set) var isShowingStaleCache = false
    private(set) var canLoadMore = false
    private(set) var lastRefreshedAt: Date?
    private(set) var cloudflareAccounts: [Account] = []
    private(set) var isLoadingAccounts = false

    /// In-memory lifecycle cache keyed by canonical lowercase domain name (avoids UserDefaults JSON decoding in SwiftUI body).
    private(set) var domainExpiresByCanonicalName: [String: Date] = [:]
    private(set) var domainRegisteredByCanonicalName: [String: Date] = [:]
    private(set) var counts = MacZoneFilterCounts()

    var sortOrder: MacZoneSortOrder {
        didSet {
            userDefaults.set(sortOrder.rawValue, forKey: MacPreferencesKey.zoneSortOrder)
        }
    }

    init(
        cacheManager: CacheManager? = nil,
        userDefaults: UserDefaults = .standard
    ) {
        self.cacheManager = cacheManager ?? CacheManager.shared
        self.userDefaults = userDefaults
        if let raw = userDefaults.string(forKey: MacPreferencesKey.zoneSortOrder),
           let saved = MacZoneSortOrder(rawValue: raw) {
            self.sortOrder = saved
        } else {
            self.sortOrder = .attentionFirst
        }
        reloadLifecycleSnapshot()
    }

    var zoneRepository: ZoneRepository? { repository }

    func configure(
        apiClient: CloudflareAPIClient,
        accountId: String?,
        allowedZoneIds: [String]?
    ) {
        if let existing = repository {
            existing.updateScope(accountId, allowedZoneIds: allowedZoneIds)
        } else {
            repository = ZoneRepository(
                apiClient: apiClient,
                cacheManager: cacheManager,
                cacheScopeKey: accountId,
                allowedZoneIds: allowedZoneIds
            )
        }
        hasLoadedOnce = false
        zones = []
        cloudflareAccounts = []
        error = nil
        isShowingStaleCache = false
        canLoadMore = false
        recomputeCounts()
    }

    func reset() {
        repository = nil
        hasLoadedOnce = false
        zones = []
        cloudflareAccounts = []
        isLoading = false
        error = nil
        isShowingStaleCache = false
        canLoadMore = false
        lastRefreshedAt = nil
        recomputeCounts()
    }

    /// Test & optimistic-update hook to inject or replace zones cleanly.
    func applyZones(_ newZones: [Zone], now: Date = Date()) {
        zones = newZones
        recomputeCounts(now: now)
    }

    func applyLifecycleSnapshot(
        expiresByCanonicalName: [String: Date],
        registeredByCanonicalName: [String: Date] = [:],
        now: Date = Date()
    ) {
        domainExpiresByCanonicalName = expiresByCanonicalName
        domainRegisteredByCanonicalName = registeredByCanonicalName
        recomputeCounts(now: now)
    }

    func reloadLifecycleSnapshot() {
        let map = cacheManager.loadDomainLifecycles(allowExpired: true)
        var expires: [String: Date] = [:]
        var registered: [String: Date] = [:]
        expires.reserveCapacity(map.count)
        registered.reserveCapacity(map.count)
        for (domain, entry) in map {
            if let exp = entry.expiresAt {
                expires[domain] = exp
            }
            if let reg = entry.registeredAt {
                registered[domain] = reg
            }
        }
        domainExpiresByCanonicalName = expires
        domainRegisteredByCanonicalName = registered
        recomputeCounts()
    }

    func loadIfNeeded() async {
        guard !hasLoadedOnce else { return }
        hasLoadedOnce = true
        await fetch(forceNetwork: false)
    }

    func refresh() async {
        hasLoadedOnce = true
        await fetch(forceNetwork: true)
    }

    func autoRefreshIfStale(now: Date = Date()) async {
        let enabled = userDefaults.object(forKey: MacPreferencesKey.autoRefreshZonesEnabled) as? Bool ?? true
        guard enabled else { return }
        let lastTimestamp = userDefaults.double(forKey: ZoneListPreferences.lastAutoRefreshTimestampKey)
        if lastTimestamp > 0, now.timeIntervalSince1970 - lastTimestamp < 12 * 60 * 60 {
            return
        }
        await refresh()
        userDefaults.set(now.timeIntervalSince1970, forKey: ZoneListPreferences.lastAutoRefreshTimestampKey)
    }

    func loadNextPage() async {
        guard let repository, !isLoading, canLoadMore else { return }
        isLoading = true
        await repository.fetchZones(page: repository.currentPage + 1)
        syncFromRepository()
    }

    func loadCloudflareAccounts() async {
        guard let repository, !isLoadingAccounts else { return }
        isLoadingAccounts = true
        defer { isLoadingAccounts = false }
        do {
            let fetched = try await repository.fetchAccounts()
            cloudflareAccounts = fetched
        } catch {
            // Fall back silently to ZoneAccount entries derived from zones
        }
    }

    func createZone(name: String, accountId: String) async throws {
        guard let repository else { throw APIError.noToken }
        try await repository.createZone(name: name, accountId: accountId)
        syncFromRepository()
        lastRefreshedAt = Date()
    }

    func removeDeletedZone(id: String) {
        zones.removeAll { $0.id == id }
        recomputeCounts()
    }

    func updateZone(_ updated: Zone) {
        if let index = zones.firstIndex(where: { $0.id == updated.id }) {
            zones[index] = updated
            recomputeCounts()
        }
    }

    func zone(for id: String) -> Zone? {
        zones.first { $0.id == id }
    }

    func displayedExpiresOn(for zone: Zone) -> Date? {
        let key = canonicalDomain(zone.name)
        return domainExpiresByCanonicalName[key] ?? zone.expiresOn
    }

    func displayedRegisteredOn(for zone: Zone) -> Date {
        let key = canonicalDomain(zone.name)
        return domainRegisteredByCanonicalName[key] ?? zone.createdOn
    }

    func isExpiringSoon(_ zone: Zone, now: Date = Date()) -> Bool {
        guard let expiresOn = displayedExpiresOn(for: zone) else { return false }
        let days = Calendar.current.dateComponents([.day], from: now, to: expiresOn).day ?? Int.max
        return days <= 30
    }

    func needsAttention(_ zone: Zone, now: Date = Date()) -> Bool {
        zone.paused || zone.status != .active || isExpiringSoon(zone, now: now)
    }

    func filteredZones(
        filter: MacZoneSmartFilter,
        searchText: String,
        now: Date = Date()
    ) -> [Zone] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = zones.filter { zone in
            let matchesFilter: Bool = switch filter {
            case .all:
                true
            case .needsAttention:
                needsAttention(zone, now: now)
            case .expiringSoon:
                isExpiringSoon(zone, now: now)
            case .paused:
                zone.paused
            }
            guard matchesFilter else { return false }
            guard !query.isEmpty else { return true }
            return zone.name.localizedCaseInsensitiveContains(query)
                || zone.account.name.localizedCaseInsensitiveContains(query)
                || (zone.plan?.name.localizedCaseInsensitiveContains(query) ?? false)
        }
        return sortZones(filtered, now: now)
    }

    /// Combines accounts discovered from loaded zones and `GET /accounts`.
    var mergedAccounts: [ZoneAccount] {
        var seen: [String: ZoneAccount] = [:]
        for account in cloudflareAccounts {
            seen[account.id] = ZoneAccount(id: account.id, name: account.name)
        }
        for zone in zones {
            if seen[zone.account.id] == nil {
                seen[zone.account.id] = zone.account
            }
        }
        return seen.values.sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    private func fetch(forceNetwork: Bool) async {
        guard let repository else { return }
        isLoading = true
        error = nil
        await repository.fetchZones(page: 1, forceNetwork: forceNetwork)
        syncFromRepository()
        if repository.error == nil {
            lastRefreshedAt = Date()
        }
    }

    private func syncFromRepository() {
        guard let repository else { return }
        zones = repository.zones
        isLoading = repository.isLoading
        error = repository.error
        isShowingStaleCache = repository.isShowingStaleCache
        canLoadMore = repository.currentPage < repository.totalPages
        reloadLifecycleSnapshot()
    }

    private func recomputeCounts(now: Date = Date()) {
        var next = MacZoneFilterCounts()
        next.all = zones.count
        for zone in zones {
            let expiring = isExpiringSoon(zone, now: now)
            if zone.paused { next.paused += 1 }
            if expiring { next.expiringSoon += 1 }
            if zone.paused || zone.status != .active || expiring {
                next.needsAttention += 1
            }
        }
        counts = next
    }

    private func sortZones(_ input: [Zone], now: Date) -> [Zone] {
        input.sorted { lhs, rhs in
            switch sortOrder {
            case .attentionFirst:
                let lhsRank = attentionRank(lhs, now: now)
                let rhsRank = attentionRank(rhs, now: now)
                if lhsRank != rhsRank { return lhsRank < rhsRank }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending

            case .nameAscending:
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending

            case .expirationSoonest:
                let lhsDate = displayedExpiresOn(for: lhs) ?? .distantFuture
                let rhsDate = displayedExpiresOn(for: rhs) ?? .distantFuture
                if lhsDate != rhsDate { return lhsDate < rhsDate }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending

            case .modifiedNewest:
                if lhs.modifiedOn != rhs.modifiedOn { return lhs.modifiedOn > rhs.modifiedOn }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
        }
    }

    private func attentionRank(_ zone: Zone, now: Date) -> Int {
        if zone.status != .active { return 0 }
        if zone.paused { return 1 }
        if isExpiringSoon(zone, now: now) { return 2 }
        return 3
    }

    private func canonicalDomain(_ domain: String) -> String {
        domain.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "."))
            .lowercased()
    }
}
