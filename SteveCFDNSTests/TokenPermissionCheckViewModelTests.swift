import XCTest
@testable import SteveCFDNS

@MainActor
final class TokenPermissionCheckViewModelTests: XCTestCase {

    func testCopyTextMachineReadable_UsesJSONAndNoTemplateLink() async {
        let repository = makeRepository(
            getTokenDetails: { _ in throw APIError.forbidden() },
            requestProbe: { endpoint in
                if endpoint.path.contains("/dns_records") {
                    throw APIError.forbidden()
                }
            }
        )

        let viewModel = TokenPermissionCheckViewModel(repository: repository)
        await viewModel.runCheck()

        let output = viewModel.copyTextMachineReadable
        XCTAssertTrue(output.contains("机器可读 JSON"))
        XCTAssertTrue(output.contains("\"resolution\""))
        XCTAssertFalse(output.contains("dash.cloudflare.com/profile/api-tokens"))
    }

    func testGroupedSections_AreOrderedByModule() async {
        let repository = makeRepository(
            getTokenDetails: { _ in
                Self.tokenDetails(permissionNames: ["API Tokens Write", "Zone Read"], zoneId: "zone-1", accountId: "acc-1")
            },
            requestProbe: { _ in }
        )

        let viewModel = TokenPermissionCheckViewModel(repository: repository)
        await viewModel.runCheck()

        let titles = viewModel.groupedSections.map(\.title)
        XCTAssertFalse(titles.isEmpty)
        XCTAssertEqual(titles.first, TokenCapabilityModule.auth.displayTitle)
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

    nonisolated private static func tokenDetails(permissionNames: [String], zoneId: String, accountId: String) -> TokenDetails {
        let groups = permissionNames.enumerated().map { index, name in
            TokenPermissionGroup(id: "p-\(index)", name: name)
        }

        return TokenDetails(
            id: "token-1",
            name: "test",
            status: "active",
            policies: [
                TokenPolicy(
                    id: "policy-1",
                    effect: "allow",
                    permissionGroups: groups,
                    resources: [
                        "com.cloudflare.api.account.zone.\(zoneId)": "*",
                        "com.cloudflare.api.account.\(accountId)": "*",
                    ]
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
            account: ZoneAccount(id: accountId, name: "Default"),
            plan: nil
        )
    }
}
