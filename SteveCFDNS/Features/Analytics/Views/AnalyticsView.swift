import SwiftUI
import Charts

// MARK: - Analytics View

struct AnalyticsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.adaptiveAppearsActive) private var appearsActive
    @State private var viewModel: AnalyticsViewModel
    @State private var cardsAppeared = false
    @State private var chartRevealProgress: CGFloat = 0
    @State private var selectedDates: [AnalyticsMetric: Date] = [:]
    @State private var scrubSelectionToken = 0

    init(repository: AnalyticsRepository) {
        _viewModel = State(initialValue: AnalyticsViewModel(repository: repository))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                rangeSection

                if let summary = viewModel.summary {
                    summaryOverviewGrid(summary: summary)

                    if summary.points.isEmpty {
                        ContentUnavailableView(
                            L10n.analyticsEmpty,
                            systemImage: "chart.xyaxis.line",
                            description: Text(L10n.analyticsTryAnotherRange)
                        )
                        .padding(.top, 24)
                    } else {
                        ForEach(Array(AnalyticsMetric.allCases.enumerated()), id: \.element) { index, metric in
                            trendCard(metric: metric, index: index, summary: summary)
                        }
                    }
                } else if viewModel.isLoading {
                    ForEach(0..<3, id: \.self) { _ in
                        SkeletonAnalyticsCard()
                            .padding(16)
                            .background(
                                Color.platformSecondarySystemGroupedBackground,
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )
                    }
                } else {
                    ContentUnavailableView(
                        L10n.analyticsEmpty,
                        systemImage: "chart.xyaxis.line",
                        description: Text(L10n.analyticsTryAnotherRange)
                    )
                    .padding(.top, 48)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(Color.platformSystemGroupedBackground)
        .adaptiveToolbarMinimization()
        .navigationTitle(L10n.analyticsTitle)
        .platformNavigationTitleDisplayModeInline()
        .scrollIndicators(.hidden)
        .sensoryFeedback(.selection, trigger: scrubSelectionToken)
        .task {
            await viewModel.load()
            if viewModel.summary != nil {
                playSummaryEntrance(resetPlot: false)
            }
        }
        .refreshable {
            await viewModel.load()
            if viewModel.summary != nil {
                playSummaryEntrance(resetPlot: true)
            }
        }
        .alert(L10n.error, isPresented: $viewModel.showError) {
            Button(L10n.retry) {
                Task {
                    await viewModel.load()
                    if viewModel.summary != nil {
                        playSummaryEntrance(resetPlot: true)
                    }
                }
            }
            Button(L10n.cancel, role: .cancel) {
                viewModel.clearError()
            }
        } message: {
            Text(viewModel.errorMessage ?? L10n.loadFailed)
        }
    }

    // MARK: - Animation Choreography

    private func playSummaryEntrance(resetPlot: Bool) {
        selectedDates.removeAll()
        guard !reduceMotion else {
            cardsAppeared = true
            chartRevealProgress = 1
            return
        }
        if resetPlot {
            chartRevealProgress = 0
        }
        withAnimation(.spring(duration: 0.48, bounce: 0.15)) {
            cardsAppeared = true
        }
        withAnimation(.smooth(duration: 0.70, extraBounce: 0).delay(resetPlot ? 0.04 : 0.10)) {
            chartRevealProgress = 1
        }
    }

    // MARK: - Sections

    private var rangeSection: some View {
        Picker(L10n.analyticsSectionRange, selection: $viewModel.selectedRangeDays) {
            Text(L10n.analyticsRange1d).tag(1)
            Text(L10n.analyticsRange7d).tag(7)
            Text(L10n.analyticsRange30d).tag(30)
        }
        .pickerStyle(.segmented)
        .onChange(of: viewModel.selectedRangeDays) { _, _ in
            Task {
                await viewModel.load()
                if viewModel.summary != nil {
                    playSummaryEntrance(resetPlot: true)
                }
            }
        }
    }

    private func summaryOverviewGrid(summary: ZoneAnalyticsSummary) -> some View {
        Grid(horizontalSpacing: 12, verticalSpacing: 12) {
            GridRow {
                summaryCard(metric: .requests, index: 0, summary: summary)
                summaryCard(metric: .pageViews, index: 1, summary: summary)
            }
            GridRow {
                summaryCard(metric: .visitors, index: 2, summary: summary)
                summaryCard(metric: .bandwidth, index: 3, summary: summary)
            }
        }
    }

    private func summaryCard(metric: AnalyticsMetric, index: Int, summary: ZoneAnalyticsSummary) -> some View {
        let targetTotal = metric.total(from: summary)
        let displayedTotal = (reduceMotion || cardsAppeared) ? targetTotal : 0
        let cardShape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let accent = appearsActive ? metric.tint : Color.secondary

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: metric.systemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(accent)
                    .frame(width: 26, height: 26)
                    .background(
                        accent.opacity(0.14),
                        in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                    )

                Text(metric.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            formattedValueText(metric: metric, value: displayedTotal)
                .font(.title2.bold())
                .monospacedDigit()
                .foregroundStyle(.primary)
                .contentTransition(.numericText(value: displayedTotal))
                .animation(reduceMotion ? nil : .snappy(duration: 0.42), value: displayedTotal)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.platformSecondarySystemGroupedBackground, in: cardShape)
        .opacity((reduceMotion || cardsAppeared) ? 1 : 0)
        .offset(y: (reduceMotion || cardsAppeared) ? 0 : 12)
        .scaleEffect((reduceMotion || cardsAppeared) ? 1 : 0.96)
        .animation(
            reduceMotion ? nil : .spring(duration: 0.48, bounce: 0.16).delay(Double(index) * 0.045),
            value: cardsAppeared
        )
    }

    private func trendCard(metric: AnalyticsMetric, index: Int, summary: ZoneAnalyticsSummary) -> some View {
        let activePoint = selectedPoint(for: metric, in: summary.points)
        let headerValue = activePoint.map { metric.value(from: $0) } ?? metric.total(from: summary)
        let cardShape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        let accent = appearsActive ? metric.tint : Color.secondary

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: metric.systemImage)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(accent)
                    Text(metric.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                }

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    if let activePoint {
                        Group {
                            if viewModel.selectedRangeDays == 1 {
                                Text(activePoint.timestamp, format: .dateTime.hour().minute())
                            } else {
                                Text(activePoint.timestamp, format: .dateTime.month(.abbreviated).day())
                            }
                        }
                        .font(.caption.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(accent)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(accent.opacity(0.12), in: Capsule())
                        .transition(.opacity.combined(with: .scale(scale: 0.92)))
                    }

                    formattedValueText(metric: metric, value: headerValue)
                        .monospacedDigit()
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(activePoint != nil ? accent : .secondary)
                        .contentTransition(.numericText(value: headerValue))
                }
                .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: activePoint?.id)
            }

            metricChart(
                metric: metric,
                index: index,
                points: summary.points,
                activePoint: activePoint
            )
            .frame(height: 176)
        }
        .padding(16)
        .background(Color.platformSecondarySystemGroupedBackground, in: cardShape)
        .opacity((reduceMotion || cardsAppeared) ? 1 : 0)
        .offset(y: (reduceMotion || cardsAppeared) ? 0 : 16)
        .animation(
            reduceMotion ? nil : .spring(duration: 0.52, bounce: 0.14).delay(0.08 + Double(index) * 0.06),
            value: cardsAppeared
        )
    }

    // MARK: - Chart

    private func metricChart(
        metric: AnalyticsMetric,
        index: Int,
        points: [ZoneAnalyticsPoint],
        activePoint: ZoneAnalyticsPoint?
    ) -> some View {
        let peak = peakPoint(for: metric, in: points)

        return Chart {
            ForEach(points) { point in
                if points.count >= 2 {
                    AreaMark(
                        x: .value(L10n.analyticsAxisTime, point.timestamp),
                        y: .value(metric.title, metric.value(from: point))
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                metric.tint.opacity(0.28),
                                metric.tint.opacity(0.08),
                                metric.tint.opacity(0.0)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value(L10n.analyticsAxisTime, point.timestamp),
                        y: .value(metric.title, metric.value(from: point))
                    )
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(metric.tint.gradient)
                } else {
                    PointMark(
                        x: .value(L10n.analyticsAxisTime, point.timestamp),
                        y: .value(metric.title, metric.value(from: point))
                    )
                    .symbolSize(56)
                    .foregroundStyle(metric.tint)
                }
            }

            if activePoint == nil, points.count >= 2, let peak, metric.value(from: peak) > 0 {
                PointMark(
                    x: .value(L10n.analyticsAxisTime, peak.timestamp),
                    y: .value(metric.title, metric.value(from: peak))
                )
                .symbolSize(92)
                .foregroundStyle(metric.tint.opacity(0.20))

                PointMark(
                    x: .value(L10n.analyticsAxisTime, peak.timestamp),
                    y: .value(metric.title, metric.value(from: peak))
                )
                .symbolSize(32)
                .foregroundStyle(metric.tint)
            }

            if let activePoint {
                RuleMark(x: .value(L10n.analyticsAxisTime, activePoint.timestamp))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .foregroundStyle(metric.tint.opacity(0.55))

                PointMark(
                    x: .value(L10n.analyticsAxisTime, activePoint.timestamp),
                    y: .value(metric.title, metric.value(from: activePoint))
                )
                .symbolSize(116)
                .foregroundStyle(metric.tint.opacity(0.24))

                PointMark(
                    x: .value(L10n.analyticsAxisTime, activePoint.timestamp),
                    y: .value(metric.title, metric.value(from: activePoint))
                )
                .symbolSize(46)
                .foregroundStyle(metric.tint)
            }
        }
        .chartXSelection(value: selectionBinding(for: metric, in: points))
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                if viewModel.selectedRangeDays == 1 {
                    AxisValueLabel(format: .dateTime.hour().minute(), centered: false)
                } else {
                    AxisValueLabel(format: .dateTime.month().day(), centered: false)
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4, 4]))
                    .foregroundStyle(Color.secondary.opacity(0.22))
                if metric == .bandwidth, let bytes = value.as(Double.self) {
                    AxisValueLabel {
                        Text(verbatim: ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .binary))
                            .monospacedDigit()
                    }
                } else {
                    AxisValueLabel()
                }
            }
        }
        .chartPlotStyle { plotArea in
            plotArea.mask(alignment: .leading) {
                Rectangle()
                    .scaleEffect(
                        x: reduceMotion ? 1 : chartRevealProgress,
                        y: 1,
                        anchor: .leading
                    )
                    .animation(
                        reduceMotion ? nil : .smooth(duration: 0.68, extraBounce: 0).delay(Double(index) * 0.06),
                        value: chartRevealProgress
                    )
            }
        }
    }

    // MARK: - Selection & Peak Helpers

    private func selectionBinding(
        for metric: AnalyticsMetric,
        in points: [ZoneAnalyticsPoint]
    ) -> Binding<Date?> {
        Binding(
            get: { selectedDates[metric] },
            set: { newDate in
                let previousID = selectedPoint(for: metric, in: points)?.id
                selectedDates[metric] = newDate
                let nextID = nearestPoint(to: newDate, in: points)?.id
                if nextID != nil, nextID != previousID {
                    scrubSelectionToken &+= 1
                }
            }
        )
    }

    private func selectedPoint(
        for metric: AnalyticsMetric,
        in points: [ZoneAnalyticsPoint]
    ) -> ZoneAnalyticsPoint? {
        nearestPoint(to: selectedDates[metric], in: points)
    }

    private func nearestPoint(
        to date: Date?,
        in points: [ZoneAnalyticsPoint]
    ) -> ZoneAnalyticsPoint? {
        guard let date, !points.isEmpty else { return nil }
        return points.min {
            abs($0.timestamp.timeIntervalSince(date)) < abs($1.timestamp.timeIntervalSince(date))
        }
    }

    private func peakPoint(
        for metric: AnalyticsMetric,
        in points: [ZoneAnalyticsPoint]
    ) -> ZoneAnalyticsPoint? {
        points.max { metric.value(from: $0) < metric.value(from: $1) }
    }

    // MARK: - Formatting

    @ViewBuilder
    private func formattedValueText(metric: AnalyticsMetric, value: Double) -> some View {
        if metric == .bandwidth {
            Text(verbatim: ByteCountFormatter.string(fromByteCount: Int64(value), countStyle: .binary))
        } else if value >= 1_000_000 {
            Text("\(value / 1_000_000, format: .number.precision(.fractionLength(1)))M")
        } else if value >= 1_000 {
            Text("\(value / 1_000, format: .number.precision(.fractionLength(1)))K")
        } else {
            Text(value, format: .number.precision(.fractionLength(0)))
        }
    }
}

// MARK: - Metric Enum

nonisolated private enum AnalyticsMetric: CaseIterable, Hashable {
    case requests
    case pageViews
    case visitors
    case bandwidth

    var title: String {
        switch self {
        case .requests: return L10n.analyticsMetricRequests
        case .pageViews: return L10n.analyticsMetricPageViews
        case .visitors: return L10n.analyticsMetricVisitors
        case .bandwidth: return L10n.analyticsMetricBandwidth
        }
    }

    var systemImage: String {
        switch self {
        case .requests: return "arrow.left.arrow.right"
        case .pageViews: return "doc.text.fill"
        case .visitors: return "person.2.fill"
        case .bandwidth: return "externaldrive.fill.badge.wifi"
        }
    }

    var tint: Color {
        switch self {
        case .requests: return .blue
        case .pageViews: return .indigo
        case .visitors: return .teal
        case .bandwidth: return .orange
        }
    }

    func value(from point: ZoneAnalyticsPoint) -> Double {
        switch self {
        case .requests: return point.requests
        case .pageViews: return point.pageViews
        case .visitors: return point.visitors
        case .bandwidth: return point.bandwidth
        }
    }

    func total(from summary: ZoneAnalyticsSummary) -> Double {
        switch self {
        case .requests: return summary.requests
        case .pageViews: return summary.pageViews
        case .visitors: return summary.visitors
        case .bandwidth: return summary.bandwidth
        }
    }
}
