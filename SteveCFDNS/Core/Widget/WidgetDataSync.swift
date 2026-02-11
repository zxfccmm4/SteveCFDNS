import Foundation
import WidgetKit

private struct WidgetZoneSnapshot: Codable, Hashable {
    let id: String
    let name: String
    let status: String
    let updatedAt: Date
}

private struct WidgetTrafficSnapshot: Codable, Hashable {
    let zoneId: String
    let requests24h: Double
    let points: [Double]
    let updatedAt: Date
}

enum WidgetDataSync {
    static let appGroupID = "group.me.surgeee.SteveCFDNS.shared"

    static func updateZoneSnapshot(from zones: [Zone]) {
        guard let zone = zones.first,
              let defaults = UserDefaults(suiteName: appGroupID) else {
            return
        }

        let snapshot = WidgetZoneSnapshot(
            id: zone.id,
            name: zone.name,
            status: zone.status.rawValue,
            updatedAt: Date()
        )

        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: "widget.zone.snapshot")
        WidgetCenter.shared.reloadTimelines(ofKind: "ZoneStatusWidget")
    }

    static func updateTrafficSnapshot(zoneId: String, summary: ZoneAnalyticsSummary) {
        guard let defaults = UserDefaults(suiteName: appGroupID) else { return }

        let points = summary.points.map { $0.requests }
        let snapshot = WidgetTrafficSnapshot(
            zoneId: zoneId,
            requests24h: summary.requests,
            points: points,
            updatedAt: Date()
        )

        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: "widget.traffic.snapshot")
        WidgetCenter.shared.reloadTimelines(ofKind: "TrafficOverviewWidget")
    }
}
