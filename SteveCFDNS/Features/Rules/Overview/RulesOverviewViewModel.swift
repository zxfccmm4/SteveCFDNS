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
    var showError = false

    private let apiClient: CloudflareAPIClient
    let zoneId: String

    init(apiClient: CloudflareAPIClient, zoneId: String) {
        self.apiClient = apiClient
        self.zoneId = zoneId
    }

    var totalRuleCount: Int {
        phaseSummaries.values.flatMap { $0 }.reduce(0) { $0 + $1.ruleCount }
    }

    func ruleCount(for category: RulesetPhaseCategory) -> Int {
        (phaseSummaries[category] ?? []).reduce(0) { $0 + $1.ruleCount }
    }

    func ruleCount(for phase: RulesetPhase) -> Int {
        phaseSummaries[phase.category]?.first(where: { $0.phase == phase })?.ruleCount ?? 0
    }

    func updateRuleCount(for phase: RulesetPhase, count: Int) {
        var summaries = phaseSummaries
        if summaries.isEmpty {
            for category in RulesetPhaseCategory.allCases {
                summaries[category] = category.phases.map { PhaseSummary(phase: $0) }
            }
        }
        let category = phase.category
        if let index = summaries[category]?.firstIndex(where: { $0.phase == phase }) {
            summaries[category]?[index].ruleCount = max(0, count)
            phaseSummaries = summaries
        }
    }

    func load() async {
        isLoading = true
        error = nil
        showError = false

        var summaries: [RulesetPhaseCategory: [PhaseSummary]] = [:]
        for category in RulesetPhaseCategory.allCases {
            summaries[category] = category.phases.map { PhaseSummary(phase: $0) }
        }

        do {
            let response: APIResponse<[Ruleset]> = try await apiClient.request(.listRulesets(zoneId: zoneId))
            let rulesets = response.result

            var phasesNeedingEntrypointCount: Set<RulesetPhase> = []
            for ruleset in rulesets {
                guard let phase = RulesetPhase(rawValue: ruleset.phase) else { continue }
                // Cloudflare's listRulesets returns metadata without inline `rules` for zone entrypoints.
                if ruleset.ruleCount > 0 {
                    let category = phase.category
                    if let index = summaries[category]?.firstIndex(where: { $0.phase == phase }) {
                        summaries[category]?[index].ruleCount += ruleset.ruleCount
                    }
                } else if ruleset.kind == "zone" {
                    phasesNeedingEntrypointCount.insert(phase)
                }
            }

            if !phasesNeedingEntrypointCount.isEmpty {
                let client = apiClient
                let targetZoneId = zoneId
                let fetchedCounts = await withTaskGroup(of: (RulesetPhase, Int)?.self) { group in
                    for phase in phasesNeedingEntrypointCount {
                        group.addTask {
                            guard let response: APIResponse<Ruleset> = try? await client.request(
                                .getPhaseRuleset(zoneId: targetZoneId, phase: phase)
                            ) else {
                                return nil
                            }
                            return (phase, response.result.rules.count)
                        }
                    }
                    var counts: [RulesetPhase: Int] = [:]
                    for await item in group {
                        if let (phase, count) = item {
                            counts[phase] = count
                        }
                    }
                    return counts
                }

                for (phase, count) in fetchedCounts {
                    let category = phase.category
                    if let index = summaries[category]?.firstIndex(where: { $0.phase == phase }) {
                        summaries[category]?[index].ruleCount = count
                    }
                }
            }
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            self.error = error
            showError = true
            Task { await AppLogger.shared.error("rules-overview", "fetch failed", details: error.localizedDescription) }
        }

        phaseSummaries = summaries
        isLoading = false
    }

    func refresh() async {
        await load()
    }
}
