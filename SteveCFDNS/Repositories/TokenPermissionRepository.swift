import Foundation

nonisolated enum TokenCapabilityStatus: String, Sendable {
    case granted
    case denied
    case skipped
    case failed
    case unverified
}

nonisolated struct TokenCapabilityResult: Identifiable, Sendable {
    let id: String
    let title: String
    let module: TokenCapabilityModule
    let status: TokenCapabilityStatus
    let detail: String
    let checkMode: CapabilityCheckMode
    let requiredPermissions: [CloudflarePermission]
    let evidenceEndpoint: String?
    let evidenceSourceURL: String

    var suggestedPermission: String? {
        guard !requiredPermissions.isEmpty else { return nil }
        let values = requiredPermissions.map(\.humanReadable)
        return values.joined(separator: " / ")
    }
}

@MainActor
final class TokenPermissionRepository {

    nonisolated struct Dependencies: Sendable {
        let verifyToken: @Sendable () async throws -> TokenVerifyResult
        let getTokenDetails: @Sendable (_ tokenId: String) async throws -> TokenDetails
        let listZones: @Sendable () async throws -> [Zone]
        let listAccounts: @Sendable () async throws -> [Account]
        let requestProbe: @Sendable (_ endpoint: APIEndpoint) async throws -> Void
    }

    private struct EvaluationContext: Sendable {
        var zoneId: String?
        var accountId: String?
    }

    private enum ForbiddenDiagnosis {
        case missingPermission
        case planLimited
        case unknown
    }

    private let dependencies: Dependencies
    private(set) var lastDetectedZoneId: String?
    private(set) var lastDetectedAccountId: String?

    init(apiClient: CloudflareAPIClient) {
        self.dependencies = .live(apiClient: apiClient)
    }

    init(dependencies: Dependencies) {
        self.dependencies = dependencies
    }

    func runChecks() async -> [TokenCapabilityResult] {
        lastDetectedZoneId = nil
        lastDetectedAccountId = nil

        var resultsByID: [String: TokenCapabilityResult] = [:]

        let verifyResult = await runVerifyProbe()
        resultsByID[verifyResult.result.id] = verifyResult.result

        let tokenDetailsOutcome = await loadTokenDetails(using: verifyResult.tokenID)
        if let tokenDetailsResult = tokenDetailsOutcome.capabilityResult {
            resultsByID[tokenDetailsResult.id] = tokenDetailsResult
        }

        let zoneFetchOutcome = await fetchZonesCapability()
        resultsByID[zoneFetchOutcome.result.id] = zoneFetchOutcome.result

        let accountFetchOutcome = await fetchAccountsCapability()
        resultsByID[accountFetchOutcome.result.id] = accountFetchOutcome.result

        let context = makeEvaluationContext(
            tokenDetails: tokenDetailsOutcome.details,
            zones: zoneFetchOutcome.zones,
            accounts: accountFetchOutcome.accounts
        )
        lastDetectedZoneId = context.zoneId
        lastDetectedAccountId = context.accountId

        for spec in CloudflarePermissionCatalog.capabilities {
            if resultsByID[spec.id] != nil { continue }
            let result = await evaluateCapability(
                spec,
                context: context,
                tokenDetails: tokenDetailsOutcome.details,
                tokenDetailsAvailable: tokenDetailsOutcome.available,
                tokenDetailsError: tokenDetailsOutcome.error
            )
            resultsByID[spec.id] = result
        }

        var ordered: [TokenCapabilityResult] = []
        for spec in CloudflarePermissionCatalog.capabilities {
            if let result = resultsByID[spec.id] {
                ordered.append(result)
            }
        }
        return ordered
    }

    private func runVerifyProbe() async -> (result: TokenCapabilityResult, tokenID: String?) {
        let spec = capabilitySpec(for: "auth.token.verify")
        do {
            let verify = try await dependencies.verifyToken()
            let status: TokenCapabilityStatus = verify.status.lowercased() == "active" ? .granted : .failed
            let detail = verify.status.lowercased() == "active"
                ? L10n.permissionVerifyActive
                : L10n.permissionVerifyStatus(verify.status)
            return (
                TokenCapabilityResult(
                    id: spec.id,
                    title: spec.title,
                    module: spec.module,
                    status: status,
                    detail: detail,
                    checkMode: spec.checkMode,
                    requiredPermissions: spec.requiredAnyOf,
                    evidenceEndpoint: "/user/tokens/verify",
                    evidenceSourceURL: spec.sourceURL
                ),
                verify.id
            )
        } catch {
            return (
                mapErrorToResult(
                    spec,
                    error: error,
                    evidenceEndpoint: "/user/tokens/verify",
                    defaultDetail: L10n.permissionVerifyFailed
                ),
                nil
            )
        }
    }

    private func loadTokenDetails(using tokenId: String?) async -> (
        details: TokenDetails?,
        available: Bool,
        error: Error?,
        capabilityResult: TokenCapabilityResult?
    ) {
        let spec = capabilitySpec(for: "auth.token.details")
        guard let tokenId, !tokenId.isEmpty else {
            let result = TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .unverified,
                detail: L10n.permissionTokenDetailsMissingID,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: "/user/tokens/{token_id}",
                evidenceSourceURL: spec.sourceURL
            )
            return (nil, false, nil, result)
        }

        do {
            let details = try await dependencies.getTokenDetails(tokenId)
            if tokenDetailsHasPermissionNames(details) {
                let result = TokenCapabilityResult(
                    id: spec.id,
                    title: spec.title,
                    module: spec.module,
                    status: .granted,
                    detail: L10n.permissionTokenDetailsLoaded,
                    checkMode: spec.checkMode,
                    requiredPermissions: spec.requiredAnyOf,
                    evidenceEndpoint: "/user/tokens/{token_id}",
                    evidenceSourceURL: spec.sourceURL
                )
                return (details, true, nil, result)
            }

            let result = TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .unverified,
                detail: L10n.permissionTokenDetailsMissingGroups,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: "/user/tokens/{token_id}",
                evidenceSourceURL: spec.sourceURL
            )
            return (details, false, nil, result)
        } catch {
            let fallback = mapErrorToResult(
                spec,
                error: error,
                evidenceEndpoint: "/user/tokens/{token_id}",
                defaultDetail: L10n.permissionTokenDetailsFailed
            )
            let result = TokenCapabilityResult(
                id: fallback.id,
                title: fallback.title,
                module: fallback.module,
                status: .unverified,
                detail: L10n.permissionTokenDetailsUnreadable,
                checkMode: fallback.checkMode,
                requiredPermissions: fallback.requiredPermissions,
                evidenceEndpoint: fallback.evidenceEndpoint,
                evidenceSourceURL: fallback.evidenceSourceURL
            )
            return (nil, false, error, result)
        }
    }

    private func tokenDetailsHasPermissionNames(_ tokenDetails: TokenDetails) -> Bool {
        guard let policies = tokenDetails.policies, !policies.isEmpty else {
            return false
        }

        for policy in policies {
            guard let groups = policy.permissionGroups, !groups.isEmpty else { continue }
            if groups.contains(where: { group in
                guard let name = group.name?.trimmingCharacters(in: .whitespacesAndNewlines) else {
                    return false
                }
                return !name.isEmpty
            }) {
                return true
            }
        }

        return false
    }

    private func fetchZonesCapability() async -> (result: TokenCapabilityResult, zones: [Zone]) {
        let spec = capabilitySpec(for: "zones.read")
        do {
            let zones = try await dependencies.listZones()
            let detail = L10n.permissionZonesReadCount(zones.count)
            let result = TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .granted,
                detail: detail,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: "/zones",
                evidenceSourceURL: spec.sourceURL
            )
            return (result, zones)
        } catch {
            return (
                mapErrorToResult(
                    spec,
                    error: error,
                    evidenceEndpoint: "/zones",
                    defaultDetail: L10n.permissionZonesReadFailed
                ),
                []
            )
        }
    }

    private func fetchAccountsCapability() async -> (result: TokenCapabilityResult, accounts: [Account]) {
        let spec = capabilitySpec(for: "accounts.read")
        do {
            let accounts = try await dependencies.listAccounts()
            let detail = L10n.permissionAccountsReadCount(accounts.count)
            let result = TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .granted,
                detail: detail,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: "/accounts",
                evidenceSourceURL: spec.sourceURL
            )
            return (result, accounts)
        } catch {
            return (
                mapErrorToResult(
                    spec,
                    error: error,
                    evidenceEndpoint: "/accounts",
                    defaultDetail: L10n.permissionAccountsReadFailed
                ),
                []
            )
        }
    }

    private func evaluateCapability(
        _ spec: CloudflareCapabilitySpec,
        context: EvaluationContext,
        tokenDetails: TokenDetails?,
        tokenDetailsAvailable: Bool,
        tokenDetailsError: Error?
    ) async -> TokenCapabilityResult {
        switch spec.checkMode {
        case .probe:
            return await evaluateProbeOnly(spec, context: context)
        case .tokenDetails:
            return evaluateTokenDetailsOnly(
                spec,
                context: context,
                tokenDetails: tokenDetails,
                tokenDetailsAvailable: tokenDetailsAvailable,
                tokenDetailsError: tokenDetailsError
            )
        case .hybrid:
            if let probeResult = await evaluateProbeIfPossible(spec, context: context) {
                return probeResult
            }
            return evaluateTokenDetailsOnly(
                spec,
                context: context,
                tokenDetails: tokenDetails,
                tokenDetailsAvailable: tokenDetailsAvailable,
                tokenDetailsError: tokenDetailsError
            )
        }
    }

    private func evaluateProbeOnly(_ spec: CloudflareCapabilitySpec, context: EvaluationContext) async -> TokenCapabilityResult {
        guard let probeResult = await evaluateProbeIfPossible(spec, context: context) else {
            return TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .skipped,
                detail: L10n.permissionProbeMissingContext,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: nil,
                evidenceSourceURL: spec.sourceURL
            )
        }
        return probeResult
    }

    private func evaluateTokenDetailsOnly(
        _ spec: CloudflareCapabilitySpec,
        context: EvaluationContext,
        tokenDetails: TokenDetails?,
        tokenDetailsAvailable: Bool,
        tokenDetailsError: Error?
    ) -> TokenCapabilityResult {
        guard !spec.requiredAnyOf.isEmpty else {
            return TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .granted,
                detail: L10n.permissionNoExtraRequired,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: nil,
                evidenceSourceURL: spec.sourceURL
            )
        }

        guard tokenDetailsAvailable, let tokenDetails else {
            let detail: String
            if let apiError = tokenDetailsError as? APIError {
                if case .forbidden = apiError {
                    detail = L10n.permissionTokenDetailsForbiddenUnverified
                } else {
                    detail = L10n.permissionTokenDetailsUnavailableUnverified
                }
            } else {
                detail = L10n.permissionTokenDetailsUnavailableUnverified
            }

            return TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .unverified,
                detail: detail,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: "/user/tokens/{token_id}",
                evidenceSourceURL: spec.sourceURL
            )
        }

        let satisfied = spec.requiredAnyOf.contains {
            hasPermission($0, in: tokenDetails, context: context)
        }

        if satisfied {
            return TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .granted,
                detail: L10n.permissionTokenDetailsGranted,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: "/user/tokens/{token_id}",
                evidenceSourceURL: spec.sourceURL
            )
        }

        return TokenCapabilityResult(
            id: spec.id,
            title: spec.title,
            module: spec.module,
            status: .denied,
            detail: L10n.permissionTokenDetailsDenied,
            checkMode: spec.checkMode,
            requiredPermissions: spec.requiredAnyOf,
            evidenceEndpoint: "/user/tokens/{token_id}",
            evidenceSourceURL: spec.sourceURL
        )
    }

    private func evaluateProbeIfPossible(
        _ spec: CloudflareCapabilitySpec,
        context: EvaluationContext
    ) async -> TokenCapabilityResult? {
        guard let probe = spec.probe else { return nil }
        guard let endpoint = endpoint(for: probe, context: context) else { return nil }

        do {
            try await dependencies.requestProbe(endpoint)
            return TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .granted,
                detail: L10n.permissionProbeSucceeded,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: endpoint.path,
                evidenceSourceURL: spec.sourceURL
            )
        } catch {
            if let mapped = mapProbeError(spec: spec, probe: probe, error: error, endpoint: endpoint.path) {
                return mapped
            }
            return mapErrorToResult(
                spec,
                error: error,
                evidenceEndpoint: endpoint.path,
                defaultDetail: L10n.permissionProbeFailed
            )
        }
    }

    private func endpoint(for probe: CapabilityProbe, context: EvaluationContext) -> APIEndpoint? {
        switch probe {
        case .verifyToken:
            return .verifyToken
        case .listZones:
            return .listZones(page: 1, perPage: 1)
        case .listAccounts:
            return .listAccounts
        case .getUserProfile:
            return .getUserProfile
        case .zoneDNSRead:
            guard let zoneId = context.zoneId else { return nil }
            return .listDNSRecords(zoneId: zoneId, page: 1, perPage: 1, type: nil)
        case .zoneSSLRead:
            guard let zoneId = context.zoneId else { return nil }
            return .getSSLSetting(zoneId: zoneId)
        case .zoneRulesetsRead:
            guard let zoneId = context.zoneId else { return nil }
            return .listRulesets(zoneId: zoneId)
        case .zonePageRulesRead:
            guard let zoneId = context.zoneId else { return nil }
            return .listPageRules(zoneId: zoneId)
        case .zonePhaseRead(let phase):
            guard let zoneId = context.zoneId else { return nil }
            return .getPhaseRuleset(zoneId: zoneId, phase: phase)
        case .accountWorkersRead:
            guard let accountId = context.accountId else { return nil }
            return .listWorkers(accountId: accountId)
        case .zoneAnalyticsRead:
            guard let zoneId = context.zoneId else { return nil }
            return .getZoneAnalytics(zoneId: zoneId, since: nil, until: nil)
        }
    }

    private func mapProbeError(
        spec: CloudflareCapabilitySpec,
        probe: CapabilityProbe,
        error: Error,
        endpoint: String
    ) -> TokenCapabilityResult? {
        guard let apiError = error as? APIError else { return nil }

        switch apiError {
        case .forbidden:
            return buildProbeForbiddenResult(
                spec: spec,
                probe: probe,
                endpoint: endpoint,
                apiError: apiError
            )
        case .serverError(let statusCode, _) where statusCode == 403:
            return buildProbeForbiddenResult(
                spec: spec,
                probe: probe,
                endpoint: endpoint,
                apiError: apiError
            )
        case .unauthorized:
            return TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .failed,
                    detail: L10n.permissionProbeUnauthorized,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: endpoint,
                evidenceSourceURL: spec.sourceURL
            )
        case .notFound:
            return TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .skipped,
                    detail: L10n.permissionProbeNotFound,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: endpoint,
                evidenceSourceURL: spec.sourceURL
            )
        case .serverError(let statusCode, _):
            if statusCode == 400 || statusCode == 405 {
                return TokenCapabilityResult(
                    id: spec.id,
                    title: spec.title,
                    module: spec.module,
                    status: .skipped,
                    detail: L10n.permissionProbeUnsupportedStatus(statusCode),
                    checkMode: spec.checkMode,
                    requiredPermissions: spec.requiredAnyOf,
                    evidenceEndpoint: endpoint,
                    evidenceSourceURL: spec.sourceURL
                )
            }
            return nil
        default:
            return nil
        }
    }

    private func mapErrorToResult(
        _ spec: CloudflareCapabilitySpec,
        error: Error,
        evidenceEndpoint: String?,
        defaultDetail: String
    ) -> TokenCapabilityResult {
        if let apiError = error as? APIError {
            switch apiError {
            case .forbidden:
                return buildGeneralForbiddenResult(spec: spec, evidenceEndpoint: evidenceEndpoint, apiError: apiError)
            case .serverError(let statusCode, _) where statusCode == 403:
                return buildGeneralForbiddenResult(spec: spec, evidenceEndpoint: evidenceEndpoint, apiError: apiError)
            case .unauthorized:
                return TokenCapabilityResult(
                    id: spec.id,
                    title: spec.title,
                    module: spec.module,
                    status: .failed,
                    detail: L10n.permissionEndpointUnauthorized,
                    checkMode: spec.checkMode,
                    requiredPermissions: spec.requiredAnyOf,
                    evidenceEndpoint: evidenceEndpoint,
                    evidenceSourceURL: spec.sourceURL
                )
            default:
                return TokenCapabilityResult(
                    id: spec.id,
                    title: spec.title,
                    module: spec.module,
                    status: .failed,
                    detail: apiError.localizedDescription,
                    checkMode: spec.checkMode,
                    requiredPermissions: spec.requiredAnyOf,
                    evidenceEndpoint: evidenceEndpoint,
                    evidenceSourceURL: spec.sourceURL
                )
            }
        }

        return TokenCapabilityResult(
            id: spec.id,
            title: spec.title,
            module: spec.module,
            status: .failed,
            detail: defaultDetail + " " + error.localizedDescription,
            checkMode: spec.checkMode,
            requiredPermissions: spec.requiredAnyOf,
            evidenceEndpoint: evidenceEndpoint,
            evidenceSourceURL: spec.sourceURL
        )
    }

    private func buildProbeForbiddenResult(
        spec: CloudflareCapabilitySpec,
        probe: CapabilityProbe,
        endpoint: String,
        apiError: APIError
    ) -> TokenCapabilityResult {
        let diagnosis = diagnoseForbidden(from: apiError)
        let suffix = cloudflareErrorHint(from: apiError)

        switch diagnosis {
        case .planLimited:
            return TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .skipped,
                detail: L10n.permissionProbeForbiddenPlanLimited + suffix,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: endpoint,
                evidenceSourceURL: spec.sourceURL
            )
        case .missingPermission:
            return TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .denied,
                detail: L10n.permissionProbeForbiddenMissingPermission + suffix,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: endpoint,
                evidenceSourceURL: spec.sourceURL
            )
        case .unknown:
            if case .zonePhaseRead = probe {
                return TokenCapabilityResult(
                    id: spec.id,
                    title: spec.title,
                    module: spec.module,
                    status: .skipped,
                    detail: L10n.permissionProbeForbiddenPhaseSkipped + suffix,
                    checkMode: spec.checkMode,
                    requiredPermissions: spec.requiredAnyOf,
                    evidenceEndpoint: endpoint,
                    evidenceSourceURL: spec.sourceURL
                )
            }
            return TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .denied,
                detail: L10n.permissionProbeForbiddenUnknown + suffix,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: endpoint,
                evidenceSourceURL: spec.sourceURL
            )
        }
    }

    private func buildGeneralForbiddenResult(
        spec: CloudflareCapabilitySpec,
        evidenceEndpoint: String?,
        apiError: APIError
    ) -> TokenCapabilityResult {
        let diagnosis = diagnoseForbidden(from: apiError)
        let suffix = cloudflareErrorHint(from: apiError)

        switch diagnosis {
        case .planLimited:
            return TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .skipped,
                detail: L10n.permissionEndpointForbiddenPlanLimited + suffix,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: evidenceEndpoint,
                evidenceSourceURL: spec.sourceURL
            )
        case .missingPermission:
            return TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .denied,
                detail: L10n.permissionEndpointForbiddenMissingPermission + suffix,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: evidenceEndpoint,
                evidenceSourceURL: spec.sourceURL
            )
        case .unknown:
            return TokenCapabilityResult(
                id: spec.id,
                title: spec.title,
                module: spec.module,
                status: .denied,
                detail: L10n.permissionEndpointForbiddenUnknown + suffix,
                checkMode: spec.checkMode,
                requiredPermissions: spec.requiredAnyOf,
                evidenceEndpoint: evidenceEndpoint,
                evidenceSourceURL: spec.sourceURL
            )
        }
    }

    private func diagnoseForbidden(from apiError: APIError) -> ForbiddenDiagnosis {
        let details = forbiddenDetails(from: apiError)
        guard !details.isEmpty else { return .unknown }

        let text = details
            .map(\.message)
            .joined(separator: " ")
            .lowercased()

        let permissionKeywords = [
            "permission",
            "permissions",
            "not authorized",
            "forbidden",
            "access denied",
            "missing scope",
            "token",
            "insufficient privilege",
        ]

        let planKeywords = [
            "plan",
            "not available on your plan",
            "not available for your plan",
            "entitled",
            "subscription",
            "upgrade",
            "enterprise",
            "add-on",
            "addon",
            "feature not enabled",
            "not enabled",
            "package",
            "product is not enabled",
            "unavailable for this zone",
            "套餐",
            "计划",
            "未开通",
            "未启用",
            "升级",
            "企业版",
            "订阅",
        ]

        let hasPermissionSignal = permissionKeywords.contains { text.contains($0) }
        let hasPlanSignal = planKeywords.contains { text.contains($0) }

        if hasPlanSignal && !hasPermissionSignal {
            return .planLimited
        }
        if hasPermissionSignal && !hasPlanSignal {
            return .missingPermission
        }
        if hasPlanSignal && hasPermissionSignal {
            return .unknown
        }

        return .unknown
    }

    private func forbiddenDetails(from apiError: APIError) -> [APIErrorDetail] {
        switch apiError {
        case .forbidden(let errors):
            return errors
        case .serverError(let statusCode, let errors) where statusCode == 403:
            return errors
        default:
            return []
        }
    }

    private func cloudflareErrorHint(from apiError: APIError) -> String {
        let details = forbiddenDetails(from: apiError)
        guard let first = details.first else { return "" }
        let message = first.message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else { return "" }
        return "（Cloudflare: \(message) · code \(first.code)）"
    }

    private func makeEvaluationContext(tokenDetails: TokenDetails?, zones: [Zone], accounts: [Account]) -> EvaluationContext {
        let tokenScope = extractScopeCandidates(from: tokenDetails)

        let zoneByID = Dictionary(uniqueKeysWithValues: zones.map { ($0.id.lowercased(), $0) })
        let accountIDs = Set(accounts.map { $0.id.lowercased() })

        let zoneId: String?
        if let tokenZoneID = tokenScope.zoneIDs.first(where: { zoneByID[$0] != nil }),
           let zone = zoneByID[tokenZoneID] {
            zoneId = zone.id
        } else if let tokenZoneID = tokenScope.zoneIDs.first {
            zoneId = tokenZoneID
        } else {
            zoneId = zones.first?.id
        }

        let accountId: String?
        if let tokenAccountID = tokenScope.accountIDs.first(where: { accountIDs.contains($0) }),
           let account = accounts.first(where: { $0.id.lowercased() == tokenAccountID }) {
            accountId = account.id
        } else if let tokenAccountID = tokenScope.accountIDs.first {
            accountId = tokenAccountID
        } else if let zoneId,
                  let zoneAccountID = zones.first(where: { $0.id.caseInsensitiveCompare(zoneId) == .orderedSame })?.account.id {
            accountId = zoneAccountID
        } else {
            accountId = accounts.first?.id ?? zones.first?.account.id
        }

        return EvaluationContext(zoneId: zoneId, accountId: accountId)
    }

    private func extractScopeCandidates(from tokenDetails: TokenDetails?) -> (zoneIDs: [String], accountIDs: [String]) {
        guard let tokenDetails else { return ([], []) }

        var zoneIDs: [String] = []
        var accountIDs: [String] = []

        for policy in tokenDetails.policies ?? [] {
            if policy.effect?.lowercased() == "deny" {
                continue
            }

            for key in (policy.resources ?? [:]).keys {
                let tokens = key.lowercased().split(separator: ".").map(String.init)
                guard !tokens.isEmpty else { continue }

                if let zoneIndex = tokens.firstIndex(of: "zone"), zoneIndex + 1 < tokens.count {
                    let zoneValue = tokens[zoneIndex + 1]
                    if zoneValue != "*", !zoneIDs.contains(zoneValue) {
                        zoneIDs.append(zoneValue)
                    }
                }

                if let accountIndex = tokens.firstIndex(of: "account"), accountIndex + 1 < tokens.count {
                    let accountValue = tokens[accountIndex + 1]
                    if accountValue != "*", accountValue != "zone", !accountIDs.contains(accountValue) {
                        accountIDs.append(accountValue)
                    }
                }
            }
        }

        return (zoneIDs, accountIDs)
    }

    private func hasPermission(
        _ required: CloudflarePermission,
        in tokenDetails: TokenDetails,
        context: EvaluationContext
    ) -> Bool {
        for policy in tokenDetails.policies ?? [] {
            if policy.effect?.lowercased() == "deny" {
                continue
            }

            let groups = policy.permissionGroups ?? []
            let matchesName = groups.contains { group in
                guard let groupName = group.name else { return false }
                return required.matches(permissionName: groupName)
            }

            if !matchesName {
                continue
            }
            let resources = Array((policy.resources ?? [:]).keys)
            if resources.isEmpty {
                return true
            }

            var scopeMatched = false
            switch required.scope {
            case .user:
                scopeMatched = true
            case .account:
                scopeMatched = resourceKeys(resources, containAccount: context.accountId)
            case .zone:
                scopeMatched = resourceKeys(resources, containZone: context.zoneId, accountID: context.accountId)
                if !scopeMatched, context.zoneId != nil {
                    scopeMatched = resourceKeys(resources, containZone: nil, accountID: context.accountId)
                }
            }

            if scopeMatched {
                return true
            }
        }
        return false
    }

    private func resourceKeys(_ keys: [String], containZone zoneID: String?, accountID: String?) -> Bool {
        let normalized = keys.map { $0.lowercased() }

        if normalized.contains("*") {
            return true
        }

        if let zoneID {
            let zoneID = zoneID.lowercased()
            let zoneTarget = "com.cloudflare.api.account.zone.\(zoneID)"
            if normalized.contains(where: { key in
                key == zoneTarget
                    || key.contains("account.zone.*")
                    || key.contains(".zone.*")
                    || key.contains(".zone.\(zoneID)")
            }) {
                return true
            }
        } else if normalized.contains(where: { key in
            key.contains("account.zone.*")
                || key.contains(".zone.*")
                || key.hasPrefix("com.cloudflare.api.account.zone.")
                || key.contains(".zone.")
        }) {
            return true
        }

        // Some policies scope to account-level resources and implicitly cover all zones in that account.
        return resourceKeys(keys, containAccount: accountID)
    }

    private func resourceKeys(_ keys: [String], containAccount accountID: String?) -> Bool {
        let normalized = keys.map { $0.lowercased() }

        if normalized.contains("*") {
            return true
        }

        guard let accountID else {
            return normalized.contains { key in
                if key.contains("account.*") || key.contains(".account.*") || key.hasSuffix(".*") {
                    return true
                }
                if key.hasPrefix("com.cloudflare.api.account.") && !key.contains(".zone.") {
                    return true
                }
                if key.contains(".account.") && !key.contains(".zone.") {
                    return true
                }
                return false
            }
        }

        let normalizedAccountID = accountID.lowercased()
        let target = "com.cloudflare.api.account.\(normalizedAccountID)"
        return normalized.contains {
            $0 == target
                || $0.contains("account.*")
                || $0.contains(".account.*")
                || $0.contains("account.\(normalizedAccountID)")
        }
    }

    private func capabilitySpec(for id: String) -> CloudflareCapabilitySpec {
        if let spec = CloudflarePermissionCatalog.capabilities.first(where: { $0.id == id }) {
            return spec
        }

        return CloudflareCapabilitySpec(
            id: id,
            title: id,
            module: .auth,
            checkMode: .hybrid,
            requiredAnyOf: [],
            probe: nil,
            sourceURL: "https://developers.cloudflare.com/fundamentals/api/reference/permissions/",
            description: id
        )
    }

}

private extension TokenPermissionRepository.Dependencies {
    static func live(apiClient: CloudflareAPIClient) -> Self {
        Self(
            verifyToken: {
                do {
                    let response: APIResponse<TokenVerifyResult> = try await apiClient.request(.verifyToken)
                    return response.result
                } catch {
                    if let accounts: APIResponse<[Account]> = try? await apiClient.request(.listAccounts),
                       accounts.success {
                        for account in accounts.result.prefix(3) {
                            if let accountVerify: APIResponse<TokenVerifyResult> = try? await apiClient.request(
                                .verifyAccountToken(accountId: account.id)
                            ), accountVerify.success {
                                return accountVerify.result
                            }
                        }
                    }
                    if let zones: APIResponse<[Zone]> = try? await apiClient.request(.listZones(page: 1, perPage: 1)),
                       zones.success,
                       let accountId = zones.result.first?.account.id,
                       let accountVerify: APIResponse<TokenVerifyResult> = try? await apiClient.request(
                           .verifyAccountToken(accountId: accountId)
                       ), accountVerify.success {
                        return accountVerify.result
                    }
                    throw error
                }
            },
            getTokenDetails: { tokenId in
                let response: APIResponse<TokenDetails> = try await apiClient.request(.getTokenDetails(tokenId: tokenId))
                return response.result
            },
            listZones: {
                let response: APIResponse<[Zone]> = try await apiClient.request(.listZones(page: 1, perPage: 50))
                return response.result
            },
            listAccounts: {
                let response: APIResponse<[Account]> = try await apiClient.request(.listAccounts)
                return response.result
            },
            requestProbe: { endpoint in
                try await apiClient.requestProbe(endpoint)
            }
        )
    }
}
