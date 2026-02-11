import Foundation
import SwiftData

@MainActor
@Observable
final class CacheManager {

    static let shared = CacheManager()

    let zoneTTL: TimeInterval = 5 * 60
    let dnsRecordTTL: TimeInterval = 2 * 60

    private var context: ModelContext?

    private init() {}

    func configure(context: ModelContext) {
        self.context = context
    }

    func saveZones(_ zones: [Zone], scope: String?) {
        guard let context else { return }
        let scopeKey = scope ?? "default"
        let now = Date()

        do {
            var descriptor = FetchDescriptor<CachedZone>(
                predicate: #Predicate { $0.accountScope == scopeKey }
            )
            descriptor.includePendingChanges = true
            let existing = try context.fetch(descriptor)
            for item in existing {
                context.delete(item)
            }

            for zone in zones {
                let model = CachedZone(
                    id: zone.id,
                    accountScope: scopeKey,
                    name: zone.name,
                    statusRaw: zone.status.rawValue,
                    paused: zone.paused,
                    type: zone.type,
                    developmentMode: zone.developmentMode,
                    nameServers: zone.nameServers,
                    originalNameServers: zone.originalNameServers ?? [],
                    modifiedOn: zone.modifiedOn,
                    createdOn: zone.createdOn,
                    accountId: zone.account.id,
                    accountName: zone.account.name,
                    planId: zone.plan?.id,
                    planName: zone.plan?.name,
                    planPrice: zone.plan?.price,
                    planCurrency: zone.plan?.currency,
                    planFrequency: zone.plan?.frequency,
                    planIsSubscribed: zone.plan?.isSubscribed,
                    planCanSubscribe: zone.plan?.canSubscribe,
                    planLegacyId: zone.plan?.legacyId,
                    lastFetchedAt: now
                )
                context.insert(model)
            }

            try context.save()
        } catch {
            Task { await AppLogger.shared.error("cache", "save zones failed", details: error.localizedDescription) }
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
        guard let context else { return }
        let scopeKey = scope ?? "default"
        let now = Date()

        do {
            let descriptor = FetchDescriptor<CachedDNSRecord>(
                predicate: #Predicate {
                    $0.accountScope == scopeKey && $0.zoneId == zoneId
                }
            )
            let existing = try context.fetch(descriptor)
            for item in existing {
                context.delete(item)
            }

            for record in records {
                let model = CachedDNSRecord(
                    id: record.id,
                    accountScope: scopeKey,
                    zoneId: record.zoneId,
                    zoneName: record.zoneName,
                    name: record.name,
                    typeRaw: record.type.rawValue,
                    content: record.content,
                    proxiable: record.proxiable,
                    proxied: record.proxied,
                    ttl: record.ttl,
                    locked: record.locked,
                    priority: record.priority,
                    comment: record.comment,
                    tags: record.tags,
                    createdOn: record.createdOn,
                    modifiedOn: record.modifiedOn,
                    lastFetchedAt: now
                )
                context.insert(model)
            }

            try context.save()
        } catch {
            Task { await AppLogger.shared.error("cache", "save DNS records failed", details: error.localizedDescription) }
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
        guard let context else { return }
        let scopeKey = scope ?? "default"

        do {
            let descriptor = FetchDescriptor<CachedDNSRecord>(
                predicate: #Predicate {
                    $0.accountScope == scopeKey && $0.zoneId == zoneId
                }
            )
            let existing = try context.fetch(descriptor)
            for item in existing {
                context.delete(item)
            }
            try context.save()
        } catch {
            Task { await AppLogger.shared.error("cache", "clear DNS records failed", details: error.localizedDescription) }
        }
    }
}
