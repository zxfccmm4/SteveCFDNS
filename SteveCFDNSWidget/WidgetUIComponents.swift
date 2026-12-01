import SwiftUI
import WidgetKit

// MARK: - Status Palette

enum WidgetStatusPalette {
    static func color(for status: String, isAccented: Bool) -> Color {
        if isAccented { return .primary }
        // Status is always accompanied by localized text; color is never the sole signal.
        switch status.lowercased() {
        case "active": return .green
        case "pending", "initializing": return .orange
        case "moved", "deactivated", "deleted": return .red
        default: return .secondary
        }
    }
}

// MARK: - Card Background

private struct WidgetCardBackground: ViewModifier {
    let tint: Color?
    let tintOpacity: CGFloat

    func body(content: Content) -> some View {
        content.background {
            if #available(iOS 26.0, *) {
                let shape = ConcentricRectangle(corners: .concentric(minimum: .fixed(12)), isUniform: true)
                shape
                    .fill(.quaternary.opacity(0.55))
                    .overlay {
                        if let tint {
                            shape.fill(tint.opacity(tintOpacity))
                        }
                    }
            } else {
                ContainerRelativeShape()
                    .fill(.quaternary.opacity(0.65))
                    .overlay {
                        if let tint {
                            ContainerRelativeShape()
                                .fill(tint.opacity(tintOpacity))
                        }
                    }
            }
        }
    }
}

// MARK: - Header

struct WidgetHeader: View {
    let title: String
    let systemImage: String
    var iconColor: Color = .secondary
    var titleColor: Color = .secondary
    var iconFont: Font = .caption
    var titleFont: Font = .caption.weight(.medium)

    var body: some View {
        Label {
            Text(title)
                .font(titleFont)
                .foregroundStyle(titleColor)
                .lineLimit(1)
                .truncationMode(.middle)
        } icon: {
            Image(systemName: systemImage)
                .font(iconFont)
                .foregroundStyle(iconColor)
        }
        .labelStyle(.titleAndIcon)
    }
}

// MARK: - Legend Metric

struct WidgetLegendMetric: View {
    let color: Color
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .center, spacing: 0) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
                .padding(.bottom, 2)

            WidgetCompactMetric(
                value: value,
                label: label,
                alignment: .center,
                valueFont: .caption.weight(.bold).monospacedDigit(),
                labelFont: .caption2.weight(.medium)
            )
        }
    }
}

extension View {
    func widgetCardBackground(tint: Color? = nil, tintOpacity: CGFloat = 0.10) -> some View {
        modifier(WidgetCardBackground(tint: tint, tintOpacity: tintOpacity))
    }
}

// MARK: - Status Dot

struct WidgetStatusDot: View {
    let status: String
    let isAccented: Bool
    var diameter: CGFloat = 6
    var body: some View {
        Circle()
            .fill(WidgetStatusPalette.color(for: status, isAccented: isAccented))
            .frame(width: diameter, height: diameter)
            .widgetAccentable()
            .accessibilityLabel(status)
    }
}

// MARK: - Status Badge

struct WidgetStatusBadge: View {
    let status: String
    let isAccented: Bool

    var body: some View {
        if !status.isEmpty {
            HStack(spacing: 4) {
                WidgetStatusDot(status: status, isAccented: isAccented, diameter: 5)
                Text(status.capitalized)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(.quaternary, in: .capsule)
        }
    }
}

// MARK: - Status Header

struct WidgetStatusHeader: View {
    let title: String
    let status: String
    var titleColor: Color = .primary
    var titleFont: Font = .caption.weight(.semibold)

    let isAccented: Bool
    var body: some View {
        Label {
            Text(title)
                .font(titleFont)
                .foregroundStyle(titleColor)
                .lineLimit(1)
                .truncationMode(.middle)
        } icon: {
            WidgetStatusDot(status: status, isAccented: isAccented, diameter: 7)
        }
        .labelStyle(.titleAndIcon)
    }
}

// MARK: - Status Hint

enum WidgetStatusHint {
    static func text(for state: TrafficOverviewEntryState) -> String {
        switch state {
        case .configured: return WidgetL10n.statusSynced
        case .notConfigured: return WidgetL10n.statusPleaseConfigureZone
        case .noData: return WidgetL10n.statusNoData
        }
    }

    static func text(for state: ZoneStatusEntryState) -> String {
        switch state {
        case .configured: return WidgetL10n.statusSynced
        case .notConfigured: return WidgetL10n.statusPleaseConfigureZone
        case .zoneUnavailable: return WidgetL10n.statusNoZoneStatus
        }
    }

    static func text(for state: TrafficMetricsEntryState) -> String {
        switch state {
        case .configured: return WidgetL10n.statusSynced
        case .notConfigured: return WidgetL10n.statusPleaseConfigureZone
        case .noData: return WidgetL10n.statusNoData
        }
    }
}

// MARK: - Range Badge

struct WidgetRangeBadge: View {
    let days: Int

    var body: some View {
        Text(WidgetL10n.shortDays(days))
            .font(.caption.weight(.medium))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(.quaternary, in: .capsule)
            .lineLimit(1)
    }
}

// MARK: - Timestamp

struct WidgetTimestamp: View {
    let date: Date?
    let fallback: String
    var isStale: Bool = false
    var hidesWhenMissing: Bool = false

    var body: some View {
        Group {
            if let date {
                HStack(spacing: 2) {
                    if isStale {
                        Image(systemName: "clock.badge.exclamationmark")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                    Text(date, style: .time)
                        .foregroundStyle(isStale ? Color.orange : Color.secondary)
                }
            } else if !hidesWhenMissing {
                Text(fallback)
                    .foregroundStyle(isStale ? Color.orange : Color.secondary)
            }
        }
        .font(.caption)
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.85)
    }
}

// MARK: - Compact Metric

struct WidgetCompactMetric: View, Identifiable {
    let value: String
    let label: String
    var icon: String? = nil
    var alignment: HorizontalAlignment = .center
    var valueColor: Color = .primary
    var valueFont: Font = .caption.weight(.bold).monospacedDigit()
    var labelFont: Font = .caption2.weight(.medium)
    var valueFirst: Bool = true

    var id: String { "\(label)-\(value)" }

    var body: some View {
        VStack(alignment: alignment, spacing: 1) {
            if valueFirst {
                valueView
                labelView
            } else {
                labelView
                valueView
            }
        }
    }

    private var labelView: some View {
        HStack(spacing: 2) {
            if let icon {
                Image(systemName: icon)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Text(label)
                .font(labelFont)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private var valueView: some View {
        Text(value)
            .font(valueFont)
            .foregroundStyle(valueColor)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}

struct WidgetMetricRow: View {
    let metrics: [WidgetCompactMetric]
    var spacing: CGFloat = 0

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(metrics) { metric in
                metric
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Metric Card

struct WidgetMetricCard: View {
    let icon: String
    let value: String
    let label: String
    var tint: Color = .accentColor

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Image(systemName: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
                .widgetAccentable()

            Text(value)
                .font(.callout.weight(.bold).monospacedDigit())
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .widgetCardBackground(tint: tint)
    }
}
