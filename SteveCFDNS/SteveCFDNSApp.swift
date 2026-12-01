import SwiftUI
import SwiftData
import OSLog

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
        .modelContainer(SwiftDataStoreBootstrap.makeModelContainer())
    }
}

private enum SwiftDataStoreBootstrap {
    private static let logger = Logger(subsystem: "SteveCFDNS", category: "SwiftData")
    private static let modelTypes: [any PersistentModel.Type] = [CachedZone.self, CachedDNSRecord.self]
    private static let isRunningTests: Bool = {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
            || NSClassFromString("XCTestCase") != nil
    }()

    static func makeModelContainer() -> ModelContainer {
        if isRunningTests {
            logger.info("Using in-memory SwiftData store for XCTest host")
            return fallbackInMemoryContainer()
        }

        do {
            let schema = Schema(modelTypes)
            let storeURL = try persistentStoreURL()
            let configuration = ModelConfiguration("SteveCFDNSCache", schema: schema, url: storeURL)
            logger.info("SwiftData store URL: \(storeURL.path(percentEncoded: false), privacy: .public)")
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            logger.error("SwiftData persistent store init failed, using in-memory fallback: \(error.localizedDescription, privacy: .public)")
            return fallbackInMemoryContainer()
        }
    }

    private static func persistentStoreURL() throws -> URL {
        guard let applicationSupportURL = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else {
            throw CocoaError(.fileNoSuchFile)
        }

        let directory = applicationSupportURL.appendingPathComponent("SwiftData", isDirectory: true)
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        return directory.appendingPathComponent("default.store", isDirectory: false)
    }

    private static func fallbackInMemoryContainer() -> ModelContainer {
        let schema = Schema(modelTypes)
        let configuration = ModelConfiguration(
            "SteveCFDNSCache-InMemory",
            schema: schema,
            isStoredInMemoryOnly: true
        )
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Unable to create in-memory SwiftData container: \(error.localizedDescription)")
        }
    }
}

private struct AppRootView: View {

    @Environment(\.modelContext) private var modelContext
    @Environment(AuthManager.self) private var authManager
    @State private var didPerformStartupTasks = false
    private let isRunningTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        || NSClassFromString("XCTestCase") != nil
    private static let logger = Logger(subsystem: "SteveCFDNS", category: "Bootstrap")

    var body: some View {
        Group {
            if isRunningTests {
                Color.clear
            } else {
                ContentView()
            }
        }
        .task {
            await performStartupTasksIfNeeded()
        }
    }

    @MainActor
    private func performStartupTasksIfNeeded() async {
        guard !didPerformStartupTasks else { return }
        didPerformStartupTasks = true

        guard !isRunningTests else { return }

        CacheManager.shared.configure(context: modelContext)
        await DebugTokenBootstrap.importTokenIfNeeded(
            authManager: authManager,
            logger: Self.logger
        )
    }
}
