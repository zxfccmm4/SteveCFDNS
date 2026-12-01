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

    func testRequestProbeRejectsUnsuccessfulEnvelope() async {
        let client = makeClient()
        await client.setToken("test-token")

        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(
                url: try XCTUnwrap(request.url),
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (
                response,
                Data("{\"success\":false,\"errors\":[{\"code\":1000,\"message\":\"denied\"}],\"messages\":[],\"result\":null}".utf8)
            )
        }

        do {
            try await client.requestProbe(.verifyToken)
            XCTFail("Expected unsuccessful envelope to fail the probe")
        } catch let error as APIError {
            guard case .serverError(let statusCode, let errors) = error else {
                XCTFail("Unexpected APIError: \(error)")
                return
            }
            XCTAssertEqual(statusCode, 200)
            XCTAssertEqual(errors.first?.message, "denied")
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testBatchDNSRecordsEndpointEncodesDeleteAndCreate() throws {
        let create = DNSRecordCreate(
            type: .A,
            name: "www.example.com",
            content: "192.0.2.10",
            ttl: 300,
            proxied: true,
            priority: nil,
            comment: nil,
            tags: ["owner:web"]
        )
        let body = DNSRecordBatchBody(
            deletes: [DNSRecordBatchDelete(id: "old-record")],
            posts: [create]
        )
        let endpoint = APIEndpoint.batchDNSRecords(zoneId: "zone-1", body: body)

        XCTAssertEqual(endpoint.path, "zones/zone-1/dns_records/batch")
        XCTAssertEqual(endpoint.method, .POST)

        let encodableBody = try XCTUnwrap(endpoint.body)
        let bodyData = try JSONEncoder().encode(encodableBody)
        let payload = try XCTUnwrap(JSONSerialization.jsonObject(with: bodyData) as? [String: Any])
        let deletes = try XCTUnwrap(payload["deletes"] as? [[String: Any]])
        XCTAssertEqual(deletes.first?["id"] as? String, "old-record")
        let posts = try XCTUnwrap(payload["posts"] as? [[String: Any]])
        XCTAssertEqual(posts.first?["tags"] as? [String], ["owner:web"])
    }

    func testSelectiveCachePurgeAndZoneControlEndpoints() throws {
        let purgeBody = PurgeCacheSelectiveBody(
            files: ["https://example.com/app.js"],
            tags: ["v1"],
            hosts: ["cdn.example.com"],
            prefixes: ["example.com/static/"]
        )
        let purgeEndpoint = APIEndpoint.purgeCacheSelective(zoneId: "zone-1", body: purgeBody)
        XCTAssertEqual(purgeEndpoint.path, "zones/zone-1/purge_cache")
        XCTAssertEqual(purgeEndpoint.method, .POST)

        let encodableBody = try XCTUnwrap(purgeEndpoint.body)
        let bodyData = try JSONEncoder().encode(encodableBody)
        let payload = try XCTUnwrap(JSONSerialization.jsonObject(with: bodyData) as? [String: Any])
        XCTAssertEqual(payload["files"] as? [String], ["https://example.com/app.js"])
        XCTAssertEqual(payload["prefixes"] as? [String], ["example.com/static/"])
        XCTAssertEqual(payload["hosts"] as? [String], ["cdn.example.com"])
        XCTAssertEqual(payload["tags"] as? [String], ["v1"])

        let patchZoneEndpoint = APIEndpoint.patchZone(zoneId: "zone-1", paused: true)
        XCTAssertEqual(patchZoneEndpoint.path, "zones/zone-1")
        XCTAssertEqual(patchZoneEndpoint.method, .PATCH)

        let activationEndpoint = APIEndpoint.activationCheckZone(zoneId: "zone-1")
        XCTAssertEqual(activationEndpoint.path, "zones/zone-1/activation_check")
        XCTAssertEqual(activationEndpoint.method, .PUT)

        let tlsSettingEndpoint = APIEndpoint.updateZoneStringSetting(zoneId: "zone-1", settingId: "min_tls_version", value: "1.3")
        XCTAssertEqual(tlsSettingEndpoint.path, "zones/zone-1/settings/min_tls_version")
        XCTAssertEqual(tlsSettingEndpoint.method, .PATCH)
    }

    func testRulesetRateLimitEncodesAndDecodes() throws {
        let rateLimit = RulesetRateLimit(
            characteristics: ["cf.colo.id", "ip.src"],
            period: 60,
            requestsPerPeriod: 100,
            mitigationTimeout: 600,
            countingExpression: "http.response.code eq 429",
            requestsToOrigin: true
        )
        let createBody = RulesetRuleCreateBody(
            action: "block",
            expression: "(http.request.uri.path matches \"^/api/\")",
            description: "API Rate Limit",
            enabled: true,
            actionParameters: nil,
            ratelimit: rateLimit
        )
        let data = try JSONEncoder().encode(createBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let rlDict = try XCTUnwrap(json["ratelimit"] as? [String: Any])
        XCTAssertEqual(rlDict["characteristics"] as? [String], ["cf.colo.id", "ip.src"])
        XCTAssertEqual(rlDict["period"] as? Int, 60)
        XCTAssertEqual(rlDict["requests_per_period"] as? Int, 100)
        XCTAssertEqual(rlDict["mitigation_timeout"] as? Int, 600)
        XCTAssertEqual(rlDict["counting_expression"] as? String, "http.response.code eq 429")
        XCTAssertEqual(rlDict["requests_to_origin"] as? Bool, true)
    }

    func testRDAPDomainResponseAndFlexibleDateParsing() throws {
        let rdapJSON = """
        {
          "ldhName": "8437351.XYZ",
          "events": [
            { "eventAction": "registration", "eventDate": "2025-01-11T19:00:42.0Z" },
            { "eventAction": "expiration", "eventDate": "2035-01-11T23:59:59.0Z" }
          ]
        }
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(RDAPDomainResponse.self, from: rdapJSON)
        let lifecycle = try XCTUnwrap(decoded.toLifecycleResult(fallbackDomain: "8437351.xyz"))
        XCTAssertEqual(lifecycle.domain, "8437351.xyz")
        XCTAssertNotNil(lifecycle.registeredAt)
        XCTAssertNotNil(lifecycle.expiresAt)

        let workerJSON = """
        {"domain":"cloudflare.com","registered_at":"2009-02-17","expires_at":"2033-02-17"}
        """.data(using: .utf8)!
        let workerLifecycle = try JSONDecoder().decode(DomainLifecycleQueryResult.self, from: workerJSON)
        XCTAssertEqual(workerLifecycle.domain, "cloudflare.com")
        XCTAssertNotNil(workerLifecycle.registeredAt)
        XCTAssertNotNil(workerLifecycle.expiresAt)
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
