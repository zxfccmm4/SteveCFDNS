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
    private(set) var isShowingStaleCache = false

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

    func fetchRecords(page: Int = 1, type: DNSRecordType? = nil, forceNetwork: Bool = false) async {
        if !forceNetwork, page == 1, type == nil,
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
            isShowingStaleCache = false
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
                isShowingStaleCache = true
            } else {
                self.error = error
                isShowingStaleCache = false
                Task { await AppLogger.shared.error("dns", "fetch records failed", details: error.localizedDescription) }
            }
        }

        isLoading = false
    }

    func refresh() async {
        currentPage = 1
        totalPages = 1
        await fetchRecords(page: 1, forceNetwork: true)
    }

    struct BatchMutationOutcome: Sendable {
        let succeeded: Int
        let failed: Int
        let firstErrorMessage: String?
    }

    func batchUpdateProxy(records targetRecords: [DNSRecord], proxied: Bool) async -> BatchMutationOutcome {
        let eligible = targetRecords.filter { $0.type.supportsProxy && $0.proxied != proxied }
        guard !eligible.isEmpty else {
            return BatchMutationOutcome(succeeded: 0, failed: 0, firstErrorMessage: nil)
        }

        var succeeded = 0
        var failed = 0
        var firstError: String?

        for record in eligible {
            do {
                let _: APIResponse<DNSRecord> = try await apiClient.request(
                    .patchDNSRecord(zoneId: zoneId, recordId: record.id, proxied: proxied)
                )
                succeeded += 1
            } catch is CancellationError {
                break
            } catch {
                failed += 1
                if firstError == nil { firstError = error.localizedDescription }
            }
        }

        if succeeded > 0 {
            await refresh()
        }
        return BatchMutationOutcome(succeeded: succeeded, failed: failed, firstErrorMessage: firstError)
    }

    func batchDeleteRecords(recordIds: [String]) async -> BatchMutationOutcome {
        guard !recordIds.isEmpty else {
            return BatchMutationOutcome(succeeded: 0, failed: 0, firstErrorMessage: nil)
        }

        var succeeded = 0
        var failed = 0
        var firstError: String?
        var deletedIds: Set<String> = []

        for recordId in recordIds {
            do {
                let _: APIResponseOptional<EmptyResult> = try await apiClient.requestOptional(
                    .deleteDNSRecord(zoneId: zoneId, recordId: recordId)
                )
                succeeded += 1
                deletedIds.insert(recordId)
            } catch is CancellationError {
                break
            } catch {
                failed += 1
                if firstError == nil { firstError = error.localizedDescription }
            }
        }

        if !deletedIds.isEmpty {
            records.removeAll { deletedIds.contains($0.id) }
            cacheManager.saveDNSRecords(records, zoneId: zoneId, scope: cacheScopeKey)
            Task {
                await AppLogger.shared.warning(
                    "dns",
                    "batch records deleted",
                    details: "\(deletedIds.count) in \(zoneId)"
                )
            }
        }
        return BatchMutationOutcome(succeeded: succeeded, failed: failed, firstErrorMessage: firstError)
    }

    func createRecord(_ record: DNSRecordCreate) async throws {
        let _: APIResponse<DNSRecord> = try await apiClient.request(
            .createDNSRecord(zoneId: zoneId, record: record)
        )
        Task { await AppLogger.shared.info("dns", "record created", details: zoneId) }
        await refresh()
    }

    func updateRecord(_ record: DNSRecord, with update: DNSRecordUpdate) async throws {
        if record.type != update.type {
            // Cloudflare deprecated in-place DNS record type changes on 2026-06-30.
            let create = DNSRecordCreate(
                type: update.type,
                name: update.name,
                content: update.content,
                ttl: update.ttl,
                proxied: update.proxied,
                priority: update.priority,
                comment: update.comment,
                tags: update.tags
            )
            let body = DNSRecordBatchBody(
                deletes: [DNSRecordBatchDelete(id: record.id)],
                posts: [create]
            )
            let response: APIResponse<DNSRecordBatchResult> = try await apiClient.request(
                .batchDNSRecords(zoneId: zoneId, body: body)
            )
            guard !response.result.posts.isEmpty else {
                throw APIError.invalidResponse
            }
            Task {
                await AppLogger.shared.warning(
                    "dns",
                    "record type replaced",
                    details: "\(record.id) -> \(update.type.rawValue)"
                )
            }
        } else {
            let _: APIResponse<DNSRecord> = try await apiClient.request(
                .updateDNSRecord(zoneId: zoneId, recordId: record.id, record: update)
            )
            Task { await AppLogger.shared.info("dns", "record updated", details: record.id) }
        }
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
