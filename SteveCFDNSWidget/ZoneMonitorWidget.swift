import AppIntents
import SwiftUI
import WidgetKit

struct ZoneMonitorEntry: TimelineEntry {
    let date: Date
    let zoneName: String
    let zoneStatus: String
    let requests: Double
    let bandwidth: Double
    let visitors: Double
    let lastUpdated: Date?
    let state: ZoneStatusEntryState
}

struct ZoneMonitorProvider: AppIntentTimelineProvider {
    typealias Intent = SelectZoneIntent

    func placeholder(in context: Context) -> ZoneMonitorEntry {
        ZoneMonitorEntry(
            date: Date(), zoneName: "example.com", zoneStatus: "active",
            requests: 85_000, bandwidth: 8_500_000_000, visitors: 12_000,
            lastUpdated: Date(), state: .configured
        )
    }

    func snapshot(for configuration: SelectZoneIntent, in context: Context) async -> ZoneMonitorEntry {
        entryFromStore(configuration: configuration)
    }

    func timeline(for configuration: SelectZoneIntent, in context: Context) async -> Timeline<ZoneMonitorEntry> {
        let entry = entryFromStore(configuration: configuration)
        let next = Calendar.current.date(byAdding: .hour, value: 6, to: Date()) ?? Date().addingTimeInterval(6 * 3600)
        return Timeline(entries: [entry], policy: .after(next))
    }

    private func entryFromStore(configuration: SelectZoneIntent) -> ZoneMonitorEntry {
        let rangeDays = configuration.timeRange.rawValue

        guard let zone = resolveZone(configuration: configuration) else {
            return ZoneMonitorEntry(
                date: Date(), zoneName: WidgetL10n.statusNotConfigured, zoneStatus: WidgetL10n.statusZoneNotSelected,
                requests: 0, bandwidth: 0, visitors: 0,
                lastUpdated: nil, state: .notConfigured
            )
        }

        WidgetSharedStore.touchConfiguredZone(zoneId: zone.id, rangeDays: rangeDays)

        let statusSnapshot = WidgetSharedStore.loadZoneStatus(zoneId: zone.id)
        let traffic = WidgetSharedStore.loadTrafficSnapshot(zoneId: zone.id, rangeDays: configuration.timeRange.rawValue)

        let status = statusSnapshot?.status ?? "unknown"

        return ZoneMonitorEntry(
            date: Date(),
            zoneName: zone.name,
            zoneStatus: status,
            requests: traffic?.requests24h ?? 0,
            bandwidth: traffic?.bandwidth24h ?? 0,
            visitors: traffic?.visitors24h ?? 0,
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

struct ZoneMonitorWidgetView: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: ZoneMonitorEntry

    private var isAccented: Bool { renderingMode == .accented }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header with pulse
            HStack(spacing: 6) {
                pulseIndicator
                Text(WidgetL10n.zoneMonitorLive)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(isAccented ? Color.primary : Color.accentColor)
                    .textCase(.uppercase)

                Spacer(minLength: 0)

                WidgetTimestamp(
                    date: entry.lastUpdated,
                    fallback: "",
                    hidesWhenMissing: true
                )
            }

            Spacer()

            // Zone name
            Text(entry.zoneName)
                .font(.headline)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            // Status badge
            HStack(spacing: 4) {
                WidgetStatusDot(
                    status: entry.state == .configured ? entry.zoneStatus : "",
                    isAccented: isAccented
                )
                Text(entry.zoneStatus.capitalized)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(statusColor)
                    .lineLimit(1)
            }
            .padding(.top, 2)

            Spacer()

            // Stats row
            WidgetMetricRow(metrics: [
                WidgetCompactMetric(
                    value: widgetFormattedCompact(entry.requests, isConfigured: entry.state == .configured),
                    label: WidgetL10n.labelReq
                ),
                WidgetCompactMetric(
                    value: widgetFormattedCompact(entry.visitors, isConfigured: entry.state == .configured),
                    label: WidgetL10n.labelUV
                ),
                WidgetCompactMetric(
                    value: widgetFormattedBandwidthCompact(entry.bandwidth, isConfigured: entry.state == .configured),
                    label: WidgetL10n.labelBW
                ),
            ])
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .adaptiveWidgetContainerBackground()
    }

    // MARK: - Components

    private var pulseIndicator: some View {
        ZStack {
            Circle()
                .fill(statusColor.opacity(0.3))
                .frame(width: 12, height: 12)
            Circle()
                .fill(statusColor)
                .frame(width: 6, height: 6)
        }
        .widgetAccentable()
    }

    private var statusColor: Color {
        guard entry.state == .configured else { return isAccented ? .primary : .secondary }
        return WidgetStatusPalette.color(for: entry.zoneStatus, isAccented: isAccented)
    }

}

struct ZoneMonitorWidget: Widget {
    let kind = "ZoneMonitorWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: SelectZoneIntent.self, provider: ZoneMonitorProvider()) { entry in
            ZoneMonitorWidgetView(entry: entry)
        }
        .configurationDisplayName(WidgetL10n.zoneMonitorTitle)
        .description(WidgetL10n.zoneMonitorDescription)
        .supportedFamilies([.systemSmall])
    }
}

#Preview("Monitor Small", as: .systemSmall) {
    ZoneMonitorWidget()
} timeline: {
    ZoneMonitorEntry(
        date: Date(), zoneName: "example.com", zoneStatus: "active",
        requests: 85_000, bandwidth: 8_500_000_000, visitors: 12_000,
        lastUpdated: Date().addingTimeInterval(-120), state: .configured
    )
}
