import SwiftUI
import SwiftData

@main
struct SteveCFDNSApp: App {

    // MARK: - State

    @State private var authManager = AuthManager()

    // MARK: - Scene

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .environment(authManager)
        }
        .modelContainer(for: [CachedZone.self, CachedDNSRecord.self])
    }
}

private struct AppRootView: View {

    @Environment(\.modelContext) private var modelContext

    var body: some View {
        ContentView()
            .task {
                CacheManager.shared.configure(context: modelContext)
            }
    }
}
