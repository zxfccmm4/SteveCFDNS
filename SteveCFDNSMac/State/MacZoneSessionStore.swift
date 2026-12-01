import Foundation

/// Per-zone isolated host for Repositories and ViewModels.
/// Held in `MacAppContainer` (LRU cache) so SwiftUI `body` evaluations never reconstruct state.
@MainActor
final class MacZoneSessionStore {
    let zoneID: String
    let zoneName: String
    let accountID: String
    let cacheScopeKey: String?

    private let apiClient: CloudflareAPIClient
    private let zoneRepository: ZoneRepository
    private let cacheManager: CacheManager

    private var _detailViewModel: ZoneDetailViewModel?
    private var _dnsRepository: DNSRecordRepository?
    private var _dnsViewModel: DNSRecordListViewModel?
    private var _rulesOverviewViewModel: RulesOverviewViewModel?
    private var _phaseViewModels: [RulesetPhase: PhaseRulesListViewModel] = [:]
    private var _pageRuleRepository: PageRuleRepository?
    private var _pageRuleViewModel: PageRuleListViewModel?
    private var _sslRepository: SSLSettingsRepository?
    private var _sslViewModel: SSLSettingsViewModel?
    private var _analyticsRepository: AnalyticsRepository?
    private var _analyticsViewModel: AnalyticsViewModel?

    init(
        zone: Zone,
        apiClient: CloudflareAPIClient,
        zoneRepository: ZoneRepository,
        cacheManager: CacheManager? = nil,
        cacheScopeKey: String?
    ) {
        self.zoneID = zone.id
        self.zoneName = zone.name
        self.accountID = zone.account.id
        self.cacheScopeKey = cacheScopeKey
        self.apiClient = apiClient
        self.zoneRepository = zoneRepository
        self.cacheManager = cacheManager ?? CacheManager.shared
    }

    var detailViewModel: ZoneDetailViewModel {
        if let existing = _detailViewModel { return existing }
        let vm = ZoneDetailViewModel(
            zoneID: zoneID,
            zoneName: zoneName,
            repository: zoneRepository,
            cacheManager: cacheManager
        )
        _detailViewModel = vm
        return vm
    }

    var dnsRepository: DNSRecordRepository {
        if let existing = _dnsRepository { return existing }
        let repo = DNSRecordRepository(
            apiClient: apiClient,
            zoneId: zoneID,
            cacheManager: cacheManager,
            cacheScopeKey: cacheScopeKey
        )
        _dnsRepository = repo
        return repo
    }

    var dnsViewModel: DNSRecordListViewModel {
        if let existing = _dnsViewModel { return existing }
        let vm = DNSRecordListViewModel(repository: dnsRepository)
        _dnsViewModel = vm
        return vm
    }

    var rulesOverviewViewModel: RulesOverviewViewModel {
        if let existing = _rulesOverviewViewModel { return existing }
        let vm = RulesOverviewViewModel(apiClient: apiClient, zoneId: zoneID)
        _rulesOverviewViewModel = vm
        return vm
    }

    func phaseRulesViewModel(for phase: RulesetPhase) -> PhaseRulesListViewModel {
        if let existing = _phaseViewModels[phase] { return existing }
        let repo = PhaseRulesRepository(apiClient: apiClient, zoneId: zoneID, phase: phase)
        let vm = PhaseRulesListViewModel(repository: repo)
        _phaseViewModels[phase] = vm
        return vm
    }

    var pageRuleRepository: PageRuleRepository {
        if let existing = _pageRuleRepository { return existing }
        let repo = PageRuleRepository(apiClient: apiClient, zoneId: zoneID)
        _pageRuleRepository = repo
        return repo
    }

    var pageRuleViewModel: PageRuleListViewModel {
        if let existing = _pageRuleViewModel { return existing }
        let vm = PageRuleListViewModel(repository: pageRuleRepository)
        _pageRuleViewModel = vm
        return vm
    }

    var sslRepository: SSLSettingsRepository {
        if let existing = _sslRepository { return existing }
        let repo = SSLSettingsRepository(apiClient: apiClient, zoneId: zoneID)
        _sslRepository = repo
        return repo
    }

    var sslViewModel: SSLSettingsViewModel {
        if let existing = _sslViewModel { return existing }
        let vm = SSLSettingsViewModel(repository: sslRepository)
        _sslViewModel = vm
        return vm
    }

    var analyticsRepository: AnalyticsRepository {
        if let existing = _analyticsRepository { return existing }
        let repo = AnalyticsRepository(apiClient: apiClient, zoneId: zoneID)
        _analyticsRepository = repo
        return repo
    }

    var analyticsViewModel: AnalyticsViewModel {
        if let existing = _analyticsViewModel { return existing }
        let vm = AnalyticsViewModel(repository: analyticsRepository)
        _analyticsViewModel = vm
        return vm
    }

    /// Prewarms DNS records once if not already loaded.
    func prewarmDNSIfNeeded() async {
        guard dnsRepository.records.isEmpty, !dnsRepository.isLoading else { return }
        await dnsViewModel.loadRecords()
    }
}
