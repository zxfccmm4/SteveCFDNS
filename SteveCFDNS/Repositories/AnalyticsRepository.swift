import Foundation

@Observable
final class AnalyticsRepository {
    private let apiClient: CloudflareAPIClient
    private let zoneId: String

    init(apiClient: CloudflareAPIClient, zoneId: String) {
        self.apiClient = apiClient
        self.zoneId = zoneId
    }

    func fetchSummary(rangeDays: Int) async throws -> ZoneAnalyticsSummary {
        try await fetchSummaryInternal(rangeDays: rangeDays)
    }

    func fetchWidgetSummary24h() async throws -> ZoneAnalyticsSummary {
        try await fetchSummaryInternal(rangeDays: 1)
    }

    private func fetchSummaryInternal(rangeDays: Int) async throws -> ZoneAnalyticsSummary {
        let untilDate = Date()
        let sinceDate = Calendar.current.date(byAdding: .day, value: -max(rangeDays, 1), to: untilDate) ?? untilDate
        let dayFormatter = DateFormatter()
        dayFormatter.calendar = Calendar(identifier: .gregorian)
        dayFormatter.locale = Locale(identifier: "en_US_POSIX")
        dayFormatter.timeZone = TimeZone(secondsFromGMT: 0)
        dayFormatter.dateFormat = "yyyy-MM-dd"

        let until = dayFormatter.string(from: untilDate)
        let since = dayFormatter.string(from: sinceDate)

        let query = """
        query ZoneAnalytics($zoneTag: String!, $since: Date!, $until: Date!) {
          viewer {
            zones(filter: { zoneTag: $zoneTag }) {
              httpRequests1dGroups(limit: 100, filter: { date_geq: $since, date_leq: $until }) {
                dimensions { date }
                sum {
                  requests
                  pageViews
                  bytes
                }
                uniq {
                  uniques
                }
              }
            }
          }
        }
        """

        let rawData = try await apiClient.requestGraphQLRaw(
            query: query,
            variables: [
                "zoneTag": zoneId,
                "since": since,
                "until": until,
            ]
        )

        let payload: GraphQLAnalyticsResponse
        do {
            payload = try JSONDecoder().decode(GraphQLAnalyticsResponse.self, from: rawData)
        } catch {
            throw APIError.decodingFailed(error.localizedDescription)
        }

        if let firstError = payload.errors?.first?.message {
            throw APIError.networkError(firstError)
        }

        let groups = payload.data?.viewer.zones.first?.httpRequests1dGroups ?? []
        let points: [ZoneAnalyticsPoint] = groups.compactMap { group in
            guard let timestamp = dayFormatter.date(from: group.dimensions.date) else { return nil }
            return ZoneAnalyticsPoint(
                timestamp: timestamp,
                requests: group.sum.requests ?? 0,
                pageViews: group.sum.pageViews ?? 0,
                visitors: group.uniq.uniques ?? 0,
                bandwidth: group.sum.bytes ?? 0
            )
        }
        .sorted { $0.timestamp < $1.timestamp }

        let requests = points.reduce(0) { $0 + $1.requests }
        let pageViews = points.reduce(0) { $0 + $1.pageViews }
        let visitors = points.reduce(0) { $0 + $1.visitors }
        let bandwidth = points.reduce(0) { $0 + $1.bandwidth }

        return ZoneAnalyticsSummary(
            requests: requests,
            pageViews: pageViews,
            visitors: visitors,
            bandwidth: bandwidth,
            points: points
        )
    }
}

private nonisolated struct GraphQLAnalyticsResponse: Decodable, Sendable {
    let data: GraphQLAnalyticsData?
    let errors: [GraphQLAnalyticsError]?
}

private nonisolated struct GraphQLAnalyticsData: Decodable, Sendable {
    let viewer: GraphQLAnalyticsViewer
}

private nonisolated struct GraphQLAnalyticsViewer: Decodable, Sendable {
    let zones: [GraphQLAnalyticsZone]
}

private nonisolated struct GraphQLAnalyticsZone: Decodable, Sendable {
    let httpRequests1dGroups: [GraphQLAnalyticsGroup]
}

private nonisolated struct GraphQLAnalyticsGroup: Decodable, Sendable {
    let dimensions: GraphQLAnalyticsDimensions
    let sum: GraphQLAnalyticsSum
    let uniq: GraphQLAnalyticsUniq
}

private nonisolated struct GraphQLAnalyticsDimensions: Decodable, Sendable {
    let date: String
}

private nonisolated struct GraphQLAnalyticsSum: Decodable, Sendable {
    let requests: Double?
    let pageViews: Double?
    let bytes: Double?
}

private nonisolated struct GraphQLAnalyticsUniq: Decodable, Sendable {
    let uniques: Double?
}

private nonisolated struct GraphQLAnalyticsError: Decodable, Sendable {
    let message: String
}
