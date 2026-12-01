import Foundation

// MARK: - DNS Record Edit ViewModel

/// A suggestion grouped by content (IP/target), with usage stats.
struct DNSSuggestion: Identifiable {
    let id: String          // content value as unique key
    let content: String     // IP address or target (primary display)
    let type: DNSRecordType
    let sampleRecord: DNSRecord  // representative record for applying
    let names: [String]    // domain names using this content
    let usageCount: Int
    let usagePercentage: Double  // 0.0–1.0
}

@Observable
final class DNSRecordEditViewModel {

    var selectedType: DNSRecordType = .A {
        didSet { if oldValue != selectedType { recomputeSuggestions() } }
    }
    var name = ""
    var content = ""
    var ttl = 1
    var proxied = false
    var priority: String = ""
    var comment = ""
    var tags = ""
    var isLoading = false
    var errorMessage: String?
    var showError = false

    let editingRecord: DNSRecord?
    private let repository: DNSRecordRepository

    var isEditing: Bool { editingRecord != nil }

    var isChangingType: Bool {
        guard let editingRecord else { return false }
        return editingRecord.type != selectedType
    }

    var showPriority: Bool { selectedType == .MX || selectedType == .SRV || selectedType == .URI }

    /// The zone's domain name (e.g. "example.com"), cached at init for performance.
    let zoneName: String?

    /// Whether the current name input is already a full domain (contains the zone suffix).
    var nameIsFullDomain: Bool {
        guard let zone = zoneName, !zone.isEmpty else { return false }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return trimmed == zone || trimmed.hasSuffix(".\(zone)")
    }

    /// Full domain preview for display. Returns nil when no suffix is needed.
    var fullNamePreview: String? {
        guard let zone = zoneName, !zone.isEmpty else { return nil }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || trimmed == "@" { return zone }
        if nameIsFullDomain { return nil }
        return "\(trimmed).\(zone)"
    }

    private static func parseTags(_ raw: String) -> [String]? {
        let parsed = raw.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return parsed.isEmpty ? nil : parsed
    }

    var canSubmit: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        && !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        && validationMessage == nil
        && !isLoading
    }

    /// Client-side validation so obvious mistakes never reach the API.
    var validationMessage: String? {
        let nameValue = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let contentValue = content.trimmingCharacters(in: .whitespacesAndNewlines)

        if !nameValue.isEmpty, !Self.isValidRecordName(nameValue) {
            return L10n.dnsValidationInvalidName
        }
        guard !contentValue.isEmpty else { return nil }

        switch selectedType {
        case .A:
            if !Self.isValidIPv4(contentValue) { return L10n.dnsValidationIPv4 }
        case .AAAA:
            if !Self.isValidIPv6(contentValue) { return L10n.dnsValidationIPv6 }
        case .CNAME, .NS, .PTR:
            if !Self.isValidHostname(contentValue) { return L10n.dnsValidationHostname }
        case .MX:
            if !Self.isValidHostname(contentValue) { return L10n.dnsValidationMailHostname }
        case .SRV:
            if !Self.isValidSRV(contentValue) { return L10n.dnsValidationSRV }
        case .CAA:
            if !Self.isValidCAA(contentValue) { return L10n.dnsValidationCAA }
        case .TXT, .SPF:
            if contentValue.utf8.count > 255 { return L10n.dnsValidationTXTTooLong }
        case .URI:
            if !Self.isValidURL(contentValue, requireHTTP: false) { return L10n.dnsValidationURI }
        case .unknown(let value) where value.uppercased() == "URL":
            if !Self.isValidURL(contentValue, requireHTTP: true) { return L10n.dnsValidationURL }
        default:
            break
        }

        guard showPriority else { return nil }
        let priorityValue = priority.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !priorityValue.isEmpty else { return L10n.dnsValidationPriorityRequired }
        guard let number = Int(priorityValue), (0...65535).contains(number) else {
            return L10n.dnsValidationPriorityInvalid
        }
        return nil
    }

    private static func isValidRecordName(_ value: String) -> Bool {
        if value == "@" || value == "*" { return true }
        let trimmed = value.hasSuffix(".") ? String(value.dropLast()) : value
        if trimmed.hasPrefix("*.") {
            return isValidHostname(String(trimmed.dropFirst(2)))
        }
        return isValidHostname(trimmed)
    }

    private static func isValidHostname(_ value: String) -> Bool {
        let trimmed = value.hasSuffix(".") ? String(value.dropLast()) : value
        guard !trimmed.isEmpty, trimmed.utf8.count <= 253 else { return false }
        let pattern = #"^(?:[A-Za-z0-9_](?:[A-Za-z0-9_-]{0,61}[A-Za-z0-9_])?\.)*[A-Za-z0-9_](?:[A-Za-z0-9_-]{0,61}[A-Za-z0-9_])?$"#
        return trimmed.range(of: pattern, options: [.regularExpression]) != nil
    }

    private static func isValidIPv4(_ value: String) -> Bool {
        let parts = value.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 4 else { return false }
        return parts.allSatisfy { part in
            guard !part.isEmpty,
                  part.allSatisfy({ $0.isASCII && $0.isNumber }),
                  let number = Int(String(part)) else { return false }
            return (0...255).contains(number)
        }
    }

    private static func isValidIPv6(_ value: String) -> Bool {
        let allowed = Set("0123456789abcdefABCDEF:.")
        guard value.contains(":"), value.allSatisfy({ allowed.contains($0) }) else { return false }
        guard value.components(separatedBy: "::").count <= 2 else { return false }
        let groups = value.components(separatedBy: ":").filter { !$0.isEmpty }
        guard !groups.isEmpty else { return false }
        return groups.allSatisfy { group in
            if group.contains(".") { return isValidIPv4(group) }
            return group.count <= 4
        }
    }

    private static func isValidSRV(_ value: String) -> Bool {
        let parts = value.split(whereSeparator: { $0 == " " || $0 == "\t" })
        guard parts.count == 4 else { return false }
        guard parts.prefix(3).allSatisfy({ part in
            !part.isEmpty && part.allSatisfy({ $0.isASCII && $0.isNumber }) && Int(String(part)) != nil
        }) else { return false }
        return isValidHostname(String(parts[3]))
    }

    private static func isValidCAA(_ value: String) -> Bool {
        let parts = value.split(whereSeparator: { $0 == " " || $0 == "\t" })
        guard parts.count >= 3, Int(String(parts[0])) != nil else { return false }
        return ["issue", "issuewild", "iodef"].contains(String(parts[1]).lowercased())
    }

    private static func isValidURL(_ value: String, requireHTTP: Bool) -> Bool {
        guard let url = URL(string: value),
              let scheme = url.scheme?.lowercased(),
              !scheme.isEmpty else { return false }
        if requireHTTP {
            return ["http", "https"].contains(scheme) && url.host != nil
        }
        return value.count > scheme.count + 1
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
        self.zoneName = repository.records.first?.zoneName

        if let record {
            selectedType = record.type
            name = record.name
            content = record.content
            ttl = record.ttl
            proxied = record.proxied
            priority = record.priority.map(String.init) ?? ""
            comment = record.comment ?? ""
            tags = record.tags.joined(separator: ", ")
        }

        // Compute initial suggestions after all properties are set
        recomputeSuggestions()
    }

    func save() async -> Bool {
        if let validationMessage {
            errorMessage = validationMessage
            showError = true
            return false
        }

        isLoading = true
        errorMessage = nil
        showError = false

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedComment = comment.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            let parsedTags = Self.parseTags(tags)
            if let record = editingRecord {
                let update = DNSRecordUpdate(
                    type: selectedType,
                    name: trimmedName,
                    content: trimmedContent,
                    ttl: ttl,
                    proxied: selectedType.supportsProxy ? proxied : nil,
                    priority: showPriority ? Int(priority) : nil,
                    comment: trimmedComment.isEmpty ? nil : trimmedComment,
                    tags: parsedTags
                )
                try await repository.updateRecord(record, with: update)
            } else {
                let create = DNSRecordCreate(
                    type: selectedType,
                    name: trimmedName,
                    content: trimmedContent,
                    ttl: ttl,
                    proxied: selectedType.supportsProxy ? proxied : nil,
                    priority: showPriority ? Int(priority) : nil,
                    comment: trimmedComment.isEmpty ? nil : trimmedComment,
                    tags: parsedTags
                )
                try await repository.createRecord(create)
            }
            isLoading = false
            return true
        } catch {
            guard !error.isCancellation else {
                isLoading = false
                return false
            }
            errorMessage = error.localizedDescription
            showError = true
            isLoading = false
            return false
        }
    }

    // MARK: - Suggestions

    /// Cached suggestions grouped by content, recomputed only when `selectedType` changes.
    private(set) var suggestions: [DNSSuggestion] = []

    private func recomputeSuggestions() {
        guard !isEditing else { suggestions = []; return }

        let filtered = repository.records.filter { $0.type == selectedType }
        let totalCount = filtered.count
        guard totalCount > 0 else { suggestions = []; return }

        // Group by content (IP/target)
        var groups: [String: [DNSRecord]] = [:]
        for record in filtered {
            groups[record.content, default: []].append(record)
        }

        // Build suggestions sorted by usage count descending, take top 5
        suggestions = groups
            .map { content, records -> DNSSuggestion in
                let sorted = records.sorted { $0.modifiedOn > $1.modifiedOn }
                var uniqueNames = [String]()
                var seenNames = Set<String>()
                for item in sorted where seenNames.insert(item.name).inserted {
                    uniqueNames.append(item.name)
                }

                return DNSSuggestion(
                    id: content,
                    content: content,
                    type: selectedType,
                    sampleRecord: sorted[0],
                    names: uniqueNames,
                    usageCount: records.count,
                    usagePercentage: Double(records.count) / Double(totalCount)
                )
            }
            .sorted {
                if $0.usageCount != $1.usageCount {
                    return $0.usageCount > $1.usageCount
                }
                return $0.content < $1.content
            }
            .prefix(5)
            .map { $0 }
    }

    func applySuggestion(_ suggestion: DNSSuggestion) {
        let record = suggestion.sampleRecord
        name = record.name
        content = record.content
        ttl = record.ttl
        proxied = record.proxied
        priority = record.priority.map(String.init) ?? ""
        comment = record.comment ?? ""
    }

}
