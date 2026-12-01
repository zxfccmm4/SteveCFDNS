import AssistantUI
import SwiftUI

enum SettingsZoomSource: Hashable {
    case accountHero
}

struct SettingsView: View {

    @Environment(AuthManager.self) private var authManager
    @Environment(\.apiClient) private var apiClient
    @AppStorage(ZoneListPreferences.filterByDNSManageabilityKey) private var zoneFilterByDNSEnabled = ZoneListPreferences.defaultFilterByDNSManageability
    @AppStorage(ZoneListPreferences.showExpirationInListKey) private var zoneListShowExpirationInList = ZoneListPreferences.defaultShowExpirationInList
    @AppStorage(DNSRecordPreferences.showSuggestionsKey) private var dnsSuggestionsEnabled = DNSRecordPreferences.defaultShowSuggestions
    @State private var viewModel: SettingsViewModel?
    @Namespace private var zoomNamespace

    var body: some View {
        Form {
            accountHeroSection
            securitySection
            SettingsAIAssistantSection()
            preferencesSections
            aboutSection
            #if DEBUG
            debugSection
            #endif
        }
        .navigationTitle(L10n.settingsTitle)
        .platformNavigationTitleDisplayModeLarge()
        .adaptiveToolbarMinimization()
        .refreshable {
            await viewModel?.loadProfile(force: true)
        }
        .task {
            if viewModel == nil {
                viewModel = SettingsViewModel(apiClient: apiClient)
            }
            await viewModel?.loadProfile()
        }
        .onChange(of: authManager.currentAccountId) {
            reloadProfile()
        }
    }

    // MARK: - Account Hero

    private var fallbackAccountTitle: String {
        authManager.tokenLabel ?? "Cloudflare Account"
    }

    private var accountSummary: String {
        "\(L10n.settingsAccountManagement) · \(L10n.settingsAccountCount(authManager.accounts.count))"
    }

    private var profileContent: SettingsProfileRow.Content {
        guard let viewModel, !viewModel.isLoading else {
            return .loading(title: fallbackAccountTitle)
        }
        if let profile = viewModel.userProfile {
            return .profile(profile, accountSummary: accountSummary)
        }
        return .fallback(title: fallbackAccountTitle, subtitle: accountSummary)
    }

    private var profileFooterMessage: String? {
        guard let viewModel, !viewModel.isLoading, viewModel.userProfile == nil else { return nil }
        if viewModel.showError, let message = viewModel.errorMessage {
            return message
        }
        return viewModel.profileUnavailableReason
    }

    private var accountHeroSection: some View {
        Section {
            NavigationLink {
                AccountListView(
                    zoomSourceID: .accountHero,
                    zoomNamespace: zoomNamespace
                )
            } label: {
                SettingsProfileRow(content: profileContent)
            }
            .adaptiveMatchedTransitionSource(
                id: SettingsZoomSource.accountHero,
                in: zoomNamespace
            )

            if let viewModel, !viewModel.isLoading, viewModel.showError {
                Button(action: reloadProfile) {
                    Label(L10n.retry, systemImage: "arrow.clockwise")
                }
            }
        } footer: {
            if let message = profileFooterMessage {
                Text(message)
            }
        }
    }

    private func reloadProfile() {
        Task {
            await viewModel?.loadProfile(force: true)
        }
    }

    // MARK: - Token & Security

    private var securitySection: some View {
        Section {
            if let masked = authManager.maskedToken {
                SettingsTokenRow(maskedToken: masked, fullToken: authManager.currentToken)
            }

            NavigationLink {
                TokenPermissionCheckView(apiClient: apiClient)
            } label: {
                NativeNavigationRowLabel(
                    title: L10n.permissionCheck,
                    subtitle: nil,
                    systemImage: "checkmark.shield.fill",
                    tint: .green
                )
            }

            if let profile = viewModel?.userProfile {
                twoFactorRow(enabled: profile.twoFactorEnabled)
            }
        } header: {
            Text(L10n.settingsTokenInfo)
        } footer: {
            if authManager.maskedToken != nil {
                Text(L10n.settingsTokenHoldToReveal)
            }
        }
    }

    private func twoFactorRow(enabled: Bool) -> some View {
        HStack(spacing: 12) {
            NativeFeatureIconBadge(
                systemName: enabled ? "lock.shield.fill" : "exclamationmark.shield.fill",
                tint: enabled ? .green : .orange
            )

            Text(L10n.settingsTwoFactor)
                .font(.body)
                .foregroundStyle(.primary)
                .alignmentGuide(.listRowSeparatorLeading) { dimensions in
                    dimensions[.leading]
                }

            Spacer(minLength: 8)

            Text(enabled ? L10n.settingsStatusEnabled : L10n.settingsStatusDisabled)
                .font(.callout)
                .foregroundStyle(enabled ? AnyShapeStyle(.secondary) : AnyShapeStyle(.orange))
        }
        .padding(.vertical, 1)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Display & Preferences

    @ViewBuilder
    private var preferencesSections: some View {
        Section {
            Toggle(isOn: $zoneListShowExpirationInList) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.settingsZoneListExpirationToggleTitle)
                    Text(L10n.settingsZoneListExpirationToggleSubtitle)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Toggle(isOn: $zoneFilterByDNSEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.settingsZoneFilterToggleTitle)
                    Text(L10n.settingsZoneFilterToggleSubtitle)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Toggle(isOn: $dnsSuggestionsEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.settingsDNSSuggestionsToggleTitle)
                    Text(L10n.settingsDNSSuggestionsToggleSubtitle)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text(L10n.settingsDisplayPreferences)
        }
    }

    // MARK: - About & Debug

    private var aboutSection: some View {
        Section {
            NavigationLink {
                AboutView()
            } label: {
                NativeNavigationRowLabel(
                    title: L10n.aboutRowTitle,
                    subtitle: nil,
                    systemImage: "info.circle.fill",
                    tint: .blue,
                    trailingValue: Bundle.main.appVersion
                )
            }
        }
    }

    #if DEBUG
    private var debugSection: some View {
        Section(L10n.settingsDebug) {
            NavigationLink {
                LogsView()
            } label: {
                NativeNavigationRowLabel(
                    title: L10n.settingsLogs,
                    subtitle: nil,
                    systemImage: "terminal.fill",
                    tint: .gray
                )
            }
        }
    }
    #endif
}

private struct SettingsAIAssistantSection: View {
    @State private var controller = CloudflareAssistantController.shared

    var body: some View {
        let manager = controller.manager
        Section {
            #if os(iOS)
            NavigationLink {
                AssistantIOSProvidersView(assistant: manager)
            } label: {
                HStack(spacing: 12) {
                    AIProviderBadgeView(
                        selection: manager.effectiveSelection(),
                        providerStore: manager.providerStore,
                        size: 28
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "ai.providers.title", defaultValue: "AI 服务商"))
                            .font(.body)
                            .foregroundStyle(.primary)
                        Text(manager.activeProviderLabel)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            NavigationLink {
                AssistantIOSSkillsView(assistant: manager)
            } label: {
                NativeNavigationRowLabel(
                    title: String(localized: "skills.title", defaultValue: "Cloudflare Skills"),
                    subtitle: String(
                        localized: "skills.enabledCount",
                        defaultValue: "已启用 \(manager.skillStore.enabledSkills.count) 个"
                    ),
                    systemImage: "wand.and.stars",
                    tint: .indigo
                )
            }
            #else
            HStack(spacing: 12) {
                AIProviderBadgeView(
                    selection: manager.effectiveSelection(),
                    providerStore: manager.providerStore,
                    size: 28
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "ai.providers.title", defaultValue: "AI 服务商"))
                        .font(.body)
                        .foregroundStyle(.primary)
                    Text(manager.activeProviderLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            #endif
        } header: {
            Text(String(localized: "settings.section.aiAssistant", defaultValue: "AI 助手"))
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
            .environment(AuthManager())
    }
}
