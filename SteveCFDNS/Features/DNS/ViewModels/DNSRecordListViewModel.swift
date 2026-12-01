import Foundation

// MARK: - DNS Record List ViewModel

@Observable
final class DNSRecordListViewModel {

    private let repository: DNSRecordRepository

    var records: [DNSRecord] { repository.records }
    var isLoading: Bool { repository.isLoading }
    var error: Error? { repository.error }
    var isShowingStaleCache: Bool { repository.isShowingStaleCache }
    var searchText = ""
    var filterType: DNSRecordType?
    var showError = false
    var deleteError: String?
    var showDeleteError = false
    var exportURL: URL?
    var isExporting = false
    var isImporting = false
    var showImportSuccess = false

    var canLoadMore: Bool {
        repository.currentPage < repository.totalPages
    }

    var isInitialLoading: Bool { isLoading && records.isEmpty }
    var isBackgroundLoading: Bool { isLoading && !records.isEmpty }
    var hasActiveFilters: Bool {
        filterType != nil || !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var filteredRecords: [DNSRecord] {
        var result = records
        if let filterType {
            result = result.filter { $0.type == filterType }
        }
        if !searchText.isEmpty {
            result = result.filter {
                $0.name.localizedStandardContains(searchText)
                || $0.content.localizedStandardContains(searchText)
            }
        }
        return result
    }

    init(repository: DNSRecordRepository) {
        self.repository = repository
    }

    func loadRecords() async {
        showError = false
        deleteError = nil
        showDeleteError = false
        await repository.fetchRecords()
        if repository.error != nil { showError = true }
    }

    func refresh() async {
        showError = false
        deleteError = nil
        showDeleteError = false
        await repository.refresh()
        if repository.error != nil { showError = true }
    }

    func loadNextPage() async {
        guard canLoadMore, !isLoading else { return }
        showError = false
        await repository.fetchRecords(page: repository.currentPage + 1)
        if repository.error != nil { showError = true }
    }

    @discardableResult
    func toggleProxy(record: DNSRecord) async -> Bool {
        deleteError = nil
        showDeleteError = false
        do {
            try await repository.toggleProxy(record: record)
            return true
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            deleteError = error.localizedDescription
            showDeleteError = true
        }
        return false
    }

    @discardableResult
    func deleteRecord(_ record: DNSRecord) async -> Bool {
        deleteError = nil
        showDeleteError = false
        do {
            try await repository.deleteRecord(recordId: record.id)
            return true
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            deleteError = error.localizedDescription
            showDeleteError = true
        }
        return false
    }

    func clearLoadError() {
        showError = false
    }

    func clearFilters() {
        searchText = ""
        filterType = nil
    }

    func clearActionError() {
        showDeleteError = false
        deleteError = nil
    }

    @discardableResult
    func exportRecords() async -> Bool {
        isExporting = true
        deleteError = nil
        showDeleteError = false
        defer { isExporting = false }
        do {
            exportURL = try await repository.exportRecords()
            return true
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            deleteError = error.localizedDescription
            showDeleteError = true
        }
        return false
    }

    @discardableResult
    func importRecords(from url: URL) async -> Bool {
        isImporting = true
        deleteError = nil
        showDeleteError = false
        showImportSuccess = false
        defer { isImporting = false }
        do {
            guard url.startAccessingSecurityScopedResource() else {
                throw NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: L10n.dnsImportAccessDenied])
            }
            defer { url.stopAccessingSecurityScopedResource() }
            let data = try await readFileData(from: url)
            let fileName = url.lastPathComponent
            try await repository.importRecords(fileData: data, fileName: fileName)
            showImportSuccess = true
            return true
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            deleteError = error.localizedDescription
            showDeleteError = true
        }
        return false
    }

    private func readFileData(from url: URL) async throws -> Data {
        try await Task.detached(priority: .userInitiated) {
            try Data(contentsOf: url)
        }.value
    }
}
