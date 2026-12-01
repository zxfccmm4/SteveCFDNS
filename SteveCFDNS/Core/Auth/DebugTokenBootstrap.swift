import Foundation
import OSLog

enum DebugTokenBootstrap {
    private static var defaultDebugLabel: String { L10n.authDebugDefaultLabel }
    private static let isRunningTests =
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        || NSClassFromString("XCTestCase") != nil

    static func importTokenIfNeeded(
        authManager: AuthManager,
        logger: Logger
    ) async {
        #if DEBUG
        guard !isRunningTests else { return }
        guard let token = resolvedToken else { return }

        if let existingToken = authManager.currentToken(),
           !existingToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            logger.info("Skipping debug token import because an account already exists")
            return
        }

        do {
            try authManager.saveToken(token, label: resolvedLabel)
            logger.info("Imported debug token into local testing storage")
        } catch {
            logger.error("Failed to import debug token: \(error.localizedDescription, privacy: .public)")
        }
        #endif
    }

    #if DEBUG
    private static var resolvedToken: String? {
        let environment = ProcessInfo.processInfo.environment

        guard let rawToken = environment["STEVECFDNS_DEBUG_TOKEN"]?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !rawToken.isEmpty else {
            return nil
        }

        return rawToken
    }

    private static var resolvedLabel: String {
        let environment = ProcessInfo.processInfo.environment
        let rawLabel = environment["STEVECFDNS_DEBUG_LABEL"]?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return rawLabel?.isEmpty == false ? rawLabel! : defaultDebugLabel
    }
    #endif
}
