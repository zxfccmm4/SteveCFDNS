import Foundation

nonisolated struct ZoneAnalyticsPoint: Identifiable, Sendable, Hashable {
    var id: Date { timestamp }
    let timestamp: Date
    let requests: Double
    let pageViews: Double
    let visitors: Double
    let bandwidth: Double
    let cachedRequests: Double
    let cachedBytes: Double
    let threats: Double

    init(
        timestamp: Date,
        requests: Double,
        pageViews: Double,
        visitors: Double,
        bandwidth: Double,
        cachedRequests: Double = 0,
        cachedBytes: Double = 0,
        threats: Double = 0
    ) {
        self.timestamp = timestamp
        self.requests = requests
        self.pageViews = pageViews
        self.visitors = visitors
        self.bandwidth = bandwidth
        self.cachedRequests = cachedRequests
        self.cachedBytes = cachedBytes
        self.threats = threats
    }
}

nonisolated struct ZoneAnalyticsSummary: Sendable, Hashable {
    let requests: Double
    let pageViews: Double
    let visitors: Double
    let bandwidth: Double
    let cachedRequests: Double
    let cachedBytes: Double
    let threats: Double
    let points: [ZoneAnalyticsPoint]

    init(
        requests: Double,
        pageViews: Double,
        visitors: Double,
        bandwidth: Double,
        cachedRequests: Double = 0,
        cachedBytes: Double = 0,
        threats: Double = 0,
        points: [ZoneAnalyticsPoint]
    ) {
        self.requests = requests
        self.pageViews = pageViews
        self.visitors = visitors
        self.bandwidth = bandwidth
        self.cachedRequests = cachedRequests
        self.cachedBytes = cachedBytes
        self.threats = threats
        self.points = points
    }

    var cacheHitRate: Double? {
        guard requests > 0 else { return nil }
        return min(max(cachedRequests / requests, 0), 1)
    }

    var cachedBandwidthRatio: Double? {
        guard bandwidth > 0 else { return nil }
        return min(max(cachedBytes / bandwidth, 0), 1)
    }
}
