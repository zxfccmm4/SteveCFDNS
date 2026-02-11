import SwiftUI
import WidgetKit

struct ZoneStatusEntry: TimelineEntry {
    let date: Date
    let zoneName: String
    let status: String
    let lastUpdated: Date
}

struct ZoneStatusProvider: TimelineProvider {
    func placeholder(in context: Context) -> ZoneStatusEntry {
        ZoneStatusEntry(date: Date(), zoneName: "example.com", status: "active", lastUpdated: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (ZoneStatusEntry) -> Void) {
        completion(entryFromStore())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ZoneStatusEntry>) -> Void) {
        let entry = entryFromStore()
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func entryFromStore() -> ZoneStatusEntry {
        if let snapshot = WidgetSharedStore.loadZoneSnapshot() {
            return ZoneStatusEntry(
                date: Date(),
                zoneName: snapshot.name,
                status: snapshot.status,
                lastUpdated: snapshot.updatedAt
            )
        }

        return ZoneStatusEntry(date: Date(), zoneName: "未配置", status: "unknown", lastUpdated: Date())
    }
}

struct ZoneStatusWidgetView: View {
    let entry: ZoneStatusEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Zone 状态", systemImage: "globe")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(entry.zoneName)
                .font(.headline)
                .lineLimit(1)

            Text(entry.status.capitalized)
                .font(.title3.bold())
                .foregroundStyle(statusColor)

            Spacer()

            Text(entry.lastUpdated, style: .time)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding()
    }

    private var statusColor: Color {
        switch entry.status.lowercased() {
        case "active": return .green
        case "pending", "initializing": return .orange
        case "moved": return .blue
        case "deleted", "deactivated": return .red
        default: return .secondary
        }
    }
}

struct ZoneStatusWidget: Widget {
    let kind = "ZoneStatusWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ZoneStatusProvider()) { entry in
            ZoneStatusWidgetView(entry: entry)
        }
        .configurationDisplayName("Zone Status")
        .description("显示指定 Zone 的当前状态")
        .supportedFamilies([.systemSmall])
    }
}
