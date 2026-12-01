import AppIntents
import SwiftUI
import WidgetKit

enum TrafficMetricsEntryState {
    case configured
    case notConfigured
    case noData
}

struct TrafficZoneRow: Hashable {
    let zoneId: String
    let zoneName: String
    let requests: Double
    let bandwidth: Double
}

struct TrafficMetricsEntry: TimelineEntry {
    let date: Date
    let zoneName: String
    let rangeDays: Int
    let requests24h: Double
    let pageViews24h: Double
    let visitors24h: Double
    let bandwidth24h: Double
    let points: [Double]
    let lastUpdated: Date?
    let isStale: Bool
    let state: TrafficMetricsEntryState
    let topZones: [TrafficZoneRow]
    let topMetric: WidgetTopMetric
}

struct TrafficMetricsProvider: AppIntentTimelineProvider {
    typealias Intent = SelectZoneIntent

    func placeholder(in context: Context) -> TrafficMetricsEntry {
        TrafficMetricsEntry(
            date: Date(),
            zoneName: "example.com",
            rangeDays: 7,
            requests24h: 120_000,
            pageViews24h: 56_000,
            visitors24h: 24_000,
            bandwidth24h: 12_000_000_000,
            points: [3000, 4500, 4200, 5100, 6500, 8000, 7200],
            lastUpdated: Date(),
            isStale: false,
            state: .configured,
            topZones: [
                TrafficZoneRow(zoneId: "zone-a", zoneName: "a.example.com", requests: 120_000, bandwidth: 11_000_000_000),
                TrafficZoneRow(zoneId: "zone-b", zoneName: "b.example.com", requests: 86_000, bandwidth: 7_200_000_000),
                TrafficZoneRow(zoneId: "zone-c", zoneName: "c.example.com", requests: 53_000, bandwidth: 4_100_000_000),
            ],
            topMetric: .requests
        )
    }

    func snapshot(for configuration: SelectZoneIntent, in context: Context) async -> TrafficMetricsEntry {
        entryFromStore(configuration: configuration)
    }

    func timeline(for configuration: SelectZoneIntent, in context: Context) async -> Timeline<TrafficMetricsEntry> {
        let entry = entryFromStore(configuration: configuration)
        let next = Calendar.current.date(byAdding: .hour, value: 6, to: Date()) ?? Date().addingTimeInterval(6 * 3600)
        return Timeline(entries: [entry], policy: .after(next))
    }

    private func entryFromStore(configuration: SelectZoneIntent) -> TrafficMetricsEntry {
        let rangeDays = configuration.timeRange.rawValue
        let topMetric = configuration.topZoneMetric

        let selectedZone = resolveZone(configuration: configuration)
        guard let zone = selectedZone else {
            return TrafficMetricsEntry(
                date: Date(),
                zoneName: WidgetL10n.statusNotConfigured,
                rangeDays: rangeDays,
                requests24h: 0,
                pageViews24h: 0,
                visitors24h: 0,
                bandwidth24h: 0,
                points: [],
                lastUpdated: nil,
                isStale: false,
                state: .notConfigured,
                topZones: [],
                topMetric: topMetric
            )
        }

        WidgetSharedStore.touchConfiguredZone(zoneId: zone.id, rangeDays: rangeDays)

        guard let snapshot = WidgetSharedStore.loadTrafficSnapshot(zoneId: zone.id, rangeDays: rangeDays) else {
            return TrafficMetricsEntry(
                date: Date(),
                zoneName: zone.name,
                rangeDays: rangeDays,
                requests24h: 0,
                pageViews24h: 0,
                visitors24h: 0,
                bandwidth24h: 0,
                points: [],
                lastUpdated: nil,
                isStale: false,
                state: .noData,
                topZones: loadTopZones(rangeDays: rangeDays, metric: topMetric),
                topMetric: topMetric
            )
        }

        let isStale = Date().timeIntervalSince(snapshot.updatedAt) > 6 * 60 * 60
        return TrafficMetricsEntry(
            date: Date(),
            zoneName: zone.name,
            rangeDays: rangeDays,
            requests24h: snapshot.requests24h,
            pageViews24h: snapshot.pageViews24h,
            visitors24h: snapshot.visitors24h,
            bandwidth24h: snapshot.bandwidth24h,
            points: snapshot.points,
            lastUpdated: snapshot.updatedAt,
            isStale: isStale,
            state: .configured,
            topZones: loadTopZones(rangeDays: rangeDays, metric: topMetric, preferredZoneId: zone.id),
            topMetric: topMetric
        )
    }

    private func loadTopZones(
        rangeDays: Int,
        metric: WidgetTopMetric,
        preferredZoneId: String? = nil
    ) -> [TrafficZoneRow] {
        let catalog = WidgetSharedStore.loadZoneCatalog()
        var rows = catalog.compactMap { item -> TrafficZoneRow? in
            guard let snapshot = WidgetSharedStore.loadTrafficSnapshot(zoneId: item.zoneId, rangeDays: rangeDays) else {
                return nil
            }
            return TrafficZoneRow(
                zoneId: item.zoneId,
                zoneName: item.zoneName,
                requests: snapshot.requests24h,
                bandwidth: snapshot.bandwidth24h
            )
        }
        .sorted { lhs, rhs in
            switch metric {
            case .requests:
                lhs.requests > rhs.requests
            case .bandwidth:
                lhs.bandwidth > rhs.bandwidth
            }
        }

        if let preferredZoneId,
           let preferred = rows.first(where: { $0.zoneId == preferredZoneId }) {
            rows.removeAll { $0.zoneId == preferredZoneId }
            rows.insert(preferred, at: 0)
        }

        return Array(rows.prefix(3))
    }

    private func resolveZone(configuration: SelectZoneIntent) -> WidgetZoneEntity? {
        if let explicitZone = configuration.zone {
            return explicitZone
        }

        let catalog = WidgetSharedStore.loadZoneCatalog()
        if let zoneWithSnapshot = catalog.first(where: { item in
            WidgetSharedStore.loadTrafficSnapshot(zoneId: item.zoneId, rangeDays: configuration.timeRange.rawValue) != nil
        }) {
            return WidgetZoneEntity(
                id: zoneWithSnapshot.zoneId,
                name: zoneWithSnapshot.zoneName,
                accountLabel: zoneWithSnapshot.accountLabel
            )
        }

        guard let fallback = catalog.first else {
            return nil
        }
        return WidgetZoneEntity(id: fallback.zoneId, name: fallback.zoneName, accountLabel: fallback.accountLabel)
    }
}

// MARK: - Large Widget View

struct TrafficMetricsWidgetView: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: TrafficMetricsEntry

    private var isAccented: Bool { renderingMode.isNonFullColor }
    private var accentColor: Color { isAccented ? .primary : .accentColor }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                WidgetHeader(
                    title: entry.zoneName,
                    systemImage: "chart.bar.xaxis",
                    iconColor: accentColor,
                    iconFont: .caption.weight(.semibold),
                    titleFont: .subheadline.weight(.semibold)
                )

                Spacer(minLength: 4)

                WidgetRangeBadge(days: entry.rangeDays)
            }

            Spacer(minLength: 6)

            HStack(spacing: 12) {
                WidgetMetricCard(
                    icon: "arrow.up.right",
                    value: widgetFormattedCompact(entry.requests24h, isConfigured: entry.state == .configured),
                    label: WidgetL10n.labelRequests2,
                    tint: isAccented ? .primary : .accentColor
                )
                WidgetMetricCard(
                    icon: "eye",
                    value: widgetFormattedCompact(entry.pageViews24h, isConfigured: entry.state == .configured),
                    label: WidgetL10n.labelPageViews,
                    tint: .primary
                )
                WidgetMetricCard(
                    icon: "person",
                    value: widgetFormattedCompact(entry.visitors24h, isConfigured: entry.state == .configured),
                    label: WidgetL10n.labelVisitors,
                    tint: isAccented ? .primary : .secondary
                )
                WidgetMetricCard(
                    icon: "arrow.up.arrow.down",
                    value: widgetFormattedBandwidth(entry.bandwidth24h, isConfigured: entry.state == .configured),
                    label: WidgetL10n.labelBandwidth2,
                    tint: isAccented ? .primary : .accentColor
                )
            }

            Spacer(minLength: 8)

            WidgetAreaChart(points: entry.points, isAccented: isAccented)
                .frame(maxWidth: .infinity)
                .frame(height: 64)

            Spacer(minLength: 8)

            Rectangle()
                .fill(Color.secondary.opacity(0.2))
                .frame(height: 0.5)

            Spacer(minLength: 6)

            HStack {
                Text(entry.topMetric == .requests ? WidgetL10n.topRequests : WidgetL10n.topBandwidth)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)

                Spacer(minLength: 0)

                WidgetTimestamp(
                    date: entry.lastUpdated,
                    fallback: WidgetStatusHint.text(for: entry.state),
                    hidesWhenMissing: true
                )
            }

            Spacer(minLength: 4)

            if entry.topZones.isEmpty {
                Text(WidgetL10n.statusNoZoneData)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                topZoneList
            }

            if entry.isStale {
                Spacer(minLength: 4)
                Text(WidgetL10n.statusDataStale)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .adaptiveWidgetContainerBackground()
    }


    // MARK: - Zone Row

    private func zoneRow(_ item: TrafficZoneRow, rank: Int, metric: WidgetTopMetric) -> some View {
        let displayValue: String
        let barColor: Color

        switch metric {
        case .requests:
            displayValue = widgetFormattedCompact(item.requests, isConfigured: entry.state == .configured)
            barColor = isAccented ? .primary : .accentColor
        case .bandwidth:
            displayValue = widgetFormattedBandwidth(item.bandwidth, isConfigured: entry.state == .configured)
            barColor = isAccented ? .primary : .accentColor
        }

        let maxValue: Double = {
            switch metric {
            case .requests:
                return entry.topZones.map(\.requests).max() ?? 1
            case .bandwidth:
                return entry.topZones.map(\.bandwidth).max() ?? 1
            }
        }()

        let currentValue: Double = {
            switch metric {
            case .requests: return item.requests
            case .bandwidth: return item.bandwidth
            }
        }()

        let ratio = maxValue > 0 ? currentValue / maxValue : 0

        return HStack(spacing: 8) {
            Text(WidgetL10n.rankPrefix(rank))
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
                .frame(width: 18, alignment: .leading)

            Text(item.zoneName)
                .font(.caption)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

            GeometryReader { geo in
                RoundedRectangle(cornerRadius: 2)
                    .fill(barColor.opacity(0.3))
                    .frame(width: geo.size.width * CGFloat(ratio), height: 4)
                    .widgetAccentable()
            }
            .frame(width: 40, height: 4)

            Text(displayValue)
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 50, alignment: .trailing)
        }
    }

    // MARK: - Helpers

    @ViewBuilder
    private var topZoneList: some View {
        VStack(spacing: 6) {
            if #available(iOS 26.0, *) {
                ForEach(entry.topZones.enumerated(), id: \.element.zoneId) { index, item in
                    zoneRow(item, rank: index + 1, metric: entry.topMetric)
                }
            } else {
                ForEach(Array(entry.topZones.enumerated()), id: \.element.zoneId) { index, item in
                    zoneRow(item, rank: index + 1, metric: entry.topMetric)
                }
            }
        }
    }
}

struct TrafficMetricsWidget: Widget {
    let kind = "TrafficMetricsWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: SelectZoneIntent.self, provider: TrafficMetricsProvider()) { entry in
            TrafficMetricsWidgetView(entry: entry)
        }
        .configurationDisplayName(WidgetL10n.trafficMetricsTitle)
        .description(WidgetL10n.trafficMetricsDescription)
        .supportedFamilies([.systemLarge])
    }
}
