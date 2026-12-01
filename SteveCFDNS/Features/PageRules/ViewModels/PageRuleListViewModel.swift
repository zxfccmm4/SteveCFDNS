import Foundation

@Observable
final class PageRuleListViewModel {

    private let repository: PageRuleRepository

    var rules: [PageRule] { repository.rules }
    var isLoading: Bool { repository.isLoading }
    var error: Error? { repository.error }
    var isPermissionDenied: Bool { repository.isPermissionDenied }
    var showError = false
    var deleteError: String?
    var showDeleteError = false
    var deleteSuccessToken = 0
    var deleteFailureToken = 0

    init(repository: PageRuleRepository) {
        self.repository = repository
    }

    func loadRules() async {
        showError = false
        await repository.fetchRules()
        if repository.error != nil && !repository.isPermissionDenied { showError = true }
    }

    func refresh() async {
        showError = false
        await repository.fetchRules()
        if repository.error != nil { showError = true }
    }

    func toggleRule(_ rule: PageRule) async {
        showDeleteError = false
        deleteError = nil
        let target = PageRuleTarget(
            target: "url",
            constraint: PageRuleConstraint(type: "matches", value: rule.targetURL)
        )
        let body = PageRuleCreateBody(
            targets: rule.targets.isEmpty ? [target] : rule.targets,
            actions: rule.actions,
            status: rule.isActive ? "disabled" : "active",
            priority: rule.priority
        )
        do {
            try await repository.updateRule(ruleId: rule.id, body: body)
            deleteSuccessToken &+= 1
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            deleteError = error.localizedDescription
            showDeleteError = true
            deleteFailureToken &+= 1
        }
    }

    func deleteRule(_ rule: PageRule) async {
        showDeleteError = false
        deleteError = nil
        do {
            try await repository.deleteRule(ruleId: rule.id)
            deleteSuccessToken &+= 1
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            deleteError = error.localizedDescription
            showDeleteError = true
            deleteFailureToken &+= 1
        }
    }

    func clearLoadError() { showError = false }
    func clearActionError() { showDeleteError = false; deleteError = nil }
}
