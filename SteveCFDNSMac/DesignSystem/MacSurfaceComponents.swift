import SwiftUI

/// High-contrast, non-glass KPI metric tile with smooth numeric roll transitions,
/// staggered entrance reveal, and subtle icon/hover response for analytics and overview dashboards.
struct MacKPITile: View {
    let title: String
    let value: String
    var numericValue: Double? = nil
    var subtitle: String?
    let systemImage: String
    var tint: Color = .accentColor
    var animationDelay: Double = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appearsActive) private var appearsActive
    @State private var isAppeared = false
    @State private var isHovered = false
    @State private var updatePulse = 0

    private var effectiveTint: Color {
        appearsActive ? tint : .secondary
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(effectiveTint)
                    .symbolEffect(
                        .bounce.byLayer,
                        value: reduceMotion ? 0 : updatePulse
                    )
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Group {
                if let numericValue {
                    Text(value)
                        .contentTransition(.numericText(value: numericValue))
                } else {
                    Text(value)
                        .contentTransition(.numericText())
                }
            }
            .font(.title2.weight(.semibold))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .animation(
                reduceMotion ? nil : .spring(duration: 0.5, bounce: 0.14),
                value: value
            )

            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.tertiary)
                    .contentTransition(.numericText())
                    .animation(
                        reduceMotion ? nil : .easeOut(duration: 0.28),
                        value: subtitle
                    )
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(
                    isHovered ? effectiveTint.opacity(0.35) : Color(nsColor: .separatorColor).opacity(0.55),
                    lineWidth: isHovered ? 1 : 0.75
                )
        )
        .opacity(isAppeared || reduceMotion ? 1 : 0)
        .offset(y: (isAppeared || reduceMotion) ? 0 : 8)
        .onAppear {
            guard !isAppeared else { return }
            if reduceMotion {
                isAppeared = true
            } else {
                withAnimation(.spring(duration: 0.45, bounce: 0.14).delay(animationDelay)) {
                    isAppeared = true
                }
            }
        }
        .onChange(of: value) { _, _ in
            if isAppeared {
                updatePulse &+= 1
            }
        }
        .onHover { hovering in
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.16)) {
                isHovered = hovering
            }
        }
    }
}

/// Monospaced key-value row with one-click copy action for inspectors and overview forms.
struct MacCopyableValueRow: View {
    let label: String
    let value: String
    var monospaced: Bool = true
    var onCopied: (() -> Void)?

    @State private var didCopy = false

    var body: some View {
        LabeledContent(label) {
            HStack(spacing: 6) {
                Text(value)
                    .font(monospaced ? .callout.monospaced() : .callout)
                    .foregroundStyle(.primary)
                    .textSelection(.enabled)
                    .lineLimit(1)
                    .truncationMode(.middle)

                Button {
                    MacClipboard.copy(value)
                    didCopy = true
                    onCopied?()
                    Task {
                        try? await Task.sleep(for: .seconds(1.4))
                        didCopy = false
                    }
                } label: {
                    Image(systemName: didCopy ? "checkmark" : "doc.on.doc")
                        .font(.caption)
                        .foregroundStyle(didCopy ? .green : .secondary)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.borderless)
                .help(String(localized: "common.copy", defaultValue: "复制"))
                .accessibilityLabel(String(localized: "common.copy", defaultValue: "复制"))
            }
        }
    }
}

/// Subtle stale-cache warning strip for workspaces backed by SwiftData offline cache.
struct MacStaleCacheBanner: View {
    let onRefresh: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "clock.badge.exclamationmark")
                .foregroundStyle(.orange)
            Text(String(localized: "mac.cache.stale.notice", defaultValue: "当前显示的是本地缓存数据，网络恢复后可刷新同步。"))
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer(minLength: 8)
            Button(String(localized: "common.refresh", defaultValue: "刷新"), action: onRefresh)
                .buttonStyle(.bordered)
                .controlSize(.small)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.orange.opacity(0.08))
    }
}

/// Compact selectable filter pill with animated numeric count and tactile spring response.
struct MacFilterPillButton: View {
    let title: String
    var systemImage: String? = nil
    var count: Int?
    let isSelected: Bool
    var tint: Color = .accentColor
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appearsActive) private var appearsActive
    @State private var isHovered = false
    @State private var selectPulse = 0

    var body: some View {
        let effectiveTint = appearsActive ? tint : Color.secondary

        Button {
            withAnimation(reduceMotion ? nil : .spring(duration: 0.28, bounce: 0.2)) {
                selectPulse &+= 1
                action()
            }
        } label: {
            HStack(spacing: 4.5) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.caption2.weight(.semibold))
                        .symbolVariant(isSelected ? .fill : .none)
                        .symbolEffect(
                            .bounce.up.byLayer,
                            value: (isSelected && !reduceMotion) ? selectPulse : 0
                        )
                }
                Text(title)
                    .font(.caption.weight(isSelected ? .semibold : .medium))
                    .lineLimit(1)
                if let count {
                    Text("\(count)")
                        .font(.caption2.monospacedDigit().weight(.semibold))
                        .contentTransition(.numericText(value: Double(count)))
                        .animation(
                            reduceMotion ? nil : .spring(duration: 0.34, bounce: 0.14),
                            value: count
                        )
                        .foregroundStyle(isSelected ? (appearsActive ? Color.white.opacity(0.92) : .primary) : .secondary)
                        .padding(.horizontal, 4.5)
                        .padding(.vertical, 0.5)
                        .background(
                            isSelected
                                ? (appearsActive ? Color.white.opacity(0.22) : Color.primary.opacity(0.1))
                                : Color.primary.opacity(0.07),
                            in: Capsule()
                        )
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4.5)
            .background {
                if isSelected {
                    Capsule()
                        .fill(appearsActive ? effectiveTint : Color.primary.opacity(0.14))
                } else {
                    Capsule()
                        .fill(isHovered ? effectiveTint.opacity(0.1) : Color.primary.opacity(0.055))
                }
            }
            .overlay(
                Capsule()
                    .strokeBorder(
                        isSelected
                            ? Color.clear
                            : (isHovered ? effectiveTint.opacity(0.25) : Color.clear),
                        lineWidth: 0.75
                    )
            )
            .foregroundStyle(isSelected ? (appearsActive ? Color.white : Color.primary) : (isHovered ? effectiveTint : Color.primary))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .animation(reduceMotion ? nil : .spring(duration: 0.28, bounce: 0.18), value: isSelected)
        .onHover { hovering in
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.12)) {
                isHovered = hovering
            }
        }
    }
}

/// Shared centered loading placeholder for macOS workspaces.
struct MacWorkspaceLoadingView: View {
    var message: String = L10n.loading

    var body: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Standard non-glass card wrapper for structured chart or table panels.
struct MacContentPanel<HeaderAccessory: View, Content: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder let headerAccessory: () -> HeaderAccessory
    @ViewBuilder let content: () -> Content

    init(
        title: String,
        subtitle: String? = nil,
        @ViewBuilder headerAccessory: @escaping () -> HeaderAccessory = { EmptyView() },
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.headerAccessory = headerAccessory
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 8)
                headerAccessory()
            }

            content()
        }
        .padding(16)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(.separator.opacity(0.55), lineWidth: 0.75)
        )
    }
}
