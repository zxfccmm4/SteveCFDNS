import Foundation

@Observable
final class SSLSettingsRepository {
    private let apiClient: CloudflareAPIClient
    let zoneId: String

    init(apiClient: CloudflareAPIClient, zoneId: String) {
        self.apiClient = apiClient
        self.zoneId = zoneId
    }

    func fetchSetting() async throws -> SSLSettingResult {
        let response: APIResponse<SSLSettingResult> = try await apiClient.request(.getSSLSetting(zoneId: zoneId))
        return response.result
    }

    func updateSetting(_ value: SSLMode) async throws -> SSLSettingResult {
        let response: APIResponse<SSLSettingResult> = try await apiClient.request(
            .updateSSLSetting(zoneId: zoneId, value: value)
        )
        return response.result
    }

    func fetchCertificatePacks() async throws -> [CertificatePack] {
        let response: APIResponse<[CertificatePack]> = try await apiClient.request(
            .listCertificatePacks(zoneId: zoneId)
        )
        return response.result
    }
}
