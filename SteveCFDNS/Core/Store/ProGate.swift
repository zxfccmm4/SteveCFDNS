import SwiftUI

// MARK: - Pro Gate

/// Generic Pro feature gate.
/// Shows locked state with paywall entry when user is not subscribed.
struct ProGate<Content: View>: View {

    @Environment(StoreManager.self) private var storeManager
    @ViewBuilder let content: () -> Content

    @State private var showPaywall = false

    var body: some View {
        if storeManager.isPro {
            content()
        } else {
            Button {
                showPaywall = true
                HapticFeedback.light()
            } label: {
                lockedLabel
            }
            .buttonStyle(GlassButtonStyle())
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
        }
    }

    private var lockedLabel: some View {
        HStack(spacing: 16) {
            Circle()
                .fill(Color.yellow.opacity(0.1))
                .frame(width: 32, height: 32)
                .overlay(
                    Image(systemName: "crown.fill")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.proRequired)
                    .font(.body)
                    .foregroundStyle(.primary)
                Text(L10n.proUnlockHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("PRO")
                .font(.caption.bold())
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    Capsule()
                        .fill(LinearGradient(
                            colors: [.orange, .yellow],
                            startPoint: .leading,
                            endPoint: .trailing
                        ))
                )
        }
        .padding()
        .contentShape(Rectangle())
    }
}

// MARK: - Pro Required Modifier

extension View {
    /// Disables the view and overlays a paywall trigger when not Pro.
    func requiresPro() -> some View {
        modifier(ProRequiredModifier())
    }
}

private struct ProRequiredModifier: ViewModifier {
    @Environment(StoreManager.self) private var storeManager
    @State private var showPaywall = false

    func body(content: Content) -> some View {
        content
            .disabled(!storeManager.isPro)
            .overlay {
                if !storeManager.isPro {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture {
                            showPaywall = true
                            HapticFeedback.light()
                        }
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
    }
}
