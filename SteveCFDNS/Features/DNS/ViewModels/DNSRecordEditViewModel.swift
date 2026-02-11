import Foundation

// MARK: - DNS Record Edit ViewModel

@Observable
final class DNSRecordEditViewModel {

    var selectedType: DNSRecordType = .A
    var name = ""
    var content = ""
    var ttl = 1
    var proxied = false
    var priority: String = ""
    var comment = ""
    var isLoading = false
    var errorMessage: String?
    var showError = false

    let editingRecord: DNSRecord?
    private let repository: DNSRecordRepository

    var isEditing: Bool { editingRecord != nil }

    var showPriority: Bool { selectedType == .MX || selectedType == .SRV || selectedType == .URI }

    var canSubmit: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        && !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        && !isLoading
    }

    static let ttlOptions: [(String, Int)] = [
        ("Auto", 1),
        ("1 min", 60),
        ("5 min", 300),
        ("10 min", 600),
        ("30 min", 1800),
        ("1 hour", 3600),
        ("2 hours", 7200),
        ("12 hours", 43200),
        ("1 day", 86400),
    ]

    init(repository: DNSRecordRepository, record: DNSRecord? = nil) {
        self.repository = repository
        self.editingRecord = record

        if let record {
            selectedType = record.type
            name = record.name
            content = record.content
            ttl = record.ttl
            proxied = record.proxied
            priority = record.priority.map(String.init) ?? ""
            comment = record.comment ?? ""
        }
    }

    func save() async -> Bool {
        isLoading = true
        errorMessage = nil

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedComment = comment.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            if let record = editingRecord {
                let update = DNSRecordUpdate(
                    type: selectedType,
                    name: trimmedName,
                    content: trimmedContent,
                    ttl: ttl,
                    proxied: selectedType.supportsProxy ? proxied : nil,
                    priority: showPriority ? Int(priority) : nil,
                    comment: trimmedComment.isEmpty ? nil : trimmedComment
                )
                try await repository.updateRecord(recordId: record.id, record: update)
            } else {
                let create = DNSRecordCreate(
                    type: selectedType,
                    name: trimmedName,
                    content: trimmedContent,
                    ttl: ttl,
                    proxied: selectedType.supportsProxy ? proxied : nil,
                    priority: showPriority ? Int(priority) : nil,
                    comment: trimmedComment.isEmpty ? nil : trimmedComment
                )
                try await repository.createRecord(create)
            }
            isLoading = false
            HapticFeedback.success()
            return true
        } catch {
            HapticFeedback.error()
            errorMessage = error.localizedDescription
            showError = true
            isLoading = false
            return false
        }
    }
}
