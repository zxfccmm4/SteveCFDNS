import SwiftUI

// MARK: - Main Tab View

struct MainTabView: View {

    @Environment(AuthManager.self) private var authManager
    @Environment(\.apiClient) private var apiClient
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
                    cacheScopeKey: authManager.currentAccountId
                )
                previousAccountId = authManager.currentAccountId
            }
        }
        .onChange(of: authManager.currentAccountId) { _, newId in
            guard let newId, newId != previousAccountId else { return }
            previousAccountId = newId
            if let token = authManager.currentToken() {
                Task {
                    await apiClient.setToken(token)
                    await zoneRepository?.refresh()
                }
            }
        }
    }
}
