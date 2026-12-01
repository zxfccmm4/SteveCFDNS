import OSLog
import SwiftData
import SwiftUI

struct MacMainWindowView: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(MacAppContainer.self) private var appContainer
    @Environment(\.modelContext) private var modelContext

    @State private var isBootstrapped = false

    private static let logger = Logger(subsystem: "com.surgeee.stevecfdns.mac", category: "Lifecycle")

    var body: some View {
        Group {
            if MacSwiftDataBootstrap.isRunningTests {
                Color.clear
                    .frame(width: 1, height: 1)
            } else if !isBootstrapped {
                MacWorkspaceLoadingView()
            } else if authManager.isAuthenticated {
                MacConsoleShellView()
            } else {
                MacSignInView()
                    .toolbar(.hidden, for: .windowToolbar)
            }
        }
        .frame(minWidth: 820, minHeight: 580)
        .task {
            guard !MacSwiftDataBootstrap.isRunningTests else { return }
            appContainer.cacheManager.configure(context: modelContext)
            await DebugTokenBootstrap.importTokenIfNeeded(
                authManager: authManager,
                logger: Self.logger
            )
            syncAccountScopeIfNeeded()
            isBootstrapped = true
        }
        .onChange(of: authManager.currentAccountId) { _, _ in
            guard !MacSwiftDataBootstrap.isRunningTests, isBootstrapped else { return }
            syncAccountScopeIfNeeded()
        }
        .onChange(of: authManager.isAuthenticated) { _, authenticated in
            guard !MacSwiftDataBootstrap.isRunningTests, isBootstrapped else { return }
            if !authenticated {
                appContainer.resetForLogout()
            } else {
                syncAccountScopeIfNeeded()
            }
        }
        .onChange(of: appContainer.cacheManager.domainLifecycleRevision) { _, _ in
            appContainer.zoneListStore.reloadLifecycleSnapshot()
        }
    }

    private func syncAccountScopeIfNeeded() {
        guard authManager.isAuthenticated, let accountId = authManager.currentAccountId else {
            if appContainer.currentAccountScope != nil {
                appContainer.resetForLogout()
            }
            return
        }
        guard appContainer.currentAccountScope != accountId else { return }
        appContainer.handleAccountChange(
            accountId: accountId,
            allowedZoneIds: authManager.currentAccount?.allowedZoneIds
        )
        Task {
            await appContainer.zoneListStore.loadIfNeeded()
            await appContainer.zoneListStore.autoRefreshIfStale()
        }
    }
}
