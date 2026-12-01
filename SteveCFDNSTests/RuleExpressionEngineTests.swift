import Foundation
import XCTest
@testable import SteveCFDNS

final class RuleExpressionEngineTests: XCTestCase {

    func testBuildSimpleExpression() {
        let rows = [
            RuleConditionRow(field: "http.host", op: "eq", value: "example.com"),
        ]
        XCTAssertEqual(
            RuleExpressionEngine.buildExpression(from: rows),
            #"http.host eq "example.com""#
        )
    }

    func testBuildJoinsWithAndOr() {
        let rows = [
            RuleConditionRow(field: "http.host", op: "eq", value: "a.com"),
            RuleConditionRow(join: "or", field: "http.request.method", op: "eq", value: "GET"),
            RuleConditionRow(field: "ip.src", op: "in", value: "192.0.2.1 198.51.100.2"),
        ]
        XCTAssertEqual(
            RuleExpressionEngine.buildExpression(from: rows),
            #"http.host eq "a.com" or http.request.method eq "GET" and ip.src in {192.0.2.1 198.51.100.2}"#
        )
    }

    func testBuildIgnoresEmptyRows() {
        let rows = [
            RuleConditionRow(field: "http.host", op: "eq", value: "   "),
            RuleConditionRow(field: "http.request.uri.path", op: "contains", value: "/admin"),
        ]
        XCTAssertEqual(
            RuleExpressionEngine.buildExpression(from: rows),
            #"http.request.uri.path contains "/admin""#
        )
    }

    func testBuildEscapesQuotes() {
        let rows = [
            RuleConditionRow(field: "http.user_agent", op: "contains", value: #"say "hi""#),
        ]
        XCTAssertEqual(
            RuleExpressionEngine.buildExpression(from: rows),
            #"http.user_agent contains "say \"hi\"""#
        )
    }

    func testRoundTripMultipleClauses() {
        let source = #"http.host eq "example.com" and http.request.uri.path starts_with "/admin" or ip.src eq 192.0.2.5"#
        guard let rows = RuleExpressionEngine.parseExpression(source) else {
            return XCTFail("expression should parse")
        }

        XCTAssertEqual(rows.count, 3)
        XCTAssertEqual(rows[1].join, "and")
        XCTAssertEqual(rows[2].join, "or")

        let rebuilt = RuleExpressionEngine.buildExpression(from: rows)
        XCTAssertEqual(rebuilt, source)
    }

    func testRoundTripInList() {
        let source = #"ip.src in {192.0.2.1 198.51.100.2 203.0.113.9}"#
        guard let rows = RuleExpressionEngine.parseExpression(source) else {
            return XCTFail("expression should parse")
        }

        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows[0].value, "192.0.2.1 198.51.100.2 203.0.113.9")

        let rebuilt = RuleExpressionEngine.buildExpression(from: rows)
        XCTAssertEqual(rebuilt, source)
    }

    func testParseUnsupportedOperatorFails() {
        let source = #"http.host not_a_real_op "x""#
        XCTAssertNil(RuleExpressionEngine.parseExpression(source))
    }

    func testSourceIPListTokens() {
        XCTAssertEqual(
            RuleExpressionEngine.sourceIPListTokens(from: "{192.0.2.1,198.51.100.2}"),
            ["192.0.2.1", "198.51.100.2"]
        )
    }
}
