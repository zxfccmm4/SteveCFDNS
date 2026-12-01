import Foundation

nonisolated enum DNSRecordPreferences {
    static let showSuggestionsKey = "settings.dnsShowSuggestions"
    static let defaultShowSuggestions = true

    static var showSuggestionsEnabled: Bool {
        get {
            UserDefaults.standard.object(forKey: showSuggestionsKey) as? Bool
                ?? defaultShowSuggestions
        }
        set {
            UserDefaults.standard.set(newValue, forKey: showSuggestionsKey)
        }
    }
}