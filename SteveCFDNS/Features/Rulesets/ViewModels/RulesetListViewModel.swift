import Foundation

@Observable
final class RulesetListViewModel {

    private let repository: RulesetRepository

    var rulesets: [Ruleset] { repository.rulesets }
    var isLoading: Bool { repository.isLoading }
    var error: Error? { repository.error }
    var showError = false
    var showActionError = false
    var actionErrorMessage: String?

    init(repository: RulesetRepository) {
        self.repository = repository
    }

    func loadRulesets() async {
        await repository.fetchRulesets()
        if repository.error != nil { showError = true }
    }

    func refresh() async {
        await repository.fetchRulesets()
        if repository.error != nil { showError = true }
    }

    func createRuleset(_ body: RulesetCreateBody) async {
        do {
            try await repository.createRuleset(body)
            HapticFeedback.success()
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            HapticFeedback.error()
            actionErrorMessage = error.localizedDescription
            showActionError = true
        }
    }

    func deleteRuleset(_ ruleset: Ruleset) async {
        do {
            try await repository.deleteRuleset(rulesetId: ruleset.id)
            HapticFeedback.success()
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            HapticFeedback.error()
            actionErrorMessage = error.localizedDescription
            showActionError = true
        }
    }

    func clearLoadError() {
        showError = false
    }

    func clearActionError() {
        showActionError = false
        actionErrorMessage = nil
    }
}
