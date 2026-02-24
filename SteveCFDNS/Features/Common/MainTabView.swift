import SwiftUI

// MARK: - Main Tab View

struct MainTabView: View {

    @Environment(AuthManager.self) private var authManager
    @Environment(\.apiClient) private var apiClient
    @Environment(\.scenePhase) private var scenePhase
    @State private var zoneRepository: ZoneRepository?
    @State private var previousAccountId: String?

    var body: some View {
        TabView {
            if let repository = zoneRepository {
                NavigationStack {
                    ZoneListView(repository: repository)
                        .navigationTitle(L10n.mainZoneManagement)
                        .navigationDestination(for: Zone.self) { zone in
                            ZoneDetailView(zone: zone, repository: repository)
                        }
                }
                .tabItem {
                    Label(L10n.mainTabZones, systemImage: "globe")
                }
            }

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label(L10n.mainTabSettings, systemImage: "gearshape")
            }
        }
        .task {
            if zoneRepository == nil {
                if let token = authManager.currentToken() {
                    await apiClient.setToken(token)
                }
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
        .onChange(of: authManager.currentAccountId) { _, newId in
            guard let newId, newId != previousAccountId else { return }
            previousAccountId = newId
            if let token = authManager.currentToken() {
                Task {
                    await apiClient.setToken(token)
                    let allowedIds = authManager.accounts.first { $0.id == newId }?.allowedZoneIds
                    zoneRepository?.updateScope(newId, allowedZoneIds: allowedIds)
                    await zoneRepository?.refresh()
                }
            }
            triggerWidgetRefreshIfNeeded()
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            triggerWidgetRefreshIfNeeded()
        }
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
