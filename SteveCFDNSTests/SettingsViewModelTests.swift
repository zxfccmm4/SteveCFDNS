import Foundation
import XCTest
@testable import SteveCFDNS

final class SettingsViewModelTests: XCTestCase {

    override func tearDown() {
        SettingsMockURLProtocol.requestHandler = nil
        super.tearDown()
    }

    @MainActor
    func testLoadProfileSuccessSetsUserProfile() async throws {
        let apiClient = makeClient()
        await apiClient.setToken("test-token")
        let viewModel = SettingsViewModel(apiClient: apiClient)

        let json = """
        {
          "success": true,
          "errors": [],
          "messages": [],
          "result": {
            "id": "u1",
            "email": "user@example.com",
            "username": "user",
            "first_name": "Test",
            "last_name": "User",
            "telephone": null,
            "country": "CN",
            "zipcode": null,
            "suspended": false,
            "two_factor_authentication_enabled": true
          }
        }
        """.data(using: .utf8)!

        SettingsMockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(
                url: try XCTUnwrap(request.url),
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, json)
        }

        await viewModel.loadProfile()

        XCTAssertNotNil(viewModel.userProfile)
        XCTAssertFalse(viewModel.showError)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertEqual(viewModel.userProfile?.username, "user")
    }

    @MainActor
    func testLoadProfileForbiddenShowsUnavailableReason() async {
        let apiClient = makeClient()
        await apiClient.setToken("test-token")
        let viewModel = SettingsViewModel(apiClient: apiClient)

        SettingsMockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(
                url: try XCTUnwrap(request.url),
                statusCode: 403,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, Data("{\"success\":false,\"errors\":[],\"messages\":[],\"result\":null}".utf8))
        }

        await viewModel.loadProfile()

        XCTAssertNil(viewModel.userProfile)
        XCTAssertNotNil(viewModel.profileUnavailableReason)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.showError)
        XCTAssertNil(viewModel.errorMessage)
    }

    private func makeClient() -> CloudflareAPIClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [SettingsMockURLProtocol.self]
        let session = URLSession(configuration: config)
        return CloudflareAPIClient(session: session)
    }
}

private final class SettingsMockURLProtocol: URLProtocol {
    static var requestHandler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let handler = Self.requestHandler else {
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
