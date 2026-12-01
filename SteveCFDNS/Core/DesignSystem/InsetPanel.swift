import SwiftUI

struct InsetPanel<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(DesignTokens.Spacing.medium)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Color.platformSecondarySystemGroupedBackground,
                in: RoundedRectangle(cornerRadius: DesignTokens.Radius.card, style: .continuous)
            )
    }
}

/// Authentic Apple Settings-style rounded-square icon badge (29x29 default on iOS, 24x24 on macOS).
/// Uses a solid semantic gradient fill with a crisp white SF Symbol glyph.
struct NativeFeatureIconBadge: View {
    let systemName: String
    let tint: Color
    var size: CGFloat

    private static var defaultSize: CGFloat {
        #if os(macOS)
        24
        #else
        29
        #endif
    }

    init(systemName: String, tint: Color, size: CGFloat? = nil) {
        self.systemName = systemName
        self.tint = tint
        self.size = size ?? Self.defaultSize
    }

    init(systemImage: String, tint: Color, size: CGFloat? = nil) {
        self.systemName = systemImage
        self.tint = tint
        self.size = size ?? Self.defaultSize
    }

    private var effectiveTint: Color {
        tint == .secondary ? .gray : tint
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.23, style: .continuous)

        ZStack {
            shape
                .fill(effectiveTint.gradient)

            Image(systemName: systemName)
                .font(.system(size: size * 0.50, weight: .semibold))
                .foregroundStyle(.white)
                .symbolRenderingMode(.monochrome)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Apple Settings-style navigation / preference row with a 29pt icon badge, crisp title, and optional subtitle or trailing value.
struct NativeNavigationRowLabel: View {
    let title: String
    let subtitle: String?
    let systemImage: String
    var tint: Color = .accentColor
    var trailingValue: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            NativeFeatureIconBadge(systemName: systemImage, tint: tint)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .alignmentGuide(.listRowSeparatorLeading) { dimensions in
                dimensions[.leading]
            }

            if let trailingValue, !trailingValue.isEmpty {
                Spacer(minLength: 8)
                Text(trailingValue)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 1)
    }
}

/// Apple Settings -> General -> About style tap-to-copy metadata row.
struct CopyableValueRow: View {
    let label: String
    let value: String
    var monospaced: Bool = true
    @State private var copyTrigger = 0
    @State private var copied = false

    var body: some View {
        Button {
            copyToPasteboard(value)
            copyTrigger += 1
            withAnimation(.snappy(duration: 0.2)) {
                copied = true
            }
        } label: {
            LabeledContent {
                HStack(spacing: 6) {
                    Text(value)
                        .font(monospaced ? .callout.monospaced() : .callout)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Image(systemName: copied ? "checkmark.circle.fill" : "doc.on.doc")
                        .font(.caption2)
                        .foregroundStyle(copied ? AnyShapeStyle(.green) : AnyShapeStyle(.tertiary))
                        .contentTransition(.symbolEffect(.replace))
                }
            } label: {
                Text(label)
                    .foregroundStyle(.primary)
            }
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.success, trigger: copyTrigger)
        .task(id: copyTrigger) {
            guard copyTrigger > 0 else { return }
            try? await Task.sleep(for: .seconds(1.4))
            guard !Task.isCancelled else { return }
            withAnimation(.snappy(duration: 0.2)) {
                copied = false
            }
        }
    }

    private func copyToPasteboard(_ text: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }
}
