import Foundation

@Observable
final class RulesOverviewViewModel {

    struct PhaseSummary: Identifiable {
        let phase: RulesetPhase
        var ruleCount: Int = 0
        var id: String { phase.rawValue }
    }

    private(set) var phaseSummaries: [RulesetPhaseCategory: [PhaseSummary]] = [:]
    private(set) var isLoading = false
    private(set) var error: Error?

    private let apiClient: CloudflareAPIClient
    let zoneId: String

    init(apiClient: CloudflareAPIClient, zoneId: String) {
        self.apiClient = apiClient
        self.zoneId = zoneId
    }

    func load() async {
        isLoading = true
        error = nil

        var summaries: [RulesetPhaseCategory: [PhaseSummary]] = [:]
        for category in RulesetPhaseCategory.allCases {
            summaries[category] = category.phases.map { PhaseSummary(phase: $0) }
        }

        do {
            let response: APIResponse<[Ruleset]> = try await apiClient.request(.listRulesets(zoneId: zoneId))
            let rulesets = response.result

            for ruleset in rulesets {
                guard let phase = RulesetPhase(rawValue: ruleset.phase) else { continue }
                let category = phase.category
                if let index = summaries[category]?.firstIndex(where: { $0.phase == phase }) {
                    summaries[category]?[index].ruleCount += ruleset.ruleCount
                }
            }
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            self.error = error
            Task { await AppLogger.shared.error("rules-overview", "fetch failed", details: error.localizedDescription) }
        }

        phaseSummaries = summaries
        isLoading = false
    }

    func refresh() async {
        await load()
    }
}
