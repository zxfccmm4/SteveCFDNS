import AppIntents
import SwiftUI
import WidgetKit

enum TrafficOverviewEntryState {
    case configured
    case notConfigured
    case noData
    case proRequired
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
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        return Timeline(entries: [entry], policy: .after(next))
    }

    private func entryFromStore(configuration: SelectZoneIntent) -> TrafficOverviewEntry {
        let rangeDays = configuration.timeRange.rawValue

        guard WidgetSharedStore.isPro else {
            return TrafficOverviewEntry(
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
                state: .proRequired
            )
        }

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

        WidgetSharedStore.touchConfiguredZone(zoneId: zone.id)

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

    private var isAccented: Bool { renderingMode == .accented }
    private var accentBlue: Color { isAccented ? Color.primary : Color.blue }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(accentBlue)
                    .widgetAccentable()

                Text(entry.zoneName)
                    .font(.caption.weight(.medium))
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

            Spacer(minLength: 4)

            HStack(alignment: .lastTextBaseline, spacing: 4) {
                Text(formattedRequests)
                    .font(.title.weight(.bold).monospacedDigit())
                    .foregroundStyle(accentBlue)
                    .widgetAccentable()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text(WidgetL10n.labelRequests)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 2)

            WidgetAreaChart(points: entry.points, isAccented: isAccented)
                .frame(maxWidth: .infinity)
                .frame(height: 44)

            Spacer(minLength: 6)

            HStack(spacing: 0) {
                metricCell(
                    label: WidgetL10n.labelPV,
                    value: formattedCompact(entry.pageViews24h),
                    icon: "eye"
                )

                Spacer(minLength: 0)

                metricCell(
                    label: WidgetL10n.labelUV,
                    value: formattedCompact(entry.visitors24h),
                    icon: "person"
                )

                Spacer(minLength: 0)

                metricCell(
                    label: WidgetL10n.labelBW,
                    value: formattedBandwidth(entry.bandwidth24h),
                    icon: "arrow.up.arrow.down"
                )

                Spacer(minLength: 0)

                VStack(alignment: .trailing, spacing: 1) {
                    if let lastUpdated = entry.lastUpdated {
                        Text(lastUpdated, style: .time)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    } else {
                        Text(statusHint)
                            .font(.caption2)
                            .foregroundStyle(entry.isStale ? Color.orange : Color.secondary)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .adaptiveWidgetContainerBackground()
    }

    private func metricCell(label: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.system(size: 8))
                    .foregroundStyle(.secondary)
                Text(label)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(.primary)
        }
    }

    private var rangeBadge: String {
        "\(entry.rangeDays)D"
    }

    private var formattedRequests: String {
        guard entry.state == .configured else { return "--" }
        return formattedCompact(entry.requests24h)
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
        case .notConfigured: return WidgetL10n.statusPleaseConfigureZone
        case .noData: return WidgetL10n.statusNoData
        case .configured: return WidgetL10n.statusSynced
        case .proRequired: return WidgetL10n.statusProRequired
        }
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
