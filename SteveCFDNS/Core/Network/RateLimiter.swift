import Foundation

/// Shared Cloudflare API budget. Cloudflare's documented limit is 1200
/// requests per five minutes per user, so the bucket refills continuously
/// instead of resetting after an arbitrary sleep.
actor RateLimiter {
    static let shared = RateLimiter()

    private let maxRequests: Double
    private let windowSeconds: TimeInterval
    private var available: Double
    private var lastRefill: Date
    private var blockedUntil: Date?

    init(maxRequests: Int = 1200, window: TimeInterval = 300) {
        self.maxRequests = Double(maxRequests)
        self.windowSeconds = window
        self.available = Double(maxRequests)
        self.lastRefill = Date()
    }

    func waitIfNeeded() async throws {
        if let blockedUntil {
            let remaining = blockedUntil.timeIntervalSinceNow
            if remaining > 30 {
                throw APIError.rateLimited(retryAfter: remaining)
            }
            if remaining > 0 {
                try await Task.sleep(for: .seconds(remaining))
            }
            self.blockedUntil = nil
        }

        while true {
            refill()
            if available >= 1 {
                available -= 1
                return
            }

            let missing = 1 - available
            let seconds = missing * (windowSeconds / maxRequests)
            try await Task.sleep(for: .seconds(min(max(seconds, 0.05), 30)))
        }
    }

    func update(from response: HTTPURLResponse) {
        guard let header = response.value(forHTTPHeaderField: "Ratelimit") else { return }

        var remaining: Double?
        var resetSeconds: TimeInterval?

        for part in header.split(separator: ";") {
            let kv = part.split(separator: "=")
            guard kv.count == 2 else { continue }
            let key = kv[0].trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: "\"")))
            let value = kv[1].trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: "\"")))
            if key == "r", let parsed = Double(value) {
                remaining = parsed
            } else if key == "t", let parsed = TimeInterval(value) {
                resetSeconds = parsed
            }
        }

        if let remaining {
            available = min(maxRequests, max(0, remaining))
            lastRefill = Date()
        }

        if let resetSeconds, resetSeconds > 0, available <= 0 {
            blockedUntil = Date().addingTimeInterval(resetSeconds)
        } else if available > 0 {
            blockedUntil = nil
        }
    }

    private func refill() {
        let now = Date()
        let elapsed = max(0, now.timeIntervalSince(lastRefill))
        guard elapsed > 0 else { return }
        let rate = maxRequests / windowSeconds
        available = min(maxRequests, available + elapsed * rate)
        lastRefill = now
    }
}
