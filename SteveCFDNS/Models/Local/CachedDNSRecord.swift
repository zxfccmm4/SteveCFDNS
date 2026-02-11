import Foundation
import SwiftData

@Model
final class CachedDNSRecord {

    @Attribute(.unique) var id: String
    var accountScope: String
    var zoneId: String
    var zoneName: String
    var name: String
    var typeRaw: String
    var content: String
    var proxiable: Bool
    var proxied: Bool
    var ttl: Int
    var locked: Bool
    var priority: Int?
    var comment: String?
    var tags: [String]
    var createdOn: Date
    var modifiedOn: Date
    var lastFetchedAt: Date

    init(
        id: String,
        accountScope: String,
        zoneId: String,
        zoneName: String,
        name: String,
        typeRaw: String,
        content: String,
        proxiable: Bool,
        proxied: Bool,
        ttl: Int,
        locked: Bool,
        priority: Int?,
        comment: String?,
        tags: [String],
        createdOn: Date,
        modifiedOn: Date,
        lastFetchedAt: Date
    ) {
        self.id = id
        self.accountScope = accountScope
        self.zoneId = zoneId
        self.zoneName = zoneName
        self.name = name
        self.typeRaw = typeRaw
        self.content = content
        self.proxiable = proxiable
        self.proxied = proxied
        self.ttl = ttl
        self.locked = locked
        self.priority = priority
        self.comment = comment
        self.tags = tags
        self.createdOn = createdOn
        self.modifiedOn = modifiedOn
        self.lastFetchedAt = lastFetchedAt
    }
}
