import AppIntents
import SwiftUI
import WidgetKit

enum ZoneStatusEntryState {
    case configured
    case notConfigured
    case zoneUnavailable
}

struct ZoneStatusEntry: TimelineEntry {
    let date: Date
    let zoneName: String
    let status: String
    let requests: Double
    let points: [Double]
    let lastUpdated: Date?
    let isStale: Bool
    let state: ZoneStatusEntryState
}

struct ZoneStatusProvider: AppIntentTimelineProvider {
    typealias Intent = SelectZoneIntent

    func placeholder(in context: Context) -> ZoneStatusEntry {
        ZoneStatusEntry(
            date: Date(),
            zoneName: "example.com",
            status: "active",
            requests: 12345,
            points: [300, 500, 400, 800, 900, 1100],
            lastUpdated: Date(),
            isStale: false,
            state: .configured
        )
    }

    func snapshot(for configuration: SelectZoneIntent, in context: Context) async -> ZoneStatusEntry {
        entryFromStore(configuration: configuration)
    }

    func timeline(for configuration: SelectZoneIntent, in context: Context) async -> Timeline<ZoneStatusEntry> {
        let entry = entryFromStore(configuration: configuration)
        let next = Calendar.current.date(byAdding: .hour, value: 6, to: Date()) ?? Date().addingTimeInterval(6 * 3600)
        return Timeline(entries: [entry], policy: .after(next))
    }

    private func entryFromStore(configuration: SelectZoneIntent) -> ZoneStatusEntry {
        let rangeDays = configuration.timeRange.rawValue

        guard let selectedZone = resolveZone(configuration: configuration) else {
            return ZoneStatusEntry(
                date: Date(),
                zoneName: WidgetL10n.statusNotConfigured,
                status: WidgetL10n.statusZoneNotSelected,
                requests: 0,
                points: [],
                lastUpdated: nil,
                isStale: false,
                state: .notConfigured
            )
        }

        WidgetSharedStore.touchConfiguredZone(zoneId: selectedZone.id, rangeDays: rangeDays)

        let statusSnapshot = WidgetSharedStore.loadZoneStatus(zoneId: selectedZone.id)
        let trafficSnapshot = WidgetSharedStore.loadTrafficSnapshot(
            zoneId: selectedZone.id,
            rangeDays: configuration.timeRange.rawValue
        )

        guard let status = statusSnapshot else {
            return ZoneStatusEntry(
                date: Date(),
                zoneName: selectedZone.name,
                status: WidgetL10n.statusNoZoneStatus,
                requests: trafficSnapshot?.requests24h ?? 0,
                points: trafficSnapshot?.points ?? [],
                lastUpdated: nil,
                isStale: false,
                state: .zoneUnavailable
            )
        }

        let isStale = Date().timeIntervalSince(status.updatedAt) > 6 * 60 * 60
        return ZoneStatusEntry(
            date: Date(),
            zoneName: status.name,
            status: status.status,
            requests: trafficSnapshot?.requests24h ?? 0,
            points: trafficSnapshot?.points ?? [],
            lastUpdated: status.updatedAt,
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
            WidgetSharedStore.loadZoneStatus(zoneId: item.zoneId) != nil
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

// MARK: - Small Widget View

struct ZoneStatusWidgetView: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: ZoneStatusEntry

    private var isAccented: Bool { renderingMode.isNonFullColor }
    private var accentColor: Color { isAccented ? .primary : .accentColor }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            WidgetHeader(title: entry.zoneName, systemImage: "globe")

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

            Text(WidgetL10n.labelRequests)
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()

            // Sparkline
            if !entry.points.isEmpty {
                WidgetAreaChart(points: entry.points, isAccented: isAccented, lineWidth: 1.5)
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
            }

            Spacer()

            // Footer: status + time
            HStack(spacing: 4) {
                WidgetStatusDot(status: entry.state == .configured ? entry.status : "", isAccented: isAccented)

                Text(formattedStatus)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(statusColor)
                    .lineLimit(1)

                Spacer(minLength: 0)

                WidgetTimestamp(
                    date: entry.lastUpdated,
                    fallback: WidgetStatusHint.text(for: entry.state),
                    isStale: entry.isStale
                )
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .adaptiveWidgetContainerBackground()
    }

    // MARK: - Computed

    private var statusColor: Color {
        guard entry.state == .configured else { return isAccented ? .primary : .secondary }
        return WidgetStatusPalette.color(for: entry.status, isAccented: isAccented)
    }

    private var formattedStatus: String {
        if entry.state == .configured {
            return entry.status.capitalized
        }
        return entry.status
    }

    private var formattedRequests: String {
        widgetFormattedCompact(entry.requests, isConfigured: entry.state == .configured)
    }

}

struct ZoneStatusWidget: Widget {
    let kind = "ZoneStatusWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: SelectZoneIntent.self, provider: ZoneStatusProvider()) { entry in
            ZoneStatusWidgetView(entry: entry)
        }
        .configurationDisplayName(WidgetL10n.zoneStatusTitle)
        .description(WidgetL10n.zoneStatusDescription)
        .supportedFamilies([.systemSmall])
    }
}
#Preview(as: .systemSmall) {
    ZoneStatusWidget()
} timeline: {
    ZoneStatusEntry(
        date: Date(),
        zoneName: "example.com",
        status: "active",
        requests: 128_400,
        points: [120, 240, 180, 360, 420, 390],
        lastUpdated: Date().addingTimeInterval(-300),
        isStale: false,
        state: .configured
    )
}

