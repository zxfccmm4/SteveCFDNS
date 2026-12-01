import Foundation

/// Value-based navigation destinations for the Zones tab. Routes keep stable
/// IDs so a path can be restored without retaining live model objects.
nonisolated enum AppRoute: Hashable, Sendable {
    case zone(id: String, name: String)
    case dns(zoneID: String, zoneName: String)
    case ssl(zoneID: String)
    case firewall(zoneID: String)
    case analytics(zoneID: String)
    case rules(zoneID: String)
    case workers(zoneID: String, accountID: String)
}
