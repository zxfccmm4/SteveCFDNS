import Foundation

@Observable
final class AuthManager {

    private(set) var isAuthenticated = false
    private(set) var accounts: [StoredAccount] = []
    private(set) var currentAccountId: String?

    let keychain: KeychainService
    @ObservationIgnored private let userDefaults: UserDefaults
    @ObservationIgnored private let clearsSharedStateOnLogout: Bool

    var currentAccount: StoredAccount? {
        accounts.first { $0.id == currentAccountId }
    }

    var tokenLabel: String? {
        currentAccount?.label
    }

    var maskedToken: String? {
        guard let id = currentAccountId,
              let token = keychain.getToken(accountId: id),
              token.count > 8 else { return nil }
        return "\(token.prefix(4))...\(token.suffix(4))"
    }

    init(
        keychain: KeychainService = KeychainService(),
        userDefaults: UserDefaults = .standard,
        clearsSharedStateOnLogout: Bool? = nil
    ) {
        self.keychain = keychain
        self.userDefaults = userDefaults
        self.clearsSharedStateOnLogout = clearsSharedStateOnLogout ?? (userDefaults === UserDefaults.standard)
        loadAccounts()
        migrateIfNeeded()
        isAuthenticated = currentAccountId != nil && currentAccount != nil
    }

    func addAccount(token: String, label: String, allowedZoneIds: [String]? = nil) throws {
        let account = StoredAccount(label: label.isEmpty ? L10n.authDefaultAccountLabel : label, allowedZoneIds: allowedZoneIds)
        try keychain.saveToken(token, accountId: account.id)
        accounts.append(account)
        currentAccountId = account.id
        isAuthenticated = true
        saveAccounts()
    }

    func switchAccount(to accountId: String) {
        guard accounts.contains(where: { $0.id == accountId }) else { return }
        currentAccountId = accountId
        saveAccounts()
    }

    func removeAccount(_ accountId: String) {
        keychain.deleteToken(accountId: accountId)
        if clearsSharedStateOnLogout {
            WidgetDataSync.clearAccountData(accountId: accountId)
            CacheManager.shared.clearAccount(scope: accountId)
            PermissionCheckSnapshotStore.clear(accountId: accountId)
        }
        accounts.removeAll { $0.id == accountId }
        if currentAccountId == accountId {
            currentAccountId = accounts.first?.id
        }
        isAuthenticated = currentAccountId != nil
        saveAccounts()
    }

    func updateAccountLabel(_ accountId: String, label: String) {
        guard let index = accounts.firstIndex(where: { $0.id == accountId }) else { return }
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        accounts[index].label = trimmed.isEmpty ? L10n.authDefaultAccountLabel : trimmed
        saveAccounts()
    }

    func currentToken() -> String? {
        guard let id = currentAccountId else { return nil }
        return keychain.getToken(accountId: id)
    }

    nonisolated func getTokenSync() -> String? {
        TokenProvider.currentToken()
    }

    func logout() {
        for account in accounts {
            keychain.deleteToken(accountId: account.id)
            if clearsSharedStateOnLogout {
                CacheManager.shared.clearAccount(scope: account.id)
            }
        }
        keychain.deleteToken()
        if clearsSharedStateOnLogout {
            WidgetDataSync.clearAllWidgetSnapshots()
            CacheManager.shared.clearAll()
            PermissionCheckSnapshotStore.clearAll()
            Task { await AppLogger.shared.clear() }
        }
        accounts = []
        currentAccountId = nil
        isAuthenticated = false
        userDefaults.removeObject(forKey: "storedAccounts")
        userDefaults.removeObject(forKey: "currentAccountId")
    }

    func saveToken(_ token: String, label: String? = nil, allowedZoneIds: [String]? = nil) throws {
        try addAccount(token: token, label: label ?? "", allowedZoneIds: allowedZoneIds)
    }

    func getToken() throws -> String {
        guard let token = currentToken() else {
            throw APIError.noToken
        }
        return token
    }

    private func loadAccounts() {
        if let data = userDefaults.data(forKey: "storedAccounts"),
           let decoded = try? JSONDecoder().decode([StoredAccount].self, from: data) {
            accounts = decoded
        }
        currentAccountId = userDefaults.string(forKey: "currentAccountId")
    }

    private func saveAccounts() {
        if let data = try? JSONEncoder().encode(accounts) {
            userDefaults.set(data, forKey: "storedAccounts")
        }
        if let id = currentAccountId {
            userDefaults.set(id, forKey: "currentAccountId")
        } else {
            userDefaults.removeObject(forKey: "currentAccountId")
        }
    }

    private func migrateIfNeeded() {
        guard accounts.isEmpty, let legacyToken = keychain.getToken() else { return }
        let label = keychain.getTokenLabel() ?? L10n.authDefaultAccountLabel
        let account = StoredAccount(label: label)
        do {
            try keychain.saveToken(legacyToken, accountId: account.id)
            accounts = [account]
            currentAccountId = account.id
            saveAccounts()
            keychain.deleteToken()
        } catch {
            // Keep legacy token as fallback if per-account migration fails
        }
    }
}
