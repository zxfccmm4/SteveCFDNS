import StoreKit
import SwiftUI

// MARK: - Settings View

struct SettingsView: View {

    @Environment(AuthManager.self) private var authManager
    @Environment(StoreManager.self) private var storeManager
    @Environment(\.apiClient) private var apiClient
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(ZoneListPreferences.filterByDNSManageabilityKey) private var zoneFilterByDNSEnabled = ZoneListPreferences.defaultFilterByDNSManageability
    @State private var viewModel: SettingsViewModel?
    @State private var isAppearing = false
    @State private var isTokenRevealed = false
    @State private var tokenRevealTask: Task<Void, Never>?
    @State private var showPaywall = false
    @State private var showManageSubscription = false

    var body: some View {
        ZStack {
            // Background
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            // Subtle ambient light for iOS 26 feel
            GeometryReader { proxy in
                Circle()
                    .fill(Color.blue.opacity(0.05))
                    .frame(width: 400, height: 400)
                    .blur(radius: 100)
                    .offset(x: -100, y: -150)
            }
            
            ScrollView {
                VStack(spacing: 24) {
                    profileSection
                        .opacity(isAppearing ? 1 : 0)
                        .offset(y: transitionOffset(20))

                    subscriptionSection
                        .opacity(isAppearing ? 1 : 0)
                        .offset(y: transitionOffset(25))

                    tokenSection
                        .opacity(isAppearing ? 1 : 0)
                        .offset(y: transitionOffset(30))
                    
                    debugSection
                        .opacity(isAppearing ? 1 : 0)
                        .offset(y: transitionOffset(50))

                    aboutSection
                        .opacity(isAppearing ? 1 : 0)
                        .offset(y: transitionOffset(40))
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 40)
            }
            .adaptiveScrollEdge()
        }
        .navigationTitle(L10n.settingsTitle)
        .navigationBarTitleDisplayMode(.large)
        .task {
            if viewModel == nil {
                viewModel = SettingsViewModel(apiClient: apiClient)
            }
            await viewModel?.loadProfile()
            withAnimation(appearanceAnimation) {
                isAppearing = true
            }
        }
        .onDisappear {
            tokenRevealTask?.cancel()
            tokenRevealTask = nil
            isTokenRevealed = false
        }
        .alert(L10n.error, isPresented: binding(for: \.showError)) {
            Button(L10n.ok) {}
        } message: {
            Text(viewModel?.errorMessage ?? "")
        }

    }

    // MARK: - Profile

    private var profileSection: some View {
        VStack(spacing: 16) {
            sectionHeader(L10n.settingsAccountInfo)
            
            GlassContainer {
                if let profile = viewModel?.userProfile {
                    VStack(spacing: 0) {
                        HStack(spacing: 20) {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.42, green: 0.45, blue: 0.48),
                                            Color(red: 0.26, green: 0.28, blue: 0.31)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 64, height: 64)
                                .overlay(
                                    Image("cloudflare")
                                        .resizable()
                                        .scaledToFit()
                                        .padding(13)
                                )
                                .shadow(color: .black.opacity(0.14), radius: 8, x: 0, y: 4)
                            
                            VStack(alignment: .leading, spacing: 6) {
                                Text(profile.displayName)
                                    .font(.title3.weight(.bold))
                                    .foregroundStyle(.primary)
                                
                                HStack(spacing: 6) {
                                    Image(systemName: "envelope.fill")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    Text(profile.email)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            
                            Spacer()
                        }
                        .padding(20)
                        
                        Divider()

                        HStack(spacing: 12) {
                            Text(L10n.settingsTwoFactor)
                                .font(.callout.weight(.medium))
                                .foregroundStyle(.primary)

                            Spacer()

                            HStack(spacing: 6) {
                                Circle()
                                    .fill(profile.twoFactorEnabled ? Color.green.opacity(0.75) : Color.secondary.opacity(0.65))
                                    .frame(width: 6, height: 6)
                                Text(profile.twoFactorEnabled ? L10n.settingsStatusEnabled : L10n.settingsStatusDisabled)
                                    .font(.caption2.weight(.semibold))
                            }
                            .foregroundStyle(profile.twoFactorEnabled ? Color.green.opacity(0.82) : Color.secondary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(
                                Capsule(style: .continuous)
                                    .fill((profile.twoFactorEnabled ? Color.green : Color.secondary).opacity(0.11))
                            )
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 14)
                        .background(Color.secondary.opacity(0.03))
                    }
                } else if viewModel?.isLoading == true {
                    HStack {
                        Spacer()
                        ProgressView()
                            .padding(30)
                        Spacer()
                    }
                } else if let reason = viewModel?.profileUnavailableReason {
                    VStack(spacing: 8) {
                        Image(systemName: "lock.shield")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                        Text(reason)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(30)
                } else {
                    ContentUnavailableView("No Profile", systemImage: "person.slash")
                        .padding(30)
                }
            }
        }
    }

    // MARK: - Subscription

    private var subscriptionSection: some View {
        VStack(spacing: 16) {
            sectionHeader(L10n.proSectionTitle)

            GlassContainer {
                VStack(spacing: 0) {
                    if storeManager.isPro {
                        // Pro active state
                        Button {
                            showPaywall = true
                            HapticFeedback.light()
                        } label: {
                            HStack(spacing: 16) {
                                Circle()
                                    .fill(Color.orange.opacity(0.1))
                                    .frame(width: 32, height: 32)
                                    .overlay(
                                        Image(systemName: "crown.fill")
                                            .font(.caption)
                                            .foregroundStyle(.orange)
                                    )

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L10n.proActiveTitle)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(.primary)

                                    if storeManager.isLifetime {
                                        Text(L10n.proLifetimeLabel)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    } else if let sub = storeManager.currentSubscription {
                                        Text(localizedSubscriptionName(for: sub))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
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

                                Image(systemName: "chevron.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(.tertiary)
                            }
                            .padding()
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(GlassButtonStyle())

                        if !storeManager.isLifetime {
                            Divider().padding(.leading, 50)

                            Button {
                                showManageSubscription = true
                            } label: {
                                GlassRowLabel(
                                    icon: "creditcard.fill",
                                    color: .blue,
                                    title: L10n.proManageSubscription
                                )
                            }
                            .buttonStyle(GlassButtonStyle())
                        }
                    } else {
                        // Free user — upgrade prompt
                        Button {
                            showPaywall = true
                            HapticFeedback.light()
                        } label: {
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
                                    Text(L10n.proUpgradeTitle)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(.primary)
                                    Text(L10n.proUpgradeSubtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(.tertiary)
                            }
                            .padding()
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(GlassButtonStyle())
                    }
                }
            }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView()
        }
        .manageSubscriptionsSheet(isPresented: $showManageSubscription)
    }

    // MARK: - Token

    private var tokenSection: some View {
        VStack(spacing: 16) {
            sectionHeader(L10n.settingsTokenInfo)
            
            GlassContainer {
                VStack(spacing: 0) {
                    // Account Management Link
                    NavigationLink {
                        AccountListView()
                    } label: {
                        GlassRowLabel(
                            icon: "person.2.fill",
                            color: .indigo,
                            title: L10n.settingsAccountManagement,
                            subtitle: L10n.settingsAccountCount(authManager.accounts.count)
                        )
                    }
                    .buttonStyle(GlassButtonStyle())

                    Divider().padding(.leading, 50)

                    
                    if let label = authManager.tokenLabel {
                        InfoRow(icon: "tag.fill", color: .purple, label: L10n.settingsCurrentAccount, value: label)
                        Divider().padding(.leading, 50)
                    }
                    
                    if let masked = authManager.maskedToken {
                        InfoRow(
                            icon: "key.fill",
                            color: .gray,
                            label: L10n.settingsToken,
                            value: isTokenRevealed ? (authManager.currentToken() ?? masked) : masked,
                            note: L10n.settingsTokenHoldToReveal,
                            isMonospaced: true
                        )
                        .contentShape(Rectangle())
                        .onLongPressGesture(minimumDuration: 0.8) {
                            revealTokenTemporarily()
                        }
                    }

                    Divider().padding(.leading, 50)

                    Toggle(isOn: $zoneFilterByDNSEnabled) {
                        HStack(spacing: 16) {
                            Circle()
                                .fill(Color.cyan.opacity(0.1))
                                .frame(width: 32, height: 32)
                                .overlay(
                                    Image(systemName: "line.3.horizontal.decrease.circle.fill")
                                        .font(.caption)
                                        .foregroundStyle(.cyan)
                                )

                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.settingsZoneFilterToggleTitle)
                                    .font(.body)
                                    .foregroundStyle(.primary)
                                Text(L10n.settingsZoneFilterToggleSubtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(16)
                    .toggleStyle(.switch)
                    .tint(.cyan)
                    .accessibilityHint(L10n.settingsZoneFilterToggleSubtitle)

                    Divider().padding(.leading, 50)

                    NavigationLink {
                        TokenPermissionCheckView(apiClient: apiClient)
                    } label: {
                        GlassRowLabel(
                            icon: "checkmark.shield.fill",
                            color: .teal,
                            title: L10n.permissionCheck,
                            subtitle: L10n.permissionCheckSubtitle
                        )
                    }
                    .buttonStyle(GlassButtonStyle())
                }
            }
        }
    }

    // MARK: - About

    private var aboutSection: some View {
        VStack(spacing: 16) {
            sectionHeader(L10n.settingsAbout)
            
            GlassContainer {
                VStack(spacing: 0) {
                    InfoRow(icon: "info.circle.fill", color: .blue, label: L10n.settingsVersion, value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                    Divider().padding(.leading, 50)
                    InfoRow(icon: "hammer.fill", color: .orange, label: L10n.settingsBuild, value: Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1")
                    Divider().padding(.leading, 50)

                    NavigationLink {
                        AboutView()
                    } label: {
                        GlassRowLabel(icon: "sparkles.rectangle.stack", color: .blue, title: L10n.aboutRowTitle, subtitle: L10n.aboutRowSubtitle)
                    }
                    .buttonStyle(GlassButtonStyle())
                    Divider().padding(.leading, 50)

                  
                }
            }
        }
    }

    private var debugSection: some View {
        VStack(spacing: 16) {
            sectionHeader(L10n.settingsDebug)
            
            GlassContainer {
                NavigationLink {
                    LogsView()
                } label: {
                    GlassRowLabel(icon: "doc.text.fill", color: .gray, title: L10n.settingsLogs)
                }
                .buttonStyle(GlassButtonStyle())
            }
        }
    }

    // MARK: - Components
    
    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.bold))
            .textCase(.uppercase)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 8)
    }

    // MARK: - Helpers

    private func binding(for keyPath: WritableKeyPath<SettingsViewModel, Bool>) -> Binding<Bool> {
        Binding(
            get: { viewModel?[keyPath: keyPath] ?? false },
            set: { viewModel?[keyPath: keyPath] = $0 }
        )
    }

    private var appearanceAnimation: Animation {
        reduceMotion ? .linear(duration: 0.01) : .spring(duration: 0.6, bounce: 0.3)
    }

    private func transitionOffset(_ value: CGFloat) -> CGFloat {
        if reduceMotion { return 0 }
        return isAppearing ? 0 : value
    }

    private func localizedSubscriptionName(for product: Product) -> String {
        switch product.id {
        case StoreManager.proMonthlyID: L10n.proMonthlyPlanName
        case StoreManager.proYearlyID: L10n.proYearlyPlanName
        default: product.displayName
        }
    }

    private func revealTokenTemporarily() {
        tokenRevealTask?.cancel()
        isTokenRevealed = true

        tokenRevealTask = Task {
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                isTokenRevealed = false
            }
        }
    }
}

// MARK: - Subviews

struct GlassContainer<Content: View>: View {
    let content: Content
    
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    var body: some View {
        if #available(iOS 26, *) {
            content
                .glassEffect(.regular, in: .rect(cornerRadius: 20))
        } else {
            content
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
                // Add a border for better definition on older iOS
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(.tertiary, lineWidth: 0.5)
                )
        }
    }
}

struct InfoRow: View {
    let icon: String
    let color: Color
    let label: String
    let value: String
    var note: String? = nil
    var isMonospaced: Bool = false
    
    var body: some View {
        HStack(spacing: 16) {
            Circle()
                .fill(color.opacity(0.1))
                .frame(width: 32, height: 32)
                .overlay(Image(systemName: icon).font(.caption).foregroundStyle(color))
            
            Text(label)
                .font(.body)
                .foregroundStyle(.primary)
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text(value)
                    .font(isMonospaced ? .callout.monospaced() : .callout)
                    .foregroundStyle(.secondary)

                if let note {
                    Text(note)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.trailing)
                }
            }
        }
        .padding()
    }
}

struct GlassRowLabel: View {
    let icon: String
    let color: Color
    let title: String
    var subtitle: String? = nil
    
    var body: some View {
        HStack(spacing: 16) {
            Circle()
                .fill(color.opacity(0.1))
                .frame(width: 32, height: 32)
                .overlay(Image(systemName: icon).font(.caption).foregroundStyle(color))
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body)
                    .foregroundStyle(.primary)
                
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(.tertiary)
        }
        .padding()
        .contentShape(Rectangle()) // For tap area
    }
}

struct GlassButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.6 : 1.0)
            .scaleEffect(reduceMotion ? 1.0 : (configuration.isPressed ? 0.98 : 1.0))
            .animation(reduceMotion ? .none : .easeInOut(duration: 0.2), value: configuration.isPressed)
    }
}

// MARK: - iOS 26 Adaptive Extensions

private extension View {
    @ViewBuilder
    func adaptiveScrollEdge() -> some View {
        if #available(iOS 26, *) {
            self.scrollEdgeEffectStyle(.soft, for: .top)
        } else {
            self
        }
    }
}
#Preview("Settings") {
    NavigationStack {
        SettingsView()
            .environment(AuthManager())
            .environment(StoreManager())
    }
}
