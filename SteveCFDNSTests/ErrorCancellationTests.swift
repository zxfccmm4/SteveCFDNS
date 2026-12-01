import Foundation
import XCTest
@testable import SteveCFDNS

final class ErrorCancellationTests: XCTestCase {

    func testCancellationErrorIsDetected() {
        XCTAssertTrue(CancellationError().isCancellation)
    }

    func testCancelledURLErrorIsDetected() {
        let error = NSError(domain: NSURLErrorDomain, code: URLError.cancelled.rawValue)
        XCTAssertTrue(error.isCancellation)
    }

    func testRegularErrorIsNotDetectedAsCancellation() {
        let error = NSError(domain: NSCocoaErrorDomain, code: 4)
        XCTAssertFalse(error.isCancellation)
    }
}
