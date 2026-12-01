import XCTest
@testable import SteveCFDNS

final class AuthManagerTests: XCTestCase {

    private var keychain: KeychainService!

    override func setUp() {
        super.setUp()
        keychain = KeychainService()
        cleanupUserDefaults()
    }

    override func tearDown() {
        cleanupUserDefaults()
        super.tearDown()
    }

    // MARK: - Token 存取

    @MainActor
    func testAddAccountStoresTokenAndSetsAuthenticated() throws {
        let manager = AuthManager(keychain: keychain)
        XCTAssertFalse(manager.isAuthenticated)
        XCTAssertTrue(manager.accounts.isEmpty)

        try manager.addAccount(token: "test-token-abc", label: "测试账户")

        XCTAssertTrue(manager.isAuthenticated)
        XCTAssertEqual(manager.accounts.count, 1)
        XCTAssertEqual(manager.accounts.first?.label, "测试账户")
        XCTAssertNotNil(manager.currentAccountId)
        XCTAssertEqual(manager.currentToken(), "test-token-abc")

        manager.logout()
    }

    @MainActor
    func testAddAccountWithEmptyLabelUsesDefault() throws {
        let manager = AuthManager(keychain: keychain)

        try manager.addAccount(token: "token-empty-label", label: "")

        XCTAssertEqual(manager.accounts.first?.label, L10n.authDefaultAccountLabel)

        manager.logout()
    }

    @MainActor
    func testSaveTokenDelegatesToAddAccount() throws {
        let manager = AuthManager(keychain: keychain)

        try manager.saveToken("token-via-save", label: "SaveLabel")

        XCTAssertTrue(manager.isAuthenticated)
        XCTAssertEqual(manager.accounts.count, 1)
        XCTAssertEqual(manager.accounts.first?.label, "SaveLabel")
        XCTAssertEqual(manager.currentToken(), "token-via-save")

        manager.logout()
    }

    @MainActor
    func testGetTokenReturnsCurrentAccountToken() throws {
        let manager = AuthManager(keychain: keychain)

        try manager.addAccount(token: "my-token-123", label: "Account1")

        let token = try manager.getToken()
        XCTAssertEqual(token, "my-token-123")

        manager.logout()
    }

    @MainActor
    func testGetTokenThrowsWhenNoAccount() {
        let manager = AuthManager(keychain: keychain)

        XCTAssertThrowsError(try manager.getToken()) { error in
            guard let apiError = error as? APIError else {
                XCTFail("Expected APIError, got \(type(of: error))")
                return
            }
            if case .noToken = apiError {
                // Expected
            } else {
                XCTFail("Expected .noToken, got \(apiError)")
            }
        }
    }

    @MainActor
    func testMaskedTokenFormat() throws {
        let manager = AuthManager(keychain: keychain)

        try manager.addAccount(token: "abcdefghijklmnop", label: "Test")

        let masked = manager.maskedToken
        XCTAssertNotNil(masked)
        XCTAssertTrue(masked!.hasPrefix("abcd"))
        XCTAssertTrue(masked!.hasSuffix("mnop"))
        XCTAssertTrue(masked!.contains("..."))

        manager.logout()
    }

    // MARK: - 多账户切换

    @MainActor
    func testAddMultipleAccountsAndSwitch() throws {
        let manager = AuthManager(keychain: keychain)

        try manager.addAccount(token: "token-a", label: "Account A")
        let idA = manager.currentAccountId!

        try manager.addAccount(token: "token-b", label: "Account B")
        let idB = manager.currentAccountId!

        // After adding B, current should be B
        XCTAssertEqual(manager.accounts.count, 2)
        XCTAssertEqual(manager.currentAccountId, idB)
        XCTAssertEqual(manager.currentToken(), "token-b")

        // Switch to A
        manager.switchAccount(to: idA)
        XCTAssertEqual(manager.currentAccountId, idA)
        XCTAssertEqual(manager.currentToken(), "token-a")
        XCTAssertEqual(manager.currentAccount?.label, "Account A")

        // Switch back to B
        manager.switchAccount(to: idB)
        XCTAssertEqual(manager.currentAccountId, idB)
        XCTAssertEqual(manager.currentToken(), "token-b")
        XCTAssertEqual(manager.currentAccount?.label, "Account B")

        manager.logout()
    }

    @MainActor
    func testSwitchToNonexistentAccountDoesNothing() throws {
        let manager = AuthManager(keychain: keychain)

        try manager.addAccount(token: "token-x", label: "X")
        let originalId = manager.currentAccountId

        manager.switchAccount(to: "nonexistent-id")
        XCTAssertEqual(manager.currentAccountId, originalId)

        manager.logout()
    }

    @MainActor
    func testCurrentAccountReturnsCorrectStoredAccount() throws {
        let manager = AuthManager(keychain: keychain)

        try manager.addAccount(token: "token-1", label: "First")
        try manager.addAccount(token: "token-2", label: "Second")

        XCTAssertEqual(manager.currentAccount?.label, "Second")

        manager.switchAccount(to: manager.accounts[0].id)
        XCTAssertEqual(manager.currentAccount?.label, "First")

        manager.logout()
    }

    @MainActor
    func testTokenLabelReturnsCurrentAccountLabel() throws {
        let manager = AuthManager(keychain: keychain)

        try manager.addAccount(token: "tok", label: "MyLabel")

        XCTAssertEqual(manager.tokenLabel, "MyLabel")

        manager.logout()
    }

    // MARK: - 账户删除与登出

    @MainActor
    func testRemoveAccountDeletesTokenAndUpdatesState() throws {
        let manager = AuthManager(keychain: keychain)

        try manager.addAccount(token: "token-del", label: "ToDelete")
        let accountId = manager.currentAccountId!

        XCTAssertTrue(manager.isAuthenticated)

        manager.removeAccount(accountId)

        XCTAssertTrue(manager.accounts.isEmpty)
        XCTAssertFalse(manager.isAuthenticated)
        XCTAssertNil(keychain.getToken(accountId: accountId))
    }

    @MainActor
    func testRemoveCurrentAccountFallsBackToFirst() throws {
        let manager = AuthManager(keychain: keychain)

        try manager.addAccount(token: "token-a", label: "A")
        let idA = manager.accounts[0].id

        try manager.addAccount(token: "token-b", label: "B")
        let idB = manager.accounts[1].id

        // Current is B, remove B → should fall back to A
        XCTAssertEqual(manager.currentAccountId, idB)
        manager.removeAccount(idB)

        XCTAssertEqual(manager.accounts.count, 1)
        XCTAssertEqual(manager.currentAccountId, idA)
        XCTAssertTrue(manager.isAuthenticated)
        XCTAssertEqual(manager.currentToken(), "token-a")

        manager.logout()
    }

    @MainActor
    func testRemoveNonCurrentAccountKeepsCurrent() throws {
        let manager = AuthManager(keychain: keychain)

        try manager.addAccount(token: "token-a", label: "A")
        let idA = manager.accounts[0].id

        try manager.addAccount(token: "token-b", label: "B")
        let idB = manager.accounts[1].id

        // Current is B, remove A
        manager.removeAccount(idA)

        XCTAssertEqual(manager.accounts.count, 1)
        XCTAssertEqual(manager.currentAccountId, idB)
        XCTAssertEqual(manager.currentToken(), "token-b")

        manager.logout()
    }

    @MainActor
    func testLogoutClearsEverything() throws {
        let manager = AuthManager(keychain: keychain)

        try manager.addAccount(token: "token-1", label: "One")
        let id1 = manager.accounts[0].id
        try manager.addAccount(token: "token-2", label: "Two")
        let id2 = manager.accounts[1].id

        XCTAssertTrue(manager.isAuthenticated)
        XCTAssertEqual(manager.accounts.count, 2)

        manager.logout()

        XCTAssertFalse(manager.isAuthenticated)
        XCTAssertTrue(manager.accounts.isEmpty)
        XCTAssertNil(manager.currentAccountId)
        XCTAssertNil(manager.currentToken())
        XCTAssertNil(keychain.getToken(accountId: id1))
        XCTAssertNil(keychain.getToken(accountId: id2))
        XCTAssertNil(UserDefaults.standard.data(forKey: "storedAccounts"))
        XCTAssertNil(UserDefaults.standard.string(forKey: "currentAccountId"))
    }

    // MARK: - Label 更新

    @MainActor
    func testUpdateAccountLabel() throws {
        let manager = AuthManager(keychain: keychain)

        try manager.addAccount(token: "tok", label: "Original")
        let accountId = manager.accounts[0].id

        manager.updateAccountLabel(accountId, label: "Updated")
        XCTAssertEqual(manager.accounts[0].label, "Updated")

        manager.logout()
    }

    @MainActor
    func testUpdateAccountLabelEmptyStringUsesDefault() throws {
        let manager = AuthManager(keychain: keychain)

        try manager.addAccount(token: "tok", label: "Something")
        let accountId = manager.accounts[0].id

        manager.updateAccountLabel(accountId, label: "  ")
        XCTAssertEqual(manager.accounts[0].label, L10n.authDefaultAccountLabel)

        manager.logout()
    }

    @MainActor
    func testUpdateAccountLabelNonexistentAccountDoesNothing() throws {
        let manager = AuthManager(keychain: keychain)

        try manager.addAccount(token: "tok", label: "Mine")

        manager.updateAccountLabel("nonexistent", label: "New")
        XCTAssertEqual(manager.accounts[0].label, "Mine")

        manager.logout()
    }

    // MARK: - 迁移逻辑

    @MainActor
    func testMigrateFromLegacyToken() throws {
        // 模拟旧版单 Token 状态
        try keychain.saveToken("legacy-token-12345")
        try keychain.saveTokenLabel("旧账户")

        // 确保 UserDefaults 没有新格式数据
        UserDefaults.standard.removeObject(forKey: "storedAccounts")
        UserDefaults.standard.removeObject(forKey: "currentAccountId")

        let manager = AuthManager(keychain: keychain)

        // 迁移后应有一个账户
        XCTAssertTrue(manager.isAuthenticated)
        XCTAssertEqual(manager.accounts.count, 1)
        XCTAssertEqual(manager.accounts.first?.label, "旧账户")
        XCTAssertNotNil(manager.currentAccountId)

        // 新格式 Token 应可用
        let migratedToken = manager.currentToken()
        XCTAssertEqual(migratedToken, "legacy-token-12345")

        // 旧格式 Token 应已清理
        XCTAssertNil(keychain.getToken())

        manager.logout()
    }

    @MainActor
    func testNoMigrationWhenAccountsExist() throws {
        // 先设置一个旧 Token
        try keychain.saveToken("should-not-migrate")

        // 同时设置新格式的账户数据
        let existingAccount = StoredAccount(label: "Existing")
        try keychain.saveToken("existing-token", accountId: existingAccount.id)
        let accountsData = try JSONEncoder().encode([existingAccount])
        UserDefaults.standard.set(accountsData, forKey: "storedAccounts")
        UserDefaults.standard.set(existingAccount.id, forKey: "currentAccountId")

        let manager = AuthManager(keychain: keychain)

        // 不应触发迁移，应保持现有账户
        XCTAssertEqual(manager.accounts.count, 1)
        XCTAssertEqual(manager.accounts.first?.label, "Existing")
        XCTAssertEqual(manager.currentToken(), "existing-token")

        // 旧 Token 应该仍然在（未被迁移清理）
        XCTAssertNotNil(keychain.getToken())

        manager.logout()
        keychain.deleteToken()
    }

    // MARK: - 持久化与恢复

    @MainActor
    func testAccountsPersistAcrossInstances() throws {
        let manager1 = AuthManager(keychain: keychain)
        try manager1.addAccount(token: "persist-token", label: "Persistent")
        let accountId = manager1.currentAccountId!

        // Create new instance — should load from UserDefaults
        let manager2 = AuthManager(keychain: keychain)

        XCTAssertTrue(manager2.isAuthenticated)
        XCTAssertEqual(manager2.accounts.count, 1)
        XCTAssertEqual(manager2.accounts.first?.label, "Persistent")
        XCTAssertEqual(manager2.currentAccountId, accountId)
        XCTAssertEqual(manager2.currentToken(), "persist-token")

        manager2.logout()
    }

    // MARK: - Helpers

    private func cleanupUserDefaults() {
        UserDefaults.standard.removeObject(forKey: "storedAccounts")
        UserDefaults.standard.removeObject(forKey: "currentAccountId")
        keychain.deleteToken()
    }
}
