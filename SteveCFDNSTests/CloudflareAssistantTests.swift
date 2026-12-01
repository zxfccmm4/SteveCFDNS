import AssistantKit
import XCTest
@testable import SteveCFDNS

final class CloudflareAssistantTests: XCTestCase {

    // MARK: - Compact Output

    func testFieldTruncatesLongValues() {
        let long = String(repeating: "a", count: 200)
        let truncated = CompactOutput.field(long)
        XCTAssertLessThan(truncated.count, long.count)
        XCTAssertTrue(truncated.hasSuffix("…"), "truncated field ends with ellipsis")
        XCTAssertEqual(CompactOutput.field("short"), "short")
    }

    func testRowsCapListAndAddCountNotes() {
        let lines = (0..<30).map { "record-\($0)" }
        let text = CompactOutput.rows(lines, total: 42)
        let kept = CompactOutput.maxListRows
        XCTAssertFalse(text.contains("record-29"), "beyond maxListRows dropped")
        XCTAssertTrue(text.contains("record-\(kept - 1)"), "within maxListRows kept")
        XCTAssertTrue(text.contains("仅显示前 \(kept) 条(共 30 条)"), "truncation note present")
        XCTAssertTrue(text.contains("总数 42"), "total note present")
        XCTAssertLessThanOrEqual(text.count, CompactOutput.maxCharacters + 20, "hard cap respected")
    }

    func testCapAppendsTruncationMarker() {
        let text = CompactOutput.cap(String(repeating: "x", count: CompactOutput.maxCharacters + 500))
        XCTAssertTrue(text.hasSuffix("(已截断)"))
        XCTAssertLessThanOrEqual(text.count, CompactOutput.maxCharacters + "\n(已截断)".count)
    }

    func testNumberFormatting() {
        XCTAssertEqual(CompactOutput.number(1_234), "1.2K")
        XCTAssertEqual(CompactOutput.number(2_500_000), "2.50M")
        XCTAssertEqual(CompactOutput.number(3_000_000_000), "3.00G")
        XCTAssertEqual(CompactOutput.number(42), "42")
    }

    // MARK: - Pending Action Metadata & Risk

    func testPendingActionTitleKeysAndDestructiveFlags() {
        let create = CloudflarePendingAction.createDNSRecord(
            zoneId: "zone-1",
            record: DNSRecordCreate(
                type: .A,
                name: "www",
                content: "1.2.3.4",
                ttl: 1,
                proxied: true,
                priority: nil,
                comment: nil,
                tags: nil
            )
        )
        let delete = CloudflarePendingAction.deleteDNSRecord(zoneId: "z", recordId: "r", recordName: "www.example.com")
        let purgeAll = CloudflarePendingAction.purgeCache(zoneId: "z", zoneName: "example.com", urls: nil)
        let purgeURLs = CloudflarePendingAction.purgeCache(zoneId: "z", zoneName: "example.com", urls: ["https://example.com/a.js"])
        let sslOff = CloudflarePendingAction.updateSSLMode(zoneId: "z", zoneName: "example.com", mode: .off)
        let sslStrict = CloudflarePendingAction.updateSSLMode(zoneId: "z", zoneName: "example.com", mode: .strict)

        XCTAssertNotEqual(create.titleKey, delete.titleKey)
        XCTAssertFalse(create.isDestructive)
        XCTAssertTrue(delete.isDestructive)
        XCTAssertTrue(purgeAll.isDestructive)
        XCTAssertFalse(purgeURLs.isDestructive)
        XCTAssertTrue(sslOff.isDestructive)
        XCTAssertFalse(sslStrict.isDestructive)
    }

    // MARK: - One-Hour Approval Trust Store

    @MainActor
    func testApprovalTrustStoreExpiresAfterOneHour() {
        let store = CloudflareApprovalTrustStore()
        let conversationID = UUID()
        let now = Date()

        XCTAssertFalse(store.isTrusted(conversationID: conversationID, now: now))
        store.grantOneHour(conversationID: conversationID, now: now)
        XCTAssertTrue(store.isTrusted(conversationID: conversationID, now: now.addingTimeInterval(1800)))
        XCTAssertFalse(store.isTrusted(conversationID: conversationID, now: now.addingTimeInterval(3601)))
    }

    // MARK: - Controller & AssistantKit Integration

    @MainActor
    func testControllerProvidesCloudflareToolsAndSkills() {
        let suiteName = "test.cf.assistant.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("stevecfdns-assistant-test-\(UUID().uuidString)", isDirectory: true)
        defer {
            defaults.removePersistentDomain(forName: suiteName)
            try? FileManager.default.removeItem(at: tempDir)
        }

        let controller = CloudflareAssistantController(defaults: defaults, diskDirectoryURL: tempDir)
        let convID = controller.manager.activeConversationID

        let toolSet = controller.manager.makeToolSet(for: convID)
        let names = Set(toolSet.schemas.map(\.name))

        XCTAssertTrue(names.contains("list_zones"))
        XCTAssertTrue(names.contains("list_dns_records"))
        XCTAssertTrue(names.contains("create_dns_record"))
        XCTAssertTrue(names.contains("delete_dns_record"))
        XCTAssertTrue(names.contains("purge_cache"))
        XCTAssertTrue(names.contains("load_skill"))
        XCTAssertEqual(controller.manager.skillStore.skills.count, CloudflareAssistantController.builtInCloudflareSkills.count)
    }
}
