import Foundation

// MARK: - Zone List ViewModel

@Observable
final class ZoneListViewModel {

    private let repository: ZoneRepository
    private let cacheManager: CacheManager

    var zones: [Zone] {
        didSet { refreshVisibleZones() }
    }
    var isLoading: Bool { repository.isLoading }
    var error: Error? { repository.error }
    var isShowingStaleCache: Bool { repository.isShowingStaleCache }
    var searchText = "" {
        didSet { refreshVisibleZones() }
    }
    var sortOption: ZoneListSortOption = {
        let rawValue = UserDefaults.standard.string(forKey: ZoneListPreferences.sortOptionKey)
            ?? ZoneListPreferences.defaultSortOptionRawValue
        return ZoneListSortOption(rawValue: rawValue) ?? .nameAscending
    }() {
        didSet {
            UserDefaults.standard.set(sortOption.rawValue, forKey: ZoneListPreferences.sortOptionKey)
            refreshVisibleZones()
        }
    }
    private(set) var visibleZones: [Zone] = []
    var showError = false

    var showAddZone = false
    var newZoneName = ""
    var isCreating = false
    var accounts: [Account] = []
    var selectedAccountId: String?
    var createError: String?
    var showCreateError = false
    var domainExpiresOnByZoneId: [String: Date] = [:]
    var domainRegisteredOnByZoneId: [String: Date] = [:]
    private var expirationPrefetchTask: Task<Void, Never>?
    var canLoadMore: Bool { repository.currentPage < repository.totalPages }

    init(repository: ZoneRepository, cacheManager: CacheManager) {
        self.repository = repository
        self.cacheManager = cacheManager
        self.zones = repository.zones
        mergeCachedExpirations(for: repository.zones)
        refreshVisibleZones()
    }

    func apply(zones: [Zone]) {
        guard self.zones != zones else {
            mergeCachedExpirations(for: zones)
            return
        }
        self.zones = zones
        mergeCachedExpirations(for: zones)
        refreshVisibleZones()
        scheduleExpirationPrefetch(for: zones, force: false)
    }

    func syncCachedExpirations() {
        mergeCachedExpirations(for: zones)
    }

    private func refreshVisibleZones() {
        let filtered = searchText.isEmpty
            ? zones
            : zones.filter { $0.name.localizedStandardContains(searchText) }

        switch sortOption {
        case .nameAscending:
            visibleZones = filtered.sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        case .nameDescending:
            visibleZones = filtered.sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedDescending
            }
        case .expirationSoonest:
            visibleZones = filtered.sorted { expirationDate(for: $0) < expirationDate(for: $1) }
        case .expirationLatest:
            visibleZones = filtered.sorted { expirationDate(for: $0) > expirationDate(for: $1) }
        }
    }

    private func expirationDate(for zone: Zone) -> Date {
        displayedExpiresOn(for: zone) ?? .distantFuture
    }

    func loadZones() async {
        showError = false
        await repository.fetchZones()
        zones = repository.zones
        if let error = repository.error, !error.isCancellation {
            showError = true
        }
        mergeCachedExpirations(for: zones)
        refreshVisibleZones()
        scheduleExpirationPrefetch(for: zones, force: false)
    }

    func refresh() async {
        showError = false
        await repository.refresh()
        zones = repository.zones
        if let error = repository.error, !error.isCancellation {
            showError = true
        } else {
            mergeCachedExpirations(for: zones)
            scheduleExpirationPrefetch(for: zones, force: false)
        }
        refreshVisibleZones()
    }

    func loadNextPage() async {
        guard canLoadMore else { return }
        showError = false
        await repository.fetchZones(page: repository.currentPage + 1)
        zones = repository.zones
        mergeCachedExpirations(for: zones)
        refreshVisibleZones()
        scheduleExpirationPrefetch(for: zones, force: false)
    }

    func displayedExpiresOn(for zone: Zone) -> Date? {
        domainExpiresOnByZoneId[zone.id] ?? zone.expiresOn
    }

    func displayedRegisteredOn(for zone: Zone) -> Date {
        domainRegisteredOnByZoneId[zone.id] ?? zone.createdOn
    }

    private func mergeCachedExpirations(for zones: [Zone]) {
        let fresh = cacheManager.loadDomainLifecycles()
        let stale = cacheManager.loadDomainLifecycles(allowExpired: true)
        var didChange = false
        for zone in zones {
            let key = zone.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let expiresOn = zone.expiresOn ?? fresh[key]?.expiresAt ?? stale[key]?.expiresAt
            let registeredOn = fresh[key]?.registeredAt ?? stale[key]?.registeredAt

            if domainExpiresOnByZoneId[zone.id] != expiresOn {
                if let expiresOn {
                    domainExpiresOnByZoneId[zone.id] = expiresOn
                } else {
                    domainExpiresOnByZoneId.removeValue(forKey: zone.id)
                }
                didChange = true
            }
            if domainRegisteredOnByZoneId[zone.id] != registeredOn {
                if let registeredOn {
                    domainRegisteredOnByZoneId[zone.id] = registeredOn
                } else {
                    domainRegisteredOnByZoneId.removeValue(forKey: zone.id)
                }
                didChange = true
            }
        }
        if didChange { refreshVisibleZones() }
    }

    private func scheduleExpirationPrefetch(for zones: [Zone], force: Bool) {
        let fresh = cacheManager.loadDomainLifecycles(allowExpired: false)
        let pendingZones = zones.filter { zone in
            if force { return true }
            if zone.expiresOn != nil { return false }
            let key = zone.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            return fresh[key]?.expiresAt == nil
        }
        guard !pendingZones.isEmpty else { return }

        expirationPrefetchTask?.cancel()
        expirationPrefetchTask = Task { [weak self] in
            guard let self else { return }
            let repo = self.repository
            let batchSize = 4
            var index = 0

            while index < pendingZones.count, !Task.isCancelled {
                let end = min(index + batchSize, pendingZones.count)
                let slice = Array(pendingZones[index..<end])
                index = end

                await withTaskGroup(of: (Zone, DomainLifecycleQueryResult?).self) { group in
                    for zone in slice {
                        group.addTask {
                            let result = try? await repo.getDomainLifecycle(domainName: zone.name)
                            return (zone, result)
                        }
                    }

                    for await (zone, result) in group {
                        guard !Task.isCancelled else { break }
                        guard let result, let expiresAt = result.expiresAt else { continue }
                        self.cacheManager.saveDomainLifecycle(
                            domain: zone.name,
                            registeredAt: result.registeredAt,
                            expiresAt: expiresAt
                        )
                        self.domainExpiresOnByZoneId[zone.id] = expiresAt
                        if let registeredAt = result.registeredAt {
                            self.domainRegisteredOnByZoneId[zone.id] = registeredAt
                        }
                    }
                }
                self.refreshVisibleZones()
            }
        }
    }

    func loadAccounts() async {
        do {
            accounts = try await repository.fetchAccounts()

            if let zoneAccount = zones.first?.account,
               !accounts.contains(where: { $0.id == zoneAccount.id }) {
                accounts.insert(
                    Account(id: zoneAccount.id, name: zoneAccount.name, type: nil, settings: nil),
                    at: 0
                )
            }

            if selectedAccountId == nil {
                selectedAccountId = zones.first?.account.id ?? accounts.first?.id
            }
        } catch {
            guard !error.isCancellation else { return }
            if selectedAccountId == nil {
                selectedAccountId = zones.first?.account.id
            }
            createError = error.localizedDescription
            showCreateError = true
        }
    }

    func createZone() async {
        let name = newZoneName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let accountId = selectedAccountId else { return }

        isCreating = true
        createError = nil
        showCreateError = false
        do {
            try await repository.createZone(name: name, accountId: accountId)
            newZoneName = ""
            showAddZone = false
        } catch {
            guard !error.isCancellation else {
                isCreating = false
                return
            }
            createError = error.localizedDescription
            showCreateError = true
        }
        isCreating = false
    }

    func deleteZone(_ zone: Zone) async -> Bool {
        showError = false
        do {
            try await repository.deleteZone(zoneId: zone.id)
            zones = repository.zones
            refreshVisibleZones()
            return true
        } catch {
            guard !error.isCancellation else { return false }
            createError = error.localizedDescription
            showCreateError = true
            return false
        }
    }
}
