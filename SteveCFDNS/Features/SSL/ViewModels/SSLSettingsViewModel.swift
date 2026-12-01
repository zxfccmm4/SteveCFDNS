import Foundation

@Observable
final class SSLSettingsViewModel {
    private let repository: SSLSettingsRepository

    private(set) var currentMode: SSLMode = .strict
    private(set) var alwaysUseHTTPS = false
    private(set) var automaticHTTPSRewrites = false
    private(set) var tls13 = "on"
    private(set) var minTLSVersion = "1.0"
    private(set) var isLoading = false
    private(set) var isSaving = false
    private(set) var isLoadingEdgeSettings = false
    private(set) var certificatePacks: [CertificatePack] = []
    private(set) var isLoadingCerts = false
    private(set) var isPermissionDenied = false
    var errorMessage: String?
    var showError = false
    var showSuccess = false
    var successFeedbackToken = 0
    var failureFeedbackToken = 0

    init(repository: SSLSettingsRepository) {
        self.repository = repository
    }

    func load() async {
        isLoading = true
        showError = false
        errorMessage = nil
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
        showError = false
        errorMessage = nil
        do {
            currentMode = try await repository.updateSetting(mode).value
            showSuccess = true
            successFeedbackToken &+= 1
            Task { await AppLogger.shared.info("ssl", "mode updated", details: currentMode.rawValue) }
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            errorMessage = error.localizedDescription
            showError = true
            failureFeedbackToken &+= 1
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

    func loadEdgeSettings() async {
        isLoadingEdgeSettings = true
        defer { isLoadingEdgeSettings = false }

        async let alwaysHTTPSResult = try? repository.fetchStringSetting("always_use_https")
        async let autoRewritesResult = try? repository.fetchStringSetting("automatic_https_rewrites")
        async let tls13Result = try? repository.fetchStringSetting("tls_1_3")
        async let minTLSResult = try? repository.fetchStringSetting("min_tls_version")

        if let val = await alwaysHTTPSResult?.value {
            alwaysUseHTTPS = (val == "on")
        }
        if let val = await autoRewritesResult?.value {
            automaticHTTPSRewrites = (val == "on")
        }
        if let val = await tls13Result?.value {
            tls13 = val
        }
        if let val = await minTLSResult?.value {
            minTLSVersion = val
        }
    }

    func setAlwaysUseHTTPS(_ enabled: Bool) async {
        let previous = alwaysUseHTTPS
        alwaysUseHTTPS = enabled
        do {
            let result = try await repository.updateStringSetting("always_use_https", value: enabled ? "on" : "off")
            alwaysUseHTTPS = (result.value == "on")
            successFeedbackToken &+= 1
        } catch is CancellationError {
            alwaysUseHTTPS = previous
        } catch let urlError as URLError where urlError.code == .cancelled {
            alwaysUseHTTPS = previous
        } catch {
            alwaysUseHTTPS = previous
            errorMessage = error.localizedDescription
            showError = true
            failureFeedbackToken &+= 1
        }
    }

    func setAutomaticHTTPSRewrites(_ enabled: Bool) async {
        let previous = automaticHTTPSRewrites
        automaticHTTPSRewrites = enabled
        do {
            let result = try await repository.updateStringSetting("automatic_https_rewrites", value: enabled ? "on" : "off")
            automaticHTTPSRewrites = (result.value == "on")
            successFeedbackToken &+= 1
        } catch is CancellationError {
            automaticHTTPSRewrites = previous
        } catch let urlError as URLError where urlError.code == .cancelled {
            automaticHTTPSRewrites = previous
        } catch {
            automaticHTTPSRewrites = previous
            errorMessage = error.localizedDescription
            showError = true
            failureFeedbackToken &+= 1
        }
    }

    func setTLS13(_ value: String) async {
        let previous = tls13
        tls13 = value
        do {
            let result = try await repository.updateStringSetting("tls_1_3", value: value)
            tls13 = result.value
            successFeedbackToken &+= 1
        } catch is CancellationError {
            tls13 = previous
        } catch let urlError as URLError where urlError.code == .cancelled {
            tls13 = previous
        } catch {
            tls13 = previous
            errorMessage = error.localizedDescription
            showError = true
            failureFeedbackToken &+= 1
        }
    }

    func setMinTLSVersion(_ value: String) async {
        let previous = minTLSVersion
        minTLSVersion = value
        do {
            let result = try await repository.updateStringSetting("min_tls_version", value: value)
            minTLSVersion = result.value
            successFeedbackToken &+= 1
        } catch is CancellationError {
            minTLSVersion = previous
        } catch let urlError as URLError where urlError.code == .cancelled {
            minTLSVersion = previous
        } catch {
            minTLSVersion = previous
            errorMessage = error.localizedDescription
            showError = true
            failureFeedbackToken &+= 1
        }
    }
}
