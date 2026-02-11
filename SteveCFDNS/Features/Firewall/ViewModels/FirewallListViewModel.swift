import Foundation

@Observable
final class FirewallListViewModel {

    private let repository: FirewallRepository

    var rules: [FirewallRule] { repository.rules }
    var isLoading: Bool { repository.isLoading }
    var error: Error? { repository.error }
    var showError = false

    init(repository: FirewallRepository) {
        self.repository = repository
    }

    func loadRules() async {
        await repository.fetchRules()
        if repository.error != nil { showError = true }
    }

    func refresh() async {
        await repository.fetchRules()
        if repository.error != nil { showError = true }
    }

    func clearError() { showError = false }
}
