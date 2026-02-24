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

    func fetchRules() async {
        isLoading = true
        error = nil
        isPhaseUnavailable = false
        phaseUnavailableMessage = nil

        if let capabilityID = capabilityIDForPhase(phase),
           PermissionCheckSnapshotStore.hasRecentDeniedCapability(id: capabilityID) {
            rules = []
            self.error = nil
            isPhaseUnavailable = true
            phaseUnavailableMessage = "权限检查显示该 phase 当前无访问权限，请先更新 Token 权限后重试。"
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
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            if isPhasePermissionDenied(error) {
                rules = []
                self.error = nil
                isPhaseUnavailable = true
                phaseUnavailableMessage = "权限不足：当前 Token 无法读取 \(phase.rawValue) phase，请在权限检查中补充对应 Rules 权限。"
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
        let entrypoint = try await fetchEntrypointRuleset()
        let response: APIResponse<Ruleset> = try await apiClient.request(
            .createRulesetRule(zoneId: zoneId, rulesetId: entrypoint.id, body: body)
        )
        Task { await AppLogger.shared.info("phase-rules", "rule created in \(phase.rawValue)", details: zoneId) }
        rules = response.result.rules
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

    private func isPhaseUnavailable(_ error: Error) -> Bool {
        guard let apiError = error as? APIError else {
            return false
        }

        switch apiError {
        case .notFound:
            return true
        case .serverError(let statusCode, let details):
            guard statusCode == 400 || statusCode == 405 else { return false }
            let message = details.first?.message.lowercased() ?? ""
            if message.contains("entrypoint") || message.contains("phase") || message.contains("not found") {
                return true
            }
            return true
        default:
            return false
        }
    }

    private func isPhasePermissionDenied(_ error: Error) -> Bool {
        guard let apiError = error as? APIError else {
            return false
        }

        if case .forbidden = apiError {
            return true
        }
        return false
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
