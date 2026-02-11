import Foundation

@Observable
final class AuthManager {

    private(set) var isAuthenticated = false
    private(set) var accounts: [StoredAccount] = []
    private(set) var currentAccountId: String?

    let keychain: KeychainService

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

    init(keychain: KeychainService = KeychainService()) {
        self.keychain = keychain
        loadAccounts()
        migrateIfNeeded()
        isAuthenticated = currentAccountId != nil && currentAccount != nil
    }

    func addAccount(token: String, label: String) throws {
        let account = StoredAccount(label: label.isEmpty ? "默认账户" : label)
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
        accounts.removeAll { $0.id == accountId }
        if currentAccountId == accountId {
            currentAccountId = accounts.first?.id
        }
        isAuthenticated = currentAccountId != nil
        saveAccounts()
    }

    func currentToken() -> String? {
        guard let id = currentAccountId else { return nil }
        return keychain.getToken(accountId: id)
    }

    nonisolated func getTokenSync() -> String? {
        let defaults = UserDefaults.standard
        guard let id = defaults.string(forKey: "currentAccountId") else {
            return keychain.getToken()
        }
        return keychain.getToken(accountId: id)
    }

    func logout() {
        for account in accounts {
            keychain.deleteToken(accountId: account.id)
        }
        keychain.deleteToken()
        accounts = []
        currentAccountId = nil
        isAuthenticated = false
        UserDefaults.standard.removeObject(forKey: "storedAccounts")
        UserDefaults.standard.removeObject(forKey: "currentAccountId")
    }

    func saveToken(_ token: String, label: String? = nil) throws {
        try addAccount(token: token, label: label ?? "")
    }

    func getToken() throws -> String {
        guard let token = currentToken() else {
            throw APIError.noToken
        }
        return token
    }

    private func loadAccounts() {
        if let data = UserDefaults.standard.data(forKey: "storedAccounts"),
           let decoded = try? JSONDecoder().decode([StoredAccount].self, from: data) {
            accounts = decoded
        }
        currentAccountId = UserDefaults.standard.string(forKey: "currentAccountId")
    }

    private func saveAccounts() {
        if let data = try? JSONEncoder().encode(accounts) {
            UserDefaults.standard.set(data, forKey: "storedAccounts")
        }
        if let id = currentAccountId {
            UserDefaults.standard.set(id, forKey: "currentAccountId")
        } else {
            UserDefaults.standard.removeObject(forKey: "currentAccountId")
        }
    }

    private func migrateIfNeeded() {
        guard accounts.isEmpty, let legacyToken = keychain.getToken() else { return }
        let label = keychain.getTokenLabel() ?? "默认账户"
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
