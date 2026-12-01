import Foundation

@Observable
final class AnalyticsViewModel {
    private let repository: AnalyticsRepository

    private(set) var summary: ZoneAnalyticsSummary?
    private(set) var isLoading = false
    var selectedRangeDays = 7
    var errorMessage: String?
    var showError = false

    init(repository: AnalyticsRepository) {
        self.repository = repository
    }

    func load() async {
        isLoading = true
        showError = false
        errorMessage = nil
        do {
            summary = try await repository.fetchSummary(rangeDays: selectedRangeDays)
            Task { await AppLogger.shared.info("analytics", "summary loaded", details: "days=\(selectedRangeDays)") }
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            errorMessage = error.localizedDescription
            showError = true
            Task { await AppLogger.shared.error("analytics", "summary failed", details: error.localizedDescription) }
        }
        isLoading = false
    }

    func clearError() {
        showError = false
        errorMessage = nil
    }
}
