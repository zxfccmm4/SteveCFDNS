import XCTest
@testable import SteveCFDNSMac

final class AuthManagerMacTests: XCTestCase {

    private var suiteName: String!
    private var defaults: UserDefaults!
    private var keychain: KeychainService!

    override func setUp() {
        super.setUp()
        suiteName = "com.surgeee.stevecfdns.mac.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        keychain = KeychainService(service: "me.surgeee.SteveCFDNS.tests.\(UUID().uuidString)")
    }

    override func tearDown() {
        keychain.deleteToken()
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        keychain = nil
        super.tearDown()
    }

    @MainActor
    func testAddAccountStoresTokenAndSetsAuthenticated() throws {
        let manager = AuthManager(keychain: keychain, userDefaults: defaults)

        try manager.addAccount(token: "test-token-abc", label: "Mac Account")

        XCTAssertTrue(manager.isAuthenticated)
        XCTAssertEqual(manager.accounts.count, 1)
        XCTAssertEqual(manager.accounts.first?.label, "Mac Account")
        XCTAssertEqual(manager.currentToken(), "test-token-abc")

        manager.logout()
    }

    @MainActor
    func testAccountsPersistAcrossInstances() throws {
        let manager1 = AuthManager(keychain: keychain, userDefaults: defaults)
        try manager1.addAccount(token: "persist-token", label: "Persistent")
        let accountID = try XCTUnwrap(manager1.currentAccountId)

        let manager2 = AuthManager(keychain: keychain, userDefaults: defaults)

        XCTAssertTrue(manager2.isAuthenticated)
        XCTAssertEqual(manager2.accounts.count, 1)
        XCTAssertEqual(manager2.accounts.first?.label, "Persistent")
        XCTAssertEqual(manager2.currentAccountId, accountID)
        XCTAssertEqual(manager2.currentToken(), "persist-token")

        manager2.logout()
    }

    @MainActor
    func testLogoutClearsAccountsAndTokens() throws {
        let manager = AuthManager(keychain: keychain, userDefaults: defaults)

        try manager.addAccount(token: "token-1", label: "One")
        let firstID = try XCTUnwrap(manager.currentAccountId)
        try manager.addAccount(token: "token-2", label: "Two")
        let secondID = manager.accounts.last?.id

        manager.logout()

        XCTAssertFalse(manager.isAuthenticated)
        XCTAssertTrue(manager.accounts.isEmpty)
        XCTAssertNil(manager.currentAccountId)
        XCTAssertNil(manager.currentToken())
        XCTAssertNil(keychain.getToken(accountId: firstID))
        XCTAssertNil(secondID.flatMap { keychain.getToken(accountId: $0) })
        XCTAssertNil(defaults.data(forKey: "storedAccounts"))
        XCTAssertNil(defaults.string(forKey: "currentAccountId"))
    }
}
