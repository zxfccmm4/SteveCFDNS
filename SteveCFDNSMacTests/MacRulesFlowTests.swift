import Foundation
import XCTest
@testable import SteveCFDNSMac

final class MacRulesFlowTests: XCTestCase {

    override func setUp() {
        super.setUp()
        MacRulesMockURLProtocol.handler = nil
    }

    override func tearDown() {
        MacRulesMockURLProtocol.handler = nil
        super.tearDown()
    }

    func testRedirectPhaseUsesZoneDynamicRedirectIdentifier() {
        XCTAssertEqual(RulesetPhase.redirect.rawValue, "http_request_dynamic_redirect")
    }

    @MainActor
    func testFetchRulesTreats404NotFoundAsEmptyAvailablePhase() async {
        let client = makeClient()
        await client.setToken("test-rules-token")

        MacRulesMockURLProtocol.handler = { request in
            let url = try XCTUnwrap(request.url)
            let response = HTTPURLResponse(url: url, statusCode: 404, httpVersion: nil, headerFields: nil)!
            let body = #"{"success":false,"errors":[{"code":20217,"message":"could not find entrypoint ruleset in the http_request_firewall_custom phase"}],"messages":[],"result":null}"#
            return (response, Data(body.utf8))
        }

        let repo = PhaseRulesRepository(apiClient: client, zoneId: "zone-1", phase: .firewallCustom)
        await repo.fetchRules(ignorePermissionCache: true)

        XCTAssertFalse(repo.isPhaseUnavailable, "A 404 entrypoint response means 0 rules exist yet, not that the phase is unavailable.")
        XCTAssertNil(repo.error)
        XCTAssertTrue(repo.rules.isEmpty)
    }

    @MainActor
    func testCreateRuleInitializesEntrypointViaPutWhenGetEntrypointReturns404() async throws {
        let client = makeClient()
        await client.setToken("test-rules-token")

        var recordedMethods: [(String, String)] = []

        MacRulesMockURLProtocol.handler = { request in
            let url = try XCTUnwrap(request.url)
            let method = request.httpMethod ?? "GET"
            recordedMethods.append((method, url.path))

            if method == "GET" && url.path.hasSuffix("/rulesets/phases/http_request_firewall_custom/entrypoint") {
                let response = HTTPURLResponse(url: url, statusCode: 404, httpVersion: nil, headerFields: nil)!
                let body = #"{"success":false,"errors":[{"code":20217,"message":"could not find entrypoint ruleset"}],"messages":[],"result":null}"#
                return (response, Data(body.utf8))
            }

            if method == "PUT" && url.path.hasSuffix("/rulesets/phases/http_request_firewall_custom/entrypoint") {
                let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
                let body = """
                {
                  "success": true,
                  "errors": [],
                  "messages": [],
                  "result": {
                    "id": "rs-created",
                    "name": "default",
                    "kind": "zone",
                    "phase": "http_request_firewall_custom",
                    "rules": [
                      {
                        "id": "rule-1",
                        "action": "block",
                        "expression": "(ip.src eq 1.2.3.4)",
                        "description": "Block bad IP",
                        "enabled": true
                      }
                    ]
                  }
                }
                """
                return (response, Data(body.utf8))
            }

            XCTFail("Unexpected request: \(method) \(url.path)")
            return (HTTPURLResponse(url: url, statusCode: 500, httpVersion: nil, headerFields: nil)!, Data())
        }

        let repo = PhaseRulesRepository(apiClient: client, zoneId: "zone-1", phase: .firewallCustom)
        let createBody = RulesetRuleCreateBody(
            action: "block",
            expression: "(ip.src eq 1.2.3.4)",
            description: "Block bad IP",
            enabled: true,
            actionParameters: nil
        )

        try await repo.createRule(createBody)

        XCTAssertEqual(recordedMethods.count, 2)
        XCTAssertEqual(recordedMethods[0].0, "GET")
        XCTAssertEqual(recordedMethods[1].0, "PUT")
        XCTAssertEqual(repo.rules.count, 1)
        XCTAssertEqual(repo.rules.first?.id, "rule-1")
    }

    @MainActor
    func testFetchRulesTreats403ForbiddenAsPhaseUnavailable() async {
        let client = makeClient()
        await client.setToken("test-rules-token")

        MacRulesMockURLProtocol.handler = { request in
            let url = try XCTUnwrap(request.url)
            let response = HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil, headerFields: nil)!
            let body = #"{"success":false,"errors":[{"code":9109,"message":"Unauthorized to access requested resource"}],"messages":[],"result":null}"#
            return (response, Data(body.utf8))
        }

        let repo = PhaseRulesRepository(apiClient: client, zoneId: "zone-1", phase: .origin)
        await repo.fetchRules(ignorePermissionCache: true)

        XCTAssertTrue(repo.isPhaseUnavailable)
        XCTAssertNotNil(repo.phaseUnavailableMessage)
        XCTAssertNil(repo.error)
    }

    @MainActor
    func testToggleRuleSendsCompleteRuleFieldsToCloudflarePatchEndpoint() async throws {
        let client = makeClient()
        await client.setToken("test-rules-token")

        var capturedPatchPayload: [String: Any]?

        MacRulesMockURLProtocol.handler = { request in
            let url = try XCTUnwrap(request.url)
            let method = request.httpMethod ?? "GET"

            if method == "GET" && url.path.hasSuffix("/rulesets/phases/http_request_firewall_custom/entrypoint") {
                let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
                let body = """
                {
                  "success": true,
                  "errors": [],
                  "messages": [],
                  "result": {
                    "id": "rs-1",
                    "name": "default",
                    "kind": "zone",
                    "phase": "http_request_firewall_custom",
                    "rules": [
                      {
                        "id": "rule-42",
                        "action": "block",
                        "expression": "(http.request.uri.path eq \\"/admin\\")",
                        "description": "Protect admin",
                        "enabled": true
                      }
                    ]
                  }
                }
                """
                return (response, Data(body.utf8))
            }

            if method == "PATCH" && url.path.hasSuffix("/rulesets/rs-1/rules/rule-42") {
                let bodyData = Self.readRequestBody(request)
                if let bodyData,
                   let json = try? JSONSerialization.jsonObject(with: bodyData) as? [String: Any] {
                    capturedPatchPayload = json
                }

                let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
                let body = """
                {
                  "success": true,
                  "errors": [],
                  "messages": [],
                  "result": {
                    "id": "rs-1",
                    "name": "default",
                    "kind": "zone",
                    "phase": "http_request_firewall_custom",
                    "rules": [
                      {
                        "id": "rule-42",
                        "action": "block",
                        "expression": "(http.request.uri.path eq \\"/admin\\")",
                        "description": "Protect admin",
                        "enabled": false
                      }
                    ]
                  }
                }
                """
                return (response, Data(body.utf8))
            }

            XCTFail("Unexpected request: \(method) \(url.path)")
            return (HTTPURLResponse(url: url, statusCode: 500, httpVersion: nil, headerFields: nil)!, Data())
        }

        let repo = PhaseRulesRepository(apiClient: client, zoneId: "zone-1", phase: .firewallCustom)
        let vm = PhaseRulesListViewModel(repository: repo)
        await vm.refresh()
        let rule = try XCTUnwrap(vm.rules.first)

        await vm.toggleRule(rule)

        XCTAssertFalse(vm.showActionError)
        XCTAssertEqual(vm.rules.first?.enabled, false)
        XCTAssertEqual(capturedPatchPayload?["action"] as? String, "block")
        XCTAssertEqual(capturedPatchPayload?["expression"] as? String, #"(http.request.uri.path eq "/admin")"#)
        XCTAssertEqual(capturedPatchPayload?["description"] as? String, "Protect admin")
        XCTAssertEqual(capturedPatchPayload?["enabled"] as? Bool, false)
    }

    @MainActor
    func testOverviewResolvesExactRuleCountsForZoneEntrypointRulesets() async {
        let client = makeClient()
        await client.setToken("test-rules-token")

        MacRulesMockURLProtocol.handler = { request in
            let url = try XCTUnwrap(request.url)

            if url.path == "/client/v4/zones/zone-1/rulesets" {
                let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
                // Matches real Cloudflare listRulesets output where `rules` is omitted.
                let body = """
                {
                  "success": true,
                  "errors": [],
                  "messages": [],
                  "result": [
                    {
                      "id": "rs-waf",
                      "name": "default",
                      "kind": "zone",
                      "phase": "http_request_firewall_custom"
                    },
                    {
                      "id": "rs-managed",
                      "name": "Cloudflare Managed",
                      "kind": "managed",
                      "phase": "http_request_firewall_managed"
                    }
                  ]
                }
                """
                return (response, Data(body.utf8))
            }

            if url.path == "/client/v4/zones/zone-1/rulesets/phases/http_request_firewall_custom/entrypoint" {
                let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
                let body = """
                {
                  "success": true,
                  "errors": [],
                  "messages": [],
                  "result": {
                    "id": "rs-waf",
                    "name": "default",
                    "kind": "zone",
                    "phase": "http_request_firewall_custom",
                    "rules": [
                      { "id": "r1", "action": "block", "expression": "true", "enabled": true },
                      { "id": "r2", "action": "log", "expression": "true", "enabled": false }
                    ]
                  }
                }
                """
                return (response, Data(body.utf8))
            }

            XCTFail("Unexpected request: \(url.path)")
            return (HTTPURLResponse(url: url, statusCode: 404, httpVersion: nil, headerFields: nil)!, Data())
        }

        let overviewVM = RulesOverviewViewModel(apiClient: client, zoneId: "zone-1")
        await overviewVM.load()

        XCTAssertEqual(overviewVM.ruleCount(for: .firewallCustom), 2)
        XCTAssertEqual(overviewVM.ruleCount(for: .security), 2)
        XCTAssertEqual(overviewVM.totalRuleCount, 2)

        overviewVM.updateRuleCount(for: .redirect, count: 3)
        XCTAssertEqual(overviewVM.ruleCount(for: .redirect), 3)
        XCTAssertEqual(overviewVM.totalRuleCount, 5)
    }

    func testClearDeniedCapabilityRemovesSingleEntryWithoutAffectingOtherScopes() {
        let isolatedScope = "rules-test-scope-\(UUID().uuidString)"
        defer { PermissionCheckSnapshotStore.clear(accountId: isolatedScope) }

        PermissionCheckSnapshotStore.save(
            deniedCapabilityIDs: ["phase.firewallCustom.read", "phase.origin.read"],
            checkedAt: Date(),
            accountId: isolatedScope
        )
        XCTAssertTrue(
            PermissionCheckSnapshotStore.hasRecentDeniedCapability(
                id: "phase.firewallCustom.read",
                accountId: isolatedScope
            )
        )

        PermissionCheckSnapshotStore.clearDeniedCapability(
            id: "phase.firewallCustom.read",
            accountId: isolatedScope
        )

        XCTAssertFalse(
            PermissionCheckSnapshotStore.hasRecentDeniedCapability(
                id: "phase.firewallCustom.read",
                accountId: isolatedScope
            )
        )
        XCTAssertTrue(
            PermissionCheckSnapshotStore.hasRecentDeniedCapability(
                id: "phase.origin.read",
                accountId: isolatedScope
            )
        )
    }

    // MARK: - Helpers

    private func makeClient() -> CloudflareAPIClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MacRulesMockURLProtocol.self]
        return CloudflareAPIClient(session: URLSession(configuration: config))
    }

    private static func readRequestBody(_ request: URLRequest) -> Data? {
        if let body = request.httpBody {
            return body
        }
        guard let stream = request.httpBodyStream else { return nil }
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while stream.hasBytesAvailable {
            let count = stream.read(&buffer, maxLength: buffer.count)
            if count <= 0 { break }
            data.append(buffer, count: count)
        }
        return data
    }
}

private final class MacRulesMockURLProtocol: URLProtocol {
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
