import XCTest
@testable import SteveCFDNSMac

final class ZoneRepositoryAccessFilterMacTests: XCTestCase {

    private var originalValue: Bool = ZoneListPreferences.defaultFilterByDNSManageability

    override func setUp() {
        super.setUp()
        originalValue = ZoneListPreferences.filterByDNSManageabilityEnabled
    }

    override func tearDown() {
        ZoneListPreferences.filterByDNSManageabilityEnabled = originalValue
        super.tearDown()
    }

    func testShouldApplyDNSManageabilityFilterWhenDisabledReturnsFalse() {
        ZoneListPreferences.filterByDNSManageabilityEnabled = false

        XCTAssertFalse(ZoneRepository.shouldApplyDNSManageabilityFilter(allowedZoneIds: nil))
    }

    func testShouldApplyDNSManageabilityFilterWhenEnabledAndNoAllowedZoneIDsReturnsTrue() {
        ZoneListPreferences.filterByDNSManageabilityEnabled = true

        XCTAssertTrue(ZoneRepository.shouldApplyDNSManageabilityFilter(allowedZoneIds: nil))
    }

    func testShouldApplyDNSManageabilityFilterWhenAllowedZoneIDsProvidedReturnsFalse() {
        ZoneListPreferences.filterByDNSManageabilityEnabled = true

        XCTAssertFalse(ZoneRepository.shouldApplyDNSManageabilityFilter(allowedZoneIds: ["zone-1"]))
    }
}
