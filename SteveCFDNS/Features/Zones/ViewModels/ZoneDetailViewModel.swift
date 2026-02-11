import Foundation

// MARK: - Zone Detail ViewModel

@Observable
final class ZoneDetailViewModel {

    private(set) var zone: Zone
    private(set) var isRefreshing = false
    private(set) var isPurging = false
    var errorMessage: String?
    var showError = false
    var showPurgeSuccess = false
    var showURLPurge = false
    var purgeURLsText = ""
    private(set) var isPurgingURLs = false
    var showURLPurgeSuccess = false

    private let repository: ZoneRepository

    init(zone: Zone, repository: ZoneRepository) {
        self.zone = zone
        self.repository = repository
    }

    func refresh() async {
        isRefreshing = true
        do {
            zone = try await repository.getZoneDetail(zoneId: zone.id)
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            errorMessage = error.localizedDescription
            showError = true
            Task { await AppLogger.shared.error("zones", "zone detail refresh failed", details: error.localizedDescription) }
        }
        isRefreshing = false
    }

    func purgeCache() async {
        isPurging = true
        do {
            try await repository.purgeCache(zoneId: zone.id)
            showPurgeSuccess = true
            HapticFeedback.success()
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            HapticFeedback.error()
            errorMessage = error.localizedDescription
            showError = true
            Task { await AppLogger.shared.error("zones", "purge cache failed", details: error.localizedDescription) }
        }
        isPurging = false
    }

    func purgeCacheByURLs() async {
        let urls = purgeURLsText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard !urls.isEmpty else { return }

        isPurgingURLs = true
        do {
            try await repository.purgeCacheByURLs(zoneId: zone.id, urls: urls)
            showURLPurge = false
            purgeURLsText = ""
            showURLPurgeSuccess = true
            HapticFeedback.success()
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            HapticFeedback.error()
            errorMessage = error.localizedDescription
            showError = true
            Task { await AppLogger.shared.error("zones", "purge cache by URLs failed", details: error.localizedDescription) }
        }
        isPurgingURLs = false
    }
}
