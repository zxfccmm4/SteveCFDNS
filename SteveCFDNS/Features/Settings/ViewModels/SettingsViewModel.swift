import Foundation

// MARK: - Settings ViewModel

@Observable
final class SettingsViewModel {

    private(set) var userProfile: UserProfile?
    private(set) var isLoading = false
    private(set) var profileUnavailableReason: String?
    var errorMessage: String?
    var showError = false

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
            if case .forbidden = (error as? APIError) {
                profileUnavailableReason = "当前 Token 无 User 读取权限，无法加载用户信息"
                Task { await AppLogger.shared.warning("settings", "load profile skipped", details: "Token lacks User:Read permission") }
            } else {
                errorMessage = error.localizedDescription
                showError = true
                Task { await AppLogger.shared.error("settings", "load profile failed", details: error.localizedDescription) }
            }
        }
        isLoading = false
    }
}
