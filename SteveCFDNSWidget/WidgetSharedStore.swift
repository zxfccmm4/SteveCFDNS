import Foundation

struct WidgetZoneSnapshot: Codable, Hashable {
    let id: String
    let name: String
    let status: String
    let updatedAt: Date
}

struct WidgetTrafficSnapshot: Codable, Hashable {
    let zoneId: String
    let requests24h: Double
    let points: [Double]
    let updatedAt: Date
}

enum WidgetSharedStore {
    static let appGroupID = "group.me.surgeee.SteveCFDNS.shared"

    static func loadZoneSnapshot() -> WidgetZoneSnapshot? {
        guard let defaults = UserDefaults(suiteName: appGroupID),
              let data = defaults.data(forKey: "widget.zone.snapshot") else {
            return nil
        }
        return try? JSONDecoder().decode(WidgetZoneSnapshot.self, from: data)
    }

    static func loadTrafficSnapshot() -> WidgetTrafficSnapshot? {
        guard let defaults = UserDefaults(suiteName: appGroupID),
              let data = defaults.data(forKey: "widget.traffic.snapshot") else {
            return nil
        }
        return try? JSONDecoder().decode(WidgetTrafficSnapshot.self, from: data)
    }
}
