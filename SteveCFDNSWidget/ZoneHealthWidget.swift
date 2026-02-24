import AppIntents
import SwiftUI
import WidgetKit

struct ZoneHealthEntry: TimelineEntry {
    let date: Date
    let zoneName: String
    let rangeDays: Int
    let requests: Double
    let visitors: Double
    let bandwidth: Double
    let requestsGoal: Double
    let visitorsGoal: Double
    let bandwidthGoal: Double
    let lastUpdated: Date?
    let state: TrafficOverviewEntryState
}

struct ZoneHealthProvider: AppIntentTimelineProvider {
    typealias Intent = SelectZoneIntent

    func placeholder(in context: Context) -> ZoneHealthEntry {
        ZoneHealthEntry(
            date: Date(),
            zoneName: "example.com",
            rangeDays: 7,
            requests: 85_000, visitors: 12_000, bandwidth: 8_500_000_000,
            requestsGoal: 100_000, visitorsGoal: 20_000, bandwidthGoal: 10_000_000_000,
            lastUpdated: Date(),
            state: .configured
        )
    }

    func snapshot(for configuration: SelectZoneIntent, in context: Context) async -> ZoneHealthEntry {
        entryFromStore(configuration: configuration)
    }

    func timeline(for configuration: SelectZoneIntent, in context: Context) async -> Timeline<ZoneHealthEntry> {
        let entry = entryFromStore(configuration: configuration)
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        return Timeline(entries: [entry], policy: .after(next))
    }

    private func entryFromStore(configuration: SelectZoneIntent) -> ZoneHealthEntry {
        let rangeDays = configuration.timeRange.rawValue

        guard WidgetSharedStore.isPro else {
            return ZoneHealthEntry(
                date: Date(), zoneName: "Pro", rangeDays: rangeDays,
                requests: 0, visitors: 0, bandwidth: 0,
                requestsGoal: 1, visitorsGoal: 1, bandwidthGoal: 1,
                lastUpdated: nil, state: .proRequired
            )
        }

        guard let zone = resolveZone(configuration: configuration) else {
            return ZoneHealthEntry(
                date: Date(), zoneName: WidgetL10n.statusNotConfigured, rangeDays: rangeDays,
                requests: 0, visitors: 0, bandwidth: 0,
                requestsGoal: 1, visitorsGoal: 1, bandwidthGoal: 1,
                lastUpdated: nil, state: .notConfigured
            )
        }

        WidgetSharedStore.touchConfiguredZone(zoneId: zone.id)

        guard let snapshot = WidgetSharedStore.loadTrafficSnapshot(zoneId: zone.id, rangeDays: rangeDays) else {
            return ZoneHealthEntry(
                date: Date(), zoneName: zone.name, rangeDays: rangeDays,
                requests: 0, visitors: 0, bandwidth: 0,
                requestsGoal: 1, visitorsGoal: 1, bandwidthGoal: 1,
                lastUpdated: nil, state: .noData
            )
        }

        let goals = Self.estimateGoals(snapshot: snapshot, rangeDays: rangeDays)

        return ZoneHealthEntry(
            date: Date(),
            zoneName: zone.name,
            rangeDays: rangeDays,
            requests: snapshot.requests24h,
            visitors: snapshot.visitors24h,
            bandwidth: snapshot.bandwidth24h,
            requestsGoal: goals.requests,
            visitorsGoal: goals.visitors,
            bandwidthGoal: goals.bandwidth,
            lastUpdated: snapshot.updatedAt,
            state: .configured
        )
    }

    private func resolveZone(configuration: SelectZoneIntent) -> WidgetZoneEntity? {
        if let zone = configuration.zone { return zone }
        let catalog = WidgetSharedStore.loadZoneCatalog()
        if let match = catalog.first(where: {
            WidgetSharedStore.loadTrafficSnapshot(zoneId: $0.zoneId, rangeDays: configuration.timeRange.rawValue) != nil
        }) {
            return WidgetZoneEntity(id: match.zoneId, name: match.zoneName, accountLabel: match.accountLabel)
        }
        return catalog.first.map { WidgetZoneEntity(id: $0.zoneId, name: $0.zoneName, accountLabel: $0.accountLabel) }
    }

    static func estimateGoals(snapshot: WidgetTrafficSnapshotV2, rangeDays: Int) -> (requests: Double, visitors: Double, bandwidth: Double) {
        return (
            requests: max(nextMilestone(snapshot.requests24h), 1),
            visitors: max(nextMilestone(snapshot.visitors24h), 1),
            bandwidth: max(nextMilestone(snapshot.bandwidth24h), 1)
        )
    }

    /// Rounds a value up to the nearest "nice" ceiling (e.g. 85K→100K, 12K→20K, 8.5G→10G).
    /// Different metrics naturally land on different milestones, creating distinct ring progress.
    private static func nextMilestone(_ value: Double) -> Double {
        guard value > 0 else { return 1 }
        let order = pow(10, floor(log10(value)))
        let leading = value / order // 1.0 ..< 10.0
        let nice: Double
        if leading <= 1.2 { nice = 1.5 }
        else if leading <= 1.8 { nice = 2 }
        else if leading <= 3 { nice = 3 }
        else if leading <= 5 { nice = 5 }
        else if leading <= 7.5 { nice = 7.5 }
        else { nice = 10 }
        return nice * order
    }
}

// MARK: - Activity Ring

private struct ActivityRing: View {
    let progress: Double
    let ringColor: Color
    let lineWidth: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .stroke(ringColor.opacity(0.15), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: min(progress, 1.0))
                .stroke(
                    AngularGradient(
                        colors: [ringColor, ringColor.opacity(0.7), ringColor],
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360 * min(progress, 1.0))
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
        }
    }
}

// MARK: - View

struct ZoneHealthWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: ZoneHealthEntry

    private var isAccented: Bool { renderingMode == .accented }

    private var reqColor: Color { isAccented ? .primary : .blue }
    private var uvColor: Color { isAccented ? .primary : .green }
    private var bwColor: Color { isAccented ? .primary : .purple }

    private var reqProgress: Double { entry.requestsGoal > 0 ? entry.requests / entry.requestsGoal : 0 }
    private var uvProgress: Double { entry.visitorsGoal > 0 ? entry.visitors / entry.visitorsGoal : 0 }
    private var bwProgress: Double { entry.bandwidthGoal > 0 ? entry.bandwidth / entry.bandwidthGoal : 0 }

    var body: some View {
        switch family {
        case .systemSmall: smallView
        case .systemMedium: mediumView
        default: smallView
        }
    }

    // MARK: - Small

    private var smallView: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 4) {
                Image(systemName: "circle.circle")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(entry.zoneName)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: 0)
            }

            Spacer()

            // Rings
            ZStack {
                ActivityRing(progress: reqProgress, ringColor: reqColor, lineWidth: 7)
                    .widgetAccentable()
                ActivityRing(progress: uvProgress, ringColor: uvColor, lineWidth: 7)
                    .padding(9)
                    .widgetAccentable()
                ActivityRing(progress: bwProgress, ringColor: bwColor, lineWidth: 7)
                    .padding(18)
                    .widgetAccentable()
            }
            .frame(width: 76, height: 76)

            Spacer()

            // Legend with values
            HStack(spacing: 0) {
                legendStat(color: reqColor, value: widgetFormattedCompact(entry.requests), label: WidgetL10n.labelReq)
                Spacer(minLength: 0)
                legendStat(color: uvColor, value: widgetFormattedCompact(entry.visitors), label: WidgetL10n.labelUV)
                Spacer(minLength: 0)
                legendStat(color: bwColor, value: widgetFormattedBandwidth(entry.bandwidth), label: WidgetL10n.labelBW)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .adaptiveWidgetContainerBackground()
    }

    // MARK: - Medium

    private var mediumView: some View {
        HStack(spacing: 16) {
            // Left: Rings
            ZStack {
                ActivityRing(progress: reqProgress, ringColor: reqColor, lineWidth: 10)
                    .widgetAccentable()
                ActivityRing(progress: uvProgress, ringColor: uvColor, lineWidth: 10)
                    .padding(12)
                    .widgetAccentable()
                ActivityRing(progress: bwProgress, ringColor: bwColor, lineWidth: 10)
                    .padding(24)
                    .widgetAccentable()
            }
            .frame(width: 100, height: 100)

            // Right: Stats
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 4) {
                    Image(systemName: "circle.circle")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(reqColor)
                        .widgetAccentable()
                    Text(entry.zoneName)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                ringStat(
                    color: reqColor,
                    label: WidgetL10n.labelRequests2,
                    value: widgetFormattedCompact(entry.requests),
                    percent: reqProgress
                )

                Spacer(minLength: 4)

                ringStat(
                    color: uvColor,
                    label: WidgetL10n.labelVisitors,
                    value: widgetFormattedCompact(entry.visitors),
                    percent: uvProgress
                )

                Spacer(minLength: 4)

                ringStat(
                    color: bwColor,
                    label: WidgetL10n.labelBandwidth2,
                    value: widgetFormattedBandwidth(entry.bandwidth),
                    percent: bwProgress
                )

                Spacer(minLength: 4)

                if let lastUpdated = entry.lastUpdated {
                    Text(lastUpdated, style: .time)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .adaptiveWidgetContainerBackground()
    }

    // MARK: - Components

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 3) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
                .widgetAccentable()
            Text(label)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(.secondary)
        }
    }

    private func legendStat(color: Color, value: String, label: String) -> some View {
        VStack(alignment: .center, spacing: 0) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
                .widgetAccentable()
                .padding(.bottom, 2)
            Text(value)
                .font(.system(size: 10, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.system(size: 8, weight: .medium))
                .foregroundStyle(.secondary)
        }
    }

    private func ringStat(color: Color, label: String, value: String, percent: Double) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
                .widgetAccentable()

            VStack(alignment: .leading, spacing: 0) {
                Text(label)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
                HStack(spacing: 4) {
                    Text(value)
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(.primary)
                    Text(String(format: "%.0f%%", min(percent * 100, 999)))
                        .font(.system(size: 9, weight: .semibold, design: .rounded))
                        .foregroundStyle(color)
                }
            }
        }
    }
}

struct ZoneHealthWidget: Widget {
    let kind = "ZoneHealthWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: SelectZoneIntent.self, provider: ZoneHealthProvider()) { entry in
            ZoneHealthWidgetView(entry: entry)
        }
        .configurationDisplayName(WidgetL10n.zoneHealthTitle)
        .description(WidgetL10n.zoneHealthDescription)
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#Preview("Health Small", as: .systemSmall) {
    ZoneHealthWidget()
} timeline: {
    ZoneHealthEntry(
        date: Date(), zoneName: "example.com", rangeDays: 7,
        requests: 65_000, visitors: 8_500, bandwidth: 4_200_000_000,
        requestsGoal: 100_000, visitorsGoal: 10_000, bandwidthGoal: 10_000_000_000,
        lastUpdated: Date(), state: .configured
    )
}

#Preview("Health Medium", as: .systemMedium) {
    ZoneHealthWidget()
} timeline: {
    ZoneHealthEntry(
        date: Date(), zoneName: "example.com", rangeDays: 7,
        requests: 65_000, visitors: 8_500, bandwidth: 4_200_000_000,
        requestsGoal: 100_000, visitorsGoal: 10_000, bandwidthGoal: 10_000_000_000,
        lastUpdated: Date(), state: .configured
    )
}
