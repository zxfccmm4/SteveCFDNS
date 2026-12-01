import XCTest
@testable import SteveCFDNSMac

@MainActor
final class MacWindowCoordinatorTests: XCTestCase {

    func testSearchScopeAdaptsToActivePanel() {
        let coordinator = MacWindowCoordinator(
            initialDestination: .zone("zone-1"),
            initialPanel: .dns,
            isStandaloneZoneWindow: false
        )

        XCTAssertEqual(coordinator.availableSearchScopes, [.currentWorkspace, .allDomains])
        XCTAssertEqual(coordinator.effectiveSearchScope, .currentWorkspace)

        coordinator.activeSearchText = "api.example.com"
        XCTAssertEqual(coordinator.dnsSearchText, "api.example.com")
        XCTAssertEqual(coordinator.zoneSearchText, "")

        coordinator.activePanel = .ssl
        XCTAssertEqual(coordinator.availableSearchScopes, [.allDomains])
        XCTAssertEqual(coordinator.effectiveSearchScope, .allDomains)

        coordinator.activeSearchText = "example"
        XCTAssertEqual(coordinator.zoneSearchText, "example")
        XCTAssertEqual(coordinator.dnsSearchText, "api.example.com")
    }

    func testStandaloneZoneWindowRestrictsScopeToCurrentWorkspace() {
        let coordinator = MacWindowCoordinator(
            initialDestination: .zone("zone-1"),
            initialPanel: .dns,
            isStandaloneZoneWindow: true
        )

        XCTAssertEqual(coordinator.availableSearchScopes, [.currentWorkspace])
        coordinator.focusSearch(scope: .allDomains)
        XCTAssertEqual(coordinator.effectiveSearchScope, .currentWorkspace)
        XCTAssertTrue(coordinator.isSearchPresented)
    }

    func testDestinationAndPanelChangeClearsStaleSelections() {
        let coordinator = MacWindowCoordinator(
            initialDestination: .zone("zone-1"),
            initialPanel: .dns
        )
        coordinator.selectedDNSRecordIDs = ["rec-1", "rec-2"]
        coordinator.dnsFilterType = .A
        coordinator.dnsProxyFilter = .proxied
        coordinator.dnsSearchText = "www"

        coordinator.activePanel = .rules
        XCTAssertTrue(coordinator.selectedDNSRecordIDs.isEmpty)

        coordinator.selectedPhaseRuleIDs = ["rule-1"]
        coordinator.sidebarSelection = .zone("zone-2")
        XCTAssertTrue(coordinator.selectedPhaseRuleIDs.isEmpty)
        XCTAssertNil(coordinator.dnsFilterType)
        XCTAssertEqual(coordinator.dnsProxyFilter, .all)
        XCTAssertEqual(coordinator.dnsSearchText, "")
    }

    func testResetForAccountChangeClearsTransientStateAndSelectsDefaultZone() {
        let coordinator = MacWindowCoordinator(
            initialDestination: .zone("old-zone"),
            initialPanel: .rules
        )
        coordinator.zoneSearchText = "old"
        coordinator.rulesSearchText = "block"
        coordinator.selectedPhaseRuleIDs = ["rule-a"]
        coordinator.selectedWorkersAccountID = "acc-old"

        coordinator.resetForAccountChange(defaultZoneID: "new-zone", defaultPanel: .dns)

        XCTAssertEqual(coordinator.sidebarSelection, .zone("new-zone"))
        XCTAssertEqual(coordinator.activePanel, .dns)
        XCTAssertEqual(coordinator.zoneSearchText, "")
        XCTAssertEqual(coordinator.rulesSearchText, "")
        XCTAssertTrue(coordinator.selectedPhaseRuleIDs.isEmpty)
        XCTAssertNil(coordinator.selectedWorkersAccountID)
    }
}
