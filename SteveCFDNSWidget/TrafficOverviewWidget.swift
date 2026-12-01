import AppIntents
import SwiftUI
import WidgetKit

enum TrafficOverviewEntryState {
    case configured
    case notConfigured
    case noData
}

struct TrafficOverviewEntry: TimelineEntry {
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
    let state: TrafficOverviewEntryState
}

struct TrafficOverviewProvider: AppIntentTimelineProvider {
    typealias Intent = SelectZoneIntent

    func placeholder(in context: Context) -> TrafficOverviewEntry {
        TrafficOverviewEntry(
            date: Date(),
            zoneName: "example.com",
            rangeDays: 7,
            requests24h: 12345,
            pageViews24h: 8200,
            visitors24h: 3100,
            bandwidth24h: 5_400_000_000,
            points: [300, 500, 400, 800, 900, 1100],
            lastUpdated: Date(),
            isStale: false,
            state: .configured
        )
    }

    func snapshot(for configuration: SelectZoneIntent, in context: Context) async -> TrafficOverviewEntry {
        entryFromStore(configuration: configuration)
    }

    func timeline(for configuration: SelectZoneIntent, in context: Context) async -> Timeline<TrafficOverviewEntry> {
        let entry = entryFromStore(configuration: configuration)
        let next = Calendar.current.date(byAdding: .hour, value: 6, to: Date()) ?? Date().addingTimeInterval(6 * 3600)
        return Timeline(entries: [entry], policy: .after(next))
    }

    private func entryFromStore(configuration: SelectZoneIntent) -> TrafficOverviewEntry {
        let rangeDays = configuration.timeRange.rawValue

        let selectedZone = resolveZone(configuration: configuration)
        guard let zone = selectedZone else {
            return TrafficOverviewEntry(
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
                state: .notConfigured
            )
        }

        WidgetSharedStore.touchConfiguredZone(zoneId: zone.id, rangeDays: rangeDays)

        guard let snapshot = WidgetSharedStore.loadTrafficSnapshot(zoneId: zone.id, rangeDays: rangeDays) else {
            return TrafficOverviewEntry(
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
                state: .noData
            )
        }

        let isStale = Date().timeIntervalSince(snapshot.updatedAt) > 6 * 60 * 60
        return TrafficOverviewEntry(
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
            state: .configured
        )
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

// MARK: - Medium Widget View (Apple Stocks Style)

struct TrafficOverviewWidgetView: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: TrafficOverviewEntry

    private var isAccented: Bool { renderingMode.isNonFullColor }
    private var accentColor: Color { isAccented ? .primary : .accentColor }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 6) {
                WidgetHeader(
                    title: entry.zoneName,
                    systemImage: "chart.line.uptrend.xyaxis",
                    iconColor: accentColor,
                    titleColor: .primary,
                    iconFont: .caption.weight(.semibold)
                )

                Spacer(minLength: 4)

                WidgetTimestamp(
                    date: entry.lastUpdated,
                    fallback: WidgetStatusHint.text(for: entry.state),
                    isStale: entry.isStale
                )

                WidgetRangeBadge(days: entry.rangeDays)
            }

            Spacer(minLength: 4)

            HStack(alignment: .lastTextBaseline, spacing: 4) {
                Text(formattedRequests)
                    .font(.title.weight(.bold).monospacedDigit())
                    .fontDesign(.rounded)
                    .foregroundStyle(accentColor)
                    .widgetAccentable()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text(WidgetL10n.labelRequests)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 2)

            WidgetAreaChart(points: entry.points, isAccented: isAccented)
                .frame(maxWidth: .infinity)
                .frame(height: 44)

            Spacer(minLength: 6)

            WidgetMetricRow(
                metrics: [
                    WidgetCompactMetric(
                        value: widgetFormattedCompact(entry.pageViews24h, isConfigured: entry.state == .configured),
                        label: WidgetL10n.labelPV,
                        icon: "eye",
                        alignment: .leading,
                        valueFont: .caption.weight(.semibold).monospacedDigit(),
                        labelFont: .caption2.weight(.medium),
                        valueFirst: false
                    ),
                    WidgetCompactMetric(
                        value: widgetFormattedCompact(entry.visitors24h, isConfigured: entry.state == .configured),
                        label: WidgetL10n.labelUV,
                        icon: "person",
                        alignment: .leading,
                        valueFont: .caption.weight(.semibold).monospacedDigit(),
                        labelFont: .caption2.weight(.medium),
                        valueFirst: false
                    ),
                    WidgetCompactMetric(
                        value: widgetFormattedBandwidth(entry.bandwidth24h, isConfigured: entry.state == .configured),
                        label: WidgetL10n.labelBW,
                        icon: "arrow.up.arrow.down",
                        alignment: .leading,
                        valueFont: .caption.weight(.semibold).monospacedDigit(),
                        labelFont: .caption2.weight(.medium),
                        valueFirst: false
                    ),
                ],
                spacing: 8
            )
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .adaptiveWidgetContainerBackground()
    }

    private var formattedRequests: String {
        widgetFormattedCompact(entry.requests24h, isConfigured: entry.state == .configured)
    }
}

struct TrafficOverviewWidget: Widget {
    let kind = "TrafficOverviewWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: SelectZoneIntent.self, provider: TrafficOverviewProvider()) { entry in
            TrafficOverviewWidgetView(entry: entry)
        }
        .configurationDisplayName(WidgetL10n.trafficOverviewTitle)
        .description(WidgetL10n.trafficOverviewDescription)
        .supportedFamilies([.systemMedium])
    }
}
