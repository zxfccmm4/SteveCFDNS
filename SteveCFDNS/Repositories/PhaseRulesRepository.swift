import Foundation

@Observable
final class PhaseRulesRepository {

    private(set) var rules: [RulesetRule] = []
    private(set) var isLoading = false
    private(set) var error: Error?
    private(set) var isPhaseUnavailable = false
    private(set) var phaseUnavailableMessage: String?

    private let apiClient: CloudflareAPIClient
    let zoneId: String
    let phase: RulesetPhase

    init(apiClient: CloudflareAPIClient, zoneId: String, phase: RulesetPhase) {
        self.apiClient = apiClient
        self.zoneId = zoneId
        self.phase = phase
    }

    func fetchRules(ignorePermissionCache: Bool = false) async {
        isLoading = true
        error = nil
        isPhaseUnavailable = false
        phaseUnavailableMessage = nil

        let capabilityID = capabilityIDForPhase(phase)
        if !ignorePermissionCache,
           let capabilityID,
           PermissionCheckSnapshotStore.hasRecentDeniedCapability(id: capabilityID) {
            rules = []
            self.error = nil
            isPhaseUnavailable = true
            phaseUnavailableMessage = L10n.phaseRulesPreGatedPermissionDenied
            isLoading = false
            Task {
                await AppLogger.shared.warning(
                    "phase-rules",
                    "phase pre-gated by permission check \(phase.rawValue)",
                    details: capabilityID
                )
            }
            return
        }

        do {
            let response: APIResponse<Ruleset> = try await apiClient.request(
                .getPhaseRuleset(zoneId: zoneId, phase: phase)
            )
            rules = response.result.rules
            if let capabilityID {
                PermissionCheckSnapshotStore.clearDeniedCapability(id: capabilityID)
            }
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            if isEntrypointNotCreatedYet(error) {
                // Cloudflare returns 404 when a zone has no entrypoint ruleset initialized for a phase yet.
                // Treat this as a valid empty phase so users can create their first rule.
                rules = []
                self.error = nil
                isPhaseUnavailable = false
                phaseUnavailableMessage = nil
                if let capabilityID {
                    PermissionCheckSnapshotStore.clearDeniedCapability(id: capabilityID)
                }
            } else if isPhasePermissionDenied(error) {
                rules = []
                self.error = nil
                isPhaseUnavailable = true
                phaseUnavailableMessage = L10n.phaseRulesReadPermissionDenied(phase.rawValue)
                Task {
                    await AppLogger.shared.error(
                        "phase-rules",
                        "permission denied for \(phase.rawValue)",
                        details: error.localizedDescription
                    )
                }
            } else if isPhaseUnavailable(error) {
                rules = []
                self.error = nil
                isPhaseUnavailable = true
                phaseUnavailableMessage = error.localizedDescription
                Task {
                    await AppLogger.shared.warning(
                        "phase-rules",
                        "phase unavailable \(phase.rawValue)",
                        details: error.localizedDescription
                    )
                }
            } else {
                self.error = error
                Task { await AppLogger.shared.error("phase-rules", "fetch failed for \(phase.rawValue)", details: error.localizedDescription) }
            }
        }
        isLoading = false
    }

    func createRule(_ body: RulesetRuleCreateBody) async throws {
        do {
            let entrypoint = try await fetchEntrypointRuleset()
            let response: APIResponse<Ruleset> = try await apiClient.request(
                .createRulesetRule(zoneId: zoneId, rulesetId: entrypoint.id, body: body)
            )
            Task { await AppLogger.shared.info("phase-rules", "rule created in \(phase.rawValue)", details: zoneId) }
            rules = response.result.rules
        } catch let apiError as APIError where isEntrypointNotCreatedYet(apiError) {
            // Initialize the phase entrypoint ruleset with its first rule via PUT.
            let response: APIResponse<Ruleset> = try await apiClient.request(
                .updatePhaseRuleset(zoneId: zoneId, phase: phase, body: PhaseRulesetUpdateBody(rules: [body]))
            )
            Task { await AppLogger.shared.info("phase-rules", "entrypoint initialized with first rule in \(phase.rawValue)", details: zoneId) }
            rules = response.result.rules
        }
        if let capabilityID = capabilityIDForPhase(phase) {
            PermissionCheckSnapshotStore.clearDeniedCapability(id: capabilityID)
        }
    }

    func updateRule(ruleId: String, body: RulesetRuleUpdateBody) async throws {
        let entrypoint = try await fetchEntrypointRuleset()
        let response: APIResponse<Ruleset> = try await apiClient.request(
            .updateRulesetRule(zoneId: zoneId, rulesetId: entrypoint.id, ruleId: ruleId, body: body)
        )
        Task { await AppLogger.shared.info("phase-rules", "rule updated in \(phase.rawValue)", details: ruleId) }
        rules = response.result.rules
    }

    func deleteRule(ruleId: String) async throws {
        let entrypoint = try await fetchEntrypointRuleset()
        let response: APIResponse<Ruleset> = try await apiClient.request(
            .deleteRulesetRule(zoneId: zoneId, rulesetId: entrypoint.id, ruleId: ruleId)
        )
        Task { await AppLogger.shared.warning("phase-rules", "rule deleted in \(phase.rawValue)", details: ruleId) }
        rules = response.result.rules
    }

    func updateAllRules(_ body: PhaseRulesetUpdateBody) async throws {
        let response: APIResponse<Ruleset> = try await apiClient.request(
            .updatePhaseRuleset(zoneId: zoneId, phase: phase, body: body)
        )
        Task { await AppLogger.shared.info("phase-rules", "ruleset updated for \(phase.rawValue)", details: zoneId) }
        rules = response.result.rules
    }

    private func fetchEntrypointRuleset() async throws -> Ruleset {
        let response: APIResponse<Ruleset> = try await apiClient.request(
            .getPhaseRuleset(zoneId: zoneId, phase: phase)
        )
        return response.result
    }

    private func isEntrypointNotCreatedYet(_ error: Error) -> Bool {
        guard let apiError = error as? APIError else {
            return false
        }
        switch apiError {
        case .notFound:
            return true
        case .serverError(let statusCode, let details):
            guard statusCode == 404 else { return false }
            let message = details.map(\.message).joined(separator: " ").lowercased()
            return message.isEmpty || message.contains("entrypoint") || message.contains("not found") || message.contains("ruleset")
        default:
            return false
        }
    }

    private func isPhaseUnavailable(_ error: Error) -> Bool {
        guard let apiError = error as? APIError else {
            return false
        }

        switch apiError {
        case .serverError(let statusCode, let details):
            guard statusCode == 400 || statusCode == 405 else { return false }
            let message = details.map(\.message).joined(separator: " ").lowercased()
            if message.contains("entitled") || message.contains("plan") || message.contains("not allowed")
                || message.contains("not supported") || message.contains("not a valid") || message.contains("upgrade")
                || message.contains("phase") {
                return true
            }
            return statusCode == 405
        default:
            return false
        }
    }

    private func isPhasePermissionDenied(_ error: Error) -> Bool {
        guard let apiError = error as? APIError else {
            return false
        }

        switch apiError {
        case .forbidden:
            return true
        case .serverError(let statusCode, _) where statusCode == 403:
            return true
        default:
            return false
        }
    }

    private func capabilityIDForPhase(_ phase: RulesetPhase) -> String? {
        switch phase {
        case .origin:
            return "phase.origin.read"
        case .configSettings:
            return "phase.config.read"
        case .requestTransform:
            return "phase.transform.read"
        case .lateTransform:
            return "phase.lateTransform.read"
        case .cacheSettings:
            return "phase.cache.read"
        case .responseCompression:
            return "phase.compression.read"
        case .snippets:
            return "phase.snippets.read"
        case .firewallCustom:
            return "phase.firewallCustom.read"
        case .rateLimit:
            return "phase.rateLimit.read"
        case .redirect:
            return "phase.redirect.read"
        case .customErrors:
            return "phase.customErrors.read"
        }
    }
}
