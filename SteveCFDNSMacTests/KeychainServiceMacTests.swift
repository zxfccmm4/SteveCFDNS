import XCTest
@testable import SteveCFDNSMac

final class KeychainServiceMacTests: XCTestCase {

    private var keychain: KeychainService!

    override func setUp() {
        super.setUp()
        keychain = KeychainService(service: "me.surgeee.SteveCFDNS.tests.\(UUID().uuidString)")
    }

    override func tearDown() {
        keychain.deleteToken()
        keychain = nil
        super.tearDown()
    }

    func testLegacyTokenCRUD() throws {
        XCTAssertNil(keychain.getToken())

        try keychain.saveToken("legacy-token-123")
        XCTAssertEqual(keychain.getToken(), "legacy-token-123")

        keychain.deleteToken()
        XCTAssertNil(keychain.getToken())
    }

    func testPerAccountTokenCRUD() throws {
        let accountID = "mac-test-account-\(UUID().uuidString)"

        XCTAssertNil(keychain.getToken(accountId: accountID))

        try keychain.saveToken("account-token-123", accountId: accountID)
        XCTAssertEqual(keychain.getToken(accountId: accountID), "account-token-123")

        keychain.deleteToken(accountId: accountID)
        XCTAssertNil(keychain.getToken(accountId: accountID))
    }

    func testTokenLabelCRUD() throws {
        XCTAssertNil(keychain.getTokenLabel())

        try keychain.saveTokenLabel("Primary")
        XCTAssertEqual(keychain.getTokenLabel(), "Primary")

        keychain.deleteToken()
        XCTAssertNil(keychain.getTokenLabel())
    }
}
