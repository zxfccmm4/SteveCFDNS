import SwiftUI

struct ErrorBannerView: View {
    let message: String
    let actionTitle: String?
    let action: (() -> Void)?
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .accessibilityHidden(true)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .lineLimit(2)

            Spacer(minLength: 8)

            if let actionTitle, let action {
                Button(actionTitle) {
                    action()
                }
                .font(.subheadline.weight(.semibold))
                .adaptiveProminentButtonStyle()
            }

            Button {
                onDismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.semibold))
                    .frame(
                        minWidth: DesignTokens.Size.minimumTapTarget,
                        minHeight: DesignTokens.Size.minimumTapTarget
                    )
                    .contentShape(Rectangle())
            }
            .adaptiveBorderlessButtonStyle()
            .accessibilityLabel(L10n.close)
        }
        .padding(.horizontal, DesignTokens.Spacing.small)
        .padding(.vertical, 10)
        .adaptiveGlassBackground(
            in: RoundedRectangle(cornerRadius: DesignTokens.Radius.medium, style: .continuous),
            fallback: Color.orange.opacity(0.12)
        )
        .padding(.horizontal, DesignTokens.Spacing.small)
        .padding(.bottom, DesignTokens.Spacing.xSmall)
    }
}
