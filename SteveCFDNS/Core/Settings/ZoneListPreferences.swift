import Foundation

nonisolated enum ZoneListPreferences {
    static let filterByDNSManageabilityKey = "settings.zoneFilterByDNSEnabled"
    static let defaultFilterByDNSManageability = true
    static let showExpirationInListKey = "settings.zoneListShowExpirationInList"
    static let defaultShowExpirationInList = true
    static let sortOptionKey = "settings.zoneListSortOption"
    static let defaultSortOptionRawValue = "nameAscending"
    static let lastAutoRefreshTimestampKey = "settings.zoneListLastAutoRefreshTimestamp"

    static var filterByDNSManageabilityEnabled: Bool {
        get {
            UserDefaults.standard.object(forKey: filterByDNSManageabilityKey) as? Bool
                ?? defaultFilterByDNSManageability
        }
        set {
            UserDefaults.standard.set(newValue, forKey: filterByDNSManageabilityKey)
        }
    }

    static var showExpirationInListEnabled: Bool {
        get {
            UserDefaults.standard.object(forKey: showExpirationInListKey) as? Bool
                ?? defaultShowExpirationInList
        }
        set {
            UserDefaults.standard.set(newValue, forKey: showExpirationInListKey)
        }
    }
}
