import SwiftUI
import WidgetKit

struct TrafficOverviewEntry: TimelineEntry {
    let date: Date
    let requests24h: Double
    let points: [Double]
    let lastUpdated: Date
}

struct TrafficOverviewProvider: TimelineProvider {
    func placeholder(in context: Context) -> TrafficOverviewEntry {
        TrafficOverviewEntry(date: Date(), requests24h: 12345, points: [300, 500, 400, 800, 900, 1100], lastUpdated: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (TrafficOverviewEntry) -> Void) {
        completion(entryFromStore())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TrafficOverviewEntry>) -> Void) {
        let entry = entryFromStore()
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func entryFromStore() -> TrafficOverviewEntry {
        if let snapshot = WidgetSharedStore.loadTrafficSnapshot() {
            return TrafficOverviewEntry(
                date: Date(),
                requests24h: snapshot.requests24h,
                points: snapshot.points,
                lastUpdated: snapshot.updatedAt
            )
        }
        return TrafficOverviewEntry(date: Date(), requests24h: 0, points: [], lastUpdated: Date())
    }
}

struct TrafficOverviewWidgetView: View {
    let entry: TrafficOverviewEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("24h 请求", systemImage: "chart.xyaxis.line")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(formattedRequests)
                .font(.title2.bold())

            MiniSparkline(points: entry.points)
                .frame(height: 38)

            Spacer()

            Text(entry.lastUpdated, style: .time)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding()
    }

    private var formattedRequests: String {
        let value = entry.requests24h
        if value >= 1_000_000 { return String(format: "%.1fM", value / 1_000_000) }
        if value >= 1_000 { return String(format: "%.1fK", value / 1_000) }
        return String(format: "%.0f", value)
    }
}

private struct MiniSparkline: View {
    let points: [Double]

    var body: some View {
        GeometryReader { geo in
            let normalized = normalize(points)
            Path { path in
                guard !normalized.isEmpty else { return }
                let step = geo.size.width / CGFloat(max(normalized.count - 1, 1))
                path.move(to: CGPoint(x: 0, y: geo.size.height * (1 - normalized[0])))
                for (index, value) in normalized.enumerated() where index > 0 {
                    path.addLine(to: CGPoint(x: CGFloat(index) * step, y: geo.size.height * (1 - value)))
                }
            }
            .stroke(.blue, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        }
    }

    private func normalize(_ points: [Double]) -> [CGFloat] {
        guard let min = points.min(), let max = points.max(), max > min else {
            return points.map { _ in 0.5 }
        }
        return points.map { CGFloat(($0 - min) / (max - min)) }
    }
}

struct TrafficOverviewWidget: Widget {
    let kind = "TrafficOverviewWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TrafficOverviewProvider()) { entry in
            TrafficOverviewWidgetView(entry: entry)
        }
        .configurationDisplayName("Traffic Overview")
        .description("显示最近 24 小时请求趋势")
        .supportedFamilies([.systemMedium])
    }
}
