import XCTest
@testable import SteveCFDNS

final class ZoneRepositoryAccessFilterTests: XCTestCase {

    private var originalValue: Bool = ZoneListPreferences.defaultFilterByDNSManageability

    override func setUp() {
        super.setUp()
        originalValue = ZoneListPreferences.filterByDNSManageabilityEnabled
    }

    override func tearDown() {
        ZoneListPreferences.filterByDNSManageabilityEnabled = originalValue
        super.tearDown()
    }

    func testShouldApplyDNSManageabilityFilter_WhenDisabled_ReturnsFalse() {
        ZoneListPreferences.filterByDNSManageabilityEnabled = false
        XCTAssertFalse(ZoneRepository.shouldApplyDNSManageabilityFilter(allowedZoneIds: nil))
    }

    func testShouldApplyDNSManageabilityFilter_WhenEnabledAndNoAllowedZoneIDs_ReturnsTrue() {
        ZoneListPreferences.filterByDNSManageabilityEnabled = true
        XCTAssertTrue(ZoneRepository.shouldApplyDNSManageabilityFilter(allowedZoneIds: nil))
    }

    func testShouldApplyDNSManageabilityFilter_WhenAllowedZoneIDsProvided_ReturnsFalse() {
        ZoneListPreferences.filterByDNSManageabilityEnabled = true
        XCTAssertFalse(ZoneRepository.shouldApplyDNSManageabilityFilter(allowedZoneIds: ["zone-1"]))
    }
}
