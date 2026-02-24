import Foundation

// MARK: - DNS Record List ViewModel

@Observable
final class DNSRecordListViewModel {

    private let repository: DNSRecordRepository

    var records: [DNSRecord] { repository.records }
    var isLoading: Bool { repository.isLoading }
    var error: Error? { repository.error }
    var searchText = ""
    var filterType: DNSRecordType?
    var showError = false
    var deleteError: String?
    var showDeleteError = false
    var exportURL: URL?
    var isExporting = false
    var isImporting = false
    var showImportSuccess = false

    var filteredRecords: [DNSRecord] {
        var result = records
        if let filterType {
            result = result.filter { $0.type == filterType }
        }
        if !searchText.isEmpty {
            result = result.filter {
                $0.name.localizedCaseInsensitiveContains(searchText)
                || $0.content.localizedCaseInsensitiveContains(searchText)
            }
        }
        return result
    }

    init(repository: DNSRecordRepository) {
        self.repository = repository
    }

    func loadRecords() async {
        await repository.fetchRecords()
        if repository.error != nil { showError = true }
    }

    func refresh() async {
        await repository.refresh()
        if repository.error != nil {
            showError = true
        } else {
            HapticFeedback.light()
        }
    }

    func toggleProxy(record: DNSRecord) async {
        do {
            try await repository.toggleProxy(record: record)
            HapticFeedback.light()
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            HapticFeedback.error()
            deleteError = error.localizedDescription
            showDeleteError = true
        }
    }

    func deleteRecord(_ record: DNSRecord) async {
        do {
            try await repository.deleteRecord(recordId: record.id)
            HapticFeedback.success()
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            HapticFeedback.error()
            deleteError = error.localizedDescription
            showDeleteError = true
        }
    }

    func clearLoadError() {
        showError = false
    }

    func clearActionError() {
        showDeleteError = false
        deleteError = nil
    }

    func exportRecords() async {
        isExporting = true
        do {
            exportURL = try await repository.exportRecords()
            HapticFeedback.success()
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            HapticFeedback.error()
            deleteError = error.localizedDescription
            showDeleteError = true
        }
        isExporting = false
    }

    func importRecords(from url: URL) async {
        isImporting = true
        do {
            guard url.startAccessingSecurityScopedResource() else {
                throw NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: L10n.dnsImportAccessDenied])
            }
            defer { url.stopAccessingSecurityScopedResource() }
            let data = try await readFileData(from: url)
            let fileName = url.lastPathComponent
            try await repository.importRecords(fileData: data, fileName: fileName)
            showImportSuccess = true
            HapticFeedback.success()
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            HapticFeedback.error()
            deleteError = error.localizedDescription
            showDeleteError = true
        }
        isImporting = false
    }

    private func readFileData(from url: URL) async throws -> Data {
        try await Task.detached(priority: .userInitiated) {
            try Data(contentsOf: url)
        }.value
    }
}
