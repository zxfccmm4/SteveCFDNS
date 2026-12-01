import Foundation
import SwiftData

@Model
final class CachedZone {

    @Attribute(.unique) var id: String
    var accountScope: String
    var name: String
    var statusRaw: String
    var paused: Bool
    var type: String
    var developmentMode: Int
    var nameServers: [String]
    var originalNameServers: [String]
    var modifiedOn: Date
    var createdOn: Date
    var expiresOn: Date?
    var accountId: String
    var accountName: String
    var planId: String?
    var planName: String?
    var planPrice: Double?
    var planCurrency: String?
    var planFrequency: String?
    var planIsSubscribed: Bool?
    var planCanSubscribe: Bool?
    var planLegacyId: String?
    var lastFetchedAt: Date

    init(
        id: String,
        accountScope: String,
        name: String,
        statusRaw: String,
        paused: Bool,
        type: String,
        developmentMode: Int,
        nameServers: [String],
        originalNameServers: [String],
        modifiedOn: Date,
        createdOn: Date,
        expiresOn: Date?,
        accountId: String,
        accountName: String,
        planId: String?,
        planName: String?,
        planPrice: Double?,
        planCurrency: String?,
        planFrequency: String?,
        planIsSubscribed: Bool?,
        planCanSubscribe: Bool?,
        planLegacyId: String?,
        lastFetchedAt: Date
    ) {
        self.id = id
        self.accountScope = accountScope
        self.name = name
        self.statusRaw = statusRaw
        self.paused = paused
        self.type = type
        self.developmentMode = developmentMode
        self.nameServers = nameServers
        self.originalNameServers = originalNameServers
        self.modifiedOn = modifiedOn
        self.createdOn = createdOn
        self.expiresOn = expiresOn
        self.accountId = accountId
        self.accountName = accountName
        self.planId = planId
        self.planName = planName
        self.planPrice = planPrice
        self.planCurrency = planCurrency
        self.planFrequency = planFrequency
        self.planIsSubscribed = planIsSubscribed
        self.planCanSubscribe = planCanSubscribe
        self.planLegacyId = planLegacyId
        self.lastFetchedAt = lastFetchedAt
    }
}
