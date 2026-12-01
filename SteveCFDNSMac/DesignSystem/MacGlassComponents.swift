import SwiftUI

/// Subtle tactile spring press style shared across macOS 26 Liquid Glass pickers and category pills.
struct MacTactileScaleButtonStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.94

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
            .animation(
                reduceMotion ? nil : .spring(duration: 0.18, bounce: 0.25),
                value: configuration.isPressed
            )
    }
}

/// Apple Mail (macOS 26 Tahoe) inspired expanding Liquid Glass category picker.
///
/// The active category smoothly expands into a vivid tinted Liquid Glass pill showing its
/// filled SF Symbol, bold title, and animated count badge, while unselected categories collapse
/// into compact interactive Liquid Glass icon capsules (or stay expanded when `collapsesUnselected` is false).
struct MacMailCategoryPicker<Item: Hashable & Identifiable>: View {
    let items: [Item]
    @Binding var selection: Item
    let title: (Item) -> String
    let systemImage: (Item) -> String
    var tint: (Item) -> Color = { _ in .accentColor }
    var badgeCount: ((Item) -> Int?)? = nil
    var collapsesUnselected: Bool = true
    var fillWidth: Bool = false
    var controlSize: ControlSize = .regular

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appearsActive) private var appearsActive
    @Namespace private var glassNamespace
    @State private var hoveredID: Item.ID?
    @State private var selectionPulse = 0

    private var spacing: CGFloat {
        controlSize == .small ? 5 : 6
    }

    private var iconFont: Font {
        controlSize == .small ? .caption.weight(.semibold) : .callout.weight(.semibold)
    }

    private var titleFont: Font {
        controlSize == .small ? .caption.weight(.semibold) : .callout.weight(.semibold)
    }

    private var verticalPadding: CGFloat {
        controlSize == .small ? 5.5 : 7
    }

    private var expandedHorizontalPadding: CGFloat {
        controlSize == .small ? 10 : 13
    }

    private var collapsedHorizontalPadding: CGFloat {
        controlSize == .small ? 8.5 : 10.5
    }

    private var morphAnimation: Animation {
        reduceMotion
            ? .linear(duration: 0.01)
            : .spring(duration: 0.38, bounce: 0.24)
    }

    var body: some View {
        GlassEffectContainer(spacing: spacing) {
            HStack(spacing: spacing) {
                ForEach(items) { item in
                    categoryPill(for: item)
                }
            }
            .animation(morphAnimation, value: selection)
        }
        .onChange(of: selection) { _, _ in
            selectionPulse &+= 1
        }
    }

    private func categoryPill(for item: Item) -> some View {
        let isSelected = selection == item
        let isHovered = hoveredID == item.id
        let accent = appearsActive ? tint(item) : Color.secondary
        let badge = badgeCount?(item)
        let showLabel = isSelected || !collapsesUnselected
        let activeForeground: Color = appearsActive ? .white : .primary

        return Button {
            guard selection != item else {
                selectionPulse &+= 1
                return
            }
            withAnimation(morphAnimation) {
                selection = item
            }
        } label: {
            HStack(spacing: controlSize == .small ? 4.5 : 6) {
                Image(systemName: systemImage(item))
                    .font(iconFont)
                    .symbolVariant(isSelected ? .fill : .none)
                    .contentTransition(.symbolEffect(.replace))
                    .symbolEffect(
                        .bounce.up.byLayer,
                        value: (isSelected && !reduceMotion) ? selectionPulse : 0
                    )
                    .foregroundStyle(
                        isSelected
                            ? activeForeground
                            : (isHovered ? accent : Color.secondary)
                    )

                if showLabel {
                    Text(title(item))
                        .font(titleFont)
                        .foregroundStyle(isSelected ? activeForeground : Color.primary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .transition(
                            reduceMotion
                                ? .opacity
                                : .asymmetric(
                                    insertion: .opacity.combined(with: .scale(scale: 0.84, anchor: .leading)),
                                    removal: .opacity
                                )
                        )

                    if let badge, badge > 0 {
                        Text("\(badge)")
                            .font(.caption2.monospacedDigit().weight(.bold))
                            .contentTransition(.numericText(value: Double(badge)))
                            .animation(
                                reduceMotion ? nil : .spring(duration: 0.36, bounce: 0.14),
                                value: badge
                            )
                            .foregroundStyle(isSelected ? activeForeground : accent)
                            .padding(.horizontal, 5.5)
                            .padding(.vertical, 1.5)
                            .background(
                                isSelected
                                    ? (appearsActive ? Color.white.opacity(0.24) : Color.primary.opacity(0.1))
                                    : accent.opacity(0.15),
                                in: Capsule()
                            )
                            .fixedSize(horizontal: true, vertical: false)
                            .transition(.opacity.combined(with: .scale(scale: 0.78)))
                    }
                }
            }
            .padding(.horizontal, showLabel ? expandedHorizontalPadding : collapsedHorizontalPadding)
            .padding(.vertical, verticalPadding)
            .frame(maxWidth: (fillWidth && isSelected) ? .infinity : nil)
            .frame(minWidth: (!showLabel && fillWidth) ? (controlSize == .small ? 32 : 38) : nil)
            .glassEffect(
                isSelected
                    ? .regular.tint(appearsActive ? accent.opacity(0.82) : Color.secondary.opacity(0.28)).interactive()
                    : .regular.tint(isHovered && appearsActive ? accent.opacity(0.16) : nil).interactive(),
                in: Capsule()
            )
            .glassEffectID(item.id, in: glassNamespace)
            .overlay(alignment: .topTrailing) {
                if !showLabel, let badge, badge > 0 {
                    Circle()
                        .fill(accent)
                        .frame(width: 6.5, height: 6.5)
                        .overlay(
                            Circle()
                                .strokeBorder(Color(nsColor: .windowBackgroundColor).opacity(0.85), lineWidth: 1)
                        )
                        .offset(x: -1.5, y: 1.5)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .help(badge.flatMap { $0 > 0 ? "\(title(item)) (\($0))" : nil } ?? title(item))
        .accessibilityLabel(title(item))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .onHover { hovering in
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.14)) {
                hoveredID = hovering ? item.id : (hoveredID == item.id ? nil : hoveredID)
            }
        }
    }
}

/// macOS 26 Liquid Glass morphing segmented switcher for floating headers and range selectors.
/// Uses a spring-driven sliding capsule with optional semantic tinting, symbol bounce, and animated counts.
struct MacGlassSegmentedControl<Item: Hashable & Identifiable>: View {
    let items: [Item]
    @Binding var selection: Item
    let title: (Item) -> String
    var systemImage: ((Item) -> String)? = nil
    var tint: ((Item) -> Color)? = nil
    var badgeCount: ((Item) -> Int?)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appearsActive) private var appearsActive
    @Namespace private var pillNamespace
    @State private var hoveredID: Item.ID?
    @State private var selectionPulse = 0

    private var slideAnimation: Animation {
        reduceMotion
            ? .linear(duration: 0.01)
            : .spring(duration: 0.34, bounce: 0.22)
    }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(items) { item in
                let isSelected = selection == item
                let isHovered = hoveredID == item.id
                let badge = badgeCount?(item)
                let rawAccent = tint?(item)
                let accent = appearsActive ? rawAccent : nil

                Button {
                    withAnimation(slideAnimation) {
                        selection = item
                        selectionPulse &+= 1
                    }
                } label: {
                    HStack(spacing: 5) {
                        if let icon = systemImage?(item) {
                            Image(systemName: icon)
                                .font(.callout.weight(isSelected ? .semibold : .regular))
                                .symbolVariant(isSelected ? .fill : .none)
                                .contentTransition(.symbolEffect(.replace))
                                .symbolEffect(
                                    .bounce.up.byLayer,
                                    value: (isSelected && !reduceMotion) ? selectionPulse : 0
                                )
                        }
                        Text(title(item))
                            .font(.callout.weight(isSelected ? .semibold : .medium))
                            .lineLimit(1)
                        if let badge, badge > 0 {
                            Text("\(badge)")
                                .font(.caption2.monospacedDigit().weight(.semibold))
                                .contentTransition(.numericText(value: Double(badge)))
                                .animation(
                                    reduceMotion ? nil : .spring(duration: 0.36, bounce: 0.14),
                                    value: badge
                                )
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(
                                    isSelected
                                        ? (accent != nil ? Color.white.opacity(0.24) : Color.primary.opacity(0.1))
                                        : Color.primary.opacity(0.08),
                                    in: Capsule()
                                )
                                .foregroundStyle(
                                    isSelected
                                        ? (accent != nil ? Color.white : Color.primary)
                                        : Color.secondary
                                )
                        }
                    }
                    .foregroundStyle(
                        isSelected
                            ? (accent != nil ? Color.white : Color.primary)
                            : (isHovered ? Color.primary : Color.secondary)
                    )
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background {
                        if isSelected {
                            if let accent {
                                Capsule()
                                    .fill(accent.opacity(0.86))
                                    .matchedGeometryEffect(id: "active-glass-segment", in: pillNamespace)
                            } else {
                                Capsule()
                                    .fill(Color.primary.opacity(0.12))
                                    .matchedGeometryEffect(id: "active-glass-segment", in: pillNamespace)
                            }
                        } else if isHovered {
                            Capsule()
                                .fill(Color.primary.opacity(0.06))
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .onHover { hovering in
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.12)) {
                        hoveredID = hovering ? item.id : (hoveredID == item.id ? nil : hoveredID)
                    }
                }
            }
        }
        .padding(3)
        .glassEffect(.regular, in: Capsule())
        .animation(slideAnimation, value: selection)
        .onChange(of: selection) { _, _ in
            selectionPulse &+= 1
        }
    }
}

/// Crisp Apple-native sliding pill selector for inline workspace filters, forms, and sheets.
/// Features Mail-inspired spring bounce, optional semantic color tinting, symbol bounce, and animated counts.
struct MacPillSelector<Item: Hashable & Identifiable>: View {
    let items: [Item]
    @Binding var selection: Item
    let title: (Item) -> String
    var systemImage: ((Item) -> String)? = nil
    var tint: ((Item) -> Color)? = nil
    var badgeCount: ((Item) -> Int?)? = nil
    var controlSize: ControlSize = .regular

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var selectorNamespace
    @State private var hoveredID: Item.ID?
    @State private var selectionPulse = 0

    private var horizontalPadding: CGFloat {
        controlSize == .small ? 9.5 : 11.5
    }

    private var verticalPadding: CGFloat {
        controlSize == .small ? 4.5 : 5.5
    }

    private var textFont: Font {
        controlSize == .small ? .caption : .callout
    }

    private var slideAnimation: Animation {
        reduceMotion
            ? .linear(duration: 0.01)
            : .spring(duration: 0.32, bounce: 0.2)
    }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(items) { item in
                let isSelected = selection == item
                let isHovered = hoveredID == item.id
                let customTint = tint?(item)
                let itemTint = customTint ?? .primary
                let badge = badgeCount?(item)

                Button {
                    withAnimation(slideAnimation) {
                        selection = item
                        selectionPulse &+= 1
                    }
                } label: {
                    HStack(spacing: 4.5) {
                        if let icon = systemImage?(item) {
                            Image(systemName: icon)
                                .font(controlSize == .small ? .caption2.weight(.semibold) : .caption.weight(.semibold))
                                .symbolVariant(isSelected ? .fill : .none)
                                .contentTransition(.symbolEffect(.replace))
                                .symbolEffect(
                                    .bounce.up.byLayer,
                                    value: (isSelected && !reduceMotion) ? selectionPulse : 0
                                )
                        }
                        Text(title(item))
                            .font(textFont.weight(isSelected ? .semibold : .medium))
                            .lineLimit(1)
                        if let badge, badge > 0 {
                            Text("\(badge)")
                                .font(.caption2.monospacedDigit().weight(.semibold))
                                .contentTransition(.numericText(value: Double(badge)))
                                .animation(
                                    reduceMotion ? nil : .spring(duration: 0.34, bounce: 0.14),
                                    value: badge
                                )
                                .foregroundStyle(isSelected ? itemTint : .secondary)
                                .padding(.horizontal, 4.5)
                                .padding(.vertical, 0.5)
                                .background(
                                    isSelected ? itemTint.opacity(0.14) : Color.primary.opacity(0.07),
                                    in: Capsule()
                                )
                        }
                    }
                    .foregroundStyle(isSelected ? itemTint : (isHovered ? .primary : .secondary))
                    .padding(.horizontal, horizontalPadding)
                    .padding(.vertical, verticalPadding)
                    .background {
                        if isSelected {
                            Capsule()
                                .fill(Color(nsColor: .controlBackgroundColor))
                                .overlay {
                                    if let customTint, customTint != .primary {
                                        Capsule()
                                            .fill(customTint.opacity(0.1))
                                    }
                                }
                                .shadow(color: .black.opacity(0.09), radius: 3, y: 1.5)
                                .overlay(
                                    Capsule()
                                        .strokeBorder(
                                            (customTint != nil && customTint != .primary)
                                                ? (customTint ?? .primary).opacity(0.28)
                                                : Color.primary.opacity(0.09),
                                            lineWidth: 0.6
                                        )
                                )
                                .matchedGeometryEffect(id: "active-pill", in: selectorNamespace)
                        } else if isHovered {
                            Capsule()
                                .fill(Color.primary.opacity(0.055))
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(MacTactileScaleButtonStyle(pressedScale: 0.96))
                .onHover { hovering in
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.12)) {
                        hoveredID = hovering ? item.id : (hoveredID == item.id ? nil : hoveredID)
                    }
                }
            }
        }
        .padding(3)
        .background(Color.primary.opacity(0.055), in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(Color.primary.opacity(0.07), lineWidth: 0.5)
        )
        .animation(slideAnimation, value: selection)
        .onChange(of: selection) { _, _ in
            selectionPulse &+= 1
        }
    }
}

/// Interactive horizontal chip picker for high-frequency choices (e.g., DNS record types, TTL presets)
/// with spring-animated selection morphing and an optional overflow menu for uncommon values.
struct MacQuickChipPicker<Item: Hashable & Identifiable>: View {
    let quickItems: [Item]
    var moreItems: [Item] = []
    @Binding var selection: Item
    let title: (Item) -> String
    var tint: ((Item) -> Color)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appearsActive) private var appearsActive
    @Namespace private var chipNamespace
    @State private var hoveredID: Item.ID?

    private var selectedIsInMore: Bool {
        !quickItems.contains(selection) && moreItems.contains(selection)
    }

    private var springAnimation: Animation {
        reduceMotion ? .linear(duration: 0.01) : .spring(duration: 0.3, bounce: 0.2)
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(quickItems) { item in
                    chipButton(for: item)
                }

                if selectedIsInMore {
                    chipButton(for: selection)
                }

                if !moreItems.isEmpty {
                    Menu {
                        Picker(
                            String(localized: "mac.picker.more", defaultValue: "更多"),
                            selection: Binding(
                                get: { selection },
                                set: { newValue in
                                    withAnimation(springAnimation) {
                                        selection = newValue
                                    }
                                }
                            )
                        ) {
                            ForEach(moreItems) { item in
                                Text(title(item)).tag(item)
                            }
                        }
                        .pickerStyle(.inline)
                    } label: {
                        HStack(spacing: 3) {
                            Text(String(localized: "mac.picker.more", defaultValue: "更多"))
                                .font(.caption.weight(.medium))
                            Image(systemName: "chevron.down")
                                .font(.caption2.weight(.semibold))
                        }
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4.5)
                        .background(Color.primary.opacity(0.055), in: Capsule())
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                }
            }
            .padding(.vertical, 2)
            .animation(springAnimation, value: selection)
        }
    }

    private func chipButton(for item: Item) -> some View {
        let isSelected = selection == item
        let isHovered = hoveredID == item.id
        let accent = appearsActive ? (tint?(item) ?? .accentColor) : .secondary

        return Button {
            withAnimation(springAnimation) {
                selection = item
            }
        } label: {
            Text(title(item))
                .font(.caption.monospaced().weight(isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected ? (appearsActive ? Color.white : Color.primary) : (isHovered ? accent : Color.primary))
                .padding(.horizontal, 10.5)
                .padding(.vertical, 4.5)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(appearsActive ? accent : Color.primary.opacity(0.14))
                            .matchedGeometryEffect(id: "active-quick-chip", in: chipNamespace)
                    } else {
                        Capsule()
                            .fill(isHovered ? accent.opacity(0.1) : Color.primary.opacity(0.055))
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .onHover { hovering in
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.12)) {
                hoveredID = hovering ? item.id : (hoveredID == item.id ? nil : hoveredID)
            }
        }
    }
}

/// Floating Liquid Glass batch action capsule displayed over tables when >= 2 rows are selected.
struct MacFloatingBatchBar<Actions: View>: View {
    let summaryText: String
    let isWorking: Bool
    let onClearSelection: () -> Void
    @ViewBuilder let actions: () -> Actions
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var glassNamespace

    var body: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 12) {
                HStack(spacing: 6) {
                    if isWorking {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Color.accentColor)
                    }
                    Text(summaryText)
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .animation(reduceMotion ? nil : .snappy(duration: 0.24), value: summaryText)
                }

                Divider()
                    .frame(height: 16)

                actions()

                Button {
                    onClearSelection()
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.borderless)
                .help(String(localized: "mac.batch.clearSelection", defaultValue: "取消选择"))
                .accessibilityLabel(String(localized: "mac.batch.clearSelection", defaultValue: "取消选择"))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .glassEffect(.regular, in: Capsule())
            .glassEffectID("batch-action-bar", in: glassNamespace)
        }
    }
}

/// Floating Liquid Glass toast notification pill.
struct MacGlassToastBanner: View {
    let message: String
    var systemImage: String = "checkmark.circle.fill"
    var tone: MacStatusPalette.Tone = .positive

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .foregroundStyle(tone.color)
            Text(message)
                .font(.subheadline.weight(.medium))
                .lineLimit(2)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: Capsule())
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

/// Floating Liquid Glass error pill with optional retry action.
struct MacGlassErrorBanner: View {
    let message: String
    var retryTitle: String? = L10n.retry
    var onRetry: (() -> Void)?
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)

            Text(message)
                .font(.subheadline)
                .lineLimit(2)
                .frame(maxWidth: 460, alignment: .leading)

            if let retryTitle, let onRetry {
                Button(retryTitle, action: onRetry)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }

            Button {
                onDismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(String(localized: "common.dismiss", defaultValue: "关闭"))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
