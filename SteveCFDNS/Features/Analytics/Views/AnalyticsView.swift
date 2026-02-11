import SwiftUI
import Charts

// MARK: - Analytics View

struct AnalyticsView: View {
    @State private var viewModel: AnalyticsViewModel

    init(repository: AnalyticsRepository) {
        _viewModel = State(initialValue: AnalyticsViewModel(repository: repository))
    }

    var body: some View {
        List {
            rangeSection

            if let summary = viewModel.summary {
                ForEach(AnalyticsMetric.allCases, id: \.self) { metric in
                    trendSection(metric: metric, summary: summary)
                }
            } else if viewModel.isLoading {
                ForEach(0..<4, id: \.self) { _ in
                    Section {
                        SkeletonAnalyticsCard()
                            .listRowInsets(EdgeInsets())
                    }
                }
            } else {
                Section {
                    ContentUnavailableView(
                        L10n.analyticsEmpty,
                        systemImage: "chart.xyaxis.line",
                        description: Text(L10n.analyticsTryAnotherRange)
                    )
                }
            }
        }
        .navigationTitle(L10n.analyticsTitle)
        .task {
            await viewModel.load()
        }
        .refreshable {
            await viewModel.load()
        }
        .safeAreaInset(edge: .bottom) {
            if viewModel.showError, let message = viewModel.errorMessage {
                ErrorBannerView(
                    message: message,
                    actionTitle: L10n.retry,
                    action: { Task { await viewModel.load() } },
                    onDismiss: { viewModel.clearError() }
                )
            }
        }
    }

    // MARK: - Sections

    private var rangeSection: some View {
        Section(L10n.analyticsSectionRange) {
            Picker(L10n.analyticsSectionRange, selection: $viewModel.selectedRangeDays) {
                Text(L10n.analyticsRange1d).tag(1)
                Text(L10n.analyticsRange7d).tag(7)
                Text(L10n.analyticsRange30d).tag(30)
            }
            .pickerStyle(.segmented)
            .onChange(of: viewModel.selectedRangeDays) { _, _ in
                Task { await viewModel.load() }
            }
        }
    }

    private func trendSection(metric: AnalyticsMetric, summary: ZoneAnalyticsSummary) -> some View {
        Section {
            metricChart(metric: metric, points: summary.points)
                .frame(height: 180)
                .padding(.vertical, 4)
        } header: {
            LabeledContent {
                Text(formattedTotal(metric: metric, summary: summary))
                    .monospacedDigit()
                    .font(.callout.weight(.medium))
                    .foregroundStyle(.primary)
            } label: {
                Text(metric.title)
            }
        }
    }

    // MARK: - Chart

    private func metricChart(metric: AnalyticsMetric, points: [ZoneAnalyticsPoint]) -> some View {
        let sorted = points.sorted { $0.timestamp < $1.timestamp }

        return Chart(sorted) { point in
            LineMark(
                x: .value(L10n.analyticsAxisTime, point.timestamp),
                y: .value(metric.title, metric.value(from: point))
            )
            .interpolationMethod(.catmullRom)

            AreaMark(
                x: .value(L10n.analyticsAxisTime, point.timestamp),
                y: .value(metric.title, metric.value(from: point))
            )
            .foregroundStyle(.linearGradient(
                colors: [.accentColor.opacity(0.2), .clear],
                startPoint: .top,
                endPoint: .bottom
            ))
            .interpolationMethod(.catmullRom)
        }
        .chartXAxis {
            AxisMarks(values: .automatic) { _ in
                AxisTick()
                AxisValueLabel(format: .dateTime.month().day(), centered: false)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading)
        }
    }

    // MARK: - Formatting

    private func formattedTotal(metric: AnalyticsMetric, summary: ZoneAnalyticsSummary) -> String {
        let value = metric.total(from: summary)
        if metric == .bandwidth {
            return ByteCountFormatter.string(fromByteCount: Int64(value), countStyle: .binary)
        }
        if value >= 1_000_000 {
            return String(format: "%.1fM", value / 1_000_000)
        }
        if value >= 1_000 {
            return String(format: "%.1fK", value / 1_000)
        }
        return String(format: "%.0f", value)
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
