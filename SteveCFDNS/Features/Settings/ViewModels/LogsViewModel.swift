import Foundation

nonisolated enum LogExportFormat: String, CaseIterable, Sendable {
    case text
    case json
}

@Observable
@MainActor
final class LogsViewModel {
    private(set) var entries: [AppLogEntry] = []
    private(set) var isLoading = false
    var levelFilter: AppLogLevel?
    var exportURL: URL?

    var filteredEntries: [AppLogEntry] {
        guard let levelFilter else { return entries }
        return entries.filter { $0.level == levelFilter }
    }

    func load() async {
        isLoading = true
        entries = await AppLogger.shared.allEntries()
        isLoading = false
    }

    func clear() async {
        await AppLogger.shared.clear()
        entries = []
        exportURL = nil
    }

    func prepareExport(_ format: LogExportFormat) async {
        switch format {
        case .text:
            exportURL = await AppLogger.shared.exportPlainTextFile()
        case .json:
            exportURL = await AppLogger.shared.exportJSONFile()
        }
    }

    func loadLatestErrorText() async -> String? {
        await AppLogger.shared.latestErrorText()
    }
}
