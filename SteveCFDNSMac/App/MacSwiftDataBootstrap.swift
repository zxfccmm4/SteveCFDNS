import Foundation
import OSLog
import SwiftData

enum MacSwiftDataBootstrap {
    private static let logger = Logger(subsystem: "com.surgeee.stevecfdns.mac", category: "SwiftData")
    private static let modelTypes: [any PersistentModel.Type] = [CachedZone.self, CachedDNSRecord.self]

    static let isRunningTests: Bool = {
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
            let configuration = ModelConfiguration("SteveCFDNSMacCache", schema: schema, url: storeURL)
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

        let directory = applicationSupportURL.appendingPathComponent("SteveCFDNSMac/SwiftData", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent("default.store", isDirectory: false)
    }

    private static func fallbackInMemoryContainer() -> ModelContainer {
        let schema = Schema(modelTypes)
        let configuration = ModelConfiguration(
            "SteveCFDNSMacCache-InMemory",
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
