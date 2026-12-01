import Foundation
import XCTest
@testable import SteveCFDNS

final class WidgetDataSyncTests: XCTestCase {

    override func setUp() {
        super.setUp()
        WidgetDataSync.clearAllWidgetSnapshots()
    }

    override func tearDown() {
        WidgetDataSync.clearAllWidgetSnapshots()
        super.tearDown()
    }

    func testSyncZoneCatalogAndStatusWritesByZonePayload() {
        let zones = [
            makeZone(id: "zone-1", name: "a.example.com", status: .active, accountId: "acc-1"),
            makeZone(id: "zone-2", name: "b.example.com", status: .pending, accountId: "acc-1"),
        ]

        WidgetDataSync.syncZoneCatalog(accountId: "acc-1", accountLabel: "Account A", zones: zones)
        WidgetDataSync.syncZoneStatus(accountId: "acc-1", zones: zones)

        let catalog = decode([WidgetZoneCatalogItem].self, key: "widget.zone.catalog.v2")
        XCTAssertEqual(catalog?.count, 2)
        XCTAssertEqual(catalog?.first(where: { $0.zoneId == "zone-1" })?.accountLabel, "Account A")

        let statusByZone = decode([String: WidgetZoneStatusSnapshot].self, key: "widget.zone.status.byZone.v2")
        XCTAssertEqual(statusByZone?["zone-1"]?.status, "active")
        XCTAssertEqual(statusByZone?["zone-2"]?.status, "pending")
    }

    func testClearAccountDataRemovesOnlyTargetAccount() {
        let acc1Zones = [
            makeZone(id: "zone-1", name: "a.example.com", status: .active, accountId: "acc-1"),
        ]
        let acc2Zones = [
            makeZone(id: "zone-2", name: "b.example.com", status: .active, accountId: "acc-2"),
        ]

        WidgetDataSync.syncZoneCatalog(accountId: "acc-1", accountLabel: "Account A", zones: acc1Zones)
        WidgetDataSync.syncZoneStatus(accountId: "acc-1", zones: acc1Zones)
        WidgetDataSync.syncTraffic(zoneId: "zone-1", rangeDays: 1, summary: makeSummary(requests: 100))

        WidgetDataSync.syncZoneCatalog(accountId: "acc-2", accountLabel: "Account B", zones: acc2Zones)
        WidgetDataSync.syncZoneStatus(accountId: "acc-2", zones: acc2Zones)
        WidgetDataSync.syncTraffic(zoneId: "zone-2", rangeDays: 1, summary: makeSummary(requests: 200))

        WidgetDataSync.clearAccountData(accountId: "acc-1")

        let catalog = decode([WidgetZoneCatalogItem].self, key: "widget.zone.catalog.v2") ?? []
        XCTAssertEqual(catalog.count, 1)
        XCTAssertEqual(catalog.first?.zoneId, "zone-2")

        let statusByZone = decode([String: WidgetZoneStatusSnapshot].self, key: "widget.zone.status.byZone.v2") ?? [:]
        XCTAssertNil(statusByZone["zone-1"])
        XCTAssertNotNil(statusByZone["zone-2"])

        let trafficByZone = decode([String: WidgetTrafficSnapshotV2].self, key: "widget.traffic.byZone.v2") ?? [:]
        XCTAssertNil(trafficByZone["zone-1|1"])
        XCTAssertNotNil(trafficByZone["zone-2|1"])
    }

    func testConfiguredZoneAndRefreshTimestampHelpers() {
        WidgetDataSync.touchConfiguredZone(zoneId: "zone-2", rangeDays: 1, at: Date(timeIntervalSince1970: 100))
        WidgetDataSync.touchConfiguredZone(zoneId: "zone-1", rangeDays: 7, at: Date(timeIntervalSince1970: 200))
        let targets = WidgetDataSync.loadConfiguredTargets()
            .sorted { $0.zoneId < $1.zoneId }
        XCTAssertEqual(targets, [
            WidgetRefreshTarget(zoneId: "zone-1", rangeDays: 7),
            WidgetRefreshTarget(zoneId: "zone-2", rangeDays: 1),
        ])

        XCTAssertTrue(WidgetDataSync.shouldRefresh(accountId: "acc-1", minInterval: 60))
        WidgetDataSync.touchRefreshTimestamp(accountId: "acc-1", at: Date())
        XCTAssertFalse(WidgetDataSync.shouldRefresh(accountId: "acc-1", minInterval: 60))

        WidgetDataSync.touchRefreshTimestamp(accountId: "acc-1", at: Date().addingTimeInterval(-3600))
        XCTAssertTrue(WidgetDataSync.shouldRefresh(accountId: "acc-1", minInterval: 60))
    }

    private func decode<T: Decodable>(_ type: T.Type, key: String) -> T? {
        let defaults = UserDefaults(suiteName: WidgetDataSync.appGroupID) ?? .standard
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private func makeZone(id: String, name: String, status: ZoneStatus, accountId: String) -> Zone {
        Zone(
            id: id,
            name: name,
            status: status,
            paused: false,
            type: "full",
            developmentMode: 0,
            nameServers: ["ns1.example.com", "ns2.example.com"],
            originalNameServers: nil,
            modifiedOn: Date(),
            createdOn: Date(),
            expiresOn: nil,
            account: ZoneAccount(id: accountId, name: "Account-\(accountId)"),
            plan: nil
        )
    }

    private func makeSummary(requests: Double) -> ZoneAnalyticsSummary {
        let point = ZoneAnalyticsPoint(
            timestamp: Date(),
            requests: requests,
            pageViews: requests / 2,
            visitors: requests / 4,
            bandwidth: requests * 1024
        )
        return ZoneAnalyticsSummary(
            requests: requests,
            pageViews: requests / 2,
            visitors: requests / 4,
            bandwidth: requests * 1024,
            points: [point]
        )
    }
}
