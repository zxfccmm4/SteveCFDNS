import SwiftUI

struct StaleCacheBannerView: View {
    let onRetry: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "icloud.slash")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.orange)
                .accessibilityHidden(true)

            Text(L10n.staleCacheNotice)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            Spacer(minLength: 8)

            Button(L10n.retry, action: onRetry)
                .buttonStyle(.bordered)
                .controlSize(.small)
                .tint(.orange)
                .accessibilityLabel(L10n.retry)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .contain)
    }
}
