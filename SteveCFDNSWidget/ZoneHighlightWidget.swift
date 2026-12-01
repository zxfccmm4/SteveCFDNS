import AppIntents
import SwiftUI
import WidgetKit

struct ZoneHighlightEntry: TimelineEntry {
    let date: Date
    let zoneName: String
    let rangeDays: Int
    let requests: Double
    let pageViews: Double
    let bandwidth: Double
    let visitors: Double
    let points: [Double]
    let zoneStatus: String
    let lastUpdated: Date?
    let state: ZoneStatusEntryState
}

struct ZoneHighlightProvider: AppIntentTimelineProvider {
    typealias Intent = SelectZoneIntent

    func placeholder(in context: Context) -> ZoneHighlightEntry {
        ZoneHighlightEntry(
            date: Date(), zoneName: "example.com", rangeDays: 7,
            requests: 128_400, pageViews: 56_000,
            bandwidth: 8_500_000_000, visitors: 12_000,
            points: [120, 240, 180, 360, 420, 390, 510],
            zoneStatus: "active", lastUpdated: Date(), state: .configured
        )
    }

    func snapshot(for configuration: SelectZoneIntent, in context: Context) async -> ZoneHighlightEntry {
        entryFromStore(configuration: configuration)
    }

    func timeline(for configuration: SelectZoneIntent, in context: Context) async -> Timeline<ZoneHighlightEntry> {
        let entry = entryFromStore(configuration: configuration)
        let next = Calendar.current.date(byAdding: .hour, value: 6, to: Date()) ?? Date().addingTimeInterval(6 * 3600)
        return Timeline(entries: [entry], policy: .after(next))
    }

    private func entryFromStore(configuration: SelectZoneIntent) -> ZoneHighlightEntry {
        let rangeDays = configuration.timeRange.rawValue

        guard let zone = resolveZone(configuration: configuration) else {
            return ZoneHighlightEntry(
                date: Date(), zoneName: WidgetL10n.statusNotConfigured, rangeDays: rangeDays,
                requests: 0, pageViews: 0, bandwidth: 0, visitors: 0, points: [],
                zoneStatus: WidgetL10n.statusZoneNotSelected,
                lastUpdated: nil, state: .notConfigured
            )
        }

        WidgetSharedStore.touchConfiguredZone(zoneId: zone.id, rangeDays: rangeDays)

        let statusSnapshot = WidgetSharedStore.loadZoneStatus(zoneId: zone.id)
        let traffic = WidgetSharedStore.loadTrafficSnapshot(zoneId: zone.id, rangeDays: rangeDays)

        return ZoneHighlightEntry(
            date: Date(),
            zoneName: zone.name,
            rangeDays: rangeDays,
            requests: traffic?.requests24h ?? 0,
            pageViews: traffic?.pageViews24h ?? 0,
            bandwidth: traffic?.bandwidth24h ?? 0,
            visitors: traffic?.visitors24h ?? 0,
            points: traffic?.points ?? [],
            zoneStatus: statusSnapshot?.status ?? "unknown",
            lastUpdated: statusSnapshot?.updatedAt ?? traffic?.updatedAt,
            state: statusSnapshot != nil ? .configured : .zoneUnavailable
        )
    }

    private func resolveZone(configuration: SelectZoneIntent) -> WidgetZoneEntity? {
        if let zone = configuration.zone { return zone }
        let catalog = WidgetSharedStore.loadZoneCatalog()
        if let match = catalog.first(where: {
            WidgetSharedStore.loadZoneStatus(zoneId: $0.zoneId) != nil
        }) {
            return WidgetZoneEntity(id: match.zoneId, name: match.zoneName, accountLabel: match.accountLabel)
        }
        return catalog.first.map { WidgetZoneEntity(id: $0.zoneId, name: $0.zoneName, accountLabel: $0.accountLabel) }
    }
}


// MARK: - View

struct ZoneHighlightWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: ZoneHighlightEntry

    private var isAccented: Bool { renderingMode == .accented }

    var body: some View {
        Group {
            switch family {
            case .systemSmall: smallView
            case .systemMedium: mediumView
            case .systemLarge: largeView
            default: smallView
            }
        }
        .adaptiveWidgetContainerBackground()
    }

    // MARK: - Small

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            WidgetStatusHeader(
                title: entry.zoneName,
                status: entry.state == .configured ? entry.zoneStatus : "",
                isAccented: isAccented
            )

            Spacer()

            // Hero
            Text(formattedRequests)
                .font(.largeTitle.weight(.bold).monospacedDigit())
                .fontDesign(.rounded)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)

            Text(WidgetL10n.labelRequests)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)

            Spacer()

            WidgetMetricRow(metrics: [
                WidgetCompactMetric(
                    value: widgetFormattedCompact(entry.visitors),
                    label: WidgetL10n.labelUV,
                    alignment: .leading
                ),
                WidgetCompactMetric(
                    value: widgetFormattedBandwidth(entry.bandwidth),
                    label: WidgetL10n.labelBW,
                    alignment: .trailing
                ),
            ])
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    // MARK: - Medium

    private var mediumView: some View {
        HStack(spacing: 0) {
            // Left column
            VStack(alignment: .leading, spacing: 0) {
                // Header
                WidgetStatusHeader(
                    title: entry.zoneName,
                    status: entry.state == .configured ? entry.zoneStatus : "",
                    isAccented: isAccented
                )

                Spacer(minLength: 4)

                // Hero
                Text(formattedRequests)
                    .font(.title.weight(.bold).monospacedDigit())
                    .fontDesign(.rounded)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)

                Text(WidgetL10n.labelRequests)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)

                Spacer(minLength: 4)

                WidgetMetricRow(
                    metrics: [
                        WidgetCompactMetric(
                            value: widgetFormattedCompact(entry.pageViews),
                            label: WidgetL10n.labelPV,
                            alignment: .leading
                        ),
                        WidgetCompactMetric(
                            value: widgetFormattedCompact(entry.visitors),
                            label: WidgetL10n.labelUV,
                            alignment: .leading
                        ),
                        WidgetCompactMetric(
                            value: widgetFormattedBandwidth(entry.bandwidth),
                            label: WidgetL10n.labelBW,
                            alignment: .leading
                        ),
                    ],
                    spacing: 10
                )

                Spacer(minLength: 4)

                HStack(spacing: 4) {
                    WidgetStatusBadge(
                        status: entry.state == .configured ? entry.zoneStatus : "",
                        isAccented: isAccented
                    )
                    Spacer(minLength: 0)
                    WidgetTimestamp(
                        date: entry.lastUpdated,
                        fallback: WidgetStatusHint.text(for: entry.state),
                        hidesWhenMissing: true
                    )
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Right column: sparkline
            if !entry.points.isEmpty {
                WidgetAreaChart(points: entry.points, isAccented: true, lineWidth: 1.5)
                    .frame(width: 120)
                    .padding(.vertical, 8)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Large

    private var largeView: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack(spacing: 4) {
                WidgetHeader(
                    title: entry.zoneName,
                    systemImage: "shield.checkered",
                    iconColor: .primary,
                    titleColor: .primary,
                    titleFont: .subheadline.weight(.bold)
                )

                Spacer(minLength: 4)

                WidgetRangeBadge(days: entry.rangeDays)

                WidgetStatusBadge(
                    status: entry.state == .configured ? entry.zoneStatus : "",
                    isAccented: isAccented
                )
            }

            Spacer(minLength: 8)

            // Hero row
            HStack(alignment: .lastTextBaseline, spacing: 6) {
                Text(formattedRequests)
                    .font(.system(size: 44, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)

                Text(WidgetL10n.labelRequests)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            // Sparkline
            if !entry.points.isEmpty {
                WidgetAreaChart(points: entry.points, isAccented: true, lineWidth: 2)
                    .frame(maxWidth: .infinity)
                    .frame(height: 80)
            }

            Spacer(minLength: 10)

            // 4 metric cards
            HStack(spacing: 10) {
                WidgetMetricCard(
                    icon: "arrow.up.right",
                    value: widgetFormattedCompact(entry.requests),
                    label: WidgetL10n.labelRequests2,
                    tint: isAccented ? .primary : .accentColor
                )
                WidgetMetricCard(
                    icon: "eye",
                    value: widgetFormattedCompact(entry.pageViews),
                    label: WidgetL10n.labelPageViews,
                    tint: isAccented ? .primary : .accentColor
                )
                WidgetMetricCard(
                    icon: "person",
                    value: widgetFormattedCompact(entry.visitors),
                    label: WidgetL10n.labelVisitors,
                    tint: isAccented ? .primary : .accentColor
                )
                WidgetMetricCard(
                    icon: "arrow.up.arrow.down",
                    value: widgetFormattedBandwidth(entry.bandwidth),
                    label: WidgetL10n.labelBandwidth2,
                    tint: isAccented ? .primary : .accentColor
                )
            }

            Spacer(minLength: 8)

            // Footer
            HStack {
                Text(WidgetL10n.brandCloudflare)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
                Spacer()
                WidgetTimestamp(
                    date: entry.lastUpdated,
                    fallback: WidgetStatusHint.text(for: entry.state),
                    hidesWhenMissing: true
                )
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }


    // MARK: - Computed

    private var formattedRequests: String {
        widgetFormattedCompact(entry.requests, isConfigured: entry.state == .configured || entry.state == .zoneUnavailable)
    }

}

struct ZoneHighlightWidget: Widget {
    let kind = "ZoneHighlightWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: SelectZoneIntent.self, provider: ZoneHighlightProvider()) { entry in
            ZoneHighlightWidgetView(entry: entry)
        }
        .configurationDisplayName(WidgetL10n.zoneHighlightTitle)
        .description(WidgetL10n.zoneHighlightDescription)
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - Previews

#Preview("Highlight Small", as: .systemSmall) {
    ZoneHighlightWidget()
} timeline: {
    ZoneHighlightEntry(
        date: Date(), zoneName: "example.com", rangeDays: 7,
        requests: 128_400, pageViews: 56_000,
        bandwidth: 8_500_000_000, visitors: 12_000,
        points: [120, 240, 180, 360, 420, 390],
        zoneStatus: "active", lastUpdated: Date().addingTimeInterval(-180),
        state: .configured
    )
}

#Preview("Highlight Medium", as: .systemMedium) {
    ZoneHighlightWidget()
} timeline: {
    ZoneHighlightEntry(
        date: Date(), zoneName: "example.com", rangeDays: 7,
        requests: 128_400, pageViews: 56_000,
        bandwidth: 8_500_000_000, visitors: 12_000,
        points: [120, 240, 180, 360, 420, 390, 510, 480, 600],
        zoneStatus: "active", lastUpdated: Date().addingTimeInterval(-180),
        state: .configured
    )
}

#Preview("Highlight Large", as: .systemLarge) {
    ZoneHighlightWidget()
} timeline: {
    ZoneHighlightEntry(
        date: Date(), zoneName: "example.com", rangeDays: 7,
        requests: 128_400, pageViews: 56_000,
        bandwidth: 8_500_000_000, visitors: 12_000,
        points: [120, 240, 180, 360, 420, 390, 510, 480, 600, 720, 680, 750],
        zoneStatus: "active", lastUpdated: Date().addingTimeInterval(-180),
        state: .configured
    )
}
