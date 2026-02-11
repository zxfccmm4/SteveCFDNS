import Foundation

@Observable
final class RulesetRepository {

    private(set) var rulesets: [Ruleset] = []
    private(set) var selectedRulesetRules: [RulesetRule] = []
    private(set) var isLoading = false
    private(set) var error: Error?

    private let apiClient: CloudflareAPIClient
    let zoneId: String

    init(apiClient: CloudflareAPIClient, zoneId: String) {
        self.apiClient = apiClient
        self.zoneId = zoneId
    }

    func fetchRulesets() async {
        isLoading = true
        error = nil
        do {
            let response: APIResponse<[Ruleset]> = try await apiClient.request(.listRulesets(zoneId: zoneId))
            rulesets = response.result
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            if let apiError = error as? APIError, case .forbidden = apiError {
                self.error = APIError.networkError("当前 Token 无权限查看 Rulesets，请在 Cloudflare API Token 中开启 Rulesets 相关权限")
            } else {
                self.error = error
            }
            Task { await AppLogger.shared.error("rulesets", "fetch failed", details: error.localizedDescription) }
        }
        isLoading = false
    }

    func createRuleset(_ body: RulesetCreateBody) async throws {
        let _: APIResponse<Ruleset> = try await apiClient.request(.createRuleset(zoneId: zoneId, body: body))
        Task { await AppLogger.shared.info("rulesets", "ruleset created", details: zoneId) }
        await fetchRulesets()
    }

    func updateRuleset(rulesetId: String, body: RulesetUpdateBody) async throws {
        let _: APIResponse<Ruleset> = try await apiClient.request(.updateRuleset(zoneId: zoneId, rulesetId: rulesetId, body: body))
        Task { await AppLogger.shared.info("rulesets", "ruleset updated", details: rulesetId) }
        await fetchRulesets()
    }

    func deleteRuleset(rulesetId: String) async throws {
        let _: APIResponseOptional<EmptyResult> = try await apiClient.requestOptional(.deleteRuleset(zoneId: zoneId, rulesetId: rulesetId))
        Task { await AppLogger.shared.warning("rulesets", "ruleset deleted", details: rulesetId) }
        rulesets.removeAll { $0.id == rulesetId }
        selectedRulesetRules = []
    }

    func fetchRules(rulesetId: String) async {
        isLoading = true
        error = nil
        do {
            let response: APIResponse<[RulesetRule]> = try await apiClient.request(.listRulesetRules(zoneId: zoneId, rulesetId: rulesetId))
            selectedRulesetRules = response.result
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            self.error = error
            Task { await AppLogger.shared.error("rulesets", "rules fetch failed", details: error.localizedDescription) }
        }
        isLoading = false
    }

    func createRule(rulesetId: String, body: RulesetRuleCreateBody) async throws {
        let _: APIResponse<RulesetRule> = try await apiClient.request(.createRulesetRule(zoneId: zoneId, rulesetId: rulesetId, body: body))
        Task { await AppLogger.shared.info("rulesets", "rule created", details: rulesetId) }
        await fetchRules(rulesetId: rulesetId)
    }

    func updateRule(rulesetId: String, ruleId: String, body: RulesetRuleUpdateBody) async throws {
        let _: APIResponse<RulesetRule> = try await apiClient.request(.updateRulesetRule(zoneId: zoneId, rulesetId: rulesetId, ruleId: ruleId, body: body))
        Task { await AppLogger.shared.info("rulesets", "rule updated", details: ruleId) }
        await fetchRules(rulesetId: rulesetId)
    }

    func deleteRule(rulesetId: String, ruleId: String) async throws {
        let _: APIResponseOptional<EmptyResult> = try await apiClient.requestOptional(.deleteRulesetRule(zoneId: zoneId, rulesetId: rulesetId, ruleId: ruleId))
        Task { await AppLogger.shared.warning("rulesets", "rule deleted", details: ruleId) }
        selectedRulesetRules.removeAll { $0.id == ruleId }
    }
}
