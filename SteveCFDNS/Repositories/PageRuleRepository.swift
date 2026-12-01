import Foundation

@Observable
final class PageRuleRepository {

    private(set) var rules: [PageRule] = []
    private(set) var isLoading = false
    private(set) var error: Error?
    private(set) var isPermissionDenied = false

    private let apiClient: CloudflareAPIClient
    let zoneId: String

    init(apiClient: CloudflareAPIClient, zoneId: String) {
        self.apiClient = apiClient
        self.zoneId = zoneId
    }

    func fetchRules() async {
        isLoading = true
        error = nil
        isPermissionDenied = false
        do {
            let response: APIResponse<[PageRule]> = try await apiClient.request(.listPageRules(zoneId: zoneId))
            rules = response.result
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            if case .forbidden = (error as? APIError) {
                isPermissionDenied = true
                Task { await AppLogger.shared.warning("pagerules", "fetch blocked by permission", details: error.localizedDescription) }
            } else {
                self.error = error
                Task { await AppLogger.shared.error("pagerules", "fetch failed", details: error.localizedDescription) }
            }
        }
        isLoading = false
    }

    func createRule(_ body: PageRuleCreateBody) async throws {
        let _: APIResponse<PageRule> = try await apiClient.request(.createPageRule(zoneId: zoneId, body: body))
        Task { await AppLogger.shared.info("pagerules", "rule created", details: zoneId) }
        await fetchRules()
    }

    func updateRule(ruleId: String, body: PageRuleCreateBody) async throws {
        let _: APIResponse<PageRule> = try await apiClient.request(
            .updatePageRule(zoneId: zoneId, ruleId: ruleId, body: body)
        )
        Task { await AppLogger.shared.info("pagerules", "rule updated", details: ruleId) }
        await fetchRules()
    }

    func deleteRule(ruleId: String) async throws {
        let _: APIResponseOptional<EmptyResult> = try await apiClient.requestOptional(.deletePageRule(zoneId: zoneId, ruleId: ruleId))
        Task { await AppLogger.shared.warning("pagerules", "rule deleted", details: ruleId) }
        rules.removeAll { $0.id == ruleId }
    }
}
