import XCTest
@testable import SteveCFDNSMac

@MainActor
final class MacZoneListStoreTests: XCTestCase {

    private var defaultsSuiteName = ""
    private var testDefaults: UserDefaults!

    override func setUp() {
        super.setUp()
        defaultsSuiteName = "com.surgeee.stevecfdns.mac.tests.zonelist.\(UUID().uuidString)"
        testDefaults = UserDefaults(suiteName: defaultsSuiteName)
    }

    override func tearDown() {
        testDefaults?.removePersistentDomain(forName: defaultsSuiteName)
        testDefaults = nil
        super.tearDown()
    }

    func testSmartFilterCountsAndAttentionFirstSorting() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let soon = now.addingTimeInterval(10 * 86_400)
        let distant = now.addingTimeInterval(180 * 86_400)

        let activeHealthy = makeZone(id: "z-healthy", name: "alpha.com", status: .active, paused: false, expiresOn: distant, modifiedOn: now)
        let expiringZone = makeZone(id: "z-expiring", name: "beta.com", status: .active, paused: false, expiresOn: soon, modifiedOn: now.addingTimeInterval(-3600))
        let pausedZone = makeZone(id: "z-paused", name: "gamma.com", status: .active, paused: true, expiresOn: distant, modifiedOn: now.addingTimeInterval(-7200))
        let pendingZone = makeZone(id: "z-pending", name: "zeta.com", status: .pending, paused: false, expiresOn: nil, modifiedOn: now.addingTimeInterval(3600))

        let store = MacZoneListStore(userDefaults: testDefaults)
        store.applyZones([activeHealthy, expiringZone, pausedZone, pendingZone], now: now)

        XCTAssertEqual(store.counts.all, 4)
        XCTAssertEqual(store.counts.paused, 1)
        XCTAssertEqual(store.counts.expiringSoon, 1)
        XCTAssertEqual(store.counts.needsAttention, 3)

        store.sortOrder = .attentionFirst
        let attentionOrdered = store.filteredZones(filter: .all, searchText: "", now: now)
        XCTAssertEqual(attentionOrdered.map(\.id), ["z-pending", "z-paused", "z-expiring", "z-healthy"])

        store.sortOrder = .nameAscending
        let alphabetical = store.filteredZones(filter: .all, searchText: "", now: now)
        XCTAssertEqual(alphabetical.map(\.name), ["alpha.com", "beta.com", "gamma.com", "zeta.com"])

        store.sortOrder = .expirationSoonest
        let byExpiry = store.filteredZones(filter: .all, searchText: "", now: now)
        XCTAssertEqual(byExpiry.first?.id, "z-expiring")
        XCTAssertEqual(byExpiry.last?.id, "z-pending")

        store.sortOrder = .modifiedNewest
        let byModified = store.filteredZones(filter: .all, searchText: "", now: now)
        XCTAssertEqual(byModified.first?.id, "z-pending")
    }

    func testLifecycleSnapshotOverridesZoneExpirationForFiltering() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let zone = makeZone(id: "z-1", name: "Example.COM", status: .active, paused: false, expiresOn: nil, modifiedOn: now)

        let store = MacZoneListStore(userDefaults: testDefaults)
        store.applyZones([zone], now: now)
        XCTAssertEqual(store.counts.expiringSoon, 0)

        store.applyLifecycleSnapshot(
            expiresByCanonicalName: ["example.com": now.addingTimeInterval(5 * 86_400)],
            now: now
        )
        XCTAssertEqual(store.counts.expiringSoon, 1)
        XCTAssertEqual(store.counts.needsAttention, 1)
        XCTAssertEqual(store.filteredZones(filter: .expiringSoon, searchText: "", now: now).map(\.id), ["z-1"])
    }

    private func makeZone(
        id: String,
        name: String,
        status: ZoneStatus,
        paused: Bool,
        expiresOn: Date?,
        modifiedOn: Date
    ) -> Zone {
        Zone(
            id: id,
            name: name,
            status: status,
            paused: paused,
            type: "full",
            developmentMode: 0,
            nameServers: ["ns1.cloudflare.com", "ns2.cloudflare.com"],
            originalNameServers: nil,
            modifiedOn: modifiedOn,
            createdOn: modifiedOn.addingTimeInterval(-86_400 * 30),
            expiresOn: expiresOn,
            account: ZoneAccount(id: "acc-1", name: "Primary"),
            plan: nil
        )
    }
}
