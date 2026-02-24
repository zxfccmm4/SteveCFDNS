import Foundation
import XCTest
@testable import SteveCFDNS

final class WidgetRefreshCoordinatorTests: XCTestCase {

    override func setUp() {
        super.setUp()
        WidgetDataSync.clearAllWidgetSnapshots()
    }

    override func tearDown() {
        WidgetDataSync.clearAllWidgetSnapshots()
        super.tearDown()
    }

    func testRefreshLoadsTrafficOnlyForConfiguredZones() async {
        let zoneLoaderCalls = CallCounter()
        let trafficLoaderCalls = CallCounter()

        let coordinator = WidgetRefreshCoordinator(
            minRefreshInterval: 30 * 60,
            zoneLoader: { account in
                await zoneLoaderCalls.increment()
                XCTAssertEqual(account.id, "acc-1")
                return [
                    Self.makeZone(id: "zone-1", accountId: account.id),
                    Self.makeZone(id: "zone-2", accountId: account.id),
                ]
            },
            trafficLoader: { _, zoneId, _ in
                await trafficLoaderCalls.increment()
                return Self.makeSummary(for: zoneId)
            }
        )

        await WidgetDataSync.touchConfiguredZone(zoneId: "zone-1")

        await coordinator.refreshAllAccountsIfNeeded(
            accounts: [WidgetRefreshAccount(id: "acc-1", label: "Primary", token: "token-1")],
            force: true
        )

        let zoneCalls = await zoneLoaderCalls.value()
        let trafficCalls = await trafficLoaderCalls.value()
        XCTAssertEqual(zoneCalls, 1)
        XCTAssertEqual(trafficCalls, 6)

        let defaults = UserDefaults(suiteName: await WidgetDataSync.appGroupID) ?? .standard
        let trafficData = defaults.data(forKey: "widget.traffic.byZone.v2")
        let traffic = try? XCTUnwrap(trafficData).flatMap { try JSONDecoder().decode([String: WidgetTrafficSnapshotV2].self, from: $0) }
        XCTAssertNotNil(traffic?["zone-1|1"])
        XCTAssertNotNil(traffic?["zone-1|7"])
        XCTAssertNotNil(traffic?["zone-1|30"])
        XCTAssertNotNil(traffic?["zone-2|1"])
    }

    func testRefreshRespectsMinIntervalWhenNotForced() async {
        let zoneLoaderCalls = CallCounter()

        let coordinator = WidgetRefreshCoordinator(
            minRefreshInterval: 3600,
            zoneLoader: { _ in
                await zoneLoaderCalls.increment()
                return [Self.makeZone(id: "zone-1", accountId: "acc-1")]
            },
            trafficLoader: { _, _, _ in
                Self.makeSummary(for: "zone-1")
            }
        )

        await WidgetDataSync.touchRefreshTimestamp(accountId: "acc-1", at: Date())

        await coordinator.refreshAllAccountsIfNeeded(
            accounts: [WidgetRefreshAccount(id: "acc-1", label: "Primary", token: "token-1")],
            force: false
        )

        let firstZoneCalls = await zoneLoaderCalls.value()
        XCTAssertEqual(firstZoneCalls, 0)

        await coordinator.refreshAllAccountsIfNeeded(
            accounts: [WidgetRefreshAccount(id: "acc-1", label: "Primary", token: "token-1")],
            force: true
        )

        let secondZoneCalls = await zoneLoaderCalls.value()
        XCTAssertEqual(secondZoneCalls, 1)
    }

    private static func makeZone(id: String, accountId: String) -> Zone {
        Zone(
            id: id,
            name: "\(id).example.com",
            status: .active,
            paused: false,
            type: "full",
            developmentMode: 0,
            nameServers: ["ns1.example.com", "ns2.example.com"],
            originalNameServers: nil,
            modifiedOn: Date(),
            createdOn: Date(),
            account: ZoneAccount(id: accountId, name: "Account-\(accountId)"),
            plan: nil
        )
    }

    private static func makeSummary(for zoneId: String) -> ZoneAnalyticsSummary {
        let requestValue = zoneId == "zone-1" ? 100 : 200
        let point = ZoneAnalyticsPoint(
            timestamp: Date(),
            requests: Double(requestValue),
            pageViews: Double(requestValue / 2),
            visitors: Double(requestValue / 4),
            bandwidth: Double(requestValue * 1024)
        )
        return ZoneAnalyticsSummary(
            requests: point.requests,
            pageViews: point.pageViews,
            visitors: point.visitors,
            bandwidth: point.bandwidth,
            points: [point]
        )
    }
}

private actor CallCounter {
    private var storage = 0

    func increment() {
        storage += 1
    }

    func value() -> Int {
        storage
    }
}
