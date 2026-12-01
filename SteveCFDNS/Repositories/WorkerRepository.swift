import Foundation

@Observable
final class WorkerRepository {

    private(set) var scripts: [WorkerScript] = []
    private(set) var isLoading = false
    private(set) var error: Error?

    private let apiClient: CloudflareAPIClient
    let accountId: String

    init(apiClient: CloudflareAPIClient, accountId: String) {
        self.apiClient = apiClient
        self.accountId = accountId
    }

    func fetchScripts() async {
        isLoading = true
        error = nil
        do {
            let response: APIResponse<[WorkerScript]> = try await apiClient.request(.listWorkers(accountId: accountId))
            scripts = response.result
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            if let apiError = error as? APIError, case .forbidden = apiError {
                self.error = APIError.networkError(L10n.workersPermissionDeniedError)
            } else {
                self.error = error
            }
            Task { await AppLogger.shared.error("workers", "fetch scripts failed", details: error.localizedDescription) }
        }
        isLoading = false
    }
}
