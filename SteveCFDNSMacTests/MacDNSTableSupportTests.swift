import SwiftUI
import UniformTypeIdentifiers
import XCTest
@testable import SteveCFDNSMac

@MainActor
final class MacDNSTableSupportTests: XCTestCase {

    func testFilterAndMultiColumnSort() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let records = [
            makeRecord(id: "1", type: .TXT, name: "example.com", content: "v=spf1 ~all", proxied: false, ttl: 300, modifiedOn: now),
            makeRecord(id: "2", type: .A, name: "www.example.com", content: "192.0.2.2", proxied: true, ttl: 1, modifiedOn: now.addingTimeInterval(60)),
            makeRecord(id: "3", type: .A, name: "api.example.com", content: "192.0.2.1", proxied: false, ttl: 120, modifiedOn: now.addingTimeInterval(120)),
            makeRecord(id: "4", type: .CNAME, name: "blog.example.com", content: "www.example.com", proxied: true, ttl: 1, modifiedOn: now.addingTimeInterval(-60)),
        ]

        let sortedDefault = MacDNSFilterEngine.filterAndSort(
            records: records,
            searchText: "",
            filterType: nil,
            proxyFilter: .all,
            sortOrder: MacDNSFilterEngine.defaultSortOrder
        )
        XCTAssertEqual(sortedDefault.map(\.id), ["3", "2", "4", "1"])

        let proxiedOnly = MacDNSFilterEngine.filterAndSort(
            records: records,
            searchText: "",
            filterType: nil,
            proxyFilter: .proxied,
            sortOrder: [KeyPathComparator(\DNSRecord.name, order: .forward)]
        )
        XCTAssertEqual(proxiedOnly.map(\.id), ["4", "2"])

        let byTTLDesc = MacDNSFilterEngine.filterAndSort(
            records: records,
            searchText: "",
            filterType: .A,
            proxyFilter: .all,
            sortOrder: [KeyPathComparator(\DNSRecord.ttl, order: .reverse)]
        )
        XCTAssertEqual(byTTLDesc.map(\.id), ["3", "2"])

        let typeCounts = MacDNSFilterEngine.presentRecordTypes(in: records)
        XCTAssertEqual(typeCounts.first?.type, .A)
        XCTAssertEqual(typeCounts.first?.count, 2)
    }

    func testBINDZoneDocumentFileWrapperPreservesUTF8Content() throws {
        let sample = """
        ;; SOA Record
        example.com. 3600 IN A 192.0.2.1
        """
        let doc = BINDZoneDocument(content: sample)
        XCTAssertEqual(BINDZoneDocument.readableContentTypes, [.plainText])
        XCTAssertEqual(doc.content, sample)
    }

    private func makeRecord(
        id: String,
        type: DNSRecordType,
        name: String,
        content: String,
        proxied: Bool,
        ttl: Int,
        modifiedOn: Date
    ) -> DNSRecord {
        DNSRecord(
            id: id,
            zoneId: "zone-1",
            zoneName: "example.com",
            name: name,
            type: type,
            content: content,
            proxiable: type.supportsProxy,
            proxied: proxied,
            ttl: ttl,
            locked: false,
            priority: nil,
            comment: nil,
            tags: [],
            createdOn: modifiedOn,
            modifiedOn: modifiedOn
        )
    }
}
