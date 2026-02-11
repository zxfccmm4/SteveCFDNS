import XCTest
@testable import SteveCFDNS

final class KeychainServiceTests: XCTestCase {

    private let keychain = KeychainService()
    private var originalToken: String?
    private var originalLabel: String?

    override func setUp() {
        super.setUp()
        originalToken = keychain.getToken()
        originalLabel = keychain.getTokenLabel()
        keychain.deleteToken()
    }

    override func tearDown() {
        keychain.deleteToken()
        if let originalToken {
            try? keychain.saveToken(originalToken)
        }
        if let originalLabel {
            try? keychain.saveTokenLabel(originalLabel)
        }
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
        let accountId = "test-account-\(UUID().uuidString)"

        XCTAssertNil(keychain.getToken(accountId: accountId))

        try keychain.saveToken("account-token-123", accountId: accountId)
        XCTAssertEqual(keychain.getToken(accountId: accountId), "account-token-123")

        keychain.deleteToken(accountId: accountId)
        XCTAssertNil(keychain.getToken(accountId: accountId))
    }

    func testTokenLabelCRUD() throws {
        XCTAssertNil(keychain.getTokenLabel())

        try keychain.saveTokenLabel("Primary")
        XCTAssertEqual(keychain.getTokenLabel(), "Primary")

        keychain.deleteToken()
        XCTAssertNil(keychain.getTokenLabel())
    }
}
