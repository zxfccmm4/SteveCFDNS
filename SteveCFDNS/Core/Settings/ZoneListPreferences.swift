import Foundation

nonisolated enum ZoneListPreferences {
    static let filterByDNSManageabilityKey = "settings.zoneFilterByDNSEnabled"
    static let defaultFilterByDNSManageability = true

    static var filterByDNSManageabilityEnabled: Bool {
        get {
            UserDefaults.standard.object(forKey: filterByDNSManageabilityKey) as? Bool
                ?? defaultFilterByDNSManageability
        }
        set {
            UserDefaults.standard.set(newValue, forKey: filterByDNSManageabilityKey)
        }
    }
}
