import SwiftUI

// MARK: - Native Loading Placeholders

/// Uses SwiftUI's native redacted treatment instead of a custom shimmer layer.
/// The placeholder content keeps the same layout rhythm as the real row while
/// automatically adapting to Dynamic Type, dark mode, and accessibility.
struct SkeletonZoneRow: View {
    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(.quaternary)
                .frame(width: 29, height: 29)
            VStack(alignment: .leading, spacing: 3) {
                Text("example.com")
                    .font(.body.weight(.medium))
                Text("Active · Free")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 2)
        .redacted(reason: .placeholder)
        .accessibilityHidden(true)
    }
}

struct SkeletonDNSRow: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("A")
                    .font(.caption.weight(.semibold))
                Text("www.example.com")
                    .font(.body)
                Spacer()
            }
            Text("192.0.2.1")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .redacted(reason: .placeholder)
        .accessibilityHidden(true)
    }
}

struct SkeletonAnalyticsCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Analytics")
                .font(.headline)
            Text("1,234 requests")
                .font(.title2.weight(.semibold))
            RoundedRectangle(cornerRadius: DesignTokens.Radius.card, style: .continuous)
                .fill(.quaternary)
                .frame(height: 120)
        }
        .redacted(reason: .placeholder)
        .accessibilityHidden(true)
    }
}
