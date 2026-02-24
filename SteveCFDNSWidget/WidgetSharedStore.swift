import Foundation

struct WidgetZoneCatalogItem: Codable, Hashable {
    let zoneId: String
    let zoneName: String
    let zoneStatus: String
    let accountId: String
    let accountLabel: String
    let updatedAt: Date
}

struct WidgetZoneStatusSnapshot: Codable, Hashable {
    let zoneId: String
    let name: String
    let status: String
    let accountId: String
    let updatedAt: Date
}

struct WidgetTrafficSnapshotV2: Codable, Hashable {
    let zoneId: String
    let rangeDays: Int
    let requests24h: Double
    let pageViews24h: Double
    let visitors24h: Double
    let bandwidth24h: Double
    let points: [Double]
    let updatedAt: Date
}

private struct LegacyWidgetZoneSnapshot: Codable, Hashable {
    let id: String
    let name: String
    let status: String
    let updatedAt: Date
}

private struct LegacyWidgetTrafficSnapshot: Codable, Hashable {
    let zoneId: String
    let requests24h: Double
    let points: [Double]
    let updatedAt: Date
}

enum WidgetSharedStore {
    static let appGroupID = "group.me.surgeee.SteveCFDNS.shared"
    private static let zoneCatalogKey = "widget.zone.catalog.v2"
    private static let zoneStatusByZoneKey = "widget.zone.status.byZone.v2"
    private static let trafficByZoneKey = "widget.traffic.byZone.v2"
    private static let configuredZonesKey = "widget.configured.zones.v2"
    private static let legacyZoneSnapshotKey = "widget.zone.snapshot"
    private static let legacyTrafficSnapshotKey = "widget.traffic.snapshot"

    static var isPro: Bool {
        sharedDefaults()?.bool(forKey: "isPro") ?? false
    }

    static func loadZoneCatalog() -> [WidgetZoneCatalogItem] {
        guard let defaults = sharedDefaults() else { return [] }

        if let v2 = decode([WidgetZoneCatalogItem].self, forKey: zoneCatalogKey, defaults: defaults),
           !v2.isEmpty {
            return v2
        }

        if let legacy = decode(LegacyWidgetZoneSnapshot.self, forKey: legacyZoneSnapshotKey, defaults: defaults) {
            return [
                WidgetZoneCatalogItem(
                    zoneId: legacy.id,
                    zoneName: legacy.name,
                    zoneStatus: legacy.status,
                    accountId: "legacy",
                    accountLabel: "Cloudflare",
                    updatedAt: legacy.updatedAt
                ),
            ]
        }

        return []
    }

    static func loadZoneStatus(zoneId: String) -> WidgetZoneStatusSnapshot? {
        guard let defaults = sharedDefaults() else { return nil }

        if let map = decode([String: WidgetZoneStatusSnapshot].self, forKey: zoneStatusByZoneKey, defaults: defaults) {
            if let snapshot = map[zoneId] {
                return snapshot
            }
        }

        if let legacy = decode(LegacyWidgetZoneSnapshot.self, forKey: legacyZoneSnapshotKey, defaults: defaults),
           legacy.id == zoneId {
            return WidgetZoneStatusSnapshot(
                zoneId: legacy.id,
                name: legacy.name,
                status: legacy.status,
                accountId: "legacy",
                updatedAt: legacy.updatedAt
            )
        }

        return nil
    }

    static func loadTrafficSnapshot(zoneId: String, rangeDays: Int = 1) -> WidgetTrafficSnapshotV2? {
        guard let defaults = sharedDefaults() else { return nil }

        if let map = decode([String: WidgetTrafficSnapshotV2].self, forKey: trafficByZoneKey, defaults: defaults) {
            let key = trafficSnapshotKey(zoneId: zoneId, rangeDays: rangeDays)
            if let snapshot = map[key] {
                return snapshot
            }

            if rangeDays == 1, let snapshot = map[zoneId] {
                return snapshot
            }
        }

        if let legacy = decode(LegacyWidgetTrafficSnapshot.self, forKey: legacyTrafficSnapshotKey, defaults: defaults),
           legacy.zoneId == zoneId,
           rangeDays == 1 {
            return WidgetTrafficSnapshotV2(
                zoneId: legacy.zoneId,
                rangeDays: 1,
                requests24h: legacy.requests24h,
                pageViews24h: 0,
                visitors24h: 0,
                bandwidth24h: 0,
                points: legacy.points,
                updatedAt: legacy.updatedAt
            )
        }

        return nil
    }

    static func loadConfiguredZoneIDs() -> [String] {
        guard let defaults = sharedDefaults() else { return [] }
        let usage = decode([String: Date].self, forKey: configuredZonesKey, defaults: defaults) ?? [:]
        return usage.keys.sorted()
    }

    static func touchConfiguredZone(zoneId: String, at date: Date = Date()) {
        guard let defaults = sharedDefaults() else { return }
        var usage = decode([String: Date].self, forKey: configuredZonesKey, defaults: defaults) ?? [:]
        usage[zoneId] = date
        save(usage, forKey: configuredZonesKey, defaults: defaults)
    }

    private static func sharedDefaults() -> UserDefaults? {
        guard let defaults = UserDefaults(suiteName: appGroupID) else {
            assertionFailure("App Group defaults unavailable: \(appGroupID)")
            return nil
        }
        return defaults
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

    private static func trafficSnapshotKey(zoneId: String, rangeDays: Int) -> String {
        "\(zoneId)|\(rangeDays)"
    }
}
