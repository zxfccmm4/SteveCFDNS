import XCTest
@testable import SteveCFDNS

final class CloudflarePermissionCatalogTests: XCTestCase {

    func testCatalogContainsCoreCapabilities() {
        let ids = Set(CloudflarePermissionCatalog.capabilities.map(\.id))

        let expected: Set<String> = [
            "auth.token.verify",
            "auth.token.details",
            "zones.read",
            "dns.read",
            "dns.write",
            "ssl.read",
            "ssl.write",
            "workers.read",
            "analytics.read",
            "pagerules.read",
            "pagerules.write",
        ]

        XCTAssertTrue(expected.isSubset(of: ids))
    }

    func testCatalogContainsReadAndWriteForEveryPhase() {
        let ids = Set(CloudflarePermissionCatalog.capabilities.map(\.id))

        for phase in RulesetPhase.allCases {
            let readID: String
            let writeID: String

            switch phase {
            case .origin:
                readID = "phase.origin.read"
                writeID = "phase.origin.write"
            case .configSettings:
                readID = "phase.config.read"
                writeID = "phase.config.write"
            case .requestTransform:
                readID = "phase.transform.read"
                writeID = "phase.transform.write"
            case .lateTransform:
                readID = "phase.lateTransform.read"
                writeID = "phase.lateTransform.write"
            case .cacheSettings:
                readID = "phase.cache.read"
                writeID = "phase.cache.write"
            case .responseCompression:
                readID = "phase.compression.read"
                writeID = "phase.compression.write"
            case .snippets:
                readID = "phase.snippets.read"
                writeID = "phase.snippets.write"
            case .firewallCustom:
                readID = "phase.firewallCustom.read"
                writeID = "phase.firewallCustom.write"
            case .rateLimit:
                readID = "phase.rateLimit.read"
                writeID = "phase.rateLimit.write"
            case .redirect:
                readID = "phase.redirect.read"
                writeID = "phase.redirect.write"
            case .customErrors:
                readID = "phase.customErrors.read"
                writeID = "phase.customErrors.write"
            }

            XCTAssertTrue(ids.contains(readID), "Missing \(readID)")
            XCTAssertTrue(ids.contains(writeID), "Missing \(writeID)")
        }
    }

    func testTokenDetailsCapabilitiesAlwaysHavePermissionRequirements() {
        let invalid = CloudflarePermissionCatalog.capabilities.filter {
            $0.checkMode == .tokenDetails && $0.requiredAnyOf.isEmpty
        }

        XCTAssertTrue(invalid.isEmpty, "tokenDetails capabilities must declare required permissions")
    }

    func testPermissionMatching_AcceptsColonAndEditWriteSynonyms() {
        XCTAssertTrue(CloudflarePermissionCatalog.dnsWrite.matches(permissionName: "DNS:Edit"))
        XCTAssertTrue(CloudflarePermissionCatalog.zoneRead.matches(permissionName: "Zone:Edit"))
        XCTAssertTrue(CloudflarePermissionCatalog.zoneWrite.matches(permissionName: "Zone:Edit"))
        XCTAssertTrue(CloudflarePermissionCatalog.pageRulesRead.matches(permissionName: "Page Rules:Read"))
        XCTAssertTrue(CloudflarePermissionCatalog.dynamicRedirectWrite.matches(permissionName: "Single Redirect:Edit"))
    }

    func testPermissionMatching_DashboardVsAPINamingForRedirectAndCustomErrors() {
        XCTAssertTrue(CloudflarePermissionCatalog.dynamicRedirectWrite.matches(permissionName: "Dynamic URL Redirects Write"))
        XCTAssertTrue(CloudflarePermissionCatalog.dynamicRedirectWrite.matches(permissionName: "Single Redirect Edit"))
        XCTAssertTrue(CloudflarePermissionCatalog.dynamicRedirectWrite.matches(permissionName: "Single Redirects Write"))
        XCTAssertTrue(CloudflarePermissionCatalog.dynamicRedirectRead.matches(permissionName: "single redirect:read"))

        XCTAssertTrue(CloudflarePermissionCatalog.customErrorsWrite.matches(permissionName: "Custom Errors Write"))
        XCTAssertTrue(CloudflarePermissionCatalog.customErrorsWrite.matches(permissionName: "Custom Error Rules Edit"))
        XCTAssertTrue(CloudflarePermissionCatalog.customErrorsRead.matches(permissionName: "Custom Error Rules:Read"))
        XCTAssertTrue(CloudflarePermissionCatalog.customErrorsRead.matches(permissionName: "zone custom errors read"))
    }

    func testPermissionMatching_RealTokenPayloadNamingVariants() {
        XCTAssertTrue(CloudflarePermissionCatalog.configRulesWrite.matches(permissionName: "Config Settings Write"))
        XCTAssertTrue(CloudflarePermissionCatalog.configRulesRead.matches(permissionName: "Config Settings Read"))
        XCTAssertTrue(CloudflarePermissionCatalog.cacheRulesWrite.matches(permissionName: "Cache Settings Write"))
        XCTAssertTrue(CloudflarePermissionCatalog.cacheRulesRead.matches(permissionName: "Cache Settings Read"))
        XCTAssertTrue(CloudflarePermissionCatalog.dynamicRedirectWrite.matches(permissionName: "Dynamic URL Redirects Write"))
        XCTAssertTrue(CloudflarePermissionCatalog.dynamicRedirectRead.matches(permissionName: "Dynamic URL Redirects Read"))
        XCTAssertTrue(CloudflarePermissionCatalog.customErrorsWrite.matches(permissionName: "Custom Errors Write"))
        XCTAssertTrue(CloudflarePermissionCatalog.customErrorsRead.matches(permissionName: "Custom Errors Read"))
        XCTAssertTrue(CloudflarePermissionCatalog.originRulesWrite.matches(permissionName: "Origin Write"))
        XCTAssertTrue(CloudflarePermissionCatalog.originRulesRead.matches(permissionName: "Origin Read"))
        XCTAssertTrue(CloudflarePermissionCatalog.zoneWAFWrite.matches(permissionName: "Zone WAF Write"))
        XCTAssertTrue(CloudflarePermissionCatalog.zoneWAFRead.matches(permissionName: "Zone WAF Read"))
        XCTAssertTrue(CloudflarePermissionCatalog.zoneSettingsWrite.matches(permissionName: "Zone Settings Write"))
        XCTAssertTrue(CloudflarePermissionCatalog.zoneSettingsRead.matches(permissionName: "Zone Settings Read"))
        XCTAssertTrue(CloudflarePermissionCatalog.dnsWrite.matches(permissionName: "DNS Write"))
        XCTAssertTrue(CloudflarePermissionCatalog.dnsRead.matches(permissionName: "DNS Read"))
        XCTAssertTrue(CloudflarePermissionCatalog.pageRulesWrite.matches(permissionName: "Page Rules Write"))
        XCTAssertTrue(CloudflarePermissionCatalog.pageRulesRead.matches(permissionName: "Page Rules Read"))
        XCTAssertTrue(CloudflarePermissionCatalog.cachePurge.matches(permissionName: "Cache Purge"))
        XCTAssertTrue(CloudflarePermissionCatalog.analyticsRead.matches(permissionName: "Analytics Read"))
    }

    func testSSLCapabilitiesRequireZoneSettingsPermissions() {
        let read = CloudflarePermissionCatalog.capabilities.first { $0.id == "ssl.read" }
        let write = CloudflarePermissionCatalog.capabilities.first { $0.id == "ssl.write" }

        XCTAssertEqual(read?.requiredAnyOf, [CloudflarePermissionCatalog.zoneSettingsRead])
        XCTAssertEqual(write?.requiredAnyOf, [CloudflarePermissionCatalog.zoneSettingsWrite])
    }
}
