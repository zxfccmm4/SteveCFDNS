import Foundation
import XCTest
@testable import SteveCFDNSMac

final class MacLoginFlowTests: XCTestCase {

    private var suiteName: String!
    private var defaults: UserDefaults!
    private var keychain: KeychainService!

    override func setUp() {
        super.setUp()
        suiteName = "com.surgeee.stevecfdns.mac.login.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        keychain = KeychainService(service: "me.surgeee.SteveCFDNS.login.tests.\(UUID().uuidString)")
        MacLoginMockURLProtocol.handler = nil
    }

    override func tearDown() {
        MacLoginMockURLProtocol.handler = nil
        keychain.deleteToken()
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        keychain = nil
        super.tearDown()
    }

    // MARK: - Token Normalization

    func testNormalizeExtractsTokenFromCurlBearerQuotesAndInvisibleChars() {
        let rawToken = "cfut_AbCdEfGhIj1234567890AbCdEfGhIj1234567890_12345678"

        XCTAssertEqual(LoginViewModel.normalizeTokenInput(rawToken), rawToken)
        XCTAssertEqual(LoginViewModel.normalizeTokenInput("  \u{200B}\(rawToken)\u{FEFF}\n "), rawToken)
        XCTAssertEqual(LoginViewModel.normalizeTokenInput("Bearer \(rawToken)"), rawToken)
        XCTAssertEqual(LoginViewModel.normalizeTokenInput("Authorization: Bearer \(rawToken)"), rawToken)
        XCTAssertEqual(LoginViewModel.normalizeTokenInput("\"\(rawToken)\""), rawToken)
        XCTAssertEqual(LoginViewModel.normalizeTokenInput("CLOUDFLARE_API_TOKEN=\"\(rawToken)\""), rawToken)
        XCTAssertEqual(LoginViewModel.normalizeTokenInput("export CF_API_TOKEN='\(rawToken)'"), rawToken)

        let curlSnippet = """
        curl "https://api.cloudflare.com/client/v4/user/tokens/verify" \\
          -H "Authorization: Bearer \(rawToken)"
        """
        XCTAssertEqual(LoginViewModel.normalizeTokenInput(curlSnippet), rawToken)
    }

    func testDetectWarningClassifiesCommonWrongCredentials() {
        XCTAssertEqual(
            LoginViewModel.detectWarning(for: "0123456789abcdef0123456789abcdef01234"),
            .likelyGlobalAPIKey
        )
        XCTAssertEqual(
            LoginViewModel.detectWarning(for: "0123456789abcdef0123456789abcdef"),
            .likelyAccountOrZoneID
        )
        XCTAssertEqual(
            LoginViewModel.detectWarning(for: "v1.0-abc123def456-7890"),
            .likelyOriginCAKey
        )
        XCTAssertEqual(
            LoginViewModel.detectWarning(for: "abc def 123456789012345678901234567890123456"),
            .containsInvalidCharacters
        )
        XCTAssertEqual(
            LoginViewModel.detectWarning(for: "short_token"),
            .tooShort(length: 11)
        )
        XCTAssertNil(
            LoginViewModel.detectWarning(for: "abcdefghij1234567890abcdefghij1234567890")
        )
        XCTAssertNil(
            LoginViewModel.detectWarning(for: "cfat_abcdefghij1234567890abcdefghij1234567890_12345678")
        )
    }

    // MARK: - Error Envelope & error_chain Decoding

    func testAPIErrorDecodesErrorChainEvenWithoutMessagesField() async {
        let client = makeClient()
        await client.setToken("0123456789abcdef0123456789abcdef01234")

        MacLoginMockURLProtocol.handler = { request in
            let response = HTTPURLResponse(
                url: try XCTUnwrap(request.url),
                statusCode: 400,
                httpVersion: nil,
                headerFields: nil
            )!
            let payload = """
            {"success":false,"errors":[{"code":6003,"message":"Invalid request headers","error_chain":[{"code":6111,"message":"Invalid format for Authorization header"}]}],"result":null}
            """
            return (response, Data(payload.utf8))
        }

        do {
            let _: APIResponse<TokenVerifyResult> = try await client.request(.verifyToken)
            XCTFail("Expected HTTP 400 serverError")
        } catch let error as APIError {
            guard case .serverError(let code, let errors) = error else {
                return XCTFail("Unexpected APIError: \(error)")
            }
            XCTAssertEqual(code, 400)
            XCTAssertEqual(errors.first?.allCodes, [6003, 6111])
            XCTAssertTrue(error.localizedDescription.contains("Invalid format for Authorization header"))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    // MARK: - End-to-End Login Flows

    @MainActor
    func testLoginFallsBackToAccountTokenVerificationWhenUserVerifyReturns400() async throws {
        let client = makeClient()
        let authManager = AuthManager(keychain: keychain, userDefaults: defaults)
        let viewModel = LoginViewModel()
        let accountToken = "cfat_abcdefghij1234567890abcdefghij1234567890_12345678"
        viewModel.tokenInput = "Bearer \(accountToken)"
        viewModel.labelInput = "Account Token"

        var requestedPaths: [String] = []
        MacLoginMockURLProtocol.handler = { request in
            let url = try XCTUnwrap(request.url)
            requestedPaths.append(url.path)
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer \(accountToken)")

            switch url.path {
            case "/client/v4/user/tokens/verify":
                let resp = HTTPURLResponse(url: url, statusCode: 400, httpVersion: nil, headerFields: nil)!
                let body = #"{"success":false,"errors":[{"code":1000,"message":"Invalid API Token"}],"messages":[],"result":null}"#
                return (resp, Data(body.utf8))
            case "/client/v4/accounts":
                let resp = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
                let body = #"{"success":true,"errors":[],"messages":[],"result":[{"id":"acc-123","name":"My Org"}]}"#
                return (resp, Data(body.utf8))
            case "/client/v4/accounts/acc-123/tokens/verify":
                let resp = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
                let body = #"{"success":true,"errors":[],"messages":[],"result":{"id":"tok-999","status":"active"}}"#
                return (resp, Data(body.utf8))
            case "/client/v4/accounts/acc-123/tokens/tok-999":
                let resp = HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil, headerFields: nil)!
                let body = #"{"success":false,"errors":[{"code":9109,"message":"Forbidden"}],"messages":[],"result":null}"#
                return (resp, Data(body.utf8))
            default:
                XCTFail("Unexpected request path: \(url.path)")
                let resp = HTTPURLResponse(url: url, statusCode: 404, httpVersion: nil, headerFields: nil)!
                return (resp, Data())
            }
        }

        await viewModel.login(authManager: authManager, apiClient: client)

        XCTAssertTrue(viewModel.loginDidSucceed)
        XCTAssertFalse(viewModel.showError)
        XCTAssertTrue(authManager.isAuthenticated)
        XCTAssertEqual(authManager.currentToken(), accountToken)
        XCTAssertEqual(viewModel.tokenInput, accountToken)
        XCTAssertEqual(
            requestedPaths,
            [
                "/client/v4/user/tokens/verify",
                "/client/v4/accounts",
                "/client/v4/accounts/acc-123/tokens/verify",
                "/client/v4/accounts/acc-123/tokens/tok-999",
            ]
        )

        authManager.logout()
    }

    @MainActor
    func testLoginFallsBackToZonesWhenAccountReadIsForbidden() async throws {
        let client = makeClient()
        let authManager = AuthManager(keychain: keychain, userDefaults: defaults)
        let viewModel = LoginViewModel()
        let zoneScopedToken = "cfat_zzzzzzzzzz1234567890zzzzzzzzzz1234567890_87654321"
        viewModel.tokenInput = zoneScopedToken

        MacLoginMockURLProtocol.handler = { request in
            let url = try XCTUnwrap(request.url)
            switch url.path {
            case "/client/v4/user/tokens/verify":
                let resp = HTTPURLResponse(url: url, statusCode: 401, httpVersion: nil, headerFields: nil)!
                return (resp, Data(#"{"success":false,"errors":[{"code":1000,"message":"Invalid API Token"}],"messages":[],"result":null}"#.utf8))
            case "/client/v4/accounts":
                let resp = HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil, headerFields: nil)!
                return (resp, Data(#"{"success":false,"errors":[{"code":9109,"message":"Forbidden"}],"messages":[],"result":null}"#.utf8))
            case "/client/v4/zones":
                let resp = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
                let body = """
                {
                  "success": true,
                  "errors": [],
                  "messages": [],
                  "result": [{
                    "id": "zone-1",
                    "name": "example.com",
                    "status": "active",
                    "paused": false,
                    "type": "full",
                    "development_mode": 0,
                    "name_servers": ["ns1.cloudflare.com"],
                    "modified_on": "2026-11-22T00:00:00Z",
                    "created_on": "2025-01-01T00:00:00Z",
                    "account": { "id": "acc-zone", "name": "Org" }
                  }]
                }
                """
                return (resp, Data(body.utf8))
            case "/client/v4/accounts/acc-zone/tokens/verify":
                let resp = HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil, headerFields: nil)!
                return (resp, Data(#"{"success":false,"errors":[{"code":9109,"message":"Forbidden"}],"messages":[],"result":null}"#.utf8))
            default:
                XCTFail("Unexpected request path: \(url.path)")
                let resp = HTTPURLResponse(url: url, statusCode: 404, httpVersion: nil, headerFields: nil)!
                return (resp, Data())
            }
        }

        await viewModel.login(authManager: authManager, apiClient: client)

        XCTAssertTrue(viewModel.loginDidSucceed)
        XCTAssertTrue(authManager.isAuthenticated)
        XCTAssertEqual(authManager.currentToken(), zoneScopedToken)

        authManager.logout()
    }

    @MainActor
    func testLoginWithGlobalAPIKeySurfacesActionableWarningAndErrorChain() async {
        let client = makeClient()
        let authManager = AuthManager(keychain: keychain, userDefaults: defaults)
        let viewModel = LoginViewModel()
        viewModel.tokenInput = "0123456789abcdef0123456789abcdef01234"

        MacLoginMockURLProtocol.handler = { request in
            let url = try XCTUnwrap(request.url)
            let resp = HTTPURLResponse(url: url, statusCode: 400, httpVersion: nil, headerFields: nil)!
            let body = #"{"success":false,"errors":[{"code":6003,"message":"Invalid request headers","error_chain":[{"code":6111,"message":"Invalid format for Authorization header"}]}],"messages":[],"result":null}"#
            return (resp, Data(body.utf8))
        }

        await viewModel.login(authManager: authManager, apiClient: client)

        XCTAssertFalse(viewModel.loginDidSucceed)
        XCTAssertTrue(viewModel.showError)
        XCTAssertFalse(authManager.isAuthenticated)
        XCTAssertTrue(viewModel.errorMessage?.contains("Global API Key") == true)
        XCTAssertTrue(viewModel.errorMessage?.contains("Invalid format for Authorization header") == true)
    }

    private func makeClient() -> CloudflareAPIClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MacLoginMockURLProtocol.self]
        return CloudflareAPIClient(session: URLSession(configuration: config))
    }
}

private final class MacLoginMockURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
