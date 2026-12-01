import Foundation

/// Stores permission-check results per account so switching tokens cannot
/// reuse another account's denied capabilities.
nonisolated enum PermissionCheckSnapshotStore {
    private static let storeKey = "permissionCheck.snapshots.v2"
    private static let currentAccountKey = "currentAccountId"

    private struct Snapshot: Codable {
        let deniedCapabilityIDs: [String]
        let checkedAt: Date
    }

    private static var currentScope: String {
        UserDefaults.standard.string(forKey: currentAccountKey) ?? "default"
    }

    static func save(deniedCapabilityIDs: [String], checkedAt: Date, accountId: String? = nil) {
        let scope = accountId ?? currentScope
        var store = loadStore()
        store[scope] = Snapshot(deniedCapabilityIDs: deniedCapabilityIDs, checkedAt: checkedAt)
        saveStore(store)
    }

    static func hasRecentDeniedCapability(
        id: String,
        maxAge: TimeInterval = 60 * 60 * 24,
        accountId: String? = nil
    ) -> Bool {
        guard let snapshot = snapshot(for: accountId ?? currentScope) else { return false }
        guard Date().timeIntervalSince(snapshot.checkedAt) <= maxAge else { return false }
        return snapshot.deniedCapabilityIDs.contains(id)
    }

    static func latestDeniedCapabilityIDs(accountId: String? = nil) -> [String] {
        snapshot(for: accountId ?? currentScope)?.deniedCapabilityIDs ?? []
    }

    static func latestCheckedAt(accountId: String? = nil) -> Date? {
        snapshot(for: accountId ?? currentScope)?.checkedAt
    }

    static func clearDeniedCapability(id: String, accountId: String? = nil) {
        let scope = accountId ?? currentScope
        var store = loadStore()
        guard let snapshot = store[scope] else { return }
        let updated = snapshot.deniedCapabilityIDs.filter { $0 != id }
        guard updated.count != snapshot.deniedCapabilityIDs.count else { return }
        store[scope] = Snapshot(deniedCapabilityIDs: updated, checkedAt: snapshot.checkedAt)
        saveStore(store)
    }

    static func clear(accountId: String) {
        var store = loadStore()
        store.removeValue(forKey: accountId)
        saveStore(store)
    }

    static func clearAll() {
        UserDefaults.standard.removeObject(forKey: storeKey)
    }

    private static func snapshot(for scope: String) -> Snapshot? {
        loadStore()[scope]
    }

    private static func loadStore() -> [String: Snapshot] {
        guard let data = UserDefaults.standard.data(forKey: storeKey),
              let decoded = try? JSONDecoder().decode([String: Snapshot].self, from: data) else {
            return [:]
        }
        return decoded
    }

    private static func saveStore(_ store: [String: Snapshot]) {
        guard let data = try? JSONEncoder().encode(store) else { return }
        UserDefaults.standard.set(data, forKey: storeKey)
    }
}
