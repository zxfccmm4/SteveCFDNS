import AssistantUI
import SwiftUI

struct MainTabView: View {

    @Environment(AuthManager.self) private var authManager
    @Environment(\.apiClient) private var apiClient
    @Environment(\.scenePhase) private var scenePhase
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif
    @State private var zoneRepository: ZoneRepository?
    @State private var previousAccountId: String?
    @State private var selectedTab = MainTab.zones
    @State private var zonesPath = NavigationPath()
    @Namespace private var zonesZoomNamespace

    var body: some View {
        tabs
            .task {
                if zoneRepository == nil {
                    zoneRepository = ZoneRepository(
                        apiClient: apiClient,
                        cacheManager: .shared,
                        cacheScopeKey: authManager.currentAccountId,
                        allowedZoneIds: authManager.currentAccount?.allowedZoneIds
                    )
                    previousAccountId = authManager.currentAccountId
                }
                triggerWidgetRefreshIfNeeded()
            }
            .onChange(of: authManager.currentAccountId) { _, newID in
                handleAccountChange(to: newID)
            }
            .onChange(of: scenePhase) { _, newPhase in
                guard newPhase == .active else { return }
                triggerWidgetRefreshIfNeeded()
            }
    }

    @available(iOS 18, macOS 15, *)
    private var assistantTabRole: TabRole? {
        if #available(iOS 27, macOS 27, *) {
            return .prominent
        }
        return nil
    }

    @ViewBuilder
    private var tabs: some View {
        if #available(iOS 18, macOS 15, *) {
            TabView(selection: $selectedTab) {
                Tab(value: MainTab.zones) {
                    if let repository = zoneRepository {
                        zonesStack(repository: repository)
                    } else {
                        NavigationStack {
                            ProgressView()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .navigationTitle(L10n.mainZoneManagement)
                        }
                    }
                } label: {
                    Label(L10n.mainTabZones, systemImage: "globe")
                }

                Tab(value: MainTab.settings) {
                    NavigationStack {
                        SettingsView()
                    }
                } label: {
                    Label(L10n.mainTabSettings, systemImage: "gearshape")
                }

                Tab(value: MainTab.assistant, role: assistantTabRole) {
                    assistantTabContent
                } label: {
                    Label(L10n.mainTabAssistant, systemImage: "sparkles")
                }
            }
            .tabViewStyle(.sidebarAdaptable)
            .adaptiveTabBarMinimizeOnScrollDown()
            #if os(iOS)
            .assistantBottomAccessory(
                assistant: CloudflareAssistantController.shared.manager,
                isEnabled: isCompactAssistantAccessoryEnabled
            ) {
                selectedTab = .assistant
            }
            #endif
        } else {
            legacyTabView
        }
    }

    private var isCompactAssistantAccessoryEnabled: Bool {
        #if os(iOS)
        return selectedTab != .assistant && horizontalSizeClass == .compact
        #else
        return false
        #endif
    }

    @ViewBuilder
    private var legacyTabView: some View {
        TabView(selection: $selectedTab) {
            Group {
                if let repository = zoneRepository {
                    zonesStack(repository: repository)
                } else {
                    NavigationStack {
                        ProgressView()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .navigationTitle(L10n.mainZoneManagement)
                    }
                }
            }
            .tabItem {
                Label(L10n.mainTabZones, systemImage: "globe")
            }
            .tag(MainTab.zones)

            assistantTabContent
                .tabItem {
                    Label(L10n.mainTabAssistant, systemImage: "sparkles")
                }
                .tag(MainTab.assistant)

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label(L10n.mainTabSettings, systemImage: "gearshape")
            }
            .tag(MainTab.settings)
        }
    }

    @ViewBuilder
    private func zonesStack(repository: ZoneRepository) -> some View {
        NavigationStack(path: $zonesPath) {
            ZoneListView(repository: repository, zoomNamespace: zonesZoomNamespace)
                .navigationTitle(L10n.mainZoneManagement)
                .navigationDestination(for: AppRoute.self) { route in
                    routeDestination(route, repository: repository)
                        .adaptiveZoomNavigationTransition(sourceID: route, in: zonesZoomNamespace)
                }
        }
    }

    /// Renders the Cloudflare AI Assistant powered by AssistantKit / AssistantUI.
    @ViewBuilder
    private var assistantTabContent: some View {
        let controller = CloudflareAssistantController.shared
        #if os(iOS)
        AssistantIOSView(
            assistant: controller.manager,
            leadingComposerSettings: {
                CloudflareZoneScopePicker(controller: controller)
            },
            extraAttachActions: { EmptyView() },
            welcomeSubtitle: {
                Text(String(localized: "assistant.welcome.subtitle", defaultValue: "查询域名、DNS、SSL/TLS、WAF 与流量，写操作需内联审批"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        )
        .assistantTheme(CloudflareAssistantController.appTheme)
        .task(id: authManager.currentAccountId) {
            controller.configure(apiClient: apiClient, zones: zoneRepository?.zones ?? [])
            await controller.refreshAvailableZonesIfNeeded()
        }
        .onChange(of: zoneRepository?.zones ?? []) { _, updated in
            if !updated.isEmpty {
                controller.updateAvailableZones(updated)
            }
        }
        #else
        AssistantMacView(
            assistant: controller.manager,
            scopeToolbarContent: {
                CloudflareZoneScopePicker(controller: controller)
            },
            leadingComposerSettings: { EmptyView() },
            extraAttachActions: { EmptyView() },
            welcomeSubtitle: { EmptyView() }
        )
        .assistantTheme(CloudflareAssistantController.appTheme)
        #endif
    }

    @ViewBuilder
    private func routeDestination(
        _ route: AppRoute,
        repository: ZoneRepository
    ) -> some View {
        switch route {
        case .zone(let id, let name):
            ZoneDetailView(
                zoneID: id,
                zoneName: name,
                repository: repository,
                zoomNamespace: zonesZoomNamespace
            )
        case .dns(let zoneID, _):
            DNSRecordListView(
                repository: DNSRecordRepository(
                    apiClient: apiClient,
                    zoneId: zoneID,
                    cacheManager: .shared,
                    cacheScopeKey: repository.cacheScopeKey
                )
            )
        case .ssl(let zoneID):
            SSLSettingsView(
                repository: SSLSettingsRepository(apiClient: apiClient, zoneId: zoneID)
            )
        case .firewall(let zoneID):
            PhaseRulesListView(
                apiClient: apiClient,
                zoneId: zoneID,
                phase: .firewallCustom
            )
        case .analytics(let zoneID):
            AnalyticsView(
                repository: AnalyticsRepository(apiClient: apiClient, zoneId: zoneID)
            )
        case .rules(let zoneID):
            RulesOverviewView(zoneId: zoneID, apiClient: apiClient)
        case .workers(_, let accountID):
            WorkerListView(
                repository: WorkerRepository(apiClient: apiClient, accountId: accountID)
            )
        }
    }

    private func handleAccountChange(to newID: String?) {
        guard let newID, newID != previousAccountId else { return }
        previousAccountId = newID
        let allowedIDs = authManager.accounts.first { $0.id == newID }?.allowedZoneIds
        zoneRepository?.updateScope(newID, allowedZoneIds: allowedIDs)
        zonesPath = NavigationPath()

        Task {
            await zoneRepository?.refresh()
        }
        triggerWidgetRefreshIfNeeded()
    }

    private func triggerWidgetRefreshIfNeeded() {
        let accounts = authManager.accounts.compactMap { account -> WidgetRefreshAccount? in
            guard let token = authManager.keychain.getToken(accountId: account.id),
                  !token.isEmpty else {
                return nil
            }
            return WidgetRefreshAccount(id: account.id, label: account.label, token: token)
        }

        Task {
            await WidgetRefreshCoordinator.shared.refreshAllAccountsIfNeeded(accounts: accounts)
        }
    }
}

private enum MainTab: Hashable {
    case zones
    case assistant
    case settings
}
