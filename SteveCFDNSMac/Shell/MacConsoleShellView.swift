import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct MacConsoleShellView: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(MacAppContainer.self) private var appContainer
    @Environment(\.openWindow) private var openWindow

    @AppStorage(MacPreferencesKey.defaultZonePanel)
    private var defaultZonePanelRaw = MacZonePanel.dns.rawValue

    @State private var coordinator = MacWindowCoordinator(
        initialDestination: nil,
        initialPanel: MacZonePanel(
            rawValue: UserDefaults.standard.string(forKey: MacPreferencesKey.defaultZonePanel) ?? ""
        ) ?? .dns,
        isStandaloneZoneWindow: false
    )
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    private var store: MacZoneListStore {
        appContainer.zoneListStore
    }

    private var selectedZone: Zone? {
        guard let zoneID = coordinator.selectedZoneID else { return nil }
        return store.zone(for: zoneID)
    }

    private var windowTitle: String {
        if coordinator.isShowingAssistant {
            return String(localized: "assistant.title", defaultValue: "Cloudflare 助手")
        }
        if coordinator.isShowingWorkers {
            return L10n.workersTitle
        }
        return selectedZone?.name ?? "SteveCFDNS"
    }

    private var windowSubtitle: String {
        if coordinator.isShowingAssistant {
            return CloudflareAssistantController.shared.activeProviderLabel
        }
        if coordinator.isShowingWorkers {
            return authManager.currentAccount?.label ?? ""
        }
        guard let zone = selectedZone else {
            return authManager.currentAccount?.label ?? ""
        }
        var parts: [String] = [zone.plan?.name ?? L10n.zonePlanFree]
        if zone.paused {
            parts.append(L10n.zonePaused)
        } else {
            parts.append(zone.status.displayName)
        }
        if zone.developmentMode > 0 {
            parts.append(String(localized: "mac.zone.devModeShort", defaultValue: "开发模式"))
        }
        return parts.joined(separator: " · ")
    }

    private var searchBinding: Binding<String> {
        Binding(
            get: { coordinator.activeSearchText },
            set: { coordinator.activeSearchText = $0 }
        )
    }

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            MacSidebarView(coordinator: coordinator)
                .navigationSplitViewColumnWidth(min: 232, ideal: 264, max: 320)
        } detail: {
            detailContent
                .frame(minWidth: 640, maxWidth: .infinity, maxHeight: .infinity)
                .navigationTitle(windowTitle)
                .navigationSubtitle(windowSubtitle)
                .toolbarTitleMenu {
                    if let zone = selectedZone, !coordinator.isShowingWorkers {
                        MacZoneTitleMenuContent(
                            zone: zone,
                            coordinator: coordinator,
                            appContainer: appContainer,
                            allowOpenNewWindow: true,
                            openWindow: openWindow
                        )
                    }
                }
        }
        .navigationSplitViewStyle(.balanced)
        .searchable(
            text: searchBinding,
            isPresented: $coordinator.isSearchPresented,
            placement: .toolbar,
            prompt: Text(coordinator.activeSearchPrompt)
        )
        .searchScopes($coordinator.searchScope, activation: .onSearchPresentation) {
            ForEach(coordinator.availableSearchScopes) { scope in
                Text(scope.title).tag(scope)
            }
        }
        .toolbar {
            MacWindowToolbar(
                authManager: authManager,
                coordinator: coordinator,
                onOpenAssistant: openAssistantWindow,
                onOpenDiagnostics: { openWindow(id: MacSceneID.diagnostics) }
            )
        }
        .inspector(isPresented: $coordinator.isInspectorPresented) {
            MacInspectorHostView(
                coordinator: coordinator,
                selectedZone: selectedZone
            )
            .inspectorColumnWidth(min: 280, ideal: 320, max: 380)
        }
        .focusedSceneValue(\.windowCoordinator, coordinator)
        .modifier(
            MacWindowSharedPresentations(
                coordinator: coordinator,
                appContainer: appContainer,
                selectedZone: selectedZone
            )
        )
        .onAppear {
            ensureValidSelection()
        }
        .onChange(of: store.zones) { _, _ in
            ensureValidSelection()
        }
        .onChange(of: appContainer.sessionGeneration) { _, _ in
            let defaultPanel = MacZonePanel(rawValue: defaultZonePanelRaw) ?? .dns
            coordinator.resetForAccountChange(
                defaultZoneID: store.zones.first?.id,
                defaultPanel: defaultPanel
            )
        }
        .onChange(of: coordinator.refreshTrigger) { _, _ in
            Task { await performActiveRefresh() }
        }
    }

    @ViewBuilder
    private var detailContent: some View {
        if coordinator.isShowingAssistant {
            MacAssistantWindowView(isEmbedded: true)
        } else if coordinator.isShowingWorkers {
            MacWorkersWorkspaceView(coordinator: coordinator)
        } else if let zone = selectedZone {
            MacZoneDetailContentRouter(
                zone: zone,
                session: appContainer.session(for: zone),
                coordinator: coordinator,
                onExportBIND: exportSelectedZoneBIND
            )
        } else if store.isLoading {
            VStack(spacing: 12) {
                ProgressView()
                Text(L10n.loading)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ContentUnavailableView {
                Label(
                    String(localized: "mac.empty.selectZone.title", defaultValue: "选择一个域名开始管理"),
                    systemImage: "globe"
                )
            } description: {
                Text(
                    store.zones.isEmpty
                        ? String(localized: "mac.empty.noZones.desc", defaultValue: "当前账户下暂无可用域名，可点击左侧「+」添加域名。")
                        : String(localized: "mac.empty.selectZone.desc", defaultValue: "从左侧侧边栏选择域名，或按 ⌘K 快速跳转。")
                )
            } actions: {
                if store.zones.isEmpty {
                    Button(L10n.zoneAddTitle) {
                        coordinator.activeSheet = .addZone
                    }
                    .buttonStyle(.glassProminent)
                }
            }
        }
    }

    private func ensureValidSelection() {
        if coordinator.isShowingWorkers || coordinator.isShowingAssistant { return }
        if let selectedID = coordinator.selectedZoneID, store.zone(for: selectedID) != nil {
            return
        }
        if let first = store.zones.first {
            coordinator.sidebarSelection = .zone(first.id)
        } else {
            coordinator.sidebarSelection = nil
        }
    }

    private func openAssistantWindow() {
        if coordinator.isShowingAssistant {
            openWindow(id: MacSceneID.assistant)
        } else {
            coordinator.selectAssistant()
        }
    }

    private func exportSelectedZoneBIND() {
        guard let zone = selectedZone else { return }
        let session = appContainer.session(for: zone)
        Task {
            let success = await session.dnsViewModel.exportRecords()
            if success, let url = session.dnsViewModel.exportURL,
               let content = try? String(contentsOf: url, encoding: .utf8) {
                coordinator.prepareBINDExport(zoneName: zone.name, content: content)
            } else if let err = session.dnsViewModel.deleteError {
                coordinator.showToast(err, systemImage: "exclamationmark.triangle.fill", tone: .warning)
            }
        }
    }

    private func performActiveRefresh() async {
        if coordinator.isShowingWorkers {
            let accountID = coordinator.selectedWorkersAccountID ?? store.mergedAccounts.first?.id
            if let accountID {
                await appContainer.workerViewModel(for: accountID).refresh()
            } else {
                await store.refresh()
            }
            return
        }

        guard let zone = selectedZone else {
            await store.refresh()
            return
        }

        let session = appContainer.session(for: zone)
        switch coordinator.activePanel {
        case .overview:
            await session.detailViewModel.refresh(forceLifecycle: true)
            if let updated = session.detailViewModel.zone {
                store.updateZone(updated)
            }
        case .dns:
            await session.dnsViewModel.refresh()
        case .rules:
            if coordinator.rulesSurface == .rulesets {
                async let overview: Void = session.rulesOverviewViewModel.refresh()
                async let phase: Void = session.phaseRulesViewModel(for: coordinator.selectedRulesPhase).refresh()
                _ = await (overview, phase)
            } else {
                await session.pageRuleViewModel.refresh()
            }
        case .ssl:
            await session.sslViewModel.load()
        case .analytics:
            await session.analyticsViewModel.load()
        }
    }
}

/// Shared detail workspace router attaching the floating macOS 26 Liquid Glass `MacZoneCommandHeader`.
struct MacZoneDetailContentRouter: View {
    let zone: Zone
    let session: MacZoneSessionStore
    @Bindable var coordinator: MacWindowCoordinator
    let onExportBIND: () -> Void

    var body: some View {
        Group {
            switch coordinator.activePanel {
            case .overview:
                MacZoneOverviewView(
                    zone: zone,
                    viewModel: session.detailViewModel,
                    coordinator: coordinator
                )
            case .dns:
                MacDNSWorkspaceView(
                    zone: zone,
                    repository: session.dnsRepository,
                    viewModel: session.dnsViewModel,
                    coordinator: coordinator
                )
            case .rules:
                MacRulesWorkspaceView(
                    zone: zone,
                    session: session,
                    coordinator: coordinator
                )
            case .ssl:
                MacSSLWorkspaceView(
                    zone: zone,
                    viewModel: session.sslViewModel,
                    coordinator: coordinator
                )
            case .analytics:
                MacAnalyticsWorkspaceView(
                    zone: zone,
                    viewModel: session.analyticsViewModel,
                    coordinator: coordinator
                )
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            MacZoneCommandHeader(
                zone: zone,
                session: session,
                coordinator: coordinator,
                onExportBIND: onExportBIND
            )
        }
    }
}

/// Shared title-bar dropdown menu actions for the active Zone.
struct MacZoneTitleMenuContent: View {
    let zone: Zone
    @Bindable var coordinator: MacWindowCoordinator
    let appContainer: MacAppContainer
    let allowOpenNewWindow: Bool
    let openWindow: OpenWindowAction

    var body: some View {
        Button {
            MacClipboard.copy(zone.name)
            coordinator.showToast("\(L10n.copied): \(zone.name)")
        } label: {
            Label(
                String(localized: "mac.zone.copyName", defaultValue: "复制域名"),
                systemImage: "doc.on.doc"
            )
        }

        if let url = URL(string: "https://dash.cloudflare.com/\(zone.account.id)/\(zone.name)") {
            Button {
                NSWorkspace.shared.open(url)
            } label: {
                Label(
                    String(localized: "mac.zone.openInCloudflare", defaultValue: "在 Cloudflare Dashboard 打开"),
                    systemImage: "safari"
                )
            }
        }

        if allowOpenNewWindow {
            Button {
                openWindow(
                    id: MacSceneID.zoneFocus,
                    value: MacZoneWindowPayload(zoneID: zone.id, initialPanel: coordinator.activePanel)
                )
            } label: {
                Label(
                    String(localized: "mac.zone.openInNewWindow", defaultValue: "在新窗口打开"),
                    systemImage: "macwindow.badge.plus"
                )
            }
        }

        Divider()

        Button {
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
        } label: {
            Label(
                String(localized: "mac.zone.toggleDevMode", defaultValue: "切换开发模式"),
                systemImage: "hammer"
            )
        }

        Button {
            coordinator.pendingPurgeAllZone = zone
        } label: {
            Label(L10n.zonePurgeAllAction, systemImage: "trash")
        }
    }
}

/// Shared modal sheets, BIND file import/export, confirmation dialogs, and Liquid Glass toast overlay.
struct MacWindowSharedPresentations: ViewModifier {
    @Bindable var coordinator: MacWindowCoordinator
    let appContainer: MacAppContainer
    let selectedZone: Zone?

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let toast = coordinator.toast {
                    MacGlassToastBanner(
                        message: toast.message,
                        systemImage: toast.systemImage,
                        tone: toast.tone
                    )
                    .padding(.bottom, 18)
                    .onTapGesture {
                        coordinator.dismissToast()
                    }
                }
            }
            .animation(.snappy(duration: 0.22), value: coordinator.toast)
            .sheet(item: $coordinator.activeSheet) { sheet in
                sheetContent(for: sheet)
            }
            .fileImporter(
                isPresented: $coordinator.isBINDImporterPresented,
                allowedContentTypes: [.plainText, .data],
                allowsMultipleSelection: false
            ) { result in
                handleBINDImport(result)
            }
            .fileExporter(
                isPresented: $coordinator.isBINDExporterPresented,
                document: coordinator.exportDocument,
                contentType: .plainText,
                defaultFilename: coordinator.exportFilename
            ) { result in
                switch result {
                case .success(let url):
                    coordinator.showToast(
                        String(
                            localized: "mac.dns.exportSaved",
                            defaultValue: "已导出至 \(url.lastPathComponent)"
                        )
                    )
                case .failure(let error):
                    coordinator.showToast(
                        error.localizedDescription,
                        systemImage: "exclamationmark.triangle.fill",
                        tone: .warning
                    )
                }
            }
            .confirmationDialog(
                L10n.zonePurgeAllAction,
                isPresented: Binding(
                    get: { coordinator.pendingPurgeAllZone != nil },
                    set: { if !$0 { coordinator.pendingPurgeAllZone = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let zone = coordinator.pendingPurgeAllZone {
                    Button(L10n.zonePurgeAllAction, role: .destructive) {
                        coordinator.pendingPurgeAllZone = nil
                        Task {
                            let session = appContainer.session(for: zone)
                            await session.detailViewModel.purgeCache()
                            if session.detailViewModel.showPurgeSuccess {
                                coordinator.showToast("\(L10n.zoneCacheClearedTitle): \(zone.name)")
                            } else if let error = session.detailViewModel.errorMessage {
                                coordinator.showToast(error, systemImage: "exclamationmark.triangle.fill", tone: .critical)
                            }
                        }
                    }
                }
                Button(L10n.cancel, role: .cancel) {
                    coordinator.pendingPurgeAllZone = nil
                }
            } message: {
                if let zone = coordinator.pendingPurgeAllZone {
                    Text(
                        String(
                            localized: "mac.zone.purgeAllConfirm",
                            defaultValue: "确定要清除 \(zone.name) 的全部边缘缓存吗？"
                        )
                    )
                }
            }
            .confirmationDialog(
                String(localized: "mac.dns.deleteConfirmTitle", defaultValue: "确认删除 DNS 记录？"),
                isPresented: Binding(
                    get: { coordinator.pendingDeleteDNSRecords != nil },
                    set: { if !$0 { coordinator.pendingDeleteDNSRecords = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let payload = coordinator.pendingDeleteDNSRecords {
                    Button(L10n.delete, role: .destructive) {
                        coordinator.pendingDeleteDNSRecords = nil
                        deleteDNSRecords(payload.records, in: payload.zone)
                    }
                }
                Button(L10n.cancel, role: .cancel) {
                    coordinator.pendingDeleteDNSRecords = nil
                }
            } message: {
                if let payload = coordinator.pendingDeleteDNSRecords {
                    if payload.records.count == 1, let record = payload.records.first {
                        Text("\(record.type.rawValue) \(record.name) → \(record.content)")
                    } else {
                        Text(
                            String(
                                localized: "mac.dns.batchDeleteConfirm",
                                defaultValue: "将永久删除选中的 \(payload.records.count) 条 DNS 记录。"
                            )
                        )
                    }
                }
            }
            .confirmationDialog(
                L10n.delete,
                isPresented: Binding(
                    get: { coordinator.pendingDeletePhaseRule != nil },
                    set: { if !$0 { coordinator.pendingDeletePhaseRule = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let payload = coordinator.pendingDeletePhaseRule {
                    Button(L10n.delete, role: .destructive) {
                        coordinator.pendingDeletePhaseRule = nil
                        Task {
                            let session = appContainer.session(for: payload.zone)
                            let vm = session.phaseRulesViewModel(for: payload.phase)
                            await vm.deleteRule(payload.rule)
                            coordinator.selectedPhaseRuleIDs.remove(payload.rule.id)
                            await session.rulesOverviewViewModel.refresh()
                            if !vm.showActionError {
                                coordinator.showToast(
                                    String(localized: "mac.rules.deleted", defaultValue: "规则已删除")
                                )
                            }
                        }
                    }
                }
                Button(L10n.cancel, role: .cancel) {
                    coordinator.pendingDeletePhaseRule = nil
                }
            } message: {
                Text(L10n.rulesetsRuleDeleteConfirmMessage)
            }
            .confirmationDialog(
                L10n.delete,
                isPresented: Binding(
                    get: { coordinator.pendingDeletePageRule != nil },
                    set: { if !$0 { coordinator.pendingDeletePageRule = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let payload = coordinator.pendingDeletePageRule {
                    Button(L10n.delete, role: .destructive) {
                        coordinator.pendingDeletePageRule = nil
                        Task {
                            let session = appContainer.session(for: payload.zone)
                            await session.pageRuleViewModel.deleteRule(payload.rule)
                            if coordinator.selectedPageRuleID == payload.rule.id {
                                coordinator.selectedPageRuleID = nil
                            }
                            if !session.pageRuleViewModel.showDeleteError {
                                coordinator.showToast(
                                    String(localized: "mac.pagerules.deleted", defaultValue: "Page Rule 已删除")
                                )
                            }
                        }
                    }
                }
                Button(L10n.cancel, role: .cancel) {
                    coordinator.pendingDeletePageRule = nil
                }
            } message: {
                if let payload = coordinator.pendingDeletePageRule {
                    Text(payload.rule.targetURL)
                }
            }
    }

    @ViewBuilder
    private func sheetContent(for sheet: MacWindowSheet) -> some View {
        switch sheet {
        case .addZone:
            MacAddZoneSheet { createdDomain in
                coordinator.showToast(
                    String(localized: "mac.zone.added", defaultValue: "已添加域名 \(createdDomain)")
                )
            }
        case .addAccount:
            MacAddAccountSheet {
                coordinator.showToast(
                    String(localized: "mac.account.added", defaultValue: "账户已添加并切换")
                )
            }
        case .quickSwitcher:
            MacQuickZoneSwitcherSheet(coordinator: coordinator)
        case .selectivePurge(let zone):
            let session = appContainer.session(for: zone)
            MacSelectivePurgeSheet(
                zone: zone,
                viewModel: session.detailViewModel,
                onSuccess: {
                    coordinator.showToast(
                        String(localized: "mac.zone.selectivePurgeSuccess", defaultValue: "已提交选择性缓存清除")
                    )
                }
            )
        case .dnsEditor(let zone, let record):
            let session = appContainer.session(for: zone)
            MacDNSRecordEditorSheet(
                repository: session.dnsRepository,
                record: record
            ) {
                coordinator.showToast(
                    record == nil
                        ? String(localized: "mac.dns.created", defaultValue: "DNS 记录已创建")
                        : String(localized: "mac.dns.updated", defaultValue: "DNS 记录已更新")
                )
            }
        case .phaseRuleEditor(let zone, let phase, let rule):
            let session = appContainer.session(for: zone)
            MacPhaseRuleEditorSheet(
                zone: zone,
                phase: phase,
                initialRule: rule,
                apiClient: appContainer.apiClient,
                viewModel: session.phaseRulesViewModel(for: phase),
                overviewViewModel: session.rulesOverviewViewModel
            ) {
                coordinator.showToast(
                    rule == nil
                        ? String(localized: "mac.rules.created", defaultValue: "规则已创建")
                        : String(localized: "mac.rules.updated", defaultValue: "规则已更新")
                )
            }
        case .phaseRuleReorder(let zone, let phase):
            let session = appContainer.session(for: zone)
            MacPhaseRuleReorderSheet(
                phase: phase,
                viewModel: session.phaseRulesViewModel(for: phase)
            ) {
                coordinator.showToast(
                    String(localized: "mac.rules.reordered", defaultValue: "规则执行顺序已保存")
                )
            }
        case .pageRuleEditor(let zone, let rule):
            let session = appContainer.session(for: zone)
            MacPageRuleEditorSheet(
                repository: session.pageRuleRepository,
                rule: rule
            ) {
                Task { await session.pageRuleViewModel.refresh() }
                coordinator.showToast(
                    rule == nil
                        ? String(localized: "mac.pagerules.created", defaultValue: "Page Rule 已创建")
                        : String(localized: "mac.pagerules.updated", defaultValue: "Page Rule 已更新")
                )
            }
        }
    }

    private func handleBINDImport(_ result: Result<[URL], Error>) {
        guard let zone = selectedZone else { return }
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            let session = appContainer.session(for: zone)
            Task {
                let ok = await session.dnsViewModel.importRecords(from: url)
                if ok {
                    coordinator.showToast(L10n.dnsImportSuccessMessage)
                } else if let err = session.dnsViewModel.deleteError {
                    coordinator.showToast(err, systemImage: "exclamationmark.triangle.fill", tone: .warning)
                }
            }
        case .failure(let error):
            coordinator.showToast(
                error.localizedDescription,
                systemImage: "exclamationmark.triangle.fill",
                tone: .warning
            )
        }
    }

    private func deleteDNSRecords(_ records: [DNSRecord], in zone: Zone) {
        let session = appContainer.session(for: zone)
        let ids = records.map(\.id)
        Task {
            coordinator.batchOperationInProgress = true
            let outcome = await session.dnsRepository.batchDeleteRecords(recordIds: ids)
            coordinator.batchOperationInProgress = false
            coordinator.selectedDNSRecordIDs.subtract(ids)
            if outcome.failed == 0 {
                coordinator.showToast(
                    String(
                        localized: "mac.dns.deletedCount",
                        defaultValue: "已删除 \(outcome.succeeded) 条 DNS 记录"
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
}
