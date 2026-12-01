import XCTest
@testable import SteveCFDNSMac

@MainActor
final class MacAppContainerTests: XCTestCase {

    func testLRUSessionCacheEvictsOldestAndRetainsTouchedZones() {
        let container = MacAppContainer(maxCachedZoneSessions: 2)
        container.handleAccountChange(accountId: "acc-1", allowedZoneIds: nil)

        let z1 = makeZone(id: "z1", name: "one.example")
        let z2 = makeZone(id: "z2", name: "two.example")
        let z3 = makeZone(id: "z3", name: "three.example")

        let s1 = container.session(for: z1)
        _ = container.session(for: z2)
        // Touch z1 again so z2 becomes least recently used
        let s1Again = container.session(for: z1)
        XCTAssertTrue(s1 === s1Again)
        XCTAssertEqual(container.cachedZoneSessionIDs, ["z2", "z1"])

        _ = container.session(for: z3)
        XCTAssertEqual(container.cachedZoneSessionIDs, ["z1", "z3"])
    }

    func testAccountChangeAtomicallyClearsSessionsAndIncrementsGeneration() {
        let container = MacAppContainer(maxCachedZoneSessions: 4)
        let initialGeneration = container.sessionGeneration

        container.handleAccountChange(accountId: "acc-a", allowedZoneIds: nil)
        _ = container.session(for: makeZone(id: "z1", name: "one.example"))
        XCTAssertEqual(container.cachedZoneSessionIDs, ["z1"])
        XCTAssertEqual(container.sessionGeneration, initialGeneration + 1)

        container.handleAccountChange(accountId: "acc-b", allowedZoneIds: ["z2"])
        XCTAssertTrue(container.cachedZoneSessionIDs.isEmpty)
        XCTAssertEqual(container.currentAccountScope, "acc-b")
        XCTAssertEqual(container.sessionGeneration, initialGeneration + 2)

        container.resetForLogout()
        XCTAssertNil(container.currentAccountScope)
        XCTAssertTrue(container.cachedZoneSessionIDs.isEmpty)
        XCTAssertEqual(container.sessionGeneration, initialGeneration + 3)
    }

    private func makeZone(id: String, name: String) -> Zone {
        let now = Date()
        return Zone(
            id: id,
            name: name,
            status: .active,
            paused: false,
            type: "full",
            developmentMode: 0,
            nameServers: [],
            originalNameServers: nil,
            modifiedOn: now,
            createdOn: now,
            expiresOn: nil,
            account: ZoneAccount(id: "acc", name: "Account"),
            plan: nil
        )
    }
}
