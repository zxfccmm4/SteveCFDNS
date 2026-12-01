import Foundation
import SwiftData

@MainActor
@Observable
final class CacheManager {

    static let shared = CacheManager()

    let zoneTTL: TimeInterval = 5 * 60
    let dnsRecordTTL: TimeInterval = 2 * 60
    let domainLifecycleTTL: TimeInterval = 12 * 60 * 60
    private(set) var domainLifecycleRevision: Int = 0

    private var context: ModelContext?
    private var backgroundStore: CacheStore?
    private let domainLifecycleStoreKey = "cache.domainLifecycle.v1"

    private init() {}

    private struct DomainLifecycleCacheEntry: Codable {
        let domain: String
        let registeredAt: Date?
        let expiresAt: Date?
        let fetchedAt: Date
    }

    func configure(context: ModelContext) {
        self.context = context
        backgroundStore = CacheStore(modelContainer: context.container)
    }

    func saveZones(_ zones: [Zone], scope: String?) {
        let scopeKey = scope ?? "default"
        guard let backgroundStore else { return }

        Task {
            do {
                try await backgroundStore.saveZones(zones, scope: scopeKey)
            } catch {
                Task { await AppLogger.shared.error("cache", "save zones failed", details: error.localizedDescription) }
            }
        }
    }

    func loadZones(scope: String?, allowExpired: Bool = false) -> [Zone]? {
        guard let context else { return nil }
        let scopeKey = scope ?? "default"

        do {
            let descriptor = FetchDescriptor<CachedZone>(
                predicate: #Predicate { $0.accountScope == scopeKey },
                sortBy: [SortDescriptor(\CachedZone.name)]
            )
            let cached = try context.fetch(descriptor)
            guard !cached.isEmpty else { return nil }

            if !allowExpired {
                let newest = cached.map(\.lastFetchedAt).max() ?? .distantPast
                if Date().timeIntervalSince(newest) > zoneTTL { return nil }
            }

            return cached.map { item in
                let status = ZoneStatus(rawValue: item.statusRaw) ?? .pending
                let account = ZoneAccount(id: item.accountId, name: item.accountName)
                let plan: ZonePlan? = {
                    guard let id = item.planId, let name = item.planName else { return nil }
                    return ZonePlan(
                        id: id,
                        name: name,
                        price: item.planPrice,
                        currency: item.planCurrency,
                        frequency: item.planFrequency,
                        isSubscribed: item.planIsSubscribed,
                        canSubscribe: item.planCanSubscribe,
                        legacyId: item.planLegacyId
                    )
                }()

                return Zone(
                    id: item.id,
                    name: item.name,
                    status: status,
                    paused: item.paused,
                    type: item.type,
                    developmentMode: item.developmentMode,
                    nameServers: item.nameServers,
                    originalNameServers: item.originalNameServers.isEmpty ? nil : item.originalNameServers,
                    modifiedOn: item.modifiedOn,
                    createdOn: item.createdOn,
                    expiresOn: item.expiresOn,
                    account: account,
                    plan: plan
                )
            }
        } catch {
            Task { await AppLogger.shared.error("cache", "load zones failed", details: error.localizedDescription) }
            return nil
        }
    }

    func saveDNSRecords(_ records: [DNSRecord], zoneId: String, scope: String?) {
        let scopeKey = scope ?? "default"
        guard let backgroundStore else { return }

        Task {
            do {
                try await backgroundStore.saveDNSRecords(records, zoneId: zoneId, scope: scopeKey)
            } catch {
                Task { await AppLogger.shared.error("cache", "save DNS records failed", details: error.localizedDescription) }
            }
        }
    }

    func loadDNSRecords(zoneId: String, scope: String?, allowExpired: Bool = false) -> [DNSRecord]? {
        guard let context else { return nil }
        let scopeKey = scope ?? "default"

        do {
            let descriptor = FetchDescriptor<CachedDNSRecord>(
                predicate: #Predicate {
                    $0.accountScope == scopeKey && $0.zoneId == zoneId
                },
                sortBy: [SortDescriptor(\CachedDNSRecord.name)]
            )
            let cached = try context.fetch(descriptor)
            guard !cached.isEmpty else { return nil }

            if !allowExpired {
                let newest = cached.map(\.lastFetchedAt).max() ?? .distantPast
                if Date().timeIntervalSince(newest) > dnsRecordTTL { return nil }
            }

            return cached.map { item in
                DNSRecord(
                    id: item.id,
                    zoneId: item.zoneId,
                    zoneName: item.zoneName,
                    name: item.name,
                    type: DNSRecordType(rawValue: item.typeRaw),
                    content: item.content,
                    proxiable: item.proxiable,
                    proxied: item.proxied,
                    ttl: item.ttl,
                    locked: item.locked,
                    priority: item.priority,
                    comment: item.comment,
                    tags: item.tags,
                    createdOn: item.createdOn,
                    modifiedOn: item.modifiedOn
                )
            }
        } catch {
            Task { await AppLogger.shared.error("cache", "load DNS records failed", details: error.localizedDescription) }
            return nil
        }
    }

    func clearDNSRecords(zoneId: String, scope: String?) {
        let scopeKey = scope ?? "default"
        guard let backgroundStore else { return }

        Task {
            do {
                try await backgroundStore.clearDNSRecords(zoneId: zoneId, scope: scopeKey)
            } catch {
                Task { await AppLogger.shared.error("cache", "clear DNS records failed", details: error.localizedDescription) }
            }
        }
    }

    func clearAccount(scope: String) {
        guard let backgroundStore else { return }

        Task {
            do {
                try await backgroundStore.clearAccount(scope: scope)
            } catch {
                Task { await AppLogger.shared.error("cache", "clear account cache failed", details: error.localizedDescription) }
            }
        }
    }

    func clearAll() {
        UserDefaults.standard.removeObject(forKey: domainLifecycleStoreKey)
        domainLifecycleRevision &+= 1
        guard let backgroundStore else { return }

        Task {
            do {
                try await backgroundStore.clearAll()
            } catch {
                Task { await AppLogger.shared.error("cache", "clear all cache failed", details: error.localizedDescription) }
            }
        }
    }

    func saveDomainLifecycle(domain: String, registeredAt: Date?, expiresAt: Date?) {
        let key = canonicalDomain(domain)
        guard !key.isEmpty else { return }

        var store = loadDomainLifecycleStore()
        store[key] = DomainLifecycleCacheEntry(
            domain: key,
            registeredAt: registeredAt,
            expiresAt: expiresAt,
            fetchedAt: Date()
        )
        saveDomainLifecycleStore(store)
        domainLifecycleRevision &+= 1
    }

    func clearDomainLifecycle(domain: String) {
        let key = canonicalDomain(domain)
        guard !key.isEmpty else { return }

        var store = loadDomainLifecycleStore()
        guard store.removeValue(forKey: key) != nil else { return }
        saveDomainLifecycleStore(store)
        domainLifecycleRevision &+= 1
    }

    func loadDomainLifecycle(domain: String, allowExpired: Bool = false) -> (registeredAt: Date?, expiresAt: Date?)? {
        let key = canonicalDomain(domain)
        guard !key.isEmpty else { return nil }

        let store = loadDomainLifecycleStore()
        guard let entry = store[key], entry.expiresAt != nil else { return nil }

        if !allowExpired, Date().timeIntervalSince(entry.fetchedAt) > domainLifecycleTTL {
            return nil
        }

        return (entry.registeredAt, entry.expiresAt)
    }

    func loadDomainLifecycles(allowExpired: Bool = false) -> [String: (registeredAt: Date?, expiresAt: Date?)] {
        let store = loadDomainLifecycleStore()
        let now = Date()
        var result: [String: (registeredAt: Date?, expiresAt: Date?)] = [:]
        result.reserveCapacity(store.count)

        for (key, entry) in store {
            guard entry.expiresAt != nil else { continue }
            if !allowExpired, now.timeIntervalSince(entry.fetchedAt) > domainLifecycleTTL {
                continue
            }
            result[key] = (entry.registeredAt, entry.expiresAt)
        }
        return result
    }

    private func loadDomainLifecycleStore() -> [String: DomainLifecycleCacheEntry] {
        guard let data = UserDefaults.standard.data(forKey: domainLifecycleStoreKey) else {
            return [:]
        }
        do {
            return try JSONDecoder().decode([String: DomainLifecycleCacheEntry].self, from: data)
        } catch {
            Task { await AppLogger.shared.warning("cache", "decode domain lifecycle store failed", details: error.localizedDescription) }
            return [:]
        }
    }

    private func saveDomainLifecycleStore(_ store: [String: DomainLifecycleCacheEntry]) {
        do {
            let data = try JSONEncoder().encode(store)
            UserDefaults.standard.set(data, forKey: domainLifecycleStoreKey)
        } catch {
            Task { await AppLogger.shared.warning("cache", "encode domain lifecycle store failed", details: error.localizedDescription) }
        }
    }

    private func canonicalDomain(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
