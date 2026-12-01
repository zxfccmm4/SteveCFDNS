import Charts
import SwiftUI

struct MacAnalyticsWorkspaceView: View {
    let zone: Zone
    @Bindable var viewModel: AnalyticsViewModel
    @Bindable var coordinator: MacWindowCoordinator

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasRevealedKPIs = false

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.summary == nil {
                VStack(spacing: 12) {
                    ProgressView()
                    Text(L10n.loading)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let summary = viewModel.summary, !summary.points.isEmpty {
                analyticsBody(summary: summary)
            } else {
                ContentUnavailableView {
                    Label(L10n.analyticsEmpty, systemImage: "chart.xyaxis.line")
                } description: {
                    Text(L10n.analyticsTryAnotherRange)
                } actions: {
                    Button(L10n.retry) {
                        Task { await viewModel.load() }
                    }
                    .buttonStyle(.glass)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .bottom) {
            if viewModel.showError, let message = viewModel.errorMessage {
                MacGlassErrorBanner(
                    message: message,
                    retryTitle: L10n.retry,
                    onRetry: { Task { await viewModel.load() } },
                    onDismiss: { viewModel.clearError() }
                )
                .padding(.bottom, coordinator.toast == nil ? 16 : 62)
            }
        }
        .task(id: "\(zone.id)-\(viewModel.selectedRangeDays)") {
            await viewModel.load()
        }
        .onChange(of: zone.id) { _, _ in
            hasRevealedKPIs = reduceMotion
        }
    }

    private func analyticsBody(summary: ZoneAnalyticsSummary) -> some View {
        let revealed = hasRevealedKPIs || reduceMotion
        let displayedRequests = revealed ? summary.requests : 0
        let displayedPageViews = revealed ? summary.pageViews : 0
        let displayedVisitors = revealed ? summary.visitors : 0
        let displayedBandwidth = revealed ? summary.bandwidth : 0

        let bucketCount = max(1, summary.points.count)
        let avgRequests = summary.requests / Double(bucketCount)
        let avgPageViews = summary.pageViews / Double(bucketCount)
        let avgBandwidth = summary.bandwidth / Double(bucketCount)
        let unitLabel = viewModel.selectedRangeDays <= 1
            ? String(localized: "mac.analytics.avgPerHour", defaultValue: "时均")
            : String(localized: "mac.analytics.avgPerDay", defaultValue: "日均")

        return ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 185), spacing: 12)],
                    spacing: 12
                ) {
                    MacKPITile(
                        title: L10n.analyticsMetricRequests,
                        value: Self.formatCount(displayedRequests),
                        numericValue: displayedRequests,
                        subtitle: "\(unitLabel) \(Self.formatCount(avgRequests))",
                        systemImage: "arrow.left.arrow.right",
                        tint: .blue,
                        animationDelay: 0.0
                    )
                    MacKPITile(
                        title: L10n.analyticsMetricPageViews,
                        value: Self.formatCount(displayedPageViews),
                        numericValue: displayedPageViews,
                        subtitle: "\(unitLabel) \(Self.formatCount(avgPageViews))",
                        systemImage: "doc.plaintext",
                        tint: .teal,
                        animationDelay: 0.05
                    )
                    MacKPITile(
                        title: L10n.analyticsMetricVisitors,
                        value: Self.formatCount(displayedVisitors),
                        numericValue: displayedVisitors,
                        subtitle: String(localized: "mac.analytics.visitorsPeakNote", defaultValue: "按日独立访客峰值"),
                        systemImage: "person.2",
                        tint: .purple,
                        animationDelay: 0.10
                    )
                    MacKPITile(
                        title: L10n.analyticsMetricBandwidth,
                        value: Self.formatBytes(displayedBandwidth),
                        numericValue: displayedBandwidth,
                        subtitle: "\(unitLabel) \(Self.formatBytes(avgBandwidth))",
                        systemImage: "externaldrive.connected.to.line.below",
                        tint: .orange,
                        animationDelay: 0.15
                    )
                }

                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 380), spacing: 16)],
                    spacing: 16
                ) {
                    MacAnalyticsMetricChartCard(
                        title: L10n.analyticsMetricRequests,
                        points: summary.points,
                        rangeDays: viewModel.selectedRangeDays,
                        valueProvider: \.requests,
                        formatter: Self.formatCount,
                        tint: .blue,
                        staggerDelay: 0.0
                    )

                    MacAnalyticsMetricChartCard(
                        title: L10n.analyticsMetricBandwidth,
                        points: summary.points,
                        rangeDays: viewModel.selectedRangeDays,
                        valueProvider: \.bandwidth,
                        formatter: Self.formatBytes,
                        tint: .orange,
                        staggerDelay: 0.07
                    )

                    MacAnalyticsMetricChartCard(
                        title: L10n.analyticsMetricPageViews,
                        points: summary.points,
                        rangeDays: viewModel.selectedRangeDays,
                        valueProvider: \.pageViews,
                        formatter: Self.formatCount,
                        tint: .teal,
                        staggerDelay: 0.14
                    )

                    MacAnalyticsMetricChartCard(
                        title: L10n.analyticsMetricVisitors,
                        points: summary.points,
                        rangeDays: viewModel.selectedRangeDays,
                        valueProvider: \.visitors,
                        formatter: Self.formatCount,
                        tint: .purple,
                        staggerDelay: 0.21
                    )
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .scrollEdgeEffectStyle(.soft, for: .top)
        .onAppear {
            guard !hasRevealedKPIs else { return }
            if reduceMotion {
                hasRevealedKPIs = true
            } else {
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(40))
                    withAnimation(.spring(duration: 0.65, bounce: 0.14)) {
                        hasRevealedKPIs = true
                    }
                }
            }
        }
    }

    nonisolated static func formatCount(_ value: Double) -> String {
        let clamped = value.isFinite ? max(0, value) : 0
        if clamped >= 1_000_000_000 {
            return String(format: "%.2fB", clamped / 1_000_000_000)
        }
        if clamped >= 1_000_000 {
            return String(format: "%.2fM", clamped / 1_000_000)
        }
        if clamped >= 10_000 {
            return String(format: "%.1fK", clamped / 1_000)
        }
        let safeInt = Int64(min(clamped.rounded(), Double(Int64.max / 2)))
        return safeInt.formatted()
    }

    nonisolated static func formatBytes(_ value: Double) -> String {
        let clamped = value.isFinite ? max(0, value) : 0
        let safeInt = Int64(min(clamped.rounded(), Double(Int64.max / 2)))
        return safeInt.formatted(.byteCount(style: .binary))
    }
}

/// Isolated interactive chart card owning its own hover selection & reveal animation state
/// so scrubbing or animating one chart redraws ONLY that chart at native refresh rate.
private struct MacAnalyticsMetricChartCard: View {
    let title: String
    let points: [ZoneAnalyticsPoint]
    let rangeDays: Int
    let valueProvider: KeyPath<ZoneAnalyticsPoint, Double>
    let formatter: (Double) -> String
    let tint: Color
    var staggerDelay: Double = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selectedDate: Date?
    @State private var isChartRevealed = false
    @State private var revealTask: Task<Void, Never>?
    @State private var isCardHovered = false

    private var hoveredPoint: ZoneAnalyticsPoint? {
        guard let selectedDate else { return nil }
        return points.min {
            abs($0.timestamp.timeIntervalSince(selectedDate)) < abs($1.timestamp.timeIntervalSince(selectedDate))
        }
    }

    private var peakPoint: ZoneAnalyticsPoint? {
        points.max { safeNonNegative($0[keyPath: valueProvider]) < safeNonNegative($1[keyPath: valueProvider]) }
    }

    private var peakValue: Double {
        peakPoint.map { safeNonNegative($0[keyPath: valueProvider]) } ?? 0
    }

    private var averageValue: Double {
        guard !points.isEmpty else { return 0 }
        let total = points.reduce(0.0) { $0 + safeNonNegative($1[keyPath: valueProvider]) }
        return total / Double(points.count)
    }

    /// Fixed upper bound for the Y axis so curves spring smoothly upward from 0 without axis jitter.
    private var yDomainUpperBound: Double {
        max(peakValue * 1.12, 1)
    }

    /// Stable signature of the rendered dataset so switching range or domain cleanly re-triggers reveal.
    private var dataSignature: String {
        let firstTS = points.first?.timestamp.timeIntervalSince1970 ?? 0
        let lastTS = points.last?.timestamp.timeIntervalSince1970 ?? 0
        return "\(rangeDays)-\(points.count)-\(Int(firstTS))-\(Int(lastTS))-\(Int(peakValue))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(tint)
                        .frame(width: 7, height: 7)
                    Text(title)
                        .font(.headline)
                }

                Spacer(minLength: 8)

                headerReadout
            }

            Chart {
                ForEach(points) { point in
                    let targetVal = safeNonNegative(point[keyPath: valueProvider])
                    let plottedVal = (isChartRevealed || reduceMotion) ? targetVal : 0

                    AreaMark(
                        x: .value(L10n.analyticsAxisTime, point.timestamp),
                        y: .value(title, plottedVal)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [tint.opacity(0.30), tint.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value(L10n.analyticsAxisTime, point.timestamp),
                        y: .value(title, plottedVal)
                    )
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(tint)
                }

                if hoveredPoint == nil,
                   isChartRevealed || reduceMotion,
                   let peakPoint,
                   peakValue > 0 {
                    PointMark(
                        x: .value(L10n.analyticsAxisTime, peakPoint.timestamp),
                        y: .value(title, peakValue)
                    )
                    .foregroundStyle(tint.opacity(0.24))
                    .symbolSize(110)

                    PointMark(
                        x: .value(L10n.analyticsAxisTime, peakPoint.timestamp),
                        y: .value(title, peakValue)
                    )
                    .foregroundStyle(tint)
                    .symbolSize(34)
                }

                if let hoveredPoint {
                    let hoverVal = safeNonNegative(hoveredPoint[keyPath: valueProvider])
                    RuleMark(x: .value(L10n.analyticsAxisTime, hoveredPoint.timestamp))
                        .foregroundStyle(tint.opacity(0.48))
                        .lineStyle(StrokeStyle(lineWidth: 1.1, dash: [4, 3]))

                    PointMark(
                        x: .value(L10n.analyticsAxisTime, hoveredPoint.timestamp),
                        y: .value(title, hoverVal)
                    )
                    .foregroundStyle(tint.opacity(0.22))
                    .symbolSize(170)

                    PointMark(
                        x: .value(L10n.analyticsAxisTime, hoveredPoint.timestamp),
                        y: .value(title, hoverVal)
                    )
                    .foregroundStyle(tint)
                    .symbolSize(54)

                    PointMark(
                        x: .value(L10n.analyticsAxisTime, hoveredPoint.timestamp),
                        y: .value(title, hoverVal)
                    )
                    .foregroundStyle(.white)
                    .symbolSize(16)
                }
            }
            .chartYScale(domain: 0...yDomainUpperBound)
            .chartXSelection(value: $selectedDate)
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 5)) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let date = value.as(Date.self) {
                            Text(axisLabel(for: date))
                                .font(.caption2.monospacedDigit())
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let numeric = value.as(Double.self) {
                            Text(formatter(numeric))
                                .font(.caption2.monospacedDigit())
                        }
                    }
                }
            }
            .animation(
                reduceMotion ? nil : .snappy(duration: 0.14),
                value: hoveredPoint?.id
            )
            .frame(height: 196)
        }
        .padding(16)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    isCardHovered ? tint.opacity(0.32) : Color(nsColor: .separatorColor).opacity(0.55),
                    lineWidth: isCardHovered ? 1 : 0.75
                )
        )
        .onAppear {
            triggerReveal(animated: !reduceMotion)
        }
        .onChange(of: dataSignature) { _, _ in
            selectedDate = nil
            triggerReveal(animated: !reduceMotion)
        }
        .onDisappear {
            revealTask?.cancel()
        }
        .onHover { hovering in
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.16)) {
                isCardHovered = hovering
            }
        }
    }

    @ViewBuilder
    private var headerReadout: some View {
        if let hoveredPoint {
            let hoverVal = safeNonNegative(hoveredPoint[keyPath: valueProvider])
            HStack(spacing: 6) {
                Text(formatTimestamp(hoveredPoint.timestamp))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                Text(formatter(hoverVal))
                    .font(.callout.monospacedDigit().weight(.semibold))
                    .foregroundStyle(tint)
                    .contentTransition(.numericText(value: hoverVal))
                    .animation(
                        reduceMotion ? nil : .snappy(duration: 0.16),
                        value: hoverVal
                    )
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 2.5)
            .background(tint.opacity(0.11), in: Capsule())
            .transition(.opacity.combined(with: .scale(scale: 0.94)))
        } else {
            HStack(spacing: 10) {
                HStack(spacing: 3) {
                    Text(String(localized: "mac.analytics.peak", defaultValue: "峰值"))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    Text(formatter(isChartRevealed || reduceMotion ? peakValue : 0))
                        .font(.caption.monospacedDigit().weight(.semibold))
                        .foregroundStyle(.secondary)
                        .contentTransition(.numericText(value: peakValue))
                }
                HStack(spacing: 3) {
                    Text(String(localized: "mac.analytics.avg", defaultValue: "均值"))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    Text(formatter(isChartRevealed || reduceMotion ? averageValue : 0))
                        .font(.caption.monospacedDigit().weight(.medium))
                        .foregroundStyle(.secondary)
                        .contentTransition(.numericText(value: averageValue))
                }
            }
            .animation(
                reduceMotion ? nil : .spring(duration: 0.45, bounce: 0.12),
                value: isChartRevealed ? peakValue : 0
            )
            .transition(.opacity)
        }
    }

    private func triggerReveal(animated: Bool) {
        revealTask?.cancel()
        guard animated else {
            isChartRevealed = true
            return
        }
        isChartRevealed = false
        let delayMs = Int((staggerDelay * 1000).rounded()) + 30
        revealTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(delayMs))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(duration: 0.68, bounce: 0.12)) {
                isChartRevealed = true
            }
        }
    }

    private func safeNonNegative(_ value: Double) -> Double {
        guard value.isFinite else { return 0 }
        return max(0, value)
    }

    private func axisLabel(for date: Date) -> String {
        if rangeDays <= 1 {
            return date.formatted(.dateTime.hour().minute())
        }
        return date.formatted(.dateTime.month().day())
    }

    private func formatTimestamp(_ date: Date) -> String {
        if rangeDays <= 1 {
            return date.formatted(date: .abbreviated, time: .shortened)
        }
        return date.formatted(date: .abbreviated, time: .omitted)
    }
}
