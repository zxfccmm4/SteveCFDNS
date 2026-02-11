import Foundation

@Observable
final class RulesetDetailViewModel {

    private let repository: RulesetRepository
    private let rulesetId: String

    var rules: [RulesetRule] { repository.selectedRulesetRules }
    var isLoading: Bool { repository.isLoading }
    var error: Error? { repository.error }
    var showError = false
    var showActionError = false
    var actionErrorMessage: String?

    init(repository: RulesetRepository, rulesetId: String) {
        self.repository = repository
        self.rulesetId = rulesetId
    }

    func loadRules() async {
        await repository.fetchRules(rulesetId: rulesetId)
        if repository.error != nil { showError = true }
    }

    func refresh() async {
        await repository.fetchRules(rulesetId: rulesetId)
        if repository.error != nil { showError = true }
    }

    func createRule(_ body: RulesetRuleCreateBody) async {
        do {
            try await repository.createRule(rulesetId: rulesetId, body: body)
            HapticFeedback.success()
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            HapticFeedback.error()
            actionErrorMessage = error.localizedDescription
            showActionError = true
        }
    }

    func updateRule(ruleId: String, body: RulesetRuleUpdateBody) async {
        do {
            try await repository.updateRule(rulesetId: rulesetId, ruleId: ruleId, body: body)
            HapticFeedback.success()
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            HapticFeedback.error()
            actionErrorMessage = error.localizedDescription
            showActionError = true
        }
    }

    func deleteRule(_ rule: RulesetRule) async {
        do {
            try await repository.deleteRule(rulesetId: rulesetId, ruleId: rule.id)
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
