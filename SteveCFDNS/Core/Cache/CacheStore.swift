import Foundation
import SwiftData

/// Background writer for the SwiftData cache. Reads stay on the main context;
/// bulk delete/insert operations run off the main actor.
@ModelActor
actor CacheStore {
    func saveZones(_ zones: [Zone], scope: String) throws {
        let scopeKey = scope
        let descriptor = FetchDescriptor<CachedZone>(
            predicate: #Predicate { $0.accountScope == scopeKey }
        )
        for item in try modelContext.fetch(descriptor) {
            modelContext.delete(item)
        }

        let now = Date()
        for zone in zones {
            modelContext.insert(
                CachedZone(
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
                    expiresOn: zone.expiresOn,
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
            )
        }
        try modelContext.save()
    }

    func saveDNSRecords(_ records: [DNSRecord], zoneId: String, scope: String) throws {
        let scopeKey = scope
        let targetZoneId = zoneId
        let descriptor = FetchDescriptor<CachedDNSRecord>(
            predicate: #Predicate {
                $0.accountScope == scopeKey && $0.zoneId == targetZoneId
            }
        )
        for item in try modelContext.fetch(descriptor) {
            modelContext.delete(item)
        }

        let now = Date()
        for record in records {
            modelContext.insert(
                CachedDNSRecord(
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
            )
        }
        try modelContext.save()
    }

    func clearDNSRecords(zoneId: String, scope: String) throws {
        let scopeKey = scope
        let targetZoneId = zoneId
        let descriptor = FetchDescriptor<CachedDNSRecord>(
            predicate: #Predicate {
                $0.accountScope == scopeKey && $0.zoneId == targetZoneId
            }
        )
        for item in try modelContext.fetch(descriptor) {
            modelContext.delete(item)
        }
        try modelContext.save()
    }

    func clearAccount(scope: String) throws {
        let scopeKey = scope
        let zoneDescriptor = FetchDescriptor<CachedZone>(
            predicate: #Predicate { $0.accountScope == scopeKey }
        )
        for item in try modelContext.fetch(zoneDescriptor) {
            modelContext.delete(item)
        }

        let recordDescriptor = FetchDescriptor<CachedDNSRecord>(
            predicate: #Predicate { $0.accountScope == scopeKey }
        )
        for item in try modelContext.fetch(recordDescriptor) {
            modelContext.delete(item)
        }
        try modelContext.save()
    }

    func clearAll() throws {
        for item in try modelContext.fetch(FetchDescriptor<CachedZone>()) {
            modelContext.delete(item)
        }
        for item in try modelContext.fetch(FetchDescriptor<CachedDNSRecord>()) {
            modelContext.delete(item)
        }
        try modelContext.save()
    }
}
