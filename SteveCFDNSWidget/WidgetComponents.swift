import SwiftUI
import WidgetKit

// MARK: - Adaptive Glass Background

extension View {
    /// Applies iOS 26 Liquid Glass effect with a rounded rectangle shape,
    /// falling back to `.regularMaterial` on older versions.
    func adaptiveWidgetGlassBackground(cornerRadius: CGFloat = 16) -> some View {
        self.background {
            if #available(iOS 26.0, *) {
                ConcentricRectangle(corners: .concentric(minimum: .fixed(cornerRadius)), isUniform: true)
                    .fill(.clear)
                    .glassEffect(
                        .regular,
                        in: ConcentricRectangle(corners: .concentric(minimum: .fixed(cornerRadius)), isUniform: true)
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

// MARK: - Rendering Mode Helper

extension WidgetRenderingMode {
    /// True for tinted/accented, vibrant, or clear non-full-color Home Screen modes.
    var isNonFullColor: Bool {
        self != .fullColor
    }
}

// MARK: - Adaptive Container Background

extension View {
    /// Uses WidgetKit's native container background so iOS 26/27 Liquid Glass,
    /// Clear, Tinted, Light, and Dark Home Screen surfaces render without double glass.
    @ViewBuilder
    func adaptiveWidgetContainerBackground() -> some View {
        self.containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - Formatting Helpers

/// Compact number string, or `"--"` when the value is missing or the widget is not configured.
func widgetFormattedCompact(_ value: Double?, isConfigured: Bool = true) -> String {
    guard isConfigured, let value, value.isFinite, value >= 0 else { return "--" }
    if value >= 1_000_000 { return String(format: "%.1fM", value / 1_000_000) }
    if value >= 1_000 { return String(format: "%.1fK", value / 1_000) }
    return String(format: "%.0f", value)
}

/// Human-readable bandwidth string, or `"--"` when unavailable.
func widgetFormattedBandwidth(_ value: Double?, isConfigured: Bool = true) -> String {
    guard isConfigured, let value, value.isFinite, value >= 0 else { return "--" }
    if value == 0 { return "0 B" }
    return ByteCountFormatter.string(fromByteCount: Int64(value), countStyle: .binary)
}

/// Short bandwidth string without spaces, e.g. "7.9G", "5.2M", "120K".
func widgetFormattedBandwidthCompact(_ value: Double?, isConfigured: Bool = true) -> String {
    guard isConfigured, let value, value.isFinite, value >= 0 else { return "--" }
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

    private var lineColor: Color { isAccented ? .primary : .accentColor }

    var body: some View {
        GeometryReader { geo in
            let normalized = normalize(points)
            let inset = lineWidth / 2
            let drawableHeight = max(geo.size.height - lineWidth, 1)

            ZStack {
                if normalized.count == 1 {
                    let y = inset + drawableHeight * (1 - normalized[0])
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: geo.size.width, y: y))
                    }
                    .stroke(
                        lineColor.opacity(0.65),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, dash: [3, 3])
                    )
                    .widgetAccentable()

                    Circle()
                        .fill(lineColor)
                        .frame(width: lineWidth * 3, height: lineWidth * 3)
                        .position(x: geo.size.width / 2, y: y)
                        .widgetAccentable()
                } else if normalized.count >= 2 {
                    let step = geo.size.width / CGFloat(normalized.count - 1)

                    // Gradient area fill fading smoothly into the Liquid Glass container
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: geo.size.height))
                        for (index, value) in normalized.enumerated() {
                            path.addLine(to: CGPoint(
                                x: CGFloat(index) * step,
                                y: inset + drawableHeight * (1 - value)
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
                            colors: [lineColor.opacity(0.26), lineColor.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .widgetAccentable()

                    // Stroke line with half-lineWidth vertical inset to prevent clipping
                    Path { path in
                        path.move(to: CGPoint(
                            x: 0,
                            y: inset + drawableHeight * (1 - normalized[0])
                        ))
                        for (index, value) in normalized.enumerated() where index > 0 {
                            path.addLine(to: CGPoint(
                                x: CGFloat(index) * step,
                                y: inset + drawableHeight * (1 - value)
                            ))
                        }
                    }
                    .stroke(
                        lineColor.opacity(0.92),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
                    )
                    .widgetAccentable()
                }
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
