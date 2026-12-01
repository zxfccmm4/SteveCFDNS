import Foundation

// MARK: - HTTP Method

nonisolated enum HTTPMethod: String, Sendable {
    case GET, POST, PUT, PATCH, DELETE
}

// MARK: - API Endpoint

nonisolated enum APIEndpoint: Sendable {

    // MARK: Auth
    case verifyToken
    case verifyAccountToken(accountId: String)
    case getUserProfile
    case getTokenDetails(tokenId: String)
    case getAccountTokenDetails(accountId: String, tokenId: String)

    // MARK: Accounts
    case listAccounts

    // MARK: Zones
    case listZones(page: Int = 1, perPage: Int = 50)
    case getZone(zoneId: String)
    case listRegistrarDomains(accountId: String, page: Int = 1, perPage: Int = 100)
    case getRegistrarDomain(accountId: String, domainName: String)
    case createZone(body: ZoneCreateBody)
    case deleteZone(zoneId: String)
    case patchZone(zoneId: String, paused: Bool)
    case activationCheckZone(zoneId: String)
    case getDevelopmentMode(zoneId: String)
    case updateDevelopmentMode(zoneId: String, enabled: Bool)
    case purgeAllCache(zoneId: String)
    case purgeCacheByURLs(zoneId: String, urls: [String])
    case purgeCacheSelective(zoneId: String, body: PurgeCacheSelectiveBody)

    // MARK: DNS Records
    case listDNSRecords(zoneId: String, page: Int = 1, perPage: Int = 100, type: DNSRecordType? = nil)
    case getDNSRecord(zoneId: String, recordId: String)
    case createDNSRecord(zoneId: String, record: DNSRecordCreate)
    case updateDNSRecord(zoneId: String, recordId: String, record: DNSRecordUpdate)
    case patchDNSRecord(zoneId: String, recordId: String, proxied: Bool)
    case deleteDNSRecord(zoneId: String, recordId: String)
    case batchDNSRecords(zoneId: String, body: DNSRecordBatchBody)

    case exportDNSRecords(zoneId: String)
    case importDNSRecords(zoneId: String)

    case getSSLSetting(zoneId: String)
    case updateSSLSetting(zoneId: String, value: SSLMode)
    case getZoneStringSetting(zoneId: String, settingId: String)
    case updateZoneStringSetting(zoneId: String, settingId: String, value: String)
    case listCertificatePacks(zoneId: String)

    case listPageRules(zoneId: String)
    case createPageRule(zoneId: String, body: PageRuleCreateBody)
    case updatePageRule(zoneId: String, ruleId: String, body: PageRuleCreateBody)
    case deletePageRule(zoneId: String, ruleId: String)

    case listRulesets(zoneId: String)

    case createRulesetRule(zoneId: String, rulesetId: String, body: RulesetRuleCreateBody)
    case updateRulesetRule(zoneId: String, rulesetId: String, ruleId: String, body: RulesetRuleUpdateBody)
    case deleteRulesetRule(zoneId: String, rulesetId: String, ruleId: String)
    case listWorkers(accountId: String)
    case getWhoisRecord(accountId: String, domainName: String)

    // MARK: Phase-level Rulesets
    case getPhaseRuleset(zoneId: String, phase: RulesetPhase)
    case updatePhaseRuleset(zoneId: String, phase: RulesetPhase, body: PhaseRulesetUpdateBody)

    case getZoneAnalytics(zoneId: String, since: String? = nil, until: String? = nil)

    // MARK: - Path

    var path: String {
        switch self {
        case .verifyToken:
            "user/tokens/verify"
        case .verifyAccountToken(let accountId):
            "accounts/\(accountId)/tokens/verify"
        case .getUserProfile:
            "user"
        case .listAccounts:
            "accounts"
        case .getTokenDetails(let tokenId):
            "user/tokens/\(tokenId)"
        case .getAccountTokenDetails(let accountId, let tokenId):
            "accounts/\(accountId)/tokens/\(tokenId)"
        case .listZones:
            "zones"
        case .getZone(let zoneId):
            "zones/\(zoneId)"
        case .listRegistrarDomains(let accountId, _, _):
            "accounts/\(accountId)/registrar/domains"
        case .getRegistrarDomain(let accountId, let domainName):
            "accounts/\(accountId)/registrar/domains/\(domainName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? domainName)"
        case .createZone:
            "zones"
        case .deleteZone(let zoneId), .patchZone(let zoneId, _):
            "zones/\(zoneId)"
        case .activationCheckZone(let zoneId):
            "zones/\(zoneId)/activation_check"
        case .getDevelopmentMode(let zoneId), .updateDevelopmentMode(let zoneId, _):
            "zones/\(zoneId)/settings/development_mode"
        case .purgeAllCache(let zoneId), .purgeCacheByURLs(let zoneId, _), .purgeCacheSelective(let zoneId, _):
            "zones/\(zoneId)/purge_cache"
        case .listDNSRecords(let zoneId, _, _, _):
            "zones/\(zoneId)/dns_records"
        case .getDNSRecord(let zoneId, let recordId):
            "zones/\(zoneId)/dns_records/\(recordId)"
        case .createDNSRecord(let zoneId, _):
            "zones/\(zoneId)/dns_records"
        case .updateDNSRecord(let zoneId, let recordId, _):
            "zones/\(zoneId)/dns_records/\(recordId)"
        case .patchDNSRecord(let zoneId, let recordId, _):
            "zones/\(zoneId)/dns_records/\(recordId)"
        case .deleteDNSRecord(let zoneId, let recordId):
            "zones/\(zoneId)/dns_records/\(recordId)"
        case .batchDNSRecords(let zoneId, _):
            "zones/\(zoneId)/dns_records/batch"
        case .exportDNSRecords(let zoneId):
            "zones/\(zoneId)/dns_records/export"
        case .importDNSRecords(let zoneId):
            "zones/\(zoneId)/dns_records/import"
        case .getSSLSetting(let zoneId), .updateSSLSetting(let zoneId, _):
            "zones/\(zoneId)/settings/ssl"
        case .getZoneStringSetting(let zoneId, let settingId), .updateZoneStringSetting(let zoneId, let settingId, _):
            "zones/\(zoneId)/settings/\(settingId)"
        case .listCertificatePacks(let zoneId):
            "zones/\(zoneId)/ssl/certificate_packs"
        case .listPageRules(let zoneId), .createPageRule(let zoneId, _):
            "zones/\(zoneId)/pagerules"
        case .updatePageRule(let zoneId, let ruleId, _), .deletePageRule(let zoneId, let ruleId):
            "zones/\(zoneId)/pagerules/\(ruleId)"
        case .listRulesets(let zoneId):
            "zones/\(zoneId)/rulesets"
        case .createRulesetRule(let zoneId, let rulesetId, _):
            "zones/\(zoneId)/rulesets/\(rulesetId)/rules"
        case .updateRulesetRule(let zoneId, let rulesetId, let ruleId, _), .deleteRulesetRule(let zoneId, let rulesetId, let ruleId):
            "zones/\(zoneId)/rulesets/\(rulesetId)/rules/\(ruleId)"
        case .listWorkers(let accountId):
            "accounts/\(accountId)/workers/scripts"
        case .getWhoisRecord(let accountId, _):
            "accounts/\(accountId)/intel/whois"
        case .getPhaseRuleset(let zoneId, let phase), .updatePhaseRuleset(let zoneId, let phase, _):
            "zones/\(zoneId)/rulesets/phases/\(phase.rawValue)/entrypoint"
        case .getZoneAnalytics(let zoneId, _, _):
            "zones/\(zoneId)/analytics/dashboard"
        }
    }

    // MARK: - HTTP Method

    var method: HTTPMethod {
        switch self {
        case .verifyToken, .verifyAccountToken, .getUserProfile, .listAccounts, .getTokenDetails, .getAccountTokenDetails,
              .listZones, .getZone, .getDevelopmentMode,
              .listRegistrarDomains,
              .getRegistrarDomain,
              .listDNSRecords, .getDNSRecord, .exportDNSRecords,
              .getSSLSetting, .getZoneStringSetting, .listCertificatePacks,
              .listPageRules,
              .listRulesets,
              .listWorkers, .getZoneAnalytics,
              .getWhoisRecord,
              .getPhaseRuleset:
            .GET
        case .createDNSRecord, .purgeAllCache, .createZone, .purgeCacheByURLs, .purgeCacheSelective,
             .createPageRule, .importDNSRecords,
             .createRulesetRule:
            .POST
        case .batchDNSRecords:
            .POST
        case .updateSSLSetting, .updateZoneStringSetting, .patchZone, .updateDevelopmentMode:
            .PATCH
        case .updateDNSRecord, .updatePhaseRuleset, .activationCheckZone:
            .PUT
        case .patchDNSRecord, .updatePageRule, .updateRulesetRule:
            .PATCH
        case .deleteZone, .deleteDNSRecord, .deletePageRule, .deleteRulesetRule:
            .DELETE
        }
    }

    // MARK: - Query Parameters

    var queryItems: [URLQueryItem]? {
        switch self {
        case .listZones(let page, let perPage):
            return [
                URLQueryItem(name: "page", value: "\(page)"),
                URLQueryItem(name: "per_page", value: "\(perPage)"),
            ]
        case .listRegistrarDomains(_, let page, let perPage):
            return [
                URLQueryItem(name: "page", value: "\(page)"),
                URLQueryItem(name: "per_page", value: "\(perPage)"),
            ]
        case .listDNSRecords(_, let page, let perPage, let type):
            var items = [
                URLQueryItem(name: "page", value: "\(page)"),
                URLQueryItem(name: "per_page", value: "\(perPage)"),
            ]
            if let type {
                items.append(URLQueryItem(name: "type", value: type.rawValue))
            }
            return items
        case .getZoneAnalytics(_, let since, let until):
            var items: [URLQueryItem] = []
            if let since { items.append(URLQueryItem(name: "since", value: since)) }
            if let until { items.append(URLQueryItem(name: "until", value: until)) }
            return items.isEmpty ? nil : items
        case .getWhoisRecord(_, let domainName):
            return [URLQueryItem(name: "domain", value: domainName)]
        case .getTokenDetails:
            return nil
        default:
            return nil
        }
    }

    // MARK: - Request Body

    var body: (any Encodable & Sendable)? {
        switch self {
        case .createDNSRecord(_, let record):
            record
        case .updateDNSRecord(_, _, let record):
            record
        case .batchDNSRecords(_, let body):
            body
        case .createZone(let body):
            body
        case .patchDNSRecord(_, _, let proxied):
            ["proxied": proxied]
        case .patchZone(_, let paused):
            ["paused": paused]
        case .updateDevelopmentMode(_, let enabled):
            ["value": enabled ? "on" : "off"]
        case .updateSSLSetting(_, let value):
            ["value": value.rawValue]
        case .updateZoneStringSetting(_, _, let value):
            ["value": value]
        case .purgeAllCache:
            ["purge_everything": true]
        case .purgeCacheByURLs(_, let urls):
            ["files": urls]
        case .purgeCacheSelective(_, let body):
            body
        case .createPageRule(_, let body), .updatePageRule(_, _, let body):
            body
        case .createRulesetRule(_, _, let body):
            body
        case .updateRulesetRule(_, _, _, let body):
            body
        case .updatePhaseRuleset(_, _, let body):
            body
        default:
            nil
        }
    }
}
