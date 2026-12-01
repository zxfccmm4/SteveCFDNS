import SwiftUI

extension EnvironmentValues {
    /// Stable shared default; inject a scoped client in previews and tests.
    @Entry var apiClient: CloudflareAPIClient = .shared
}
