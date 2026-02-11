import SwiftUI

// MARK: - CloudflareAPIClient Environment Key

private struct APIClientKey: EnvironmentKey {
    static let defaultValue = CloudflareAPIClient()
}

extension EnvironmentValues {
    var apiClient: CloudflareAPIClient {
        get { self[APIClientKey.self] }
        set { self[APIClientKey.self] = newValue }
    }
}
