import Foundation
import XCTest
@testable import SteveCFDNSMac

final class WidgetRefreshCoordinatorMacTests: XCTestCase {

    override func setUp() {
        super.setUp()
        WidgetDataSync.clearAllWidgetSnapshots()
    }

    override func tearDown() {
        WidgetDataSync.clearAllWidgetSnapshots()
        super.tearDown()
    }

    func testRefreshLoadsTrafficOnlyForConfiguredTargets() async {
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
            trafficLoader: { _, zoneID, _ in
                await trafficLoaderCalls.increment()
                return Self.makeSummary(for: zoneID)
            }
        )

        await WidgetDataSync.touchConfiguredZone(zoneId: "zone-1", rangeDays: 30)

        await coordinator.refreshAllAccountsIfNeeded(
            accounts: [WidgetRefreshAccount(id: "acc-1", label: "Primary", token: "token-1")],
            force: true
        )

        let zoneLoaderCallCount = await zoneLoaderCalls.value()
        let trafficLoaderCallCount = await trafficLoaderCalls.value()

        XCTAssertEqual(zoneLoaderCallCount, 1)
        XCTAssertEqual(trafficLoaderCallCount, 1)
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

        let skippedRefreshCallCount = await zoneLoaderCalls.value()
        XCTAssertEqual(skippedRefreshCallCount, 0)

        await coordinator.refreshAllAccountsIfNeeded(
            accounts: [WidgetRefreshAccount(id: "acc-1", label: "Primary", token: "token-1")],
            force: true
        )

        let forcedRefreshCallCount = await zoneLoaderCalls.value()
        XCTAssertEqual(forcedRefreshCallCount, 1)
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
            expiresOn: nil,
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
