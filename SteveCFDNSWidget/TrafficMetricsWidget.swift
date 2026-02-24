import AppIntents
import SwiftUI
import WidgetKit

enum TrafficMetricsEntryState {
    case configured
    case notConfigured
    case noData
    case proRequired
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
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        return Timeline(entries: [entry], policy: .after(next))
    }

    private func entryFromStore(configuration: SelectZoneIntent) -> TrafficMetricsEntry {
        let rangeDays = configuration.timeRange.rawValue
        let topMetric = configuration.topZoneMetric

        guard WidgetSharedStore.isPro else {
            return TrafficMetricsEntry(
                date: Date(),
                zoneName: "Pro",
                rangeDays: rangeDays,
                requests24h: 0,
                pageViews24h: 0,
                visitors24h: 0,
                bandwidth24h: 0,
                points: [],
                lastUpdated: nil,
                isStale: false,
                state: .proRequired,
                topZones: [],
                topMetric: topMetric
            )
        }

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

        WidgetSharedStore.touchConfiguredZone(zoneId: zone.id)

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

    private var isAccented: Bool { renderingMode == .accented }
    private var accentBlue: Color { isAccented ? Color.primary : Color.blue }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                Image(systemName: "chart.bar.xaxis")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(accentBlue)
                    .widgetAccentable()

                Text(entry.zoneName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Spacer(minLength: 4)

                Text(rangeBadge)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Capsule()
                            .fill(Color.secondary.opacity(0.15))
                    )
            }

            Spacer(minLength: 6)

            HStack(spacing: 12) {
                metricCard(
                    label: WidgetL10n.labelRequests2,
                    value: formattedCompact(entry.requests24h),
                    color: isAccented ? Color.primary : Color.blue,
                    icon: "arrow.up.right"
                )
                metricCard(
                    label: WidgetL10n.labelPageViews,
                    value: formattedCompact(entry.pageViews24h),
                    color: isAccented ? Color.primary : Color.green,
                    icon: "eye"
                )
                metricCard(
                    label: WidgetL10n.labelVisitors,
                    value: formattedCompact(entry.visitors24h),
                    color: isAccented ? Color.primary : Color.orange,
                    icon: "person"
                )
                metricCard(
                    label: WidgetL10n.labelBandwidth2,
                    value: formattedBandwidth(entry.bandwidth24h),
                    color: isAccented ? Color.primary : Color.purple,
                    icon: "arrow.up.arrow.down"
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

                if let updated = entry.lastUpdated {
                    Text(updated, style: .time)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 4)

            if entry.topZones.isEmpty {
                Text(WidgetL10n.statusNoZoneData)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 6) {
                    ForEach(Array(entry.topZones.enumerated()), id: \.element.zoneId) { index, item in
                        zoneRow(item, rank: index + 1, metric: entry.topMetric)
                    }
                }
            }

            if entry.isStale {
                Spacer(minLength: 4)
                Text(WidgetL10n.statusDataStale)
                    .font(.caption2)
                    .foregroundStyle(.orange)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .adaptiveWidgetContainerBackground()
    }

    // MARK: - Metric Card

    private func metricCard(label: String, value: String, color: Color, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(color)
                .widgetAccentable()

            Text(value)
                .font(.callout.weight(.bold).monospacedDigit())
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Zone Row

    private func zoneRow(_ item: TrafficZoneRow, rank: Int, metric: WidgetTopMetric) -> some View {
        let displayValue: String
        let barColor: Color

        switch metric {
        case .requests:
            displayValue = formattedCompact(item.requests)
            barColor = isAccented ? Color.primary : Color.blue
        case .bandwidth:
            displayValue = formattedBandwidth(item.bandwidth)
            barColor = isAccented ? Color.primary : Color.purple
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
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
                .frame(width: 18, alignment: .leading)

            Text(item.zoneName)
                .font(.caption2)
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
                .font(.caption2.weight(.semibold).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 50, alignment: .trailing)
        }
    }

    // MARK: - Helpers

    private var rangeBadge: String {
        "\(entry.rangeDays)D"
    }

    private func formattedCompact(_ value: Double) -> String {
        guard entry.state == .configured else { return "--" }
        if value >= 1_000_000 { return String(format: "%.1fM", value / 1_000_000) }
        if value >= 1_000 { return String(format: "%.1fK", value / 1_000) }
        return String(format: "%.0f", value)
    }

    private func formattedBandwidth(_ value: Double) -> String {
        guard entry.state == .configured else { return "--" }
        return ByteCountFormatter.string(fromByteCount: Int64(value), countStyle: .binary)
    }

    private var statusHint: String {
        switch entry.state {
        case .configured: return WidgetL10n.statusSynced
        case .notConfigured: return WidgetL10n.statusPleaseConfigureZone
        case .noData: return WidgetL10n.statusNoData
        case .proRequired: return WidgetL10n.statusProRequired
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
