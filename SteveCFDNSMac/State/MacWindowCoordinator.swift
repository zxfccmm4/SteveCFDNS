import Foundation
import SwiftUI

/// Per-window navigation, search, selection, sheet, and feedback coordinator.
/// Each open window owns an independent coordinator and exposes it via `.focusedSceneValue(\.windowCoordinator, coordinator)`.
@MainActor
@Observable
final class MacWindowCoordinator {

    let isStandaloneZoneWindow: Bool

    // MARK: - Navigation
    var sidebarSelection: MacSidebarDestination? {
        didSet {
            if oldValue != sidebarSelection {
                handleDestinationChanged()
            }
        }
    }

    var activePanel: MacZonePanel {
        didSet {
            if oldValue != activePanel {
                handlePanelChanged()
            }
        }
    }

    var zoneSmartFilter: MacZoneSmartFilter = .all
    var isInspectorPresented: Bool = false

    // MARK: - Single Window Search Routing
    var searchScope: MacSearchScope = .currentWorkspace
    var isSearchPresented: Bool = false
    var zoneSearchText: String = ""
    var dnsSearchText: String = ""
    var rulesSearchText: String = ""
    var workersSearchText: String = ""

    // MARK: - Workspace Filters & Selection
    var dnsFilterType: DNSRecordType? = nil
    var dnsProxyFilter: MacDNSProxyFilter = .all
    var selectedDNSRecordIDs: Set<DNSRecord.ID> = []

    var rulesSurface: MacRulesSurface = .rulesets {
        didSet {
            if oldValue != rulesSurface {
                selectedPhaseRuleIDs.removeAll()
                selectedPageRuleID = nil
            }
        }
    }
    var selectedRulesPhase: RulesetPhase = .firewallCustom {
        didSet {
            if oldValue != selectedRulesPhase {
                selectedPhaseRuleIDs.removeAll()
            }
        }
    }
    var selectedPhaseRuleIDs: Set<RulesetRule.ID> = []
    var selectedPageRuleID: PageRule.ID? = nil

    var selectedWorkersAccountID: String? = nil {
        didSet {
            if oldValue != selectedWorkersAccountID {
                selectedWorkerID = nil
            }
        }
    }
    var selectedWorkerID: WorkerScript.ID? = nil

    // MARK: - Sheets, Import/Export & Dialogs
    var activeSheet: MacWindowSheet? = nil
    var isBINDImporterPresented: Bool = false
    var isBINDExporterPresented: Bool = false
    var exportDocument = BINDZoneDocument()
    var exportFilename: String = "dns-records.txt"

    var pendingPurgeAllZone: Zone? = nil
    var pendingDeleteDNSRecords: (zone: Zone, records: [DNSRecord])? = nil
    var pendingDeletePhaseRule: (zone: Zone, phase: RulesetPhase, rule: RulesetRule)? = nil
    var pendingDeletePageRule: (zone: Zone, rule: PageRule)? = nil

    // MARK: - Command Signals & Feedback
    var refreshTrigger = UUID()
    var batchOperationInProgress = false
    private(set) var toast: MacToastState? = nil
    private var toastDismissTask: Task<Void, Never>?

    init(
        initialDestination: MacSidebarDestination? = nil,
        initialPanel: MacZonePanel = .dns,
        isStandaloneZoneWindow: Bool = false
    ) {
        self.isStandaloneZoneWindow = isStandaloneZoneWindow
        self.sidebarSelection = initialDestination
        self.activePanel = initialPanel
        syncSearchScopeForCurrentContext()
    }

    var selectedZoneID: String? {
        if case .zone(let id) = sidebarSelection { return id }
        return nil
    }

    var isShowingWorkers: Bool {
        sidebarSelection == .workers
    }

    var isShowingAssistant: Bool {
        sidebarSelection == .assistant
    }

    // MARK: - Single Search Contract

    var availableSearchScopes: [MacSearchScope] {
        if isStandaloneZoneWindow {
            return [.currentWorkspace]
        }
        if isShowingWorkers {
            return [.currentWorkspace, .allDomains]
        }
        if selectedZoneID != nil, activePanel.supportsWorkspaceSearch {
            return [.currentWorkspace, .allDomains]
        }
        return [.allDomains]
    }

    var activeSearchText: String {
        get {
            switch effectiveSearchScope {
            case .allDomains:
                return zoneSearchText
            case .currentWorkspace:
                if isShowingWorkers { return workersSearchText }
                switch activePanel {
                case .dns: return dnsSearchText
                case .rules: return rulesSearchText
                case .overview, .ssl, .analytics: return zoneSearchText
                }
            }
        }
        set {
            switch effectiveSearchScope {
            case .allDomains:
                zoneSearchText = newValue
            case .currentWorkspace:
                if isShowingWorkers {
                    workersSearchText = newValue
                } else {
                    switch activePanel {
                    case .dns: dnsSearchText = newValue
                    case .rules: rulesSearchText = newValue
                    case .overview, .ssl, .analytics: zoneSearchText = newValue
                    }
                }
            }
        }
    }

    var effectiveSearchScope: MacSearchScope {
        let scopes = availableSearchScopes
        if scopes.contains(searchScope) {
            return searchScope
        }
        return scopes.first ?? .allDomains
    }

    var activeSearchPrompt: String {
        switch effectiveSearchScope {
        case .allDomains:
            return L10n.zoneSearchPrompt
        case .currentWorkspace:
            if isShowingWorkers {
                return String(localized: "mac.workers.searchPrompt", defaultValue: "搜索 Worker 脚本")
            }
            switch activePanel {
            case .dns:
                return L10n.dnsSearchPrompt
            case .rules:
                return rulesSurface == .rulesets
                    ? L10n.rulesetsSearchPrompt
                    : String(localized: "mac.pagerules.searchPrompt", defaultValue: "搜索 Page Rules")
            case .overview, .ssl, .analytics:
                return L10n.zoneSearchPrompt
            }
        }
    }

    func focusSearch(scope: MacSearchScope) {
        if availableSearchScopes.contains(scope) {
            searchScope = scope
        } else if let fallback = availableSearchScopes.first {
            searchScope = fallback
        }
        isSearchPresented = true
    }

    func selectZone(_ zoneID: String, panel: MacZonePanel? = nil) {
        sidebarSelection = .zone(zoneID)
        if let panel {
            activePanel = panel
        }
    }

    func selectWorkers() {
        sidebarSelection = .workers
    }

    func selectAssistant() {
        sidebarSelection = .assistant
    }

    func triggerRefresh() {
        refreshTrigger = UUID()
    }

    func clearWorkspaceSelections() {
        selectedDNSRecordIDs.removeAll()
        selectedPhaseRuleIDs.removeAll()
        selectedPageRuleID = nil
        selectedWorkerID = nil
    }

    func resetForAccountChange(defaultZoneID: String?, defaultPanel: MacZonePanel) {
        clearWorkspaceSelections()
        zoneSearchText = ""
        dnsSearchText = ""
        rulesSearchText = ""
        workersSearchText = ""
        dnsFilterType = nil
        dnsProxyFilter = .all
        selectedWorkersAccountID = nil
        activeSheet = nil
        pendingPurgeAllZone = nil
        pendingDeleteDNSRecords = nil
        pendingDeletePhaseRule = nil
        pendingDeletePageRule = nil
        if !isStandaloneZoneWindow {
            sidebarSelection = defaultZoneID.map { .zone($0) }
            activePanel = defaultPanel
        }
        syncSearchScopeForCurrentContext()
    }

    func showToast(
        _ message: String,
        systemImage: String = "checkmark.circle.fill",
        tone: MacStatusPalette.Tone = .positive,
        duration: Duration = .seconds(2.4)
    ) {
        toastDismissTask?.cancel()
        toast = MacToastState(message: message, systemImage: systemImage, tone: tone)
        toastDismissTask = Task { [weak self] in
            try? await Task.sleep(for: duration)
            guard !Task.isCancelled else { return }
            self?.toast = nil
        }
    }

    func dismissToast() {
        toastDismissTask?.cancel()
        toast = nil
    }

    func prepareBINDExport(zoneName: String, content: String) {
        exportDocument = BINDZoneDocument(content: content)
        exportFilename = "\(zoneName)-dns.txt"
        isBINDExporterPresented = true
    }

    // MARK: - Internal State Transitions

    private func handleDestinationChanged() {
        clearWorkspaceSelections()
        dnsFilterType = nil
        dnsProxyFilter = .all
        dnsSearchText = ""
        rulesSearchText = ""
        syncSearchScopeForCurrentContext()
    }

    private func handlePanelChanged() {
        selectedDNSRecordIDs.removeAll()
        selectedPhaseRuleIDs.removeAll()
        selectedPageRuleID = nil
        syncSearchScopeForCurrentContext()
    }

    private func syncSearchScopeForCurrentContext() {
        let scopes = availableSearchScopes
        if scopes.contains(.currentWorkspace) {
            if isStandaloneZoneWindow || searchScope != .allDomains {
                searchScope = .currentWorkspace
            }
        } else {
            searchScope = .allDomains
        }
    }
}
