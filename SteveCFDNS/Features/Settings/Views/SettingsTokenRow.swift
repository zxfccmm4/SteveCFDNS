import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Single-line credential row showing the masked API token; tap the eye control
/// (or long-press the row) to reveal the full token below with one-tap copy and auto-hide.
struct SettingsTokenRow: View {
    let maskedToken: String
    /// Read from the Keychain only when the user asks to reveal it.
    let fullToken: () -> String?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isRevealed = false
    @State private var isPressing = false
    @State private var revealedValue: String?
    @State private var didCopy = false
    @State private var copyTrigger = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                NativeFeatureIconBadge(systemName: "key.fill", tint: .orange)

                Text(L10n.settingsToken)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .alignmentGuide(.listRowSeparatorLeading) { dimensions in
                        dimensions[.leading]
                    }

                Spacer(minLength: 8)

                if !isRevealed {
                    Text(maskedToken)
                        .font(.callout.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .privacySensitive()
                        .transition(.opacity)
                }

                Button {
                    if isRevealed {
                        hideToken()
                    } else {
                        revealToken()
                    }
                } label: {
                    Image(systemName: (isRevealed || isPressing) ? "eye.fill" : "eye.slash")
                        .font(.subheadline)
                        .foregroundStyle((isRevealed || isPressing) ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                        .contentTransition(.symbolEffect(.replace))
                        .frame(minWidth: 36, minHeight: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(
                    Text(
                        isRevealed
                            ? String(localized: "settings.token.hide", defaultValue: "隐藏 Token")
                            : String(localized: "settings.token.reveal", defaultValue: "显示 Token")
                    )
                )
            }
            .padding(.vertical, 1)

            if isRevealed, let revealedValue {
                HStack(alignment: .center, spacing: 8) {
                    Text(revealedValue)
                        .font(.footnote.monospaced())
                        .foregroundStyle(.primary)
                        .textSelection(.enabled)
                        .privacySensitive()
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Button {
                        copyToken(revealedValue)
                    } label: {
                        Image(systemName: didCopy ? "checkmark" : "doc.on.doc")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(didCopy ? .green : .secondary)
                            .contentTransition(.symbolEffect(.replace))
                            .frame(minWidth: 36, minHeight: 36)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(Text(String(localized: "common.copy", defaultValue: "复制")))
                }
                .padding(.leading, 10)
                .padding(.trailing, 4)
                .padding(.vertical, 6)
                .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: DesignTokens.Radius.control, style: .continuous))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .contentShape(.rect)
        .onLongPressGesture(minimumDuration: 0.6, pressing: { pressing in
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.15)) {
                isPressing = pressing
            }
        }) {
            if isRevealed {
                hideToken()
            } else {
                revealToken()
            }
        }
        .accessibilityElement(children: .contain)
        .sensoryFeedback(.selection, trigger: isRevealed)
        .sensoryFeedback(.success, trigger: copyTrigger)
        .task(id: isRevealed) {
            guard isRevealed else { return }
            try? await Task.sleep(for: .seconds(8))
            guard !Task.isCancelled else { return }
            hideToken()
        }
        .task(id: copyTrigger) {
            guard copyTrigger > 0 else { return }
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                didCopy = false
            }
        }
        .onDisappear {
            hideToken(animated: false)
        }
    }

    private func revealToken() {
        revealedValue = fullToken() ?? maskedToken
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) {
            isRevealed = true
            isPressing = false
        }
    }

    private func hideToken(animated: Bool = true) {
        let update = {
            isRevealed = false
            revealedValue = nil
            isPressing = false
            didCopy = false
        }
        if animated && !reduceMotion {
            withAnimation(.snappy(duration: 0.25), update)
        } else {
            update()
        }
    }

    private func copyToken(_ value: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = value
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(value, forType: .string)
        #endif
        copyTrigger &+= 1
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
            didCopy = true
        }
    }
}

#Preview {
    Form {
        Section {
            SettingsTokenRow(maskedToken: "abcd...wxyz", fullToken: { "abcd1234efgh5678wxyz_example_full_token" })
        } footer: {
            Text(L10n.settingsTokenHoldToReveal)
        }
    }
}
