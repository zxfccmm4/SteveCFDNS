import Foundation

// MARK: - DNS Record Repository

@MainActor
@Observable
final class DNSRecordRepository {

    private(set) var records: [DNSRecord] = []
    private(set) var isLoading = false
    private(set) var currentPage = 1
    private(set) var totalPages = 1
    private(set) var error: Error?

    private let apiClient: CloudflareAPIClient
    private let cacheManager: CacheManager
    private let cacheScopeKey: String?
    let zoneId: String

    init(
        apiClient: CloudflareAPIClient,
        zoneId: String,
        cacheManager: CacheManager,
        cacheScopeKey: String? = nil
    ) {
        self.apiClient = apiClient
        self.zoneId = zoneId
        self.cacheManager = cacheManager
        self.cacheScopeKey = cacheScopeKey
    }

    func fetchRecords(page: Int = 1, type: DNSRecordType? = nil) async {
        if page == 1, type == nil,
           let cached = cacheManager.loadDNSRecords(zoneId: zoneId, scope: cacheScopeKey),
           !cached.isEmpty {
            records = cached
            currentPage = 1
            totalPages = 1
            return
        }

        isLoading = true
        error = nil

        do {
            let response: APIResponse<[DNSRecord]> = try await apiClient.request(
                .listDNSRecords(zoneId: zoneId, page: page, perPage: 100, type: type)
            )
            if page == 1 {
                records = response.result
            } else {
                records.append(contentsOf: response.result)
            }
            currentPage = response.resultInfo?.page ?? page
            totalPages = response.resultInfo?.totalPages ?? 1
            if page == 1, type == nil {
                cacheManager.saveDNSRecords(records, zoneId: zoneId, scope: cacheScopeKey)
            }
        } catch is CancellationError {
        } catch let urlError as URLError where urlError.code == .cancelled {
        } catch {
            if page == 1, type == nil,
               let stale = cacheManager.loadDNSRecords(zoneId: zoneId, scope: cacheScopeKey, allowExpired: true),
               !stale.isEmpty {
                records = stale
                currentPage = 1
                totalPages = 1
                self.error = nil
            } else {
                self.error = error
                Task { await AppLogger.shared.error("dns", "fetch records failed", details: error.localizedDescription) }
            }
        }

        isLoading = false
    }

    func refresh() async {
        currentPage = 1
        totalPages = 1
        await fetchRecords(page: 1)
    }

    func createRecord(_ record: DNSRecordCreate) async throws {
        let _: APIResponse<DNSRecord> = try await apiClient.request(
            .createDNSRecord(zoneId: zoneId, record: record)
        )
        Task { await AppLogger.shared.info("dns", "record created", details: zoneId) }
        await refresh()
    }

    func updateRecord(recordId: String, record: DNSRecordUpdate) async throws {
        let _: APIResponse<DNSRecord> = try await apiClient.request(
            .updateDNSRecord(zoneId: zoneId, recordId: recordId, record: record)
        )
        Task { await AppLogger.shared.info("dns", "record updated", details: recordId) }
        await refresh()
    }

    func toggleProxy(record: DNSRecord) async throws {
        let _: APIResponse<DNSRecord> = try await apiClient.request(
            .patchDNSRecord(zoneId: zoneId, recordId: record.id, proxied: !record.proxied)
        )
        await refresh()
    }

    func deleteRecord(recordId: String) async throws {
        let _: APIResponseOptional<EmptyResult> = try await apiClient.requestOptional(
            .deleteDNSRecord(zoneId: zoneId, recordId: recordId)
        )
        Task { await AppLogger.shared.warning("dns", "record deleted", details: recordId) }
        records.removeAll { $0.id == recordId }
        cacheManager.saveDNSRecords(records, zoneId: zoneId, scope: cacheScopeKey)
    }

    func exportRecords() async throws -> URL {
        let data = try await apiClient.requestRaw(.exportDNSRecords(zoneId: zoneId))
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent("dns_records_\(zoneId.prefix(8)).txt")
        try data.write(to: fileURL)
        Task { await AppLogger.shared.info("dns", "records exported", details: zoneId) }
        return fileURL
    }

    func importRecords(fileData: Data, fileName: String) async throws {
        _ = try await apiClient.uploadMultipart(
            endpoint: .importDNSRecords(zoneId: zoneId),
            fileData: fileData,
            fileName: fileName
        )
        Task { await AppLogger.shared.info("dns", "records imported", details: zoneId) }
        await refresh()
    }
}
