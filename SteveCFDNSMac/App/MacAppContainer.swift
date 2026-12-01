import Foundation

/// App-wide @Observable container owning shared services, zone list state, and an LRU cache of per-zone sessions.
@MainActor
@Observable
final class MacAppContainer {
    let apiClient: CloudflareAPIClient
    let cacheManager: CacheManager
    let zoneListStore: MacZoneListStore
    let maxCachedZoneSessions: Int

    var showMenuBarExtra: Bool {
        didSet {
            guard oldValue != showMenuBarExtra else { return }
            UserDefaults.standard.set(showMenuBarExtra, forKey: MacPreferencesKey.showMenuBarExtra)
        }
    }

    private(set) var currentAccountScope: String?
    private(set) var sessionGeneration: Int = 0

    @ObservationIgnored private var zoneSessions: [String: MacZoneSessionStore] = [:]
    @ObservationIgnored private var zoneSessionLRUOrder: [String] = []
    @ObservationIgnored private var workerViewModels: [String: WorkerListViewModel] = [:]
    @ObservationIgnored private var prewarmedZoneIDs: Set<String> = []
    @ObservationIgnored private var prewarmTask: Task<Void, Never>?

    init(
        apiClient: CloudflareAPIClient = .shared,
        cacheManager: CacheManager? = nil,
        zoneListStore: MacZoneListStore? = nil,
        maxCachedZoneSessions: Int = 8
    ) {
        let resolvedCache = cacheManager ?? CacheManager.shared
        self.apiClient = apiClient
        self.cacheManager = resolvedCache
        self.zoneListStore = zoneListStore ?? MacZoneListStore(cacheManager: resolvedCache)
        self.maxCachedZoneSessions = max(1, maxCachedZoneSessions)
        self.showMenuBarExtra = UserDefaults.standard.bool(forKey: MacPreferencesKey.showMenuBarExtra)
    }

    var cachedZoneSessionIDs: [String] {
        zoneSessionLRUOrder
    }

    /// Read-only lookup safe to call during SwiftUI `Commands` / `body` evaluation without mutating LRU state.
    func existingSession(for zoneID: String) -> MacZoneSessionStore? {
        zoneSessions[zoneID]
    }

    func handleAccountChange(
        accountId: String?,
        allowedZoneIds: [String]?
    ) {
        prewarmTask?.cancel()
        prewarmTask = nil
        currentAccountScope = accountId
        zoneSessions.removeAll()
        zoneSessionLRUOrder.removeAll()
        workerViewModels.removeAll()
        prewarmedZoneIDs.removeAll()
        sessionGeneration &+= 1

        if let accountId {
            zoneListStore.configure(
                apiClient: apiClient,
                accountId: accountId,
                allowedZoneIds: allowedZoneIds
            )
        } else {
            zoneListStore.reset()
        }
    }

    func resetForLogout() {
        handleAccountChange(accountId: nil, allowedZoneIds: nil)
    }

    func clearAllCaches() {
        cacheManager.clearAll()
        zoneSessions.removeAll()
        zoneSessionLRUOrder.removeAll()
        workerViewModels.removeAll()
        prewarmedZoneIDs.removeAll()
        sessionGeneration &+= 1
        zoneListStore.reloadLifecycleSnapshot()
    }

    func session(for zone: Zone) -> MacZoneSessionStore {
        if let existing = zoneSessions[zone.id] {
            touchLRU(zone.id)
            return existing
        }

        let repository = zoneListStore.zoneRepository ?? ZoneRepository(
            apiClient: apiClient,
            cacheManager: cacheManager,
            cacheScopeKey: currentAccountScope
        )
        let created = MacZoneSessionStore(
            zone: zone,
            apiClient: apiClient,
            zoneRepository: repository,
            cacheManager: cacheManager,
            cacheScopeKey: currentAccountScope
        )
        zoneSessions[zone.id] = created
        touchLRU(zone.id)
        evictOverflowSessionsIfNeeded()
        return created
    }

    func removeSession(zoneID: String) {
        zoneSessions.removeValue(forKey: zoneID)
        zoneSessionLRUOrder.removeAll { $0 == zoneID }
        prewarmedZoneIDs.remove(zoneID)
    }

    func workerViewModel(for accountID: String) -> WorkerListViewModel {
        if let existing = workerViewModels[accountID] {
            return existing
        }
        let repo = WorkerRepository(apiClient: apiClient, accountId: accountID)
        let vm = WorkerListViewModel(repository: repo)
        workerViewModels[accountID] = vm
        return vm
    }

    /// Gently prewarms DNS records for 1–2 neighboring zones in the background after selection settles.
    func scheduleAdjacentDNSPrewarm(selectedZoneID: String, visibleZones: [Zone]) {
        prewarmTask?.cancel()
        guard let currentIndex = visibleZones.firstIndex(where: { $0.id == selectedZoneID }) else { return }

        var candidates: [Zone] = []
        if currentIndex + 1 < visibleZones.count {
            candidates.append(visibleZones[currentIndex + 1])
        }
        if currentIndex - 1 >= 0 {
            candidates.append(visibleZones[currentIndex - 1])
        }

        let targets = candidates.filter { !prewarmedZoneIDs.contains($0.id) }
        guard !targets.isEmpty else { return }

        let generation = sessionGeneration
        prewarmTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled, let self, self.sessionGeneration == generation else { return }

            for zone in targets {
                guard !Task.isCancelled, self.sessionGeneration == generation else { return }
                self.prewarmedZoneIDs.insert(zone.id)
                let store = self.session(for: zone)
                await store.prewarmDNSIfNeeded()
            }
        }
    }

    private func touchLRU(_ zoneID: String) {
        zoneSessionLRUOrder.removeAll { $0 == zoneID }
        zoneSessionLRUOrder.append(zoneID)
    }

    private func evictOverflowSessionsIfNeeded() {
        while zoneSessionLRUOrder.count > maxCachedZoneSessions {
            let oldest = zoneSessionLRUOrder.removeFirst()
            zoneSessions.removeValue(forKey: oldest)
        }
    }
}
