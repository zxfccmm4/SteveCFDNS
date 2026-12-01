import Foundation
import WidgetKit

nonisolated struct WidgetZoneCatalogItem: Codable, Hashable, Sendable {
    let zoneId: String
    let zoneName: String
    let zoneStatus: String
    let accountId: String
    let accountLabel: String
    let updatedAt: Date
}

nonisolated struct WidgetZoneStatusSnapshot: Codable, Hashable, Sendable {
    let zoneId: String
    let name: String
    let status: String
    let accountId: String
    let updatedAt: Date
}

nonisolated struct WidgetTrafficSnapshotV2: Codable, Hashable, Sendable {
    let zoneId: String
    let rangeDays: Int
    let requests24h: Double
    let pageViews24h: Double
    let visitors24h: Double
    let bandwidth24h: Double
    let points: [Double]
    let updatedAt: Date
}

nonisolated struct WidgetRefreshTarget: Hashable, Sendable {
    let zoneId: String
    let rangeDays: Int
}

enum WidgetDataSync {
    static let appGroupID = "group.com.surgeee.stevecfdns"

    private static let zoneCatalogKey = "widget.zone.catalog.v2"
    private static let zoneStatusByZoneKey = "widget.zone.status.byZone.v2"
    private static let trafficByZoneKey = "widget.traffic.byZone.v2"
    private static let configuredZonesKey = "widget.configured.zones.v2"
    private static let lastRefreshByAccountKey = "widget.sync.lastRefreshByAccount.v2"

    private static let legacyZoneSnapshotKey = "widget.zone.snapshot"
    private static let legacyTrafficSnapshotKey = "widget.traffic.snapshot"

    private static let zoneStatusWidgetKind = "ZoneStatusWidget"
    private static let trafficOverviewWidgetKind = "TrafficOverviewWidget"
    private static let trafficMetricsWidgetKind = "TrafficMetricsWidget"
    private static let trafficTrendWidgetKind = "TrafficTrendWidget"
    private static let zoneHealthWidgetKind = "ZoneHealthWidget"
    private static let zoneHighlightWidgetKind = "ZoneHighlightWidget"
    private static let zoneMonitorWidgetKind = "ZoneMonitorWidget"
    private static let multiZoneCompareWidgetKind = "MultiZoneCompareWidget"

    static func syncZoneCatalog(accountId: String, accountLabel: String, zones: [Zone]) {
        guard let defaults = sharedDefaults() else { return }

        let now = Date()
        let newItems = zones.map {
            WidgetZoneCatalogItem(
                zoneId: $0.id,
                zoneName: $0.name,
                zoneStatus: $0.status.rawValue,
                accountId: accountId,
                accountLabel: accountLabel,
                updatedAt: now
            )
        }

        var catalog = loadZoneCatalog(defaults: defaults)
        let existingZoneIDs = Set(catalog.filter { $0.accountId == accountId }.map(\.zoneId))
        let latestZoneIDs = Set(newItems.map(\.zoneId))
        let removedZoneIDs = existingZoneIDs.subtracting(latestZoneIDs)

        catalog.removeAll { $0.accountId == accountId }
        catalog.append(contentsOf: newItems)
        catalog.sort {
            $0.zoneName.localizedCaseInsensitiveCompare($1.zoneName) == .orderedAscending
        }
        save(catalog, forKey: zoneCatalogKey, defaults: defaults)

        if !removedZoneIDs.isEmpty {
            removeZonePayloads(zoneIDs: removedZoneIDs, defaults: defaults)
        }
    }

    static func syncZoneStatus(accountId: String, zones: [Zone]) {
        guard let defaults = sharedDefaults() else { return }

        var statusByZone = loadZoneStatusByZone(defaults: defaults)
        let latestIDs = Set(zones.map(\.id))
        let now = Date()

        statusByZone = statusByZone.filter { _, snapshot in
            if snapshot.accountId != accountId { return true }
            return latestIDs.contains(snapshot.zoneId)
        }

        for zone in zones {
            statusByZone[zone.id] = WidgetZoneStatusSnapshot(
                zoneId: zone.id,
                name: zone.name,
                status: zone.status.rawValue,
                accountId: accountId,
                updatedAt: now
            )
        }

        save(statusByZone, forKey: zoneStatusByZoneKey, defaults: defaults)
    }

    static func syncTraffic(zoneId: String, rangeDays: Int, summary: ZoneAnalyticsSummary) {
        guard let defaults = sharedDefaults() else { return }

        var trafficByZone = loadTrafficByZone(defaults: defaults)
        let trafficKey = trafficSnapshotKey(zoneId: zoneId, rangeDays: rangeDays)
        trafficByZone[trafficKey] = WidgetTrafficSnapshotV2(
            zoneId: zoneId,
            rangeDays: rangeDays,
            requests24h: summary.requests,
            pageViews24h: summary.pageViews,
            visitors24h: summary.visitors,
            bandwidth24h: summary.bandwidth,
            points: summary.points.map(\.requests),
            updatedAt: Date()
        )

        save(trafficByZone, forKey: trafficByZoneKey, defaults: defaults)
    }

    static func loadConfiguredTargets() -> [WidgetRefreshTarget] {
        guard let defaults = sharedDefaults() else { return [] }
        let usage = decode([String: Date].self, forKey: configuredZonesKey, defaults: defaults) ?? [:]
        return usage.keys.compactMap { key in
            let parts = key.split(separator: "|", maxSplits: 1)
            guard let zoneId = parts.first.map(String.init) else { return nil }
            let rangeDays = parts.count > 1 ? Int(parts[1]) ?? 1 : 1
            return WidgetRefreshTarget(zoneId: zoneId, rangeDays: rangeDays)
        }
    }

    static func touchConfiguredZone(zoneId: String, rangeDays: Int, at date: Date = Date()) {
        guard let defaults = sharedDefaults() else { return }
        var usage = decode([String: Date].self, forKey: configuredZonesKey, defaults: defaults) ?? [:]
        usage["\(zoneId)|\(rangeDays)"] = date
        save(usage, forKey: configuredZonesKey, defaults: defaults)
    }

    static func shouldRefresh(accountId: String, minInterval: TimeInterval) -> Bool {
        guard let defaults = sharedDefaults() else { return false }
        let lastRefreshByAccount = decode([String: Date].self, forKey: lastRefreshByAccountKey, defaults: defaults) ?? [:]
        guard let lastDate = lastRefreshByAccount[accountId] else { return true }
        return Date().timeIntervalSince(lastDate) >= minInterval
    }

    static func touchRefreshTimestamp(accountId: String, at date: Date = Date()) {
        guard let defaults = sharedDefaults() else { return }
        var lastRefreshByAccount = decode([String: Date].self, forKey: lastRefreshByAccountKey, defaults: defaults) ?? [:]
        lastRefreshByAccount[accountId] = date
        save(lastRefreshByAccount, forKey: lastRefreshByAccountKey, defaults: defaults)
    }

    static func clearAccountData(accountId: String) {
        guard let defaults = sharedDefaults() else { return }

        var catalog = loadZoneCatalog(defaults: defaults)
        let removedZoneIDs = Set(catalog.filter { $0.accountId == accountId }.map(\.zoneId))
        catalog.removeAll { $0.accountId == accountId }
        save(catalog, forKey: zoneCatalogKey, defaults: defaults)

        var statusByZone = loadZoneStatusByZone(defaults: defaults)
        statusByZone = statusByZone.filter { _, snapshot in snapshot.accountId != accountId }
        save(statusByZone, forKey: zoneStatusByZoneKey, defaults: defaults)

        removeZonePayloads(zoneIDs: removedZoneIDs, defaults: defaults)

        var lastRefreshByAccount = decode([String: Date].self, forKey: lastRefreshByAccountKey, defaults: defaults) ?? [:]
        lastRefreshByAccount.removeValue(forKey: accountId)
        save(lastRefreshByAccount, forKey: lastRefreshByAccountKey, defaults: defaults)

        reloadAllTimelines()
    }

    static func clearAllWidgetSnapshots() {
        guard let defaults = sharedDefaults() else { return }
        defaults.removeObject(forKey: zoneCatalogKey)
        defaults.removeObject(forKey: zoneStatusByZoneKey)
        defaults.removeObject(forKey: trafficByZoneKey)
        defaults.removeObject(forKey: configuredZonesKey)
        defaults.removeObject(forKey: lastRefreshByAccountKey)
        defaults.removeObject(forKey: legacyZoneSnapshotKey)
        defaults.removeObject(forKey: legacyTrafficSnapshotKey)
        reloadAllTimelines()
    }

    private static let cachedSharedDefaults: UserDefaults? = {
        #if os(macOS)
        let isRunningTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
            || NSClassFromString("XCTestCase") != nil
        guard isRunningTests else { return nil }
        return UserDefaults(suiteName: "com.surgeee.stevecfdns.mac.tests.widgetsync")
        #else
        #if !targetEnvironment(simulator)
        guard FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) != nil else {
            return nil
        }
        #endif
        return UserDefaults(suiteName: appGroupID)
        #endif
    }()

    private static func sharedDefaults() -> UserDefaults? {
        cachedSharedDefaults
    }

    private static func loadZoneCatalog(defaults: UserDefaults) -> [WidgetZoneCatalogItem] {
        decode([WidgetZoneCatalogItem].self, forKey: zoneCatalogKey, defaults: defaults) ?? []
    }

    private static func loadZoneStatusByZone(defaults: UserDefaults) -> [String: WidgetZoneStatusSnapshot] {
        decode([String: WidgetZoneStatusSnapshot].self, forKey: zoneStatusByZoneKey, defaults: defaults) ?? [:]
    }

    private static func loadTrafficByZone(defaults: UserDefaults) -> [String: WidgetTrafficSnapshotV2] {
        decode([String: WidgetTrafficSnapshotV2].self, forKey: trafficByZoneKey, defaults: defaults) ?? [:]
    }

    private static func trafficSnapshotKey(zoneId: String, rangeDays: Int) -> String {
        "\(zoneId)|\(rangeDays)"
    }

    private static func removeZonePayloads(zoneIDs: Set<String>, defaults: UserDefaults) {
        guard !zoneIDs.isEmpty else { return }

        var trafficByZone = loadTrafficByZone(defaults: defaults)
        trafficByZone = trafficByZone.filter { key, _ in
            let zoneId = key.split(separator: "|", maxSplits: 1, omittingEmptySubsequences: true).first.map(String.init) ?? key
            return !zoneIDs.contains(zoneId)
        }
        save(trafficByZone, forKey: trafficByZoneKey, defaults: defaults)

        var usage = decode([String: Date].self, forKey: configuredZonesKey, defaults: defaults) ?? [:]
        for zoneId in zoneIDs {
            usage.removeValue(forKey: zoneId)
        }
        save(usage, forKey: configuredZonesKey, defaults: defaults)
    }

    private static func decode<T: Decodable>(
        _ type: T.Type,
        forKey key: String,
        defaults: UserDefaults
    ) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private static func save<T: Encodable>(
        _ value: T,
        forKey key: String,
        defaults: UserDefaults
    ) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key)
    }

    static func reloadAllTimelines() {
        #if !os(macOS)
        WidgetCenter.shared.reloadTimelines(ofKind: zoneStatusWidgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: trafficOverviewWidgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: trafficMetricsWidgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: trafficTrendWidgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: zoneHealthWidgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: zoneHighlightWidgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: zoneMonitorWidgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: multiZoneCompareWidgetKind)
        #endif
    }
}
