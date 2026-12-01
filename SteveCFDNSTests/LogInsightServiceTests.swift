import FoundationModels
import XCTest
@testable import SteveCFDNS

final class LogInsightServiceTests: XCTestCase {

    // MARK: - Text Builder

    private func makeEntries(count: Int, markerFormat: (Int) -> String = { _ in "zone list loaded" }) -> [AppLogEntry] {
        (0..<count).map { i in
            AppLogEntry(
                id: UUID(),
                timestamp: Date(timeIntervalSince1970: TimeInterval(1_700_000_000 + i * 60)),
                level: i % 5 == 0 ? .error : .info,
                category: "zone",
                message: markerFormat(i),
                details: nil
            )
        }
    }

    func testBuildTextFormatsEntriesLikePlainTextExport() {
        let entries = [
            AppLogEntry(
                id: UUID(),
                timestamp: Date(timeIntervalSince1970: 1_700_000_000),
                level: .error,
                category: "auth",
                message: "token verify failed",
                details: "status 400"
            )
        ]
        let (text, truncated) = LogInsightTextBuilder.buildText(from: entries)
        XCTAssertTrue(text.contains("[ERROR] [auth] token verify failed | status 400"), "line must match AppLogger plain-text export shape")
        XCTAssertTrue(text.hasPrefix("[2"), "line starts with ISO8601 timestamp")
        XCTAssertFalse(truncated)
    }

    func testBuildTextEmptyInputYieldsEmptyText() {
        let (text, truncated) = LogInsightTextBuilder.buildText(from: [])
        XCTAssertEqual(text, "")
        XCTAssertFalse(truncated)
    }

    func testBuildTextDropsOldestLinesWhenOverBudget() {
        let markerLength = 120
        let count = LogInsightTextBuilder.maxInputCharacters / markerLength + 20
        // AppLogger ordering: newest entries first.
        let entries = Array(makeEntries(count: count) { String(format: "msg-%03d %@", $0, String(repeating: "x", count: markerLength - 40)) }
            .reversed())

        let (text, truncated) = LogInsightTextBuilder.buildText(from: entries)
        XCTAssertTrue(truncated, "over-budget input must be reported as truncated")
        XCTAssertLessThanOrEqual(text.count, LogInsightTextBuilder.maxInputCharacters, "text must fit the token-budget approximation")
        XCTAssertTrue(text.contains("msg-\(String(format: "%03d", count - 1))"), "newest entries must be kept")
        XCTAssertFalse(text.contains("msg-000 "), "oldest entries must be dropped")
    }

    func testBuildTextKeepsAllLinesUnderBudget() {
        let entries = makeEntries(count: 3)
        let (text, truncated) = LogInsightTextBuilder.buildText(from: entries)
        XCTAssertFalse(truncated)
        XCTAssertEqual(text.components(separatedBy: "\n").count, 3, "all three entries must contribute a line")
    }

    // MARK: - Error Mapping

    func testMapGenerationErrorContextWindow() throws {
        guard #available(iOS 26.0, *) else {
            throw XCTSkip("FoundationModels requires iOS 26+")
        }
        let mapped = LogInsightService.mapError(
            LanguageModelSession.GenerationError.exceededContextWindowSize(
                .init(debugDescription: "unit-test")
            )
        )
        XCTAssertEqual(mapped, .contextWindowExceeded)
        XCTAssertEqual(
            mapped.localizedDescription,
            String(localized: "ai.error.contextWindowExceeded", defaultValue: "日志内容超出模型上下文窗口，请先筛选或清理日志后重试。")
        )
    }

    func testMapGenerationErrorGuardrail() throws {
        guard #available(iOS 26.0, *) else {
            throw XCTSkip("FoundationModels requires iOS 26+")
        }
        let mapped = LogInsightService.mapError(
            LanguageModelSession.GenerationError.guardrailViolation(
                .init(debugDescription: "unit-test")
            )
        )
        XCTAssertEqual(mapped, .guardrailViolation)
    }

    func testMapUnknownErrorFallsBackToUnderlyingFailure() throws {
        guard #available(iOS 26.0, *) else {
            throw XCTSkip("FoundationModels requires iOS 26+")
        }
        struct Weird: Error {}
        let mapped = LogInsightService.mapError(Weird())
        guard case .underlyingFailure = mapped else {
            return XCTFail("expected underlyingFailure, got \(mapped)")
        }
    }

    func testErrorDescriptionsAreLocalizedAndSpecific() {
        XCTAssertEqual(
            LogInsightError.contextWindowExceeded.localizedDescription,
            String(localized: "ai.error.contextWindowExceeded", defaultValue: "日志内容超出模型上下文窗口，请先筛选或清理日志后重试。")
        )
        XCTAssertEqual(
            LogInsightError.intelligenceUnavailable(.appleIntelligenceNotEnabled).localizedDescription,
            String(localized: "ai.status.appleIntelligenceNotEnabled", defaultValue: "请在“设置 › Apple 智能与 Siri”中开启 Apple 智能。")
        )
    }

    // MARK: - Availability

    func testAvailabilityFacadeNeverCrashesOnOlderOS() {
        // Runs on any deployment target; simulators without Apple Intelligence
        // must still get a concrete status, not a trap.
        let status = AppleIntelligenceStatus.current
        XCTAssertFalse(status.localizedDescription.isEmpty)
        XCTAssertFalse(status.systemImage.isEmpty)
    }
}
