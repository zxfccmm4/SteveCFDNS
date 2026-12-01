import Foundation

// MARK: - Zone Detail ViewModel

nonisolated enum SelectivePurgeKind: String, CaseIterable, Identifiable, Sendable {
    case urls
    case prefixes
    case hosts
    case tags

    var id: String { rawValue }
}

@Observable
final class ZoneDetailViewModel {

    private(set) var zone: Zone?
    private let zoneID: String
    private let zoneName: String
    private(set) var isRefreshing = false
    private(set) var isPurging = false
    private(set) var isTogglingPause = false
    private(set) var isTogglingDevelopmentMode = false
    private(set) var isCheckingActivation = false
    private(set) var isDeletingZone = false
    var showActivationCheckSuccess = false
    var didDeleteZone = false
    var errorMessage: String?
    var showError = false
    var showPurgeSuccess = false
    var showURLPurge = false
    var purgeKind: SelectivePurgeKind = .urls
    var purgeURLsText = ""
    private(set) var isPurgingURLs = false
    var showURLPurgeSuccess = false
    private(set) var domainExpiresOn: Date?
    private(set) var domainRegisteredOn: Date?
    private(set) var isLoadingDomainLifecycle = false
    private(set) var showStaleDomainLifecycleHint = false
    var domainLifecycleErrorMessage: String?
    var showDomainLifecycleError = false
    private var hasLoadedDomainLifecycle = false
    private var isRefreshingDomainLifecycle = false

    private let repository: ZoneRepository
    private let cacheManager: CacheManager

    init(zoneID: String, zoneName: String, repository: ZoneRepository, cacheManager: CacheManager) {
        self.zoneID = zoneID
        self.zoneName = zoneName
        self.repository = repository
        self.cacheManager = cacheManager
        self.domainExpiresOn = nil
        self.domainRegisteredOn = nil

        if let cached = cacheManager.loadDomainLifecycle(domain: zoneName, allowExpired: true) {
            self.domainRegisteredOn = cached.registeredAt
            self.domainExpiresOn = cached.expiresAt
        }
    }

    private var hasLoadedZone = false

    func loadIfNeeded() async {
        if !hasLoadedZone {
            hasLoadedZone = true
            await refresh(forceLifecycle: false)
        }
        await loadDomainExpirationIfNeeded()
    }

    func refresh(forceLifecycle: Bool = true) async {
        errorMessage = nil
        showError = false
        isRefreshing = true
        do {
            zone = try await repository.getZoneDetail(zoneId: zoneID)
            if let cached = cacheManager.loadDomainLifecycle(domain: zoneName, allowExpired: true) {
                domainRegisteredOn = cached.registeredAt ?? zone?.createdOn
                domainExpiresOn = cached.expiresAt ?? zone?.expiresOn
            } else {
                domainExpiresOn = zone?.expiresOn
                domainRegisteredOn = zone?.createdOn
            }
        } catch is CancellationError {
            isRefreshing = false
            return
        } catch let urlError as URLError where urlError.code == .cancelled {
            isRefreshing = false
            return
        } catch {
            errorMessage = error.localizedDescription
            showError = true
            Task { await AppLogger.shared.error("zones", "zone detail refresh failed", details: error.localizedDescription) }
            isRefreshing = false
            return
        }
        isRefreshing = false

        if forceLifecycle {
            await refreshDomainLifecycle(force: true)
        }
    }

    func refreshExpiration() async {
        await refreshDomainLifecycle(force: true, dismissStaleHintWhenDone: true)
    }

    func loadDomainExpirationIfNeeded() async {
        guard !hasLoadedDomainLifecycle else { return }
        hasLoadedDomainLifecycle = true
        domainLifecycleErrorMessage = nil
        showDomainLifecycleError = false
        showStaleDomainLifecycleHint = false

        if let cachedFresh = cacheManager.loadDomainLifecycle(domain: zoneName, allowExpired: false) {
            domainRegisteredOn = cachedFresh.registeredAt ?? domainRegisteredOn
            domainExpiresOn = cachedFresh.expiresAt ?? domainExpiresOn
            return
        }

        if let cachedStale = cacheManager.loadDomainLifecycle(domain: zoneName, allowExpired: true) {
            domainRegisteredOn = cachedStale.registeredAt ?? domainRegisteredOn
            domainExpiresOn = cachedStale.expiresAt ?? domainExpiresOn
            showStaleDomainLifecycleHint = true
            Task { await refreshDomainLifecycle(force: true, dismissStaleHintWhenDone: true) }
            return
        }

        await refreshDomainLifecycle(force: true)
    }

    func purgeCache() async {
        errorMessage = nil
        showError = false
        isPurging = true
        do {
            try await repository.purgeCache(zoneId: zoneID)
            showPurgeSuccess = true
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            errorMessage = error.localizedDescription
            showError = true
            Task { await AppLogger.shared.error("zones", "purge cache failed", details: error.localizedDescription) }
        }
        isPurging = false
    }

    func purgeCacheByURLs() async {
        errorMessage = nil
        showError = false
        let items = purgeURLsText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !items.isEmpty else { return }

        isPurgingURLs = true
        do {
            let body: PurgeCacheSelectiveBody
            switch purgeKind {
            case .urls:
                body = PurgeCacheSelectiveBody(files: items)
            case .prefixes:
                body = PurgeCacheSelectiveBody(prefixes: items)
            case .hosts:
                body = PurgeCacheSelectiveBody(hosts: items)
            case .tags:
                body = PurgeCacheSelectiveBody(tags: items)
            }
            try await repository.purgeCacheSelective(zoneId: zoneID, body: body)
            showURLPurge = false
            purgeURLsText = ""
            showURLPurgeSuccess = true
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            errorMessage = error.localizedDescription
            showError = true
            Task { await AppLogger.shared.error("zones", "purge cache selective failed", details: error.localizedDescription) }
        }
        isPurgingURLs = false
    }

    func togglePaused() async {
        guard let current = zone else { return }
        errorMessage = nil
        showError = false
        isTogglingPause = true
        do {
            zone = try await repository.setZonePaused(zoneId: zoneID, paused: !current.paused)
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
        isTogglingPause = false
    }

    func toggleDevelopmentMode() async {
        guard let current = zone else { return }
        let enable = current.developmentMode <= 0
        errorMessage = nil
        showError = false
        isTogglingDevelopmentMode = true
        do {
            _ = try await repository.setDevelopmentMode(zoneId: zoneID, enabled: enable)
            zone = try await repository.getZoneDetail(zoneId: zoneID)
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
        isTogglingDevelopmentMode = false
    }

    func triggerActivationCheck() async {
        errorMessage = nil
        showError = false
        showActivationCheckSuccess = false
        isCheckingActivation = true
        do {
            try await repository.triggerActivationCheck(zoneId: zoneID)
            showActivationCheckSuccess = true
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
        isCheckingActivation = false
    }

    func deleteZone() async -> Bool {
        errorMessage = nil
        showError = false
        isDeletingZone = true
        defer { isDeletingZone = false }
        do {
            try await repository.deleteZone(zoneId: zoneID)
            didDeleteZone = true
            return true
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
        return false
    }

    private func refreshDomainLifecycle(force: Bool = false, dismissStaleHintWhenDone: Bool = false) async {
        guard !isRefreshingDomainLifecycle else { return }
        isRefreshingDomainLifecycle = true
        domainLifecycleErrorMessage = nil
        showDomainLifecycleError = false
        defer {
            isRefreshingDomainLifecycle = false
            if dismissStaleHintWhenDone {
                showStaleDomainLifecycleHint = false
            }
        }

        if !force,
           let cachedFresh = cacheManager.loadDomainLifecycle(domain: zoneName, allowExpired: false) {
            domainRegisteredOn = cachedFresh.registeredAt ?? domainRegisteredOn
            domainExpiresOn = cachedFresh.expiresAt ?? domainExpiresOn
            return
        }

        let shouldShowLoading = domainExpiresOn == nil
        if shouldShowLoading { isLoadingDomainLifecycle = true }
        defer {
            if shouldShowLoading {
                isLoadingDomainLifecycle = false
            }
        }

        do {
            let lifecycle = try await repository.getDomainLifecycle(domainName: zoneName)
            if let registeredAt = lifecycle.registeredAt {
                domainRegisteredOn = registeredAt
            }
            if let expiresAt = lifecycle.expiresAt {
                domainExpiresOn = expiresAt
            }

            guard let expiresAt = lifecycle.expiresAt else {
                // 上游没有返回可用的到期日（例如部分 TLD 不公开 WHOIS 到期时间）。
                // 不要把这个空结果当作"新鲜"数据缓存，否则未来 12 小时都不会再重试。
                cacheManager.clearDomainLifecycle(domain: zoneName)
                return
            }

            cacheManager.saveDomainLifecycle(
                domain: zoneName,
                registeredAt: lifecycle.registeredAt ?? domainRegisteredOn,
                expiresAt: expiresAt
            )
        } catch is CancellationError {
        } catch {
            domainLifecycleErrorMessage = error.localizedDescription
            showDomainLifecycleError = true
            Task {
                await AppLogger.shared.warning(
                    "zones",
                    "domain lifecycle fetch failed",
                    details: error.localizedDescription
                )
            }
        }
    }
}
