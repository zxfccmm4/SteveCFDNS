import Foundation

extension DNSRecord {
    nonisolated var macSortType: String {
        type.rawValue
    }

    nonisolated var macSortProxyRank: Int {
        guard type.supportsProxy else { return 0 }
        return proxied ? 2 : 1
    }

    nonisolated var macSortPriority: Int {
        priority ?? Int.max
    }

    nonisolated var macSortComment: String {
        comment ?? ""
    }

    nonisolated var macSortTags: String {
        tags.joined(separator: ",")
    }
}

enum MacDNSFilterEngine {
    static let defaultSortOrder: [KeyPathComparator<DNSRecord>] = [
        KeyPathComparator(\DNSRecord.macSortType, order: .forward),
        KeyPathComparator(\DNSRecord.name, order: .forward),
    ]

    static func filterAndSort(
        records: [DNSRecord],
        searchText: String,
        filterType: DNSRecordType?,
        proxyFilter: MacDNSProxyFilter,
        sortOrder: [KeyPathComparator<DNSRecord>]
    ) -> [DNSRecord] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        let filtered = records.filter { record in
            if let filterType, record.type != filterType {
                return false
            }
            switch proxyFilter {
            case .all:
                break
            case .proxied:
                guard record.type.supportsProxy && record.proxied else { return false }
            case .dnsOnly:
                guard !record.proxied else { return false }
            }

            guard !query.isEmpty else { return true }
            return record.name.localizedCaseInsensitiveContains(query)
                || record.content.localizedCaseInsensitiveContains(query)
                || record.type.rawValue.localizedCaseInsensitiveContains(query)
                || (record.comment?.localizedCaseInsensitiveContains(query) ?? false)
                || record.tags.contains(where: { $0.localizedCaseInsensitiveContains(query) })
        }

        return filtered.sorted(using: sortOrder)
    }

    static func presentRecordTypes(in records: [DNSRecord]) -> [(type: DNSRecordType, count: Int)] {
        var counts: [DNSRecordType: Int] = [:]
        for record in records {
            counts[record.type, default: 0] += 1
        }
        return counts
            .map { (type: $0.key, count: $0.value) }
            .sorted { lhs, rhs in
                if lhs.count != rhs.count { return lhs.count > rhs.count }
                return lhs.type.rawValue < rhs.type.rawValue
            }
    }
}
