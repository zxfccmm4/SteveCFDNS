import Foundation

// MARK: - Settings ViewModel

@Observable
final class SettingsViewModel {

    private(set) var userProfile: UserProfile?
    private(set) var isLoading = false
    var errorMessage: String?
    var showError = false
    var showLogoutConfirm = false

    private let apiClient: CloudflareAPIClient

    init(apiClient: CloudflareAPIClient) {
        self.apiClient = apiClient
    }

    func loadProfile() async {
        guard userProfile == nil else { return }
        isLoading = true
        do {
            let response: APIResponse<UserProfile> = try await apiClient.request(.getUserProfile)
            userProfile = response.result
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            errorMessage = error.localizedDescription
            showError = true
            Task { await AppLogger.shared.error("settings", "load profile failed", details: error.localizedDescription) }
        }
        isLoading = false
    }
}
