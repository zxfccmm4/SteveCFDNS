import SwiftUI

struct ZoneStatusSummary: View {
    let status: ZoneStatus
    let planTitle: String?

    @ScaledMetric(relativeTo: .subheadline) private var dotSize: CGFloat = 6

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(ZoneStatusBadge.tint(for: status))
                .frame(width: min(dotSize, 10), height: min(dotSize, 10))
                .accessibilityHidden(true)

            Text(ZoneStatusBadge.title(for: status))
                .foregroundStyle(.secondary)

            if let planTitle, !planTitle.isEmpty {
                Text("·")
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
                Text(planTitle)
                    .foregroundStyle(.secondary)
            }
        }
        .font(.subheadline)
        .lineLimit(1)
    }
}
