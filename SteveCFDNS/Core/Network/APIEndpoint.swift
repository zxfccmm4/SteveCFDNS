import Foundation

// MARK: - HTTP Method

nonisolated enum HTTPMethod: String, Sendable {
    case GET, POST, PUT, PATCH, DELETE
}

// MARK: - API Endpoint

nonisolated enum APIEndpoint: Sendable {

    // MARK: Auth
    case verifyToken
    case getUserProfile
    case getTokenDetails(tokenId: String)

    // MARK: Accounts
    case listAccounts

    // MARK: Zones
    case listZones(page: Int = 1, perPage: Int = 50)
    case getZone(zoneId: String)
    case createZone(body: ZoneCreateBody)
    case deleteZone(zoneId: String)
    case purgeAllCache(zoneId: String)

    // MARK: DNS Records
    case listDNSRecords(zoneId: String, page: Int = 1, perPage: Int = 100, type: DNSRecordType? = nil)
    case getDNSRecord(zoneId: String, recordId: String)
    case createDNSRecord(zoneId: String, record: DNSRecordCreate)
    case updateDNSRecord(zoneId: String, recordId: String, record: DNSRecordUpdate)
    case patchDNSRecord(zoneId: String, recordId: String, proxied: Bool)
    case deleteDNSRecord(zoneId: String, recordId: String)

    case exportDNSRecords(zoneId: String)
    case importDNSRecords(zoneId: String)

    case getSSLSetting(zoneId: String)
    case updateSSLSetting(zoneId: String, value: SSLMode)
    case listCertificatePacks(zoneId: String)

    case purgeCacheByURLs(zoneId: String, urls: [String])

    case listPageRules(zoneId: String)
    case createPageRule(zoneId: String, body: PageRuleCreateBody)
    case updatePageRule(zoneId: String, ruleId: String, body: PageRuleCreateBody)
    case deletePageRule(zoneId: String, ruleId: String)

    case listFirewallRules(zoneId: String)
    case getSecurityLevel(zoneId: String)
    case listRulesets(zoneId: String)
    case createRuleset(zoneId: String, body: RulesetCreateBody)

    case deleteRuleset(zoneId: String, rulesetId: String)
    case listRulesetRules(zoneId: String, rulesetId: String)
    case createRulesetRule(zoneId: String, rulesetId: String, body: RulesetRuleCreateBody)
    case updateRulesetRule(zoneId: String, rulesetId: String, ruleId: String, body: RulesetRuleUpdateBody)
    case deleteRulesetRule(zoneId: String, rulesetId: String, ruleId: String)
    case listWorkers(accountId: String)

    // MARK: Phase-level Rulesets
    case getPhaseRuleset(zoneId: String, phase: RulesetPhase)
    case updatePhaseRuleset(zoneId: String, phase: RulesetPhase, body: PhaseRulesetUpdateBody)
    case createPhaseRule(zoneId: String, phase: RulesetPhase, body: RulesetRuleCreateBody)
    case updatePhaseRule(zoneId: String, phase: RulesetPhase, ruleId: String, body: RulesetRuleUpdateBody)
    case deletePhaseRule(zoneId: String, phase: RulesetPhase, ruleId: String)

    case getZoneAnalytics(zoneId: String, since: String? = nil, until: String? = nil)

    // MARK: - Path

    var path: String {
        switch self {
        case .verifyToken:
            "user/tokens/verify"
        case .getUserProfile:
            "user"
        case .listAccounts:
            "accounts"
        case .getTokenDetails(let tokenId):
            "user/tokens/\(tokenId)"
        case .listZones:
            "zones"
        case .getZone(let zoneId):
            "zones/\(zoneId)"
        case .createZone:
            "zones"
        case .deleteZone(let zoneId):
            "zones/\(zoneId)"
        case .purgeAllCache(let zoneId):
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
        case .exportDNSRecords(let zoneId):
            "zones/\(zoneId)/dns_records/export"
        case .importDNSRecords(let zoneId):
            "zones/\(zoneId)/dns_records/import"
        case .getSSLSetting(let zoneId), .updateSSLSetting(let zoneId, _):
            "zones/\(zoneId)/settings/ssl"
        case .listCertificatePacks(let zoneId):
            "zones/\(zoneId)/ssl/certificate_packs"
        case .purgeCacheByURLs(let zoneId, _):
            "zones/\(zoneId)/purge_cache"
        case .listPageRules(let zoneId), .createPageRule(let zoneId, _):
            "zones/\(zoneId)/pagerules"
        case .updatePageRule(let zoneId, let ruleId, _), .deletePageRule(let zoneId, let ruleId):
            "zones/\(zoneId)/pagerules/\(ruleId)"
        case .listFirewallRules(let zoneId):
            "zones/\(zoneId)/firewall/rules"
        case .getSecurityLevel(let zoneId):
            "zones/\(zoneId)/settings/security_level"
        case .listRulesets(let zoneId), .createRuleset(let zoneId, _):
            "zones/\(zoneId)/rulesets"
        case .deleteRuleset(let zoneId, let rulesetId):
            "zones/\(zoneId)/rulesets/\(rulesetId)"
        case .listRulesetRules(let zoneId, let rulesetId), .createRulesetRule(let zoneId, let rulesetId, _):
            "zones/\(zoneId)/rulesets/\(rulesetId)/rules"
        case .updateRulesetRule(let zoneId, let rulesetId, let ruleId, _), .deleteRulesetRule(let zoneId, let rulesetId, let ruleId):
            "zones/\(zoneId)/rulesets/\(rulesetId)/rules/\(ruleId)"
        case .listWorkers(let accountId):
            "accounts/\(accountId)/workers/scripts"
        case .getPhaseRuleset(let zoneId, let phase), .updatePhaseRuleset(let zoneId, let phase, _):
            "zones/\(zoneId)/rulesets/phases/\(phase.rawValue)/entrypoint"
        case .createPhaseRule(let zoneId, let phase, _):
            "zones/\(zoneId)/rulesets/phases/\(phase.rawValue)/entrypoint/rules"
        case .updatePhaseRule(let zoneId, let phase, let ruleId, _), .deletePhaseRule(let zoneId, let phase, let ruleId):
            "zones/\(zoneId)/rulesets/phases/\(phase.rawValue)/entrypoint/rules/\(ruleId)"
        case .getZoneAnalytics(let zoneId, _, _):
            "zones/\(zoneId)/analytics/dashboard"
        }
    }

    // MARK: - HTTP Method

    var method: HTTPMethod {
        switch self {
        case .verifyToken, .getUserProfile, .listAccounts, .getTokenDetails,
              .listZones, .getZone,
              .listDNSRecords, .getDNSRecord, .exportDNSRecords,
              .getSSLSetting, .listCertificatePacks,
              .listPageRules, .listFirewallRules, .getSecurityLevel,
              .listRulesets, .listRulesetRules,
              .listWorkers, .getZoneAnalytics,
              .getPhaseRuleset:
            .GET
        case .createDNSRecord, .purgeAllCache, .createZone, .purgeCacheByURLs, .createPageRule, .importDNSRecords,
             .createRuleset, .createRulesetRule, .createPhaseRule:
            .POST
        case .updateSSLSetting:
            .PATCH
        case .updateDNSRecord, .updatePhaseRuleset:
            .PUT
        case .patchDNSRecord, .updatePageRule, .updateRulesetRule, .updatePhaseRule:
            .PATCH
        case .deleteZone, .deleteDNSRecord, .deletePageRule, .deleteRuleset, .deleteRulesetRule, .deletePhaseRule:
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
        case .createZone(let body):
            body
        case .patchDNSRecord(_, _, let proxied):
            ["proxied": proxied]
        case .updateSSLSetting(_, let value):
            ["value": value.rawValue]
        case .purgeAllCache:
            ["purge_everything": true]
        case .purgeCacheByURLs(_, let urls):
            ["files": urls]
        case .createPageRule(_, let body), .updatePageRule(_, _, let body):
            body
        case .createRuleset(_, let body):
            body
        case .createRulesetRule(_, _, let body):
            body
        case .updateRulesetRule(_, _, _, let body):
            body
        case .updatePhaseRuleset(_, _, let body):
            body
        case .createPhaseRule(_, _, let body):
            body
        case .updatePhaseRule(_, _, _, let body):
            body
        default:
            nil
        }
    }
}
