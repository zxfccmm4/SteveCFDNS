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

    init(repository: PageRuleRepository) {
        self.repository = repository
    }

    func loadRules() async {
        await repository.fetchRules()
        if repository.error != nil && !repository.isPermissionDenied { showError = true }
    }

    func refresh() async {
        await repository.fetchRules()
        if repository.error != nil { showError = true }
    }

    func deleteRule(_ rule: PageRule) async {
        do {
            try await repository.deleteRule(ruleId: rule.id)
            HapticFeedback.success()
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            HapticFeedback.error()
            deleteError = error.localizedDescription
            showDeleteError = true
        }
    }

    func clearLoadError() { showError = false }
    func clearActionError() { showDeleteError = false; deleteError = nil }
}
