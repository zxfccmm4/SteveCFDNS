import Foundation

// MARK: - Login ViewModel

@Observable
final class LoginViewModel {

    var tokenInput = ""
    var labelInput = ""
    var isLoading = false
    var errorMessage: String?
    var showError = false

    var canSubmit: Bool {
        !tokenInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isLoading
    }

    func login(authManager: AuthManager, apiClient: CloudflareAPIClient) async {
        let token = tokenInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty else { return }

        isLoading = true
        errorMessage = nil

        do {
            await apiClient.setToken(token)

            let response: APIResponse<TokenVerifyResult> = try await apiClient.request(.verifyToken)

            guard response.success, response.result.status == "active" else {
                await apiClient.setToken(nil)
                HapticFeedback.error()
                errorMessage = L10n.accountTokenVerifyFailed
                showError = true
                isLoading = false
                return
            }

            // Try to fetch token details for zone restrictions
            var allowedZoneIds: [String]? = nil
            do {
                let detailsResponse: APIResponse<TokenDetails> = try await apiClient.request(
                    .getTokenDetails(tokenId: response.result.id)
                )
                let zonePrefix = "com.cloudflare.api.account.zone."
                var zoneIds: [String] = []
                for policy in detailsResponse.result.policies ?? [] {
                    for key in (policy.resources ?? [:]).keys {
                        if key.hasPrefix(zonePrefix) {
                            let zoneId = String(key.dropFirst(zonePrefix.count))
                            if zoneId != "*" { zoneIds.append(zoneId) }
                        }
                    }
                }
                if !zoneIds.isEmpty { allowedZoneIds = zoneIds }
            } catch {
                // Graceful fallback - token may not have API Tokens Read permission
            }

            let label = labelInput.trimmingCharacters(in: .whitespacesAndNewlines)
            try authManager.saveToken(token, label: label.isEmpty ? nil : label, allowedZoneIds: allowedZoneIds)
            isLoading = false
            HapticFeedback.success()
        } catch {
            await apiClient.setToken(nil)
            HapticFeedback.error()
            errorMessage = error.localizedDescription
            showError = true
            Task { await AppLogger.shared.error("auth", "login failed", details: error.localizedDescription) }
            isLoading = false
        }
    }
}
