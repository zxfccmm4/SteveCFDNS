import Foundation

@Observable
final class SSLSettingsViewModel {
    private let repository: SSLSettingsRepository

    private(set) var currentMode: SSLMode = .strict
    private(set) var isLoading = false
    private(set) var isSaving = false
    private(set) var certificatePacks: [CertificatePack] = []
    private(set) var isLoadingCerts = false
    private(set) var isPermissionDenied = false
    var errorMessage: String?
    var showError = false
    var showSuccess = false

    init(repository: SSLSettingsRepository) {
        self.repository = repository
    }

    func load() async {
        isLoading = true
        do {
            currentMode = try await repository.fetchSetting().value
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            if case .forbidden = (error as? APIError) {
                isPermissionDenied = true
                Task { await AppLogger.shared.warning("ssl", "load blocked by permission", details: error.localizedDescription) }
            } else {
                errorMessage = error.localizedDescription
                showError = true
                Task { await AppLogger.shared.error("ssl", "load failed", details: error.localizedDescription) }
            }
        }
        isLoading = false
    }

    func apply(mode: SSLMode) async {
        isSaving = true
        do {
            currentMode = try await repository.updateSetting(mode).value
            showSuccess = true
            HapticFeedback.success()
            Task { await AppLogger.shared.info("ssl", "mode updated", details: currentMode.rawValue) }
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            HapticFeedback.error()
            errorMessage = error.localizedDescription
            showError = true
            Task { await AppLogger.shared.error("ssl", "update failed", details: error.localizedDescription) }
        }
        isSaving = false
    }

    func clearError() {
        showError = false
        errorMessage = nil
    }

    func loadCertificatePacks() async {
        isLoadingCerts = true
        do {
            certificatePacks = try await repository.fetchCertificatePacks()
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            Task { await AppLogger.shared.error("ssl", "load certificate packs failed", details: error.localizedDescription) }
        }
        isLoadingCerts = false
    }
}
