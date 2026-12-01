import SwiftUI

struct MacAccountsSettingsTab: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(MacAppContainer.self) private var appContainer

    @State private var settingsViewModel: SettingsViewModel?
    @State private var editingLabel = ""
    @State private var labelSavedFeedback = false
    @State private var showAddAccountSheet = false
    @State private var pendingDeleteAccount: StoredAccount?
    @State private var showLogoutAllConfirm = false

    private var currentAccount: StoredAccount? {
        authManager.currentAccount
    }

    private var isLabelDirty: Bool {
        guard let currentAccount else { return false }
        let trimmed = editingLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed != currentAccount.label
    }

    var body: some View {
        Form {
            if let currentAccount {
                Section(L10n.settingsCurrentAccount) {
                    HStack(spacing: 8) {
                        TextField(
                            String(localized: "mac.settings.accountLabel", defaultValue: "账户备注"),
                            text: $editingLabel
                        )
                        .onSubmit { saveAccountLabel() }

                        Button(L10n.save) {
                            saveAccountLabel()
                        }
                        .buttonStyle(.bordered)
                        .disabled(!isLabelDirty)

                        if labelSavedFeedback {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        }
                    }

                    if let masked = authManager.maskedToken {
                        LabeledContent(L10n.settingsToken) {
                            Text(masked)
                                .font(.callout.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    }

                    if let allowed = currentAccount.allowedZoneIds {
                        LabeledContent(String(localized: "mac.settings.scopedZones", defaultValue: "策略作用域")) {
                            Text(String(localized: "mac.settings.scopedZonesCount", defaultValue: "限定 \(allowed.count) 个域名"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section(L10n.settingsAccountInfo) {
                    if let vm = settingsViewModel {
                        if vm.isLoading && vm.userProfile == nil {
                            HStack(spacing: 8) {
                                ProgressView().controlSize(.small)
                                Text(L10n.loading)
                                    .foregroundStyle(.secondary)
                            }
                        } else if let profile = vm.userProfile {
                            LabeledContent(L10n.settingsUsername) {
                                Text(profile.displayName)
                            }
                            LabeledContent(L10n.settingsEmail) {
                                Text(profile.email)
                                    .textSelection(.enabled)
                            }
                            LabeledContent(L10n.settingsTwoFactor) {
                                MacStatusBadge(
                                    text: profile.twoFactorEnabled ? L10n.settingsStatusEnabled : L10n.settingsStatusDisabled,
                                    tone: profile.twoFactorEnabled ? .positive : .warning
                                )
                            }
                        } else if let reason = vm.profileUnavailableReason {
                            Label(reason, systemImage: "info.circle")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            HStack {
                                Text(L10n.settingsNoProfile)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Button(L10n.retry) {
                                    Task { await vm.loadProfile(force: true) }
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                    }
                }
            }

            Section {
                ForEach(authManager.accounts) { account in
                    HStack(spacing: 10) {
                        Image(systemName: account.id == authManager.currentAccountId ? "checkmark.circle.fill" : "person.circle")
                            .foregroundStyle(account.id == authManager.currentAccountId ? Color.accentColor : .secondary)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(account.label)
                                .font(.body.weight(.medium))
                            Text(account.createdAt.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        if account.id != authManager.currentAccountId {
                            Button(String(localized: "mac.settings.switchAccount", defaultValue: "切换")) {
                                authManager.switchAccount(to: account.id)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        } else {
                            MacStatusBadge(
                                text: String(localized: "mac.settings.activeBadge", defaultValue: "当前"),
                                tone: .positive
                            )
                        }

                        Button(role: .destructive) {
                            pendingDeleteAccount = account
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                        .help(L10n.accountDelete)
                    }
                    .padding(.vertical, 2)
                }

                HStack {
                    Button {
                        showAddAccountSheet = true
                    } label: {
                        Label(L10n.accountAddTitle, systemImage: "person.badge.plus")
                    }
                    .buttonStyle(.bordered)

                    Spacer()

                    if !authManager.accounts.isEmpty {
                        Button(role: .destructive) {
                            showLogoutAllConfirm = true
                        } label: {
                            Text(L10n.settingsLogout)
                        }
                        .buttonStyle(.bordered)
                    }
                }
            } header: {
                Text(L10n.settingsAccountManagement)
            }
        }
        .formStyle(.grouped)
        .task(id: authManager.currentAccountId) {
            editingLabel = authManager.currentAccount?.label ?? ""
            guard authManager.isAuthenticated else {
                settingsViewModel = nil
                return
            }
            let vm = SettingsViewModel(apiClient: appContainer.apiClient)
            settingsViewModel = vm
            await vm.loadProfile(force: false)
        }
        .sheet(isPresented: $showAddAccountSheet) {
            MacAddAccountSheet {}
        }
        .confirmationDialog(
            L10n.accountDelete,
            isPresented: Binding(
                get: { pendingDeleteAccount != nil },
                set: { if !$0 { pendingDeleteAccount = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let account = pendingDeleteAccount {
                Button(L10n.accountDelete, role: .destructive) {
                    pendingDeleteAccount = nil
                    authManager.removeAccount(account.id)
                }
            }
            Button(L10n.cancel, role: .cancel) {
                pendingDeleteAccount = nil
            }
        } message: {
            Text(L10n.accountDeleteConfirmMessage)
        }
        .confirmationDialog(
            L10n.settingsLogoutConfirmTitle,
            isPresented: $showLogoutAllConfirm,
            titleVisibility: .visible
        ) {
            Button(L10n.settingsLogout, role: .destructive) {
                authManager.logout()
            }
            Button(L10n.cancel, role: .cancel) {}
        } message: {
            Text(L10n.settingsLogoutConfirmMessage)
        }
    }

    private func saveAccountLabel() {
        guard let currentAccount, isLabelDirty else { return }
        authManager.updateAccountLabel(currentAccount.id, label: editingLabel)
        editingLabel = authManager.currentAccount?.label ?? editingLabel
        labelSavedFeedback = true
        Task {
            try? await Task.sleep(for: .seconds(1.8))
            labelSavedFeedback = false
        }
    }
}
