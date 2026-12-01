import Foundation

/// Resolves the token for the currently selected account without requiring
/// every view to push a token into the API client.
nonisolated enum TokenProvider {
    private static let currentAccountIdKey = "currentAccountId"

    static func currentAccountId() -> String? {
        UserDefaults.standard.string(forKey: currentAccountIdKey)
    }

    static func currentToken() -> String? {
        let keychain = KeychainService()
        guard let accountId = currentAccountId(),
              !accountId.isEmpty else {
            return keychain.getToken()
        }
        return keychain.getToken(accountId: accountId)
    }
}
