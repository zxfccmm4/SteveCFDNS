import Foundation

// MARK: - Zone List ViewModel

@Observable
final class ZoneListViewModel {

    private let repository: ZoneRepository

    var zones: [Zone] { repository.zones }
    var isLoading: Bool { repository.isLoading }
    var error: Error? { repository.error }
    var searchText = ""
    var showError = false

    var showAddZone = false
    var newZoneName = ""
    var isCreating = false
    var accounts: [Account] = []
    var selectedAccountId: String?
    var createError: String?
    var showCreateError = false

    var filteredZones: [Zone] {
        if searchText.isEmpty { return zones }
        return zones.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
        }
    }

    init(repository: ZoneRepository) {
        self.repository = repository
    }

    func loadZones() async {
        await repository.fetchZones()
        if repository.error != nil { showError = true }
    }

    func refresh() async {
        await repository.refresh()
        if repository.error != nil {
            showError = true
        } else {
            HapticFeedback.light()
        }
    }

    func loadMoreIfNeeded(currentZone: Zone) async {
        await repository.loadNextPageIfNeeded(currentZone: currentZone)
    }

    func loadAccounts() async {
        if let zoneAccount = zones.first?.account {
            selectedAccountId = zoneAccount.id
            return
        }

        do {
            accounts = try await repository.fetchAccounts()
            if selectedAccountId == nil {
                selectedAccountId = accounts.first?.id
            }
        } catch {
            createError = error.localizedDescription
            showCreateError = true
        }
    }

    func createZone() async {
        let name = newZoneName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let accountId = selectedAccountId else { return }

        isCreating = true
        do {
            try await repository.createZone(name: name, accountId: accountId)
            newZoneName = ""
            showAddZone = false
            HapticFeedback.success()
        } catch {
            HapticFeedback.error()
            createError = error.localizedDescription
            showCreateError = true
        }
        isCreating = false
    }
}
