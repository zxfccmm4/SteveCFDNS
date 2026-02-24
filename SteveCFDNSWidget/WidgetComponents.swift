import SwiftUI
import WidgetKit

// MARK: - Adaptive Glass Background

extension View {
    /// Applies iOS 26 Liquid Glass effect with a rounded rectangle shape,
    /// falling back to `.regularMaterial` on older versions.
    func adaptiveWidgetGlassBackground(cornerRadius: CGFloat = 16) -> some View {
        self.background {
            if #available(iOS 26.0, *) {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.clear)
                    .glassEffect(
                        .regular,
                        in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    )
            } else {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.regularMaterial)
            }
        }
    }

    /// Applies iOS 26 Liquid Glass effect with a circle shape,
    /// falling back to `.regularMaterial` on older versions.
    func adaptiveWidgetCircleGlass() -> some View {
        self.background {
            if #available(iOS 26.0, *) {
                Circle()
                    .fill(.clear)
                    .glassEffect(.regular, in: Circle())
            } else {
                Circle()
                    .fill(.regularMaterial)
            }
        }
    }
}

// MARK: - Adaptive Container Background

extension View {
    /// Container background that uses glass on iOS 26+, `.fill.tertiary` otherwise.
    @ViewBuilder
    func adaptiveWidgetContainerBackground() -> some View {
        if #available(iOS 26.0, *) {
            self.containerBackground(for: .widget) {
                Color.clear
                    .glassEffect(.regular)
            }
        } else {
            self.containerBackground(.fill.tertiary, for: .widget)
        }
    }
}

// MARK: - Formatting Helpers

func widgetFormattedCompact(_ value: Double) -> String {
    if value >= 1_000_000 { return String(format: "%.1fM", value / 1_000_000) }
    if value >= 1_000 { return String(format: "%.1fK", value / 1_000) }
    return String(format: "%.0f", value)
}

func widgetFormattedBandwidth(_ value: Double) -> String {
    ByteCountFormatter.string(fromByteCount: Int64(value), countStyle: .binary)
}

/// Short bandwidth string without spaces, e.g. "7.9G", "5.2M", "120K"
func widgetFormattedBandwidthCompact(_ value: Double) -> String {
    if value >= 1_000_000_000 { return String(format: "%.1fG", value / 1_073_741_824) }
    if value >= 1_000_000 { return String(format: "%.1fM", value / 1_048_576) }
    if value >= 1_000 { return String(format: "%.0fK", value / 1_024) }
    return String(format: "%.0fB", value)
}

// MARK: - Shared Sparkline Chart

struct WidgetAreaChart: View {
    let points: [Double]
    let isAccented: Bool
    let lineWidth: CGFloat

    init(points: [Double], isAccented: Bool, lineWidth: CGFloat = 1.6) {
        self.points = points
        self.isAccented = isAccented
        self.lineWidth = lineWidth
    }

    private var lineColor: Color { isAccented ? .primary : .blue }

    var body: some View {
        GeometryReader { geo in
            let normalized = normalize(points)
            ZStack {
                // Gradient fill
                Path { path in
                    guard !normalized.isEmpty else { return }
                    let step = geo.size.width / CGFloat(max(normalized.count - 1, 1))
                    path.move(to: CGPoint(x: 0, y: geo.size.height))
                    for (index, value) in normalized.enumerated() {
                        path.addLine(to: CGPoint(
                            x: CGFloat(index) * step,
                            y: geo.size.height * (1 - value)
                        ))
                    }
                    path.addLine(to: CGPoint(
                        x: CGFloat(normalized.count - 1) * step,
                        y: geo.size.height
                    ))
                    path.closeSubpath()
                }
                .fill(
                    LinearGradient(
                        colors: [lineColor.opacity(0.3), lineColor.opacity(0.03)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .widgetAccentable()

                // Stroke line
                Path { path in
                    guard !normalized.isEmpty else { return }
                    let step = geo.size.width / CGFloat(max(normalized.count - 1, 1))
                    path.move(to: CGPoint(
                        x: 0,
                        y: geo.size.height * (1 - normalized[0])
                    ))
                    for (index, value) in normalized.enumerated() where index > 0 {
                        path.addLine(to: CGPoint(
                            x: CGFloat(index) * step,
                            y: geo.size.height * (1 - value)
                        ))
                    }
                }
                .stroke(
                    lineColor.opacity(0.9),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
                )
                .widgetAccentable()
            }
        }
    }

    private func normalize(_ points: [Double]) -> [CGFloat] {
        guard let min = points.min(), let max = points.max(), max > min else {
            return points.map { _ in CGFloat(0.5) }
        }
        return points.map { CGFloat(($0 - min) / (max - min)) }
    }
}
