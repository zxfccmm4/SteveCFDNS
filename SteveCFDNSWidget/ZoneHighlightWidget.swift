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
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        return Timeline(entries: [entry], policy: .after(next))
    }

    private func entryFromStore(configuration: SelectZoneIntent) -> ZoneHighlightEntry {
        let rangeDays = configuration.timeRange.rawValue

        guard WidgetSharedStore.isPro else {
            return ZoneHighlightEntry(
                date: Date(), zoneName: "Pro", rangeDays: rangeDays,
                requests: 0, pageViews: 0, bandwidth: 0, visitors: 0, points: [],
                zoneStatus: WidgetL10n.statusNeedsPro,
                lastUpdated: nil, state: .proRequired
            )
        }

        guard let zone = resolveZone(configuration: configuration) else {
            return ZoneHighlightEntry(
                date: Date(), zoneName: WidgetL10n.statusNotConfigured, rangeDays: rangeDays,
                requests: 0, pageViews: 0, bandwidth: 0, visitors: 0, points: [],
                zoneStatus: WidgetL10n.statusZoneNotSelected,
                lastUpdated: nil, state: .notConfigured
            )
        }

        WidgetSharedStore.touchConfiguredZone(zoneId: zone.id)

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

// MARK: - Cloudflare Gradient

private let cfOrange = Color(red: 0.96, green: 0.42, blue: 0.13)
private let cfYellow = Color(red: 0.98, green: 0.75, blue: 0.18)

// MARK: - Gradient Sparkline (white on gradient)

private struct GradientSparkline: View {
    let points: [Double]
    let lineWidth: CGFloat

    var body: some View {
        GeometryReader { geo in
            let normalized = normalize(points)
            ZStack {
                // Fill
                Path { path in
                    guard !normalized.isEmpty else { return }
                    let step = geo.size.width / CGFloat(max(normalized.count - 1, 1))
                    path.move(to: CGPoint(x: 0, y: geo.size.height))
                    for (i, v) in normalized.enumerated() {
                        path.addLine(to: CGPoint(x: CGFloat(i) * step, y: geo.size.height * (1 - v)))
                    }
                    path.addLine(to: CGPoint(x: CGFloat(normalized.count - 1) * step, y: geo.size.height))
                    path.closeSubpath()
                }
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.25), Color.white.opacity(0.03)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                // Line
                Path { path in
                    guard !normalized.isEmpty else { return }
                    let step = geo.size.width / CGFloat(max(normalized.count - 1, 1))
                    path.move(to: CGPoint(x: 0, y: geo.size.height * (1 - normalized[0])))
                    for (i, v) in normalized.enumerated() where i > 0 {
                        path.addLine(to: CGPoint(x: CGFloat(i) * step, y: geo.size.height * (1 - v)))
                    }
                }
                .stroke(
                    Color.white.opacity(0.8),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
                )
            }
        }
    }

    private func normalize(_ pts: [Double]) -> [CGFloat] {
        guard let lo = pts.min(), let hi = pts.max(), hi > lo else {
            return pts.map { _ in CGFloat(0.5) }
        }
        return pts.map { CGFloat(($0 - lo) / (hi - lo)) }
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
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: isAccented ? [.primary] : [cfOrange, cfYellow],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    // MARK: - Small

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack(spacing: 4) {
                statusDot
                Text(entry.zoneName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            // Hero
            Text(formattedRequests)
                .font(.system(size: 36, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.5)

            Text(WidgetL10n.labelRequests)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.white.opacity(0.65))

            Spacer()

            // Footer: two stats spread evenly
            HStack(spacing: 0) {
                miniStat(value: widgetFormattedCompact(entry.visitors), label: WidgetL10n.labelUV)
                Spacer(minLength: 0)
                miniStat(value: widgetFormattedBandwidth(entry.bandwidth), label: WidgetL10n.labelBW)
            }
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
                HStack(spacing: 4) {
                    statusDot
                    Text(entry.zoneName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                // Hero
                Text(formattedRequests)
                    .font(.system(size: 32, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                Text(WidgetL10n.labelRequests)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.white.opacity(0.65))

                Spacer(minLength: 4)

                // Metrics row
                HStack(spacing: 10) {
                    miniStat(value: widgetFormattedCompact(entry.pageViews), label: WidgetL10n.labelPV)
                    miniStat(value: widgetFormattedCompact(entry.visitors), label: WidgetL10n.labelUV)
                    miniStat(value: widgetFormattedBandwidth(entry.bandwidth), label: WidgetL10n.labelBW)
                }

                Spacer(minLength: 4)

                // Footer
                HStack(spacing: 4) {
                    statusBadge
                    Spacer(minLength: 0)
                    if let lastUpdated = entry.lastUpdated {
                        Text(lastUpdated, style: .time)
                            .font(.system(size: 9))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Right column: sparkline
            if !entry.points.isEmpty {
                GradientSparkline(points: entry.points, lineWidth: 1.5)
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
                Image(systemName: "shield.checkered")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.9))
                Text(entry.zoneName)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                Spacer(minLength: 4)

                Text("\(entry.rangeDays)D")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.7))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.white.opacity(0.15)))

                statusBadge
            }

            Spacer(minLength: 8)

            // Hero row
            HStack(alignment: .lastTextBaseline, spacing: 6) {
                Text(formattedRequests)
                    .font(.system(size: 44, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)

                Text(WidgetL10n.labelRequests)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.6))
            }

            Spacer(minLength: 8)

            // Sparkline
            if !entry.points.isEmpty {
                GradientSparkline(points: entry.points, lineWidth: 2)
                    .frame(maxWidth: .infinity)
                    .frame(height: 80)
            }

            Spacer(minLength: 10)

            // 4 metric cards
            HStack(spacing: 10) {
                metricCard(
                    icon: "arrow.up.right",
                    value: widgetFormattedCompact(entry.requests),
                    label: WidgetL10n.labelRequests2
                )
                metricCard(
                    icon: "eye",
                    value: widgetFormattedCompact(entry.pageViews),
                    label: WidgetL10n.labelPageViews
                )
                metricCard(
                    icon: "person",
                    value: widgetFormattedCompact(entry.visitors),
                    label: WidgetL10n.labelVisitors
                )
                metricCard(
                    icon: "arrow.up.arrow.down",
                    value: widgetFormattedBandwidth(entry.bandwidth),
                    label: WidgetL10n.labelBandwidth2
                )
            }

            Spacer(minLength: 8)

            // Footer
            HStack {
                Text("Cloudflare")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white.opacity(0.4))
                Spacer()
                if let lastUpdated = entry.lastUpdated {
                    Text(lastUpdated, style: .time)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.45))
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    // MARK: - Shared Components

    private var statusDot: some View {
        Circle()
            .fill(entry.state == .configured && entry.zoneStatus.lowercased() == "active"
                ? Color.white : Color.white.opacity(0.4))
            .frame(width: 7, height: 7)
    }

    private var statusBadge: some View {
        HStack(spacing: 3) {
            Circle()
                .fill(entry.state == .configured && entry.zoneStatus.lowercased() == "active"
                    ? Color.white : Color.white.opacity(0.5))
                .frame(width: 5, height: 5)
            Text(entry.zoneStatus.capitalized)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.white.opacity(0.8))
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(Capsule().fill(Color.white.opacity(0.15)))
    }

    private func miniStat(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value)
                .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.system(size: 8, weight: .medium))
                .foregroundStyle(.white.opacity(0.55))
        }
    }

    private func metricCard(icon: String, value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.7))

            Text(value)
                .font(.callout.weight(.bold).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.white.opacity(0.55))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white.opacity(0.12))
        )
    }

    // MARK: - Computed

    private var formattedRequests: String {
        guard entry.state == .configured || entry.state == .zoneUnavailable else { return "--" }
        return widgetFormattedCompact(entry.requests)
    }

    private var statusHint: String {
        switch entry.state {
        case .notConfigured: return WidgetL10n.statusPleaseConfigureZone
        case .zoneUnavailable: return WidgetL10n.statusNoZoneStatus
        case .configured: return WidgetL10n.statusSynced
        case .proRequired: return WidgetL10n.statusProRequiredWidget
        }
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
