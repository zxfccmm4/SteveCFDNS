import XCTest
@testable import SteveCFDNS

@MainActor
final class TokenPermissionRepositoryTests: XCTestCase {

    func testRunChecks_WhenTokenDetailsUnavailable_MarksWriteCapabilitiesUnverified() async throws {
        let repository = makeRepository(
            getTokenDetails: { _ in throw APIError.forbidden() },
            requestProbe: { _ in }
        )

        let results = await repository.runChecks()

        let dnsWrite = try XCTUnwrap(results.first(where: { $0.id == "dns.write" }))
        XCTAssertEqual(dnsWrite.status, .unverified)

        let tokenDetails = try XCTUnwrap(results.first(where: { $0.id == "auth.token.details" }))
        XCTAssertEqual(tokenDetails.status, .unverified)
    }

    func testRunChecks_WhenTokenDetailsMissingPermissionNames_MarksStaticCapabilitiesUnverified() async throws {
        let repository = makeRepository(
            getTokenDetails: { _ in
                TokenDetails(
                    id: "token-1",
                    name: "test",
                    status: "active",
                    policies: [
                        TokenPolicy(
                            id: "policy-1",
                            effect: "allow",
                            permissionGroups: [
                                TokenPermissionGroup(id: "group-1", name: nil),
                            ],
                            resources: [
                                "com.cloudflare.api.account.zone.zone-1": "*",
                                "com.cloudflare.api.account.acc-1": "*",
                            ]
                        ),
                    ]
                )
            },
            requestProbe: { _ in }
        )

        let results = await repository.runChecks()

        let tokenDetails = try XCTUnwrap(results.first(where: { $0.id == "auth.token.details" }))
        XCTAssertEqual(tokenDetails.status, .unverified)

        let dnsWrite = try XCTUnwrap(results.first(where: { $0.id == "dns.write" }))
        XCTAssertEqual(dnsWrite.status, .unverified)
    }

    func testRunChecks_WhenPermissionExistsInTokenDetails_GrantsStaticWriteCapability() async throws {
        let repository = makeRepository(
            getTokenDetails: { _ in
                Self.tokenDetails(permissionNames: ["DNS Write", "API Tokens Write"], zoneId: "zone-1", accountId: "acc-1")
            },
            requestProbe: { _ in }
        )

        let results = await repository.runChecks()

        let dnsWrite = try XCTUnwrap(results.first(where: { $0.id == "dns.write" }))
        XCTAssertEqual(dnsWrite.status, .granted)
    }

    func testRunChecks_WhenPhaseProbeForbidden_ReturnsSkippedForPhaseRead() async throws {
        let repository = makeRepository(
            getTokenDetails: { _ in
                Self.tokenDetails(permissionNames: ["Origin Rules Read", "API Tokens Write"], zoneId: "zone-1", accountId: "acc-1")
            },
            requestProbe: { endpoint in
                if endpoint.path.contains("/rulesets/phases/http_request_dynamic_redirect/entrypoint") {
                    throw APIError.forbidden()
                }
            }
        )

        let results = await repository.runChecks()

        let redirectRead = try XCTUnwrap(results.first(where: { $0.id == "phase.redirect.read" }))
        XCTAssertEqual(redirectRead.status, .skipped)
    }

    func testRunChecks_WhenProbeForbiddenIndicatesPlanLimit_MapsToSkipped() async throws {
        let repository = makeRepository(
            getTokenDetails: { _ in
                Self.tokenDetails(permissionNames: ["DNS Read", "API Tokens Write"], zoneId: "zone-1", accountId: "acc-1")
            },
            requestProbe: { endpoint in
                if endpoint.path.contains("/dns_records") {
                    throw APIError.forbidden(
                        errors: [
                            APIErrorDetail(code: 10000, message: "This feature is not available on your plan"),
                        ]
                    )
                }
            }
        )

        let results = await repository.runChecks()

        let dnsRead = try XCTUnwrap(results.first(where: { $0.id == "dns.read" }))
        XCTAssertEqual(dnsRead.status, .skipped)
        XCTAssertTrue(dnsRead.detail.hasPrefix(L10n.permissionProbeForbiddenPlanLimited))
    }

    func testRunChecks_WhenProbeForbiddenIndicatesMissingPermission_MapsToDenied() async throws {
        let repository = makeRepository(
            getTokenDetails: { _ in
                Self.tokenDetails(permissionNames: ["DNS Read", "API Tokens Write"], zoneId: "zone-1", accountId: "acc-1")
            },
            requestProbe: { endpoint in
                if endpoint.path.contains("/dns_records") {
                    throw APIError.forbidden(
                        errors: [
                            APIErrorDetail(code: 9109, message: "Missing permission to access this resource"),
                        ]
                    )
                }
            }
        )

        let results = await repository.runChecks()

        let dnsRead = try XCTUnwrap(results.first(where: { $0.id == "dns.read" }))
        XCTAssertEqual(dnsRead.status, .denied)
        XCTAssertTrue(dnsRead.detail.hasPrefix(L10n.permissionProbeForbiddenMissingPermission))
    }

    func testRunChecks_WhenZoneContextUnavailable_StillMatchesSpecificZoneResources() async throws {
        let dependencies = TokenPermissionRepository.Dependencies(
            verifyToken: {
                TokenVerifyResult(id: "token-1", status: "active")
            },
            getTokenDetails: { _ in
                Self.tokenDetails(permissionNames: ["DNS:Edit", "API Tokens Read"], zoneId: "zone-1", accountId: "acc-1")
            },
            listZones: { [] },
            listAccounts: {
                [Account(id: "acc-1", name: "Default", type: nil, settings: nil)]
            },
            requestProbe: { _ in }
        )

        let repository = TokenPermissionRepository(dependencies: dependencies)
        let results = await repository.runChecks()

        let dnsWrite = try XCTUnwrap(results.first(where: { $0.id == "dns.write" }))
        XCTAssertEqual(dnsWrite.status, .granted)
    }

    func testRunChecks_WhenZoneContextUnavailable_MatchesAccountQualifiedZoneResources() async throws {
        let dependencies = TokenPermissionRepository.Dependencies(
            verifyToken: {
                TokenVerifyResult(id: "token-1", status: "active")
            },
            getTokenDetails: { _ in
                Self.tokenDetails(
                    permissionNames: ["DNS:Edit", "API Tokens Read"],
                    zoneId: "zone-1",
                    accountId: "acc-1",
                    resources: [
                        "com.cloudflare.api.account.acc-1.zone.zone-1": "*",
                    ]
                )
            },
            listZones: { [] },
            listAccounts: {
                [Account(id: "acc-1", name: "Default", type: nil, settings: nil)]
            },
            requestProbe: { _ in }
        )

        let repository = TokenPermissionRepository(dependencies: dependencies)
        let results = await repository.runChecks()

        let dnsWrite = try XCTUnwrap(results.first(where: { $0.id == "dns.write" }))
        XCTAssertEqual(dnsWrite.status, .granted)
    }

    func testRunChecks_WhenZoneContextPresent_AccountResourceCanGrantZoneCapability() async throws {
        let dependencies = TokenPermissionRepository.Dependencies(
            verifyToken: {
                TokenVerifyResult(id: "token-1", status: "active")
            },
            getTokenDetails: { _ in
                Self.tokenDetails(
                    permissionNames: ["DNS:Edit", "API Tokens Read"],
                    zoneId: "zone-1",
                    accountId: "acc-1",
                    resources: [
                        "com.cloudflare.api.account.acc-1": "*",
                    ]
                )
            },
            listZones: {
                [Self.sampleZone(id: "zone-1", accountId: "acc-1")]
            },
            listAccounts: {
                [Account(id: "acc-1", name: "Default", type: nil, settings: nil)]
            },
            requestProbe: { _ in }
        )

        let repository = TokenPermissionRepository(dependencies: dependencies)
        let results = await repository.runChecks()

        let dnsWrite = try XCTUnwrap(results.first(where: { $0.id == "dns.write" }))
        XCTAssertEqual(dnsWrite.status, .granted)
    }

    func testRunChecks_WhenZoneContextPointsToDifferentZone_StillGrantsIfPolicyHasAnotherZoneResource() async throws {
        let dependencies = TokenPermissionRepository.Dependencies(
            verifyToken: {
                TokenVerifyResult(id: "token-1", status: "active")
            },
            getTokenDetails: { _ in
                Self.tokenDetails(
                    permissionNames: ["Zone - DNS - Edit", "User - API Tokens - Read"],
                    zoneId: "zone-target",
                    accountId: "acc-1",
                    resources: [
                        "com.cloudflare.api.account.zone.zone-target": "*",
                    ]
                )
            },
            listZones: {
                [Self.sampleZone(id: "zone-other", accountId: "acc-1")]
            },
            listAccounts: {
                [Account(id: "acc-1", name: "Default", type: nil, settings: nil)]
            },
            requestProbe: { _ in }
        )

        let repository = TokenPermissionRepository(dependencies: dependencies)
        let results = await repository.runChecks()

        let dnsWrite = try XCTUnwrap(results.first(where: { $0.id == "dns.write" }))
        XCTAssertEqual(dnsWrite.status, .granted)
    }

    func testRunChecks_WhenProbeUsesFirstZone_OrderPrefersTokenScopedZone() async throws {
        let dependencies = TokenPermissionRepository.Dependencies(
            verifyToken: {
                TokenVerifyResult(id: "token-1", status: "active")
            },
            getTokenDetails: { _ in
                Self.tokenDetails(
                    permissionNames: ["DNS Read", "API Tokens Read"],
                    zoneId: "zone-target",
                    accountId: "acc-1",
                    resources: [
                        "com.cloudflare.api.account.zone.zone-target": "*",
                    ]
                )
            },
            listZones: {
                [
                    Self.sampleZone(id: "zone-other", accountId: "acc-1"),
                    Self.sampleZone(id: "zone-target", accountId: "acc-1"),
                ]
            },
            listAccounts: {
                [Account(id: "acc-1", name: "Default", type: nil, settings: nil)]
            },
            requestProbe: { endpoint in
                if endpoint.path.contains("/dns_records") {
                    if endpoint.path.contains("/zones/zone-target/dns_records") {
                        return
                    }
                    throw APIError.forbidden(errors: [
                        APIErrorDetail(code: 9109, message: "Missing permission to access this resource"),
                    ])
                }
            }
        )

        let repository = TokenPermissionRepository(dependencies: dependencies)
        let results = await repository.runChecks()

        XCTAssertEqual(repository.lastDetectedZoneId, "zone-target")

        let dnsRead = try XCTUnwrap(results.first(where: { $0.id == "dns.read" }))
        XCTAssertNotEqual(dnsRead.status, .failed)
    }

    func testRunChecks_WhenTokenResourcesAreNestedAccountToZoneWildcard_GrantsZoneWrite() async throws {
        let repository = makeRepository(
            getTokenDetails: { _ in
                let json = """
                {
                  "id": "token-1",
                  "name": "test",
                  "status": "active",
                  "policies": [
                    {
                      "id": "policy-1",
                      "effect": "allow",
                      "permission_groups": [
                        { "id": "p-1", "name": "DNS Write" },
                        { "id": "p-2", "name": "API Tokens Read" }
                      ],
                      "resources": {
                        "com.cloudflare.api.account.acc-1": {
                          "com.cloudflare.api.account.zone.*": "*"
                        }
                      }
                    }
                  ]
                }
                """
                return try XCTUnwrap(Self.decodeTokenDetails(json))
            },
            requestProbe: { _ in }
        )

        let results = await repository.runChecks()

        let dnsWrite = try XCTUnwrap(results.first(where: { $0.id == "dns.write" }))
        XCTAssertEqual(dnsWrite.status, .granted)
    }

    func testRunChecks_WhenDenyPolicyContainsPermission_DoesNotGrantFromDenyPolicy() async throws {
        let repository = makeRepository(
            getTokenDetails: { _ in
                TokenDetails(
                    id: "token-1",
                    name: "test",
                    status: "active",
                    policies: [
                        TokenPolicy(
                            id: "policy-deny",
                            effect: "deny",
                            permissionGroups: [
                                TokenPermissionGroup(id: "p-1", name: "DNS Write"),
                            ],
                            resources: [
                                "com.cloudflare.api.account.zone.zone-1": "*",
                            ]
                        ),
                        TokenPolicy(
                            id: "policy-allow",
                            effect: "allow",
                            permissionGroups: [
                                TokenPermissionGroup(id: "p-2", name: "API Tokens Read"),
                            ],
                            resources: [
                                "com.cloudflare.api.account.zone.zone-1": "*",
                            ]
                        ),
                    ]
                )
            },
            requestProbe: { _ in }
        )

        let results = await repository.runChecks()

        let dnsWrite = try XCTUnwrap(results.first(where: { $0.id == "dns.write" }))
        XCTAssertEqual(dnsWrite.status, .denied)
    }

    private func makeRepository(
        getTokenDetails: @escaping @Sendable (String) async throws -> TokenDetails,
        requestProbe: @escaping @Sendable (APIEndpoint) async throws -> Void
    ) -> TokenPermissionRepository {
        let dependencies = TokenPermissionRepository.Dependencies(
            verifyToken: {
                TokenVerifyResult(id: "token-1", status: "active")
            },
            getTokenDetails: getTokenDetails,
            listZones: {
                [Self.sampleZone(id: "zone-1", accountId: "acc-1")]
            },
            listAccounts: {
                [Account(id: "acc-1", name: "Default", type: nil, settings: nil)]
            },
            requestProbe: requestProbe
        )

        return TokenPermissionRepository(dependencies: dependencies)
    }

    nonisolated private static func tokenDetails(
        permissionNames: [String],
        zoneId: String,
        accountId: String,
        resources: [String: String]? = nil
    ) -> TokenDetails {
        let groups = permissionNames.enumerated().map { index, name in
            TokenPermissionGroup(id: "p-\(index)", name: name)
        }

        let resolvedResources = resources ?? [
            "com.cloudflare.api.account.zone.\(zoneId)": "*",
            "com.cloudflare.api.account.\(accountId)": "*",
        ]

        return TokenDetails(
            id: "token-1",
            name: "test",
            status: "active",
            policies: [
                TokenPolicy(
                    id: "policy-1",
                    effect: "allow",
                    permissionGroups: groups,
                    resources: resolvedResources
                ),
            ]
        )
    }

    nonisolated private static func sampleZone(id: String, accountId: String) -> Zone {
        Zone(
            id: id,
            name: "example.com",
            status: .active,
            paused: false,
            type: "full",
            developmentMode: 0,
            nameServers: ["anna.ns.cloudflare.com", "bob.ns.cloudflare.com"],
            originalNameServers: nil,
            modifiedOn: Date(),
            createdOn: Date(),
            expiresOn: nil,
            account: ZoneAccount(id: accountId, name: "Default"),
            plan: nil
        )
    }

    nonisolated private static func decodeTokenDetails(_ json: String) -> TokenDetails? {
        guard let data = json.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(TokenDetails.self, from: data)
    }
}
