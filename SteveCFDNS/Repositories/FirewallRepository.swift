import Foundation

@Observable
final class FirewallRepository {

    private(set) var rules: [FirewallRule] = []
    private(set) var isLoading = false
    private(set) var error: Error?

    private let apiClient: CloudflareAPIClient
    let zoneId: String

    init(apiClient: CloudflareAPIClient, zoneId: String) {
        self.apiClient = apiClient
        self.zoneId = zoneId
    }

    func fetchRules() async {
        isLoading = true
        error = nil
        do {
            let response: APIResponse<[FirewallRule]> = try await apiClient.request(.listFirewallRules(zoneId: zoneId))
            rules = response.result
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            if let apiError = error as? APIError, case .forbidden = apiError {
                self.error = APIError.networkError("当前 Token 无权限查看防火墙规则，请在 Cloudflare API Token 中开启防火墙相关读取权限")
            } else {
                self.error = error
            }
            Task { await AppLogger.shared.error("firewall", "fetch failed", details: error.localizedDescription) }
        }
        isLoading = false
    }
}
