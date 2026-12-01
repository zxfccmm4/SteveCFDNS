import Foundation
import XCTest
@testable import SteveCFDNS

@MainActor
final class PageRuleRepositoryTests: XCTestCase {

    override func tearDown() {
        RuleMockURLProtocol.requestHandler = nil
        super.tearDown()
    }

    func testPermissionDeniedStateResetsAfterSuccessfulFetch() async {
        let client = makeClient()
        await client.setToken("test-token")
        let repository = PageRuleRepository(apiClient: client, zoneId: "zone-1")

        RuleMockURLProtocol.requestHandler = { request in
            (
                Self.makeResponse(for: request, statusCode: 403),
                Data("{\"success\":false,\"errors\":[{\"code\":9109,\"message\":\"Missing permission\"}],\"messages\":[],\"result\":null}".utf8)
            )
        }
        await repository.fetchRules()
        XCTAssertTrue(repository.isPermissionDenied)

        let ruleJSON = """
        {
          "id": "rule-1",
          "targets": [],
          "actions": [],
          "status": "active",
          "priority": 1,
          "created_on": "2024-01-01T00:00:00Z",
          "modified_on": "2024-01-01T00:00:00Z"
        }
        """
        RuleMockURLProtocol.requestHandler = { request in
            (
                Self.makeResponse(for: request, statusCode: 200),
                Data("{\"success\":true,\"errors\":[],\"messages\":[],\"result\":[\(ruleJSON)]}".utf8)
            )
        }
        await repository.fetchRules()
        XCTAssertFalse(repository.isPermissionDenied)
        XCTAssertEqual(repository.rules.map(\.id), ["rule-1"])
    }

    private nonisolated static func makeResponse(for request: URLRequest, statusCode: Int) -> HTTPURLResponse {
        HTTPURLResponse(
            url: request.url ?? URL(string: "https://api.cloudflare.com/client/v4/zones/zone-1/pagerules")!,
            statusCode: statusCode,
            httpVersion: nil,
            headerFields: nil
        )!
    }

    private nonisolated func makeClient() -> CloudflareAPIClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [RuleMockURLProtocol.self]
        return CloudflareAPIClient(session: URLSession(configuration: config))
    }
}

private final class RuleMockURLProtocol: URLProtocol {
    static var requestHandler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        do {
            let handler = try XCTUnwrap(Self.requestHandler)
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
