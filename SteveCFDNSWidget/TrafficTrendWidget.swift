import AppIntents
import SwiftUI
import WidgetKit

struct TrafficTrendEntry: TimelineEntry {
    let date: Date
    let zoneName: String
    let rangeDays: Int
    let requests: Double
    let points: [Double]
    let trendPercent: Double
    let lastUpdated: Date?
    let state: TrafficOverviewEntryState
}

struct TrafficTrendProvider: AppIntentTimelineProvider {
    typealias Intent = SelectZoneIntent

    func placeholder(in context: Context) -> TrafficTrendEntry {
        TrafficTrendEntry(
            date: Date(),
            zoneName: "example.com",
            rangeDays: 7,
            requests: 128_400,
            points: [120, 240, 180, 360, 420, 390, 510],
            trendPercent: 12.5,
            lastUpdated: Date(),
            state: .configured
        )
    }

    func snapshot(for configuration: SelectZoneIntent, in context: Context) async -> TrafficTrendEntry {
        entryFromStore(configuration: configuration)
    }

    func timeline(for configuration: SelectZoneIntent, in context: Context) async -> Timeline<TrafficTrendEntry> {
        let entry = entryFromStore(configuration: configuration)
        let next = Calendar.current.date(byAdding: .hour, value: 6, to: Date()) ?? Date().addingTimeInterval(6 * 3600)
        return Timeline(entries: [entry], policy: .after(next))
    }

    private func entryFromStore(configuration: SelectZoneIntent) -> TrafficTrendEntry {
        let rangeDays = configuration.timeRange.rawValue

        guard let zone = resolveZone(configuration: configuration) else {
            return TrafficTrendEntry(
                date: Date(), zoneName: WidgetL10n.statusNotConfigured, rangeDays: rangeDays,
                requests: 0, points: [], trendPercent: 0,
                lastUpdated: nil, state: .notConfigured
            )
        }

        WidgetSharedStore.touchConfiguredZone(zoneId: zone.id, rangeDays: rangeDays)

        guard let snapshot = WidgetSharedStore.loadTrafficSnapshot(zoneId: zone.id, rangeDays: rangeDays) else {
            return TrafficTrendEntry(
                date: Date(), zoneName: zone.name, rangeDays: rangeDays,
                requests: 0, points: [], trendPercent: 0,
                lastUpdated: nil, state: .noData
            )
        }

        let trend = Self.computeTrend(points: snapshot.points)
        let isStale = Date().timeIntervalSince(snapshot.updatedAt) > 6 * 60 * 60

        return TrafficTrendEntry(
            date: Date(),
            zoneName: zone.name,
            rangeDays: rangeDays,
            requests: snapshot.requests24h,
            points: snapshot.points,
            trendPercent: trend,
            lastUpdated: isStale ? nil : snapshot.updatedAt,
            state: .configured
        )
    }

    private func resolveZone(configuration: SelectZoneIntent) -> WidgetZoneEntity? {
        if let zone = configuration.zone { return zone }
        let catalog = WidgetSharedStore.loadZoneCatalog()
        if let match = catalog.first(where: {
            WidgetSharedStore.loadTrafficSnapshot(zoneId: $0.zoneId, rangeDays: configuration.timeRange.rawValue) != nil
        }) {
            return WidgetZoneEntity(id: match.zoneId, name: match.zoneName, accountLabel: match.accountLabel)
        }
        return catalog.first.map { WidgetZoneEntity(id: $0.zoneId, name: $0.zoneName, accountLabel: $0.accountLabel) }
    }

    static func computeTrend(points: [Double]) -> Double {
        guard points.count >= 2 else { return 0 }
        let mid = points.count / 2
        let firstHalf = points.prefix(mid)
        let secondHalf = points.suffix(from: mid)
        let avgFirst = firstHalf.reduce(0, +) / max(Double(firstHalf.count), 1)
        let avgSecond = secondHalf.reduce(0, +) / max(Double(secondHalf.count), 1)
        guard avgFirst > 0 else { return avgSecond > 0 ? 100 : 0 }
        return ((avgSecond - avgFirst) / avgFirst) * 100
    }
}

// MARK: - View

struct TrafficTrendWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: TrafficTrendEntry

    private var isAccented: Bool { renderingMode.isNonFullColor }
    private var accentColor: Color { isAccented ? .primary : .accentColor }

    var body: some View {
        switch family {
        case .systemSmall: smallView
        case .systemMedium: mediumView
        default: smallView
        }
    }

    // MARK: - Small

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            WidgetHeader(title: entry.zoneName, systemImage: "chart.line.uptrend.xyaxis")

            Spacer()

            // Hero number
            Text(formattedRequests)
                .font(.largeTitle.weight(.bold).monospacedDigit())
                .fontDesign(.rounded)
                .foregroundStyle(accentColor)
                .widgetAccentable()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)

            // Trend badge
            HStack(spacing: 4) {
                Text(WidgetL10n.labelRequests)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if entry.state == .configured {
                    trendBadge
                }
            }

            Spacer()

            // Sparkline
            if !entry.points.isEmpty {
                WidgetAreaChart(points: entry.points, isAccented: isAccented, lineWidth: 1.5)
                    .frame(maxWidth: .infinity)
                    .frame(height: 32)
            }

            Spacer()

            // Footer
            footerView
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .adaptiveWidgetContainerBackground()
    }

    // MARK: - Medium

    private var mediumView: some View {
        HStack(spacing: 12) {
            // Left: Number + trend
            VStack(alignment: .leading, spacing: 0) {
                WidgetHeader(
                    title: entry.zoneName,
                    systemImage: "chart.line.uptrend.xyaxis",
                    iconColor: accentColor,
                    titleColor: .primary,
                    iconFont: .caption.weight(.semibold)
                )

                Spacer()

                Text(formattedRequests)
                    .font(.largeTitle.weight(.bold).monospacedDigit())
                    .fontDesign(.rounded)
                    .foregroundStyle(accentColor)
                    .widgetAccentable()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)

                HStack(spacing: 6) {
                    Text(WidgetL10n.labelRequests)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if entry.state == .configured {
                        trendBadge
                    }
                }

                Spacer()

                footerView
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Right: Chart
            if !entry.points.isEmpty {
                WidgetAreaChart(points: entry.points, isAccented: isAccented)
                    .frame(maxWidth: .infinity)
                    .frame(maxHeight: .infinity)
                    .padding(.vertical, 4)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .adaptiveWidgetContainerBackground()
    }

    // MARK: - Shared Components

    private var trendBadge: some View {
        let isUp = entry.trendPercent >= 0
        let color: Color = isAccented ? .primary : (isUp ? .green : .orange)
        let arrow = isUp ? "arrow.up.right" : "arrow.down.right"
        let text = String(format: "%.1f%%", abs(entry.trendPercent))

        return HStack(spacing: 2) {
            Image(systemName: arrow)
                .font(.caption2.weight(.bold))
            Text(text)
                .font(.caption2.weight(.semibold).monospacedDigit())
        }
        .foregroundStyle(color)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(color.opacity(0.14), in: Capsule())
        .widgetAccentable()
    }

    private var footerView: some View {
        HStack(spacing: 4) {
            WidgetRangeBadge(days: entry.rangeDays)

            Spacer(minLength: 0)

            WidgetTimestamp(
                date: entry.lastUpdated,
                fallback: WidgetStatusHint.text(for: entry.state)
            )
        }
    }

    // MARK: - Computed

    private var formattedRequests: String {
        widgetFormattedCompact(entry.requests, isConfigured: entry.state == .configured)
    }

}

struct TrafficTrendWidget: Widget {
    let kind = "TrafficTrendWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: SelectZoneIntent.self, provider: TrafficTrendProvider()) { entry in
            TrafficTrendWidgetView(entry: entry)
        }
        .configurationDisplayName(WidgetL10n.trafficTrendTitle)
        .description(WidgetL10n.trafficTrendDescription)
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#Preview("Trend Small", as: .systemSmall) {
    TrafficTrendWidget()
} timeline: {
    TrafficTrendEntry(
        date: Date(), zoneName: "example.com", rangeDays: 7,
        requests: 128_400,
        points: [120, 240, 180, 360, 420, 390, 510],
        trendPercent: 12.5, lastUpdated: Date().addingTimeInterval(-300),
        state: .configured
    )
}

#Preview("Trend Medium", as: .systemMedium) {
    TrafficTrendWidget()
} timeline: {
    TrafficTrendEntry(
        date: Date(), zoneName: "example.com", rangeDays: 7,
        requests: 128_400,
        points: [120, 240, 180, 360, 420, 390, 510],
        trendPercent: -5.3, lastUpdated: Date().addingTimeInterval(-300),
        state: .configured
    )
}
