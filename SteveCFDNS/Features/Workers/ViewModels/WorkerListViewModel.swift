import Foundation

@Observable
final class WorkerListViewModel {

    private let repository: WorkerRepository

    var scripts: [WorkerScript] { repository.scripts }
    var isLoading: Bool { repository.isLoading }
    var error: Error? { repository.error }
    var showError = false

    init(repository: WorkerRepository) {
        self.repository = repository
    }

    func loadScripts() async {
        showError = false
        await repository.fetchScripts()
        if repository.error != nil { showError = true }
    }

    func refresh() async {
        showError = false
        await repository.fetchScripts()
        if repository.error != nil { showError = true }
    }

    func clearError() {
        showError = false
    }
}
