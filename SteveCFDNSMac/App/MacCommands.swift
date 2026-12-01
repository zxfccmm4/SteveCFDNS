import SwiftUI

extension FocusedValues {
    @Entry var windowCoordinator: MacWindowCoordinator?
}

struct MacAppCommands: Commands {
    let authManager: AuthManager
    let appContainer: MacAppContainer

    @FocusedValue(\.windowCoordinator) private var coordinator
    @Environment(\.openWindow) private var openWindow

    private var selectedZone: Zone? {
        guard let zoneID = coordinator?.selectedZoneID else { return nil }
        return appContainer.zoneListStore.zone(for: zoneID)
    }

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button(String(localized: "mac.menu.newWindow", defaultValue: "新建主窗口")) {
                openWindow(id: MacSceneID.workspace)
            }
            .keyboardShortcut("n", modifiers: [.command, .shift])

            Button(contextCreateTitle) {
                performContextCreate()
            }
            .keyboardShortcut("n", modifiers: [.command])
            .disabled(!authManager.isAuthenticated || coordinator == nil)

            Button(L10n.zoneAddTitle) {
                coordinator?.activeSheet = .addZone
            }
            .keyboardShortcut("n", modifiers: [.command, .option])
            .disabled(!authManager.isAuthenticated || coordinator == nil)

            Divider()

            Button(L10n.dnsImportRecords) {
                coordinator?.isBINDImporterPresented = true
            }
            .keyboardShortcut("i", modifiers: [.command, .shift])
            .disabled(!isInDNSWorkspace)

            Button(L10n.dnsExportRecords) {
                exportCurrentZoneBIND()
            }
            .keyboardShortcut("e", modifiers: [.command, .shift])
            .disabled(!isInDNSWorkspace)
        }

        CommandMenu(String(localized: "mac.menu.navigate", defaultValue: "导航")) {
            Button(String(localized: "mac.menu.quickSwitch", defaultValue: "快速切换域名…")) {
                coordinator?.activeSheet = .quickSwitcher
            }
            .keyboardShortcut("k", modifiers: [.command])
            .disabled(!authManager.isAuthenticated || coordinator == nil || coordinator?.isStandaloneZoneWindow == true)

            Divider()

            Button(MacZonePanel.overview.title) {
                switchPanel(.overview)
            }
            .keyboardShortcut("1", modifiers: [.command])
            .disabled(selectedZone == nil)

            Button(MacZonePanel.dns.title) {
                switchPanel(.dns)
            }
            .keyboardShortcut("2", modifiers: [.command])
            .disabled(selectedZone == nil)

            Button(MacZonePanel.rules.title) {
                switchPanel(.rules)
            }
            .keyboardShortcut("3", modifiers: [.command])
            .disabled(selectedZone == nil)

            Button(MacZonePanel.ssl.title) {
                switchPanel(.ssl)
            }
            .keyboardShortcut("4", modifiers: [.command])
            .disabled(selectedZone == nil)

            Button(MacZonePanel.analytics.title) {
                switchPanel(.analytics)
            }
            .keyboardShortcut("5", modifiers: [.command])
            .disabled(selectedZone == nil)

            Button(L10n.workersTitle) {
                coordinator?.selectWorkers()
            }
            .keyboardShortcut("6", modifiers: [.command])
            .disabled(!authManager.isAuthenticated || coordinator == nil || coordinator?.isStandaloneZoneWindow == true)

            Button(String(localized: "assistant.title", defaultValue: "Cloudflare 助手")) {
                coordinator?.selectAssistant()
            }
            .keyboardShortcut("0", modifiers: [.command])
            .disabled(!authManager.isAuthenticated || coordinator == nil || coordinator?.isStandaloneZoneWindow == true)

            Divider()

            Button(String(localized: "mac.menu.searchWorkspace", defaultValue: "搜索当前工作区")) {
                coordinator?.focusSearch(scope: .currentWorkspace)
            }
            .keyboardShortcut("f", modifiers: [.command])
            .disabled(!authManager.isAuthenticated || coordinator == nil)

            Button(String(localized: "mac.menu.searchAllDomains", defaultValue: "搜索全部域名")) {
                coordinator?.focusSearch(scope: .allDomains)
            }
            .keyboardShortcut("f", modifiers: [.command, .shift])
            .disabled(!authManager.isAuthenticated || coordinator == nil || coordinator?.isStandaloneZoneWindow == true)
        }

        CommandMenu(String(localized: "mac.menu.zone", defaultValue: "域名")) {
            Button(String(localized: "mac.menu.refresh", defaultValue: "刷新当前工作区")) {
                coordinator?.triggerRefresh()
            }
            .keyboardShortcut("r", modifiers: [.command])
            .disabled(!authManager.isAuthenticated || coordinator == nil)

            Button(String(localized: "mac.menu.openZoneInNewWindow", defaultValue: "在新窗口打开当前域名")) {
                if let zone = selectedZone, let coordinator {
                    openWindow(
                        id: MacSceneID.zoneFocus,
                        value: MacZoneWindowPayload(zoneID: zone.id, initialPanel: coordinator.activePanel)
                    )
                }
            }
            .keyboardShortcut("o", modifiers: [.command, .shift])
            .disabled(selectedZone == nil)

            Divider()

            Button(String(localized: "mac.menu.toggleProxy", defaultValue: "切换所选记录代理")) {
                toggleSelectedDNSProxy()
            }
            .keyboardShortcut("p", modifiers: [.command])
            .disabled(!canToggleSelectedDNSProxy)

            Button(String(localized: "mac.menu.editSelected", defaultValue: "编辑所选项")) {
                openSelectedItemEditor()
            }
            .keyboardShortcut("e", modifiers: [.command])
            .disabled(!canEditSelectedItem)

            Button(String(localized: "mac.menu.deleteSelected", defaultValue: "删除所选项")) {
                requestDeleteSelectedItems()
            }
            .keyboardShortcut(.delete, modifiers: [.command])
            .disabled(!canDeleteSelectedItems)

            Divider()

            Button(L10n.zonePurgeAllAction) {
                if let zone = selectedZone {
                    coordinator?.pendingPurgeAllZone = zone
                }
            }
            .keyboardShortcut("k", modifiers: [.command, .option])
            .disabled(selectedZone == nil)

            Button(String(localized: "mac.zone.selectivePurge", defaultValue: "选择性清除缓存…")) {
                if let zone = selectedZone {
                    coordinator?.activeSheet = .selectivePurge(zone)
                }
            }
            .disabled(selectedZone == nil)

            Button(String(localized: "mac.zone.toggleDevMode", defaultValue: "切换开发模式")) {
                toggleDevelopmentMode()
            }
            .disabled(selectedZone == nil)
        }

        CommandMenu(String(localized: "mac.menu.account", defaultValue: "账户")) {
            ForEach(authManager.accounts) { account in
                Button {
                    authManager.switchAccount(to: account.id)
                } label: {
                    if account.id == authManager.currentAccountId {
                        Label(account.label, systemImage: "checkmark")
                    } else {
                        Text(account.label)
                    }
                }
            }

            if !authManager.accounts.isEmpty {
                Divider()
            }

            Button(L10n.accountAddTitle) {
                coordinator?.activeSheet = .addAccount
            }
            .disabled(!authManager.isAuthenticated || coordinator == nil)
        }

        CommandGroup(after: .windowList) {
            Divider()
            Button(String(localized: "mac.menu.assistantWindow", defaultValue: "Cloudflare 助手（独立窗口）")) {
                openWindow(id: MacSceneID.assistant)
            }
            .keyboardShortcut("a", modifiers: [.command, .shift])
            .disabled(!authManager.isAuthenticated)

            Button(String(localized: "mac.diagnostics.title", defaultValue: "诊断与日志")) {
                openWindow(id: MacSceneID.diagnostics)
            }
            .keyboardShortcut("l", modifiers: [.command, .shift])
        }
    }

    // MARK: - Helpers

    private var isInDNSWorkspace: Bool {
        selectedZone != nil && coordinator?.isShowingWorkers == false && coordinator?.activePanel == .dns
    }

    private var contextCreateTitle: String {
        guard let coordinator, !coordinator.isShowingWorkers, selectedZone != nil else {
            return L10n.zoneAddTitle
        }
        switch coordinator.activePanel {
        case .dns:
            return String(localized: "mac.dns.newRecord", defaultValue: "新建 DNS 记录")
        case .rules:
            return coordinator.rulesSurface == .rulesets
                ? L10n.rulesetsRuleCreateTitle
                : String(localized: "mac.pagerules.new", defaultValue: "新建 Page Rule")
        case .overview, .ssl, .analytics:
            return L10n.zoneAddTitle
        }
    }

    private func switchPanel(_ panel: MacZonePanel) {
        guard let coordinator else { return }
        withAnimation(.spring(duration: 0.36, bounce: 0.24)) {
            if coordinator.isShowingWorkers, let firstZone = appContainer.zoneListStore.zones.first {
                coordinator.selectZone(firstZone.id, panel: panel)
            } else {
                coordinator.activePanel = panel
            }
        }
    }

    private func performContextCreate() {
        guard let coordinator else { return }
        guard !coordinator.isShowingWorkers, let zone = selectedZone else {
            coordinator.activeSheet = .addZone
            return
        }
        switch coordinator.activePanel {
        case .dns:
            coordinator.activeSheet = .dnsEditor(zone: zone, record: nil)
        case .rules:
            if coordinator.rulesSurface == .rulesets {
                coordinator.activeSheet = .phaseRuleEditor(zone: zone, phase: coordinator.selectedRulesPhase, rule: nil)
            } else {
                coordinator.activeSheet = .pageRuleEditor(zone: zone, rule: nil)
            }
        case .overview, .ssl, .analytics:
            coordinator.activeSheet = .addZone
        }
    }

    private func exportCurrentZoneBIND() {
        guard let zone = selectedZone, let coordinator else { return }
        let session = appContainer.session(for: zone)
        Task {
            let success = await session.dnsViewModel.exportRecords()
            if success, let url = session.dnsViewModel.exportURL,
               let content = try? String(contentsOf: url, encoding: .utf8) {
                coordinator.prepareBINDExport(zoneName: zone.name, content: content)
            } else if let message = session.dnsViewModel.deleteError {
                coordinator.showToast(message, systemImage: "exclamationmark.triangle.fill", tone: .warning)
            }
        }
    }

    private var selectedDNSRecords: [DNSRecord] {
        guard isInDNSWorkspace, let zone = selectedZone, let coordinator,
              let session = appContainer.existingSession(for: zone.id) else { return [] }
        return session.dnsViewModel.records.filter { coordinator.selectedDNSRecordIDs.contains($0.id) }
    }

    private var canToggleSelectedDNSProxy: Bool {
        selectedDNSRecords.contains { $0.type.supportsProxy }
    }

    private func toggleSelectedDNSProxy() {
        guard let zone = selectedZone, let coordinator else { return }
        let targets = selectedDNSRecords.filter { $0.type.supportsProxy }
        guard !targets.isEmpty else { return }
        let session = appContainer.session(for: zone)

        if targets.count == 1, let single = targets.first {
            Task {
                let ok = await session.dnsViewModel.toggleProxy(record: single)
                if ok {
                    coordinator.showToast(
                        single.proxied ? L10n.dnsProxyOff : L10n.dnsProxyOn
                    )
                }
            }
            return
        }

        let shouldEnable = targets.contains { !$0.proxied }
        Task {
            coordinator.batchOperationInProgress = true
            let outcome = await session.dnsRepository.batchUpdateProxy(records: targets, proxied: shouldEnable)
            coordinator.batchOperationInProgress = false
            if outcome.failed == 0 {
                coordinator.showToast(
                    String(
                        localized: "mac.dns.batchProxySuccess",
                        defaultValue: "已更新 \(outcome.succeeded) 条记录的代理状态"
                    )
                )
            } else {
                coordinator.showToast(
                    outcome.firstErrorMessage ?? L10n.error,
                    systemImage: "exclamationmark.triangle.fill",
                    tone: .warning
                )
            }
        }
    }

    private var canEditSelectedItem: Bool {
        guard let coordinator, let zone = selectedZone, !coordinator.isShowingWorkers,
              let session = appContainer.existingSession(for: zone.id) else { return false }
        switch coordinator.activePanel {
        case .dns:
            return coordinator.selectedDNSRecordIDs.count == 1
        case .rules:
            if coordinator.rulesSurface == .rulesets {
                return coordinator.selectedPhaseRuleIDs.count == 1
            }
            return coordinator.selectedPageRuleID != nil
                && session.pageRuleViewModel.rules.contains(where: { $0.id == coordinator.selectedPageRuleID })
        default:
            return false
        }
    }

    private func openSelectedItemEditor() {
        guard let coordinator, let zone = selectedZone else { return }
        let session = appContainer.session(for: zone)
        switch coordinator.activePanel {
        case .dns:
            if coordinator.selectedDNSRecordIDs.count == 1,
               let id = coordinator.selectedDNSRecordIDs.first,
               let record = session.dnsViewModel.records.first(where: { $0.id == id }) {
                coordinator.activeSheet = .dnsEditor(zone: zone, record: record)
            }
        case .rules:
            if coordinator.rulesSurface == .rulesets,
               coordinator.selectedPhaseRuleIDs.count == 1,
               let id = coordinator.selectedPhaseRuleIDs.first,
               let rule = session.phaseRulesViewModel(for: coordinator.selectedRulesPhase).rules.first(where: { $0.id == id }) {
                coordinator.activeSheet = .phaseRuleEditor(zone: zone, phase: coordinator.selectedRulesPhase, rule: rule)
            } else if coordinator.rulesSurface == .pageRules,
                      let id = coordinator.selectedPageRuleID,
                      let rule = session.pageRuleViewModel.rules.first(where: { $0.id == id }) {
                coordinator.activeSheet = .pageRuleEditor(zone: zone, rule: rule)
            }
        default:
            break
        }
    }

    private var canDeleteSelectedItems: Bool {
        guard let coordinator, selectedZone != nil, !coordinator.isShowingWorkers else { return false }
        switch coordinator.activePanel {
        case .dns:
            return !coordinator.selectedDNSRecordIDs.isEmpty
        case .rules:
            return coordinator.rulesSurface == .rulesets
                ? coordinator.selectedPhaseRuleIDs.count == 1
                : coordinator.selectedPageRuleID != nil
        default:
            return false
        }
    }

    private func requestDeleteSelectedItems() {
        guard let coordinator, let zone = selectedZone else { return }
        let session = appContainer.session(for: zone)
        switch coordinator.activePanel {
        case .dns:
            let targets = selectedDNSRecords
            if !targets.isEmpty {
                coordinator.pendingDeleteDNSRecords = (zone, targets)
            }
        case .rules:
            if coordinator.rulesSurface == .rulesets,
               let id = coordinator.selectedPhaseRuleIDs.first,
               let rule = session.phaseRulesViewModel(for: coordinator.selectedRulesPhase).rules.first(where: { $0.id == id }) {
                coordinator.pendingDeletePhaseRule = (zone, coordinator.selectedRulesPhase, rule)
            } else if coordinator.rulesSurface == .pageRules,
                      let id = coordinator.selectedPageRuleID,
                      let rule = session.pageRuleViewModel.rules.first(where: { $0.id == id }) {
                coordinator.pendingDeletePageRule = (zone, rule)
            }
        default:
            break
        }
    }

    private func toggleDevelopmentMode() {
        guard let zone = selectedZone, let coordinator else { return }
        let session = appContainer.session(for: zone)
        Task {
            await session.detailViewModel.loadIfNeeded()
            await session.detailViewModel.toggleDevelopmentMode()
            if let updated = session.detailViewModel.zone {
                appContainer.zoneListStore.updateZone(updated)
                coordinator.showToast(
                    updated.developmentMode > 0
                        ? String(localized: "mac.zone.devModeOn", defaultValue: "开发模式已开启")
                        : String(localized: "mac.zone.devModeOff", defaultValue: "开发模式已关闭")
                )
            }
        }
    }
}
