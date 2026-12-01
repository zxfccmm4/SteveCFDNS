import AppIntents
import SwiftUI
import WidgetKit

struct ZoneCompareRow: Hashable {
    let zoneId: String
    let zoneName: String
    let status: String
    let requests: Double
    let bandwidth: Double
    let visitors: Double
}

struct MultiZoneCompareEntry: TimelineEntry {
    let date: Date
    let rangeDays: Int
    let zones: [ZoneCompareRow]
    let lastUpdated: Date?
    let state: TrafficOverviewEntryState
}

struct MultiZoneCompareProvider: AppIntentTimelineProvider {
    typealias Intent = SelectZoneIntent

    func placeholder(in context: Context) -> MultiZoneCompareEntry {
        MultiZoneCompareEntry(
            date: Date(), rangeDays: 7,
            zones: [
                ZoneCompareRow(zoneId: "1", zoneName: "example.com", status: "active", requests: 120_000, bandwidth: 5_000_000_000, visitors: 18_000),
                ZoneCompareRow(zoneId: "2", zoneName: "blog.example.com", status: "active", requests: 45_000, bandwidth: 2_100_000_000, visitors: 8_500),
                ZoneCompareRow(zoneId: "3", zoneName: "api.example.com", status: "active", requests: 310_000, bandwidth: 1_200_000_000, visitors: 2_100),
            ],
            lastUpdated: Date(),
            state: .configured
        )
    }

    func snapshot(for configuration: SelectZoneIntent, in context: Context) async -> MultiZoneCompareEntry {
        entryFromStore(configuration: configuration)
    }

    func timeline(for configuration: SelectZoneIntent, in context: Context) async -> Timeline<MultiZoneCompareEntry> {
        let entry = entryFromStore(configuration: configuration)
        let next = Calendar.current.date(byAdding: .hour, value: 6, to: Date()) ?? Date().addingTimeInterval(6 * 3600)
        return Timeline(entries: [entry], policy: .after(next))
    }

    private func entryFromStore(configuration: SelectZoneIntent) -> MultiZoneCompareEntry {
        let rangeDays = configuration.timeRange.rawValue

        let catalog = WidgetSharedStore.loadZoneCatalog()
        guard !catalog.isEmpty else {
            return MultiZoneCompareEntry(
                date: Date(), rangeDays: rangeDays,
                zones: [], lastUpdated: nil, state: .notConfigured
            )
        }

        var rows: [ZoneCompareRow] = []
        var latestUpdate: Date?

        for item in catalog {
            WidgetSharedStore.touchConfiguredZone(zoneId: item.zoneId, rangeDays: rangeDays)
            let status = WidgetSharedStore.loadZoneStatus(zoneId: item.zoneId)
            let traffic = WidgetSharedStore.loadTrafficSnapshot(zoneId: item.zoneId, rangeDays: rangeDays)

            rows.append(ZoneCompareRow(
                zoneId: item.zoneId,
                zoneName: item.zoneName,
                status: status?.status ?? item.zoneStatus,
                requests: traffic?.requests24h ?? 0,
                bandwidth: traffic?.bandwidth24h ?? 0,
                visitors: traffic?.visitors24h ?? 0
            ))

            if let updatedAt = traffic?.updatedAt ?? status?.updatedAt {
                if latestUpdate == nil || updatedAt > latestUpdate! {
                    latestUpdate = updatedAt
                }
            }
        }

        // Sort by requests descending
        rows.sort { $0.requests > $1.requests }

        return MultiZoneCompareEntry(
            date: Date(), rangeDays: rangeDays,
            zones: rows, lastUpdated: latestUpdate,
            state: rows.isEmpty ? .noData : .configured
        )
    }
}

// MARK: - View

struct MultiZoneCompareWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: MultiZoneCompareEntry

    private var isAccented: Bool { renderingMode.isNonFullColor }
    private var accentColor: Color { isAccented ? .primary : .accentColor }

    var body: some View {
        switch family {
        case .systemMedium: mediumView
        case .systemLarge: largeView
        default: mediumView
        }
    }

    // MARK: - Medium: Top 3 zones side by side

    private var mediumView: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerView
            Spacer(minLength: 6)

            if entry.zones.isEmpty {
                emptyView
            } else {
                mediumZoneCards
            }

            Spacer(minLength: 6)
            footerView
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .adaptiveWidgetContainerBackground()
    }

    // MARK: - Large: Up to 6 zones as uniform rows

    private var largeView: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerView

            Spacer(minLength: 6)

            if entry.zones.isEmpty {
                emptyView
            } else {
                largeZoneRows
            }

            Spacer(minLength: 6)
            footerView
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .adaptiveWidgetContainerBackground()
    }

    // MARK: - Components

    private var headerView: some View {
        HStack(spacing: 4) {
            WidgetHeader(
                title: WidgetL10n.multiZoneTitle,
                systemImage: "square.stack.3d.up",
                iconColor: accentColor,
                titleColor: .primary,
                iconFont: .caption.weight(.semibold)
            )
            Spacer(minLength: 4)
            WidgetRangeBadge(days: entry.rangeDays)
        }
    }

    private var footerView: some View {
        HStack {
            Text(WidgetL10n.zoneCount(entry.zones.count))
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            WidgetTimestamp(
                date: entry.lastUpdated,
                fallback: WidgetStatusHint.text(for: entry.state)
            )
        }
    }

    private var emptyView: some View {
        VStack(spacing: 4) {
            Image(systemName: "globe")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text(WidgetStatusHint.text(for: entry.state))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func zoneCard(zone: ZoneCompareRow, rank: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 3) {
                WidgetStatusDot(status: zone.status, isAccented: isAccented, diameter: 5)
                Text(zone.zoneName)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Text(widgetFormattedCompact(zone.requests))
                .font(.caption.weight(.bold).monospacedDigit())
                .foregroundStyle(accentColor)
                .widgetAccentable()

            Text(WidgetL10n.labelReq)
                .font(.caption2)
                .foregroundStyle(.secondary)

            Text(widgetFormattedBandwidth(zone.bandwidth))
                .font(.caption2.weight(.medium).monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .widgetCardBackground()
    }

    private func largeZoneRow(zone: ZoneCompareRow, rank: Int) -> some View {
        HStack(spacing: 0) {
            // Rank + status dot + name
            HStack(spacing: 5) {
                Text("\(rank)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 14, alignment: .trailing)

                WidgetStatusDot(status: zone.status, isAccented: isAccented)

                Text(zone.zoneName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 8)

            // Metrics: req / uv / bw
            WidgetMetricRow(metrics: [
                WidgetCompactMetric(
                    value: widgetFormattedCompact(zone.requests),
                    label: WidgetL10n.labelReq,
                    alignment: .trailing,
                    valueColor: accentColor
                ),
                WidgetCompactMetric(
                    value: widgetFormattedCompact(zone.visitors),
                    label: WidgetL10n.labelUV,
                    alignment: .trailing
                ),
                WidgetCompactMetric(
                    value: widgetFormattedBandwidth(zone.bandwidth),
                    label: WidgetL10n.labelBW,
                    alignment: .trailing
                ),
            ], spacing: 12)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .widgetCardBackground()
    }

    @ViewBuilder
    private var mediumZoneCards: some View {
        HStack(spacing: 8) {
            if #available(iOS 26.0, *) {
                ForEach(entry.zones.prefix(3).enumerated(), id: \.element.zoneId) { index, zone in
                    zoneCard(zone: zone, rank: index + 1)
                }
            } else {
                ForEach(Array(entry.zones.prefix(3).enumerated()), id: \.element.zoneId) { index, zone in
                    zoneCard(zone: zone, rank: index + 1)
                }
            }
        }
    }

    @ViewBuilder
    private var largeZoneRows: some View {
        VStack(spacing: 6) {
            if #available(iOS 26.0, *) {
                ForEach(entry.zones.prefix(6).enumerated(), id: \.element.zoneId) { index, zone in
                    largeZoneRow(zone: zone, rank: index + 1)
                }
            } else {
                ForEach(Array(entry.zones.prefix(6).enumerated()), id: \.element.zoneId) { index, zone in
                    largeZoneRow(zone: zone, rank: index + 1)
                }
            }
        }
    }

}

struct MultiZoneCompareWidget: Widget {
    let kind = "MultiZoneCompareWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: SelectZoneIntent.self, provider: MultiZoneCompareProvider()) { entry in
            MultiZoneCompareWidgetView(entry: entry)
        }
        .configurationDisplayName(WidgetL10n.multiZoneTitle)
        .description(WidgetL10n.multiZoneDescription)
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

#Preview("Compare Medium", as: .systemMedium) {
    MultiZoneCompareWidget()
} timeline: {
    MultiZoneCompareEntry(
        date: Date(), rangeDays: 7,
        zones: [
            ZoneCompareRow(zoneId: "1", zoneName: "example.com", status: "active", requests: 120_000, bandwidth: 5_000_000_000, visitors: 18_000),
            ZoneCompareRow(zoneId: "2", zoneName: "blog.example.com", status: "active", requests: 45_000, bandwidth: 2_100_000_000, visitors: 8_500),
            ZoneCompareRow(zoneId: "3", zoneName: "api.example.com", status: "pending", requests: 310_000, bandwidth: 1_200_000_000, visitors: 2_100),
        ],
        lastUpdated: Date(), state: .configured
    )
}

#Preview("Compare Large", as: .systemLarge) {
    MultiZoneCompareWidget()
} timeline: {
    MultiZoneCompareEntry(
        date: Date(), rangeDays: 7,
        zones: [
            ZoneCompareRow(zoneId: "1", zoneName: "example.com", status: "active", requests: 120_000, bandwidth: 5_000_000_000, visitors: 18_000),
            ZoneCompareRow(zoneId: "2", zoneName: "blog.example.com", status: "active", requests: 45_000, bandwidth: 2_100_000_000, visitors: 8_500),
            ZoneCompareRow(zoneId: "3", zoneName: "api.example.com", status: "pending", requests: 310_000, bandwidth: 1_200_000_000, visitors: 2_100),
            ZoneCompareRow(zoneId: "4", zoneName: "shop.example.com", status: "active", requests: 78_000, bandwidth: 3_400_000_000, visitors: 12_000),
        ],
        lastUpdated: Date(), state: .configured
    )
}
