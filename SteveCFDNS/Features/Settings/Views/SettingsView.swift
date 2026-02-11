import SwiftUI

// MARK: - Settings View

struct SettingsView: View {

    @Environment(AuthManager.self) private var authManager
    @Environment(\.apiClient) private var apiClient
    @State private var viewModel: SettingsViewModel?

    var body: some View {
        List {
            profileSection
            tokenSection
            aboutSection
            debugSection
            logoutSection
        }
        .navigationTitle(L10n.settingsTitle)
        .task {
            if viewModel == nil {
                viewModel = SettingsViewModel(apiClient: apiClient)
            }
            await viewModel?.loadProfile()
        }
        .alert(L10n.error, isPresented: binding(for: \.showError)) {
            Button(L10n.ok) {}
        } message: {
            Text(viewModel?.errorMessage ?? "")
        }
        .confirmationDialog(L10n.settingsLogoutConfirmTitle, isPresented: binding(for: \.showLogoutConfirm), titleVisibility: .visible) {
            Button(L10n.settingsLogout, role: .destructive) {
                authManager.logout()
            }
            Button(L10n.cancel, role: .cancel) {}
        } message: {
            Text(L10n.settingsLogoutConfirmMessage)
        }
    }

    // MARK: - Profile

    private var profileSection: some View {
        Section(L10n.settingsAccountInfo) {
            if let profile = viewModel?.userProfile {
                LabeledContent(L10n.settingsUsername, value: profile.displayName)
                LabeledContent(L10n.settingsEmail, value: profile.email)
                if profile.twoFactorEnabled {
                    LabeledContent(L10n.settingsTwoFactor) {
                        Image(systemName: "checkmark.shield.fill")
                            .foregroundStyle(.green)
                    }
                }
            } else if viewModel?.isLoading == true {
                HStack {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
            }
        }
    }

    // MARK: - Token

    private var tokenSection: some View {
        Section(L10n.settingsTokenInfo) {
            NavigationLink {
                AccountListView()
            } label: {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.settingsAccountManagement)
                        Text(L10n.settingsAccountCount(authManager.accounts.count))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "person.2")
                        .foregroundStyle(.blue)
                }
            }

            NavigationLink {
                TokenPermissionCheckView(apiClient: apiClient)
            } label: {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.permissionCheck)
                        Text(L10n.permissionCheckSubtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "checklist")
                        .foregroundStyle(.orange)
                }
            }

            if let label = authManager.tokenLabel {
                LabeledContent(L10n.settingsCurrentAccount, value: label)
            }
            if let masked = authManager.maskedToken {
                LabeledContent(L10n.settingsToken, value: masked)
            }
        }
    }

    // MARK: - About

    private var aboutSection: some View {
        Section(L10n.settingsAbout) {
            LabeledContent(L10n.settingsVersion, value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
            LabeledContent(L10n.settingsBuild, value: Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1")
            NavigationLink(L10n.settingsPrivacyPolicy) {
                PrivacyPolicyView()
            }
        }
    }

    private var debugSection: some View {
        Section(L10n.settingsDebug) {
            NavigationLink {
                LogsView()
            } label: {
                Label(L10n.settingsLogs, systemImage: "doc.text")
            }
        }
    }

    // MARK: - Logout

    private var logoutSection: some View {
        Section {
            Button(role: .destructive) {
                viewModel?.showLogoutConfirm = true
            } label: {
                HStack {
                    Spacer()
                    Text(L10n.settingsLogout)
                    Spacer()
                }
            }
        }
    }

    // MARK: - Helpers

    private func binding(for keyPath: WritableKeyPath<SettingsViewModel, Bool>) -> Binding<Bool> {
        Binding(
            get: { viewModel?[keyPath: keyPath] ?? false },
            set: { viewModel?[keyPath: keyPath] = $0 }
        )
    }
}
