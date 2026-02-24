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
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        return Timeline(entries: [entry], policy: .after(next))
    }

    private func entryFromStore(configuration: SelectZoneIntent) -> MultiZoneCompareEntry {
        let rangeDays = configuration.timeRange.rawValue

        guard WidgetSharedStore.isPro else {
            return MultiZoneCompareEntry(
                date: Date(), rangeDays: rangeDays,
                zones: [], lastUpdated: nil, state: .proRequired
            )
        }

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

    private var isAccented: Bool { renderingMode == .accented }
    private var accentColor: Color { isAccented ? .primary : .blue }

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
                HStack(spacing: 8) {
                    ForEach(Array(entry.zones.prefix(3).enumerated()), id: \.element.zoneId) { index, zone in
                        zoneCard(zone: zone, rank: index + 1)
                    }
                }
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
                VStack(spacing: 6) {
                    ForEach(Array(entry.zones.prefix(6).enumerated()), id: \.element.zoneId) { index, zone in
                        largeZoneRow(zone: zone, rank: index + 1)
                    }
                }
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
            Image(systemName: "square.stack.3d.up")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(accentColor)
                .widgetAccentable()
            Text(WidgetL10n.multiZoneTitle)
                .font(.caption.weight(.medium))
                .foregroundStyle(.primary)
            Spacer(minLength: 4)
            Text("\(entry.rangeDays)D")
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.secondary.opacity(0.15)))
        }
    }

    private var footerView: some View {
        HStack {
            Text("\(entry.zones.count) zones")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Spacer()
            if let lastUpdated = entry.lastUpdated {
                Text(lastUpdated, style: .time)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                Text(statusHint)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var emptyView: some View {
        VStack(spacing: 4) {
            Image(systemName: "globe")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text(statusHint)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func zoneCard(zone: ZoneCompareRow, rank: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 3) {
                Circle()
                    .fill(zoneStatusColor(zone.status))
                    .frame(width: 5, height: 5)
                    .widgetAccentable()
                Text(zone.zoneName)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Text(widgetFormattedCompact(zone.requests))
                .font(.caption.weight(.bold).monospacedDigit())
                .foregroundStyle(accentColor)
                .widgetAccentable()

            Text(WidgetL10n.labelReq)
                .font(.system(size: 8))
                .foregroundStyle(.secondary)

            Text(widgetFormattedBandwidth(zone.bandwidth))
                .font(.system(size: 9, weight: .medium).monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.secondary.opacity(0.08))
        )
    }

    private func largeZoneRow(zone: ZoneCompareRow, rank: Int) -> some View {
        HStack(spacing: 0) {
            // Rank + status dot + name
            HStack(spacing: 5) {
                Text("\(rank)")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .frame(width: 14, alignment: .trailing)

                Circle()
                    .fill(zoneStatusColor(zone.status))
                    .frame(width: 6, height: 6)
                    .widgetAccentable()

                Text(zone.zoneName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 8)

            // Metrics: req / uv / bw
            HStack(spacing: 12) {
                metricColumn(value: widgetFormattedCompact(zone.requests), label: WidgetL10n.labelReq, color: accentColor)
                metricColumn(value: widgetFormattedCompact(zone.visitors), label: WidgetL10n.labelUV, color: .primary)
                metricColumn(value: widgetFormattedBandwidth(zone.bandwidth), label: WidgetL10n.labelBW, color: .primary)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.secondary.opacity(0.08))
        )
    }

    private func metricColumn(value: String, label: String, color: Color) -> some View {
        VStack(alignment: .trailing, spacing: 0) {
            Text(value)
                .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(color)
                .widgetAccentable()
            Text(label)
                .font(.system(size: 8))
                .foregroundStyle(.secondary)
        }
    }

    private func zoneStatusColor(_ status: String) -> Color {
        if isAccented { return .primary }
        switch status.lowercased() {
        case "active": return .green
        case "pending", "initializing": return .orange
        case "moved": return .blue
        case "deleted", "deactivated": return .red
        default: return .secondary
        }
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
