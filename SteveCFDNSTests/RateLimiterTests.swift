import Foundation
import XCTest
@testable import SteveCFDNS

final class RateLimiterTests: XCTestCase {

    func testWaitIfNeededHandlesNearLimitWithElapsedReset() async throws {
        let limiter = RateLimiter(maxRequests: 100, window: 300)
        let response = try XCTUnwrap(
            HTTPURLResponse(
                url: URL(string: "https://example.com")!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Ratelimit": "\"default\";r=10;t=0"]
            )
        )

        await limiter.update(from: response)

        let start = Date()
        try await limiter.waitIfNeeded()
        let elapsed = Date().timeIntervalSince(start)

        XCTAssertLessThan(elapsed, 0.1)
    }

    func testUpdateParsesRatelimitHeader() async throws {
        let limiter = RateLimiter(maxRequests: 100, window: 10)

        let response = try XCTUnwrap(
            HTTPURLResponse(
                url: URL(string: "https://example.com")!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Ratelimit": "\"default\";r=1;t=0"]
            )
        )

        await limiter.update(from: response)

        let start = Date()
        try await limiter.waitIfNeeded()
        let elapsed = Date().timeIntervalSince(start)

        XCTAssertLessThan(elapsed, 0.1)
    }
}
