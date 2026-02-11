import Foundation

// MARK: - Rate Limiter (Cloudflare: 1200 req / 5 min)

actor RateLimiter {
    private let maxRequests: Int
    private let windowSeconds: TimeInterval
    private var remaining: Int
    private var resetTime: Date

    init(maxRequests: Int = 1200, window: TimeInterval = 300) {
        self.maxRequests = maxRequests
        self.windowSeconds = window
        self.remaining = maxRequests
        self.resetTime = Date().addingTimeInterval(window)
    }

    func waitIfNeeded() async throws {
        if Date() >= resetTime {
            remaining = maxRequests
            resetTime = Date().addingTimeInterval(windowSeconds)
        }

        if remaining <= 10 {
            let waitTime = resetTime.timeIntervalSinceNow
            if waitTime > 0 {
                try await Task.sleep(for: .seconds(min(waitTime, 5)))
            }
            remaining = maxRequests
            resetTime = Date().addingTimeInterval(windowSeconds)
        }

        remaining -= 1
    }

    func update(from response: HTTPURLResponse) {
        if let header = response.value(forHTTPHeaderField: "Ratelimit") {
            // Parse format: "default";r=50;t=30
            let parts = header.split(separator: ";")
            for part in parts {
                let kv = part.split(separator: "=")
                guard kv.count == 2 else { continue }
                let key = kv[0].trimmingCharacters(in: .whitespaces)
                let value = kv[1].trimmingCharacters(in: .whitespaces)
                if key == "r", let r = Int(value) {
                    remaining = r
                }
                if key == "t", let t = TimeInterval(value) {
                    resetTime = Date().addingTimeInterval(t)
                }
            }
        }
    }
}
