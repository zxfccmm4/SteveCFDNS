import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// App identity block at the top of the About screen.
struct AboutHeaderView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric private var logoSize: CGFloat = 84
    @State private var iconTapCount = 0
    @State private var iconWiggling = false
    @State private var copyTrigger = 0
    @State private var copiedVersion = false
    private var versionString: String {
        L10n.About.version(Bundle.main.appVersion, Bundle.main.appBuild)
    }

    var body: some View {
        let clampedLogoSize = min(logoSize, 112)
        let cornerRadius = clampedLogoSize * 0.2237

        VStack(spacing: 6) {
            Button {
                iconTapCount += 1
                guard !reduceMotion else { return }
                withAnimation(.spring(duration: 0.22, bounce: 0.5)) {
                    iconWiggling = true
                }
            } label: {
                Image("applogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: clampedLogoSize, height: clampedLogoSize)
                    .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(.primary.opacity(0.1), lineWidth: 0.5)
                    }
                    .rotationEffect(.degrees(iconWiggling && !reduceMotion ? 8 : 0))
                    .scaleEffect(iconWiggling && !reduceMotion ? 1.04 : 1.0)
            }
            .buttonStyle(.plain)
            .padding(.bottom, 6)
            .accessibilityHidden(true)
            .sensoryFeedback(.impact(flexibility: .soft), trigger: iconTapCount)
            .task(id: iconTapCount) {
                guard iconTapCount > 0, !reduceMotion else { return }
                try? await Task.sleep(for: .milliseconds(220))
                guard !Task.isCancelled else { return }
                withAnimation(.spring(duration: 0.45, bounce: 0.55)) {
                    iconWiggling = false
                }
            }

            Text("SteveCFDNS")
                .font(.title2.bold())
                .foregroundStyle(.primary)

            Text(L10n.About.subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button {
                copyVersion()
            } label: {
                HStack(spacing: 4) {
                    Text(versionString)
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(.tertiary)

                    Image(systemName: copiedVersion ? "checkmark.circle.fill" : "doc.on.doc")
                        .font(.caption2)
                        .foregroundStyle(copiedVersion ? AnyShapeStyle(.green) : AnyShapeStyle(.quaternary))
                        .contentTransition(.symbolEffect(.replace))
                }
                .padding(.horizontal, 12)
                .frame(minHeight: DesignTokens.Size.minimumTapTarget)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(versionString), \(String(localized: "common.copy", defaultValue: "复制"))")
            .sensoryFeedback(.success, trigger: copyTrigger)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .task(id: copyTrigger) {
            guard copyTrigger > 0 else { return }
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                copiedVersion = false
            }
        }
    }
    private func copyVersion() {
        let text = "SteveCFDNS \(Bundle.main.appVersion) (\(Bundle.main.appBuild))"
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif

        copyTrigger += 1
        withAnimation(.snappy(duration: 0.2)) {
            copiedVersion = true
        }
    }
}

#Preview {
    Form {
        Section {
            AboutHeaderView()
        }
        .listRowBackground(Color.clear)
    }
}
