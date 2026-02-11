import Foundation

@Observable
final class TokenPermissionCheckViewModel {

    private let repository: TokenPermissionRepository

    private(set) var results: [TokenCapabilityResult] = []
    private(set) var isChecking = false
    private(set) var lastCheckedAt: Date?
    var showCopySuccess = false

    init(apiClient: CloudflareAPIClient) {
        self.repository = TokenPermissionRepository(apiClient: apiClient)
    }

    var missingResults: [TokenCapabilityResult] {
        results.filter { $0.status == .denied }
    }

    var hasRunCheck: Bool {
        lastCheckedAt != nil
    }

    var guidanceText: String {
        let missing = missingResults
        if missing.isEmpty {
            return L10n.permissionGuidanceAllGood
        }

        let lines = missing.compactMap { result -> String? in
            guard let permission = result.suggestedPermission else { return nil }
            return "- \(permission)"
        }

        return L10n.permissionGuidanceNeedsUpdate(lines.joined(separator: "\n"))
    }

    func runCheck() async {
        isChecking = true
        results = await repository.runChecks()
        lastCheckedAt = Date()
        isChecking = false
    }
}
