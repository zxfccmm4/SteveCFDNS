import Foundation
import SwiftUI

@Observable
final class PhaseRulesListViewModel {

    private let repository: PhaseRulesRepository

    var rules: [RulesetRule] { repository.rules }
    var isLoading: Bool { repository.isLoading }
    var error: Error? { repository.error }
    var isPhaseUnavailable: Bool { repository.isPhaseUnavailable }
    var phaseUnavailableMessage: String? { repository.phaseUnavailableMessage }
    var showError = false
    var showActionError = false
    var actionErrorMessage: String?
    var searchText = ""
    var orderedRules: [RulesetRule] = []
    var hasUnsavedOrder = false

    var filteredRules: [RulesetRule] {
        let source = hasUnsavedOrder ? orderedRules : rules
        guard !searchText.isEmpty else { return source }
        let query = searchText
        return source.filter { rule in
            rule.action.localizedStandardContains(query)
            || rule.expression.localizedStandardContains(query)
            || (rule.description?.localizedStandardContains(query) ?? false)
        }
    }

    init(repository: PhaseRulesRepository) {
        self.repository = repository
    }

    func load() async {
        await repository.fetchRules()
        showError = repository.error != nil
    }

    func refresh() async {
        await repository.fetchRules(ignorePermissionCache: true)
        showError = repository.error != nil
    }

    func createRule(_ body: RulesetRuleCreateBody) async {
        showActionError = false
        actionErrorMessage = nil
        do {
            try await repository.createRule(body)
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            actionErrorMessage = error.localizedDescription
            showActionError = true
        }
    }

    func updateRule(ruleId: String, body: RulesetRuleUpdateBody) async {
        showActionError = false
        actionErrorMessage = nil
        do {
            try await repository.updateRule(ruleId: ruleId, body: body)
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            actionErrorMessage = error.localizedDescription
            showActionError = true
        }
    }

    func toggleRule(_ rule: RulesetRule) async {
        showActionError = false
        actionErrorMessage = nil
        let body = RulesetRuleUpdateBody(
            action: rule.action,
            expression: rule.expression,
            description: rule.description,
            enabled: !rule.enabled,
            actionParameters: rule.actionParameters,
            ratelimit: rule.ratelimit
        )
        do {
            try await repository.updateRule(ruleId: rule.id, body: body)
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            actionErrorMessage = error.localizedDescription
            showActionError = true
        }
    }

    func deleteRule(_ rule: RulesetRule) async {
        showActionError = false
        actionErrorMessage = nil
        do {
            try await repository.deleteRule(ruleId: rule.id)
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            actionErrorMessage = error.localizedDescription
            showActionError = true
        }
    }

    func beginReorder() {
        searchText = ""
        orderedRules = rules
        hasUnsavedOrder = false
    }

    func moveRules(from source: IndexSet, to destination: Int) {
        orderedRules.move(fromOffsets: source, toOffset: destination)
        hasUnsavedOrder = true
    }

    func saveOrder() async {
        showActionError = false
        actionErrorMessage = nil
        let bodies = orderedRules.map { rule in
            RulesetRuleCreateBody(
                action: rule.action,
                expression: rule.expression,
                description: rule.description,
                enabled: rule.enabled,
                actionParameters: rule.actionParameters,
                ratelimit: rule.ratelimit
            )
        }
        do {
            try await repository.updateAllRules(PhaseRulesetUpdateBody(rules: bodies))
            hasUnsavedOrder = false
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            actionErrorMessage = error.localizedDescription
            showActionError = true
        }
    }

    func cancelReorder() {
        orderedRules = []
        hasUnsavedOrder = false
    }

    func clearLoadError() {
        showError = false
    }

    func clearActionError() {
        showActionError = false
        actionErrorMessage = nil
    }
}
