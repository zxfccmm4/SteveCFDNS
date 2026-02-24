import Foundation
import XCTest
@testable import SteveCFDNS

final class CloudflareAPIClientTests: XCTestCase {

    override func tearDown() {
        MockURLProtocol.requestHandler = nil
        super.tearDown()
    }

    func testRequestDecodesSuccessResponse() async throws {
        let client = makeClient()
        await client.setToken("test-token")

        let json = """
        {
          "success": true,
          "errors": [],
          "messages": [],
          "result": {
            "id": "abc",
            "status": "active"
          }
        }
        """.data(using: .utf8)!

        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(
                url: try XCTUnwrap(request.url),
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, json)
        }

        let result: APIResponse<TokenVerifyResult> = try await client.request(.verifyToken)
        XCTAssertTrue(result.success)
        XCTAssertEqual(result.result.status, "active")
    }

    func testRequestMaps403ToForbiddenError() async {
        let client = makeClient()
        await client.setToken("test-token")

        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(
                url: try XCTUnwrap(request.url),
                statusCode: 403,
                httpVersion: nil,
                headerFields: nil
            )!
            return (
                response,
                Data("{\"success\":false,\"errors\":[{\"code\":9109,\"message\":\"Missing permission\"}],\"messages\":[],\"result\":null}".utf8)
            )
        }

        do {
            let _: APIResponse<[Zone]> = try await client.request(.listZones(page: 1, perPage: 1))
            XCTFail("Expected forbidden error")
        } catch let error as APIError {
            guard case .forbidden(let errors) = error else {
                XCTFail("Unexpected APIError: \(error)")
                return
            }
            XCTAssertEqual(errors.first?.code, 9109)
            XCTAssertEqual(errors.first?.message, "Missing permission")
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    private func makeClient() -> CloudflareAPIClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        let session = URLSession(configuration: config)
        return CloudflareAPIClient(session: session)
    }
}

private final class MockURLProtocol: URLProtocol {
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
