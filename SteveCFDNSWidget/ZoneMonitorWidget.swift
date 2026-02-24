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
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        return Timeline(entries: [entry], policy: .after(next))
    }

    private func entryFromStore(configuration: SelectZoneIntent) -> ZoneMonitorEntry {
        guard WidgetSharedStore.isPro else {
            return ZoneMonitorEntry(
                date: Date(), zoneName: "Pro", zoneStatus: WidgetL10n.statusNeedsPro,
                requests: 0, bandwidth: 0, visitors: 0,
                lastUpdated: nil, state: .proRequired
            )
        }

        guard let zone = resolveZone(configuration: configuration) else {
            return ZoneMonitorEntry(
                date: Date(), zoneName: WidgetL10n.statusNotConfigured, zoneStatus: WidgetL10n.statusZoneNotSelected,
                requests: 0, bandwidth: 0, visitors: 0,
                lastUpdated: nil, state: .notConfigured
            )
        }

        WidgetSharedStore.touchConfiguredZone(zoneId: zone.id)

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
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(isAccented ? Color.primary : Color.green)
                    .textCase(.uppercase)

                Spacer(minLength: 0)

                if let lastUpdated = entry.lastUpdated {
                    Text(lastUpdated, style: .time)
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            // Zone name
            Text(entry.zoneName)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            // Status badge
            HStack(spacing: 4) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 6, height: 6)
                    .widgetAccentable()
                Text(entry.zoneStatus.capitalized)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(statusColor)
                    .lineLimit(1)
            }
            .padding(.top, 2)

            Spacer()

            // Stats row
            HStack(spacing: 0) {
                monitorStat(
                    value: widgetFormattedCompact(entry.requests),
                    label: WidgetL10n.labelReq
                )
                .frame(maxWidth: .infinity)

                monitorStat(
                    value: widgetFormattedCompact(entry.visitors),
                    label: WidgetL10n.labelUV
                )
                .frame(maxWidth: .infinity)

                monitorStat(
                    value: widgetFormattedBandwidthCompact(entry.bandwidth),
                    label: WidgetL10n.labelBW
                )
                .frame(maxWidth: .infinity)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .adaptiveWidgetContainerBackground()
    }

    // MARK: - Components

    private var pulseIndicator: some View {
        ZStack {
            Circle()
                .fill(isAccented ? Color.primary.opacity(0.3) : Color.green.opacity(0.3))
                .frame(width: 12, height: 12)
            Circle()
                .fill(isAccented ? Color.primary : Color.green)
                .frame(width: 6, height: 6)
        }
        .widgetAccentable()
    }

    private var statusColor: Color {
        if isAccented { return .primary }
        guard entry.state == .configured else { return .secondary }
        switch entry.zoneStatus.lowercased() {
        case "active": return .green
        case "pending", "initializing": return .orange
        case "moved": return .blue
        case "deleted", "deactivated": return .red
        default: return .secondary
        }
    }

    private func monitorStat(value: String, label: String) -> some View {
        VStack(alignment: .center, spacing: 1) {
            Text(value)
                .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.system(size: 8, weight: .medium))
                .foregroundStyle(.secondary)
        }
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
