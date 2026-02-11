import Foundation

nonisolated struct ZoneAnalyticsPoint: Identifiable, Sendable, Hashable {
    let id = UUID()
    let timestamp: Date
    let requests: Double
    let pageViews: Double
    let visitors: Double
    let bandwidth: Double
}

nonisolated struct ZoneAnalyticsSummary: Sendable, Hashable {
    let requests: Double
    let pageViews: Double
    let visitors: Double
    let bandwidth: Double
    let points: [ZoneAnalyticsPoint]
}
