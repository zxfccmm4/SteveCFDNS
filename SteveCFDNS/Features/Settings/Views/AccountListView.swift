import SwiftUI

struct AccountListView: View {

    @Environment(AuthManager.self) private var authManager
    @Environment(StoreManager.self) private var storeManager
    @Environment(\.apiClient) private var apiClient
    @State private var showAddAccount = false
    @State private var showPaywall = false
    @State private var showLogoutConfirm = false
    @State private var showEditNoteDialog = false
    @State private var editingAccountId: String?
    @State private var editLabelInput = ""

    var body: some View {
        List {
            Section {
                ForEach(authManager.accounts) { account in
                    Button {
                        authManager.switchAccount(to: account.id)
                        Task { await apiClient.setToken(authManager.currentToken()) }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(account.label)
                                    .font(.body)
                                Text(account.createdAt, style: .date)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if authManager.currentAccountId == account.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                            }
                        }
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button {
                            editingAccountId = account.id
                            editLabelInput = account.label
                            showEditNoteDialog = true
                        } label: {
                            Label(L10n.edit, systemImage: "pencil")
                        }
                        .tint(.blue)

                        if authManager.accounts.count > 1 {
                            Button(role: .destructive) {
                                authManager.removeAccount(account.id)
                                Task { await apiClient.setToken(authManager.currentToken()) }
                            } label: {
                                Label(L10n.accountDelete, systemImage: "trash")
                            }
                        }
                    }
                }
            } footer: {
                Text(L10n.accountSwitchHint)
            }

            Section {
                Button(role: .destructive) {
                    showLogoutConfirm = true
                } label: {
                    HStack {
                        Spacer()
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                        Text(L10n.settingsLogout)
                            .font(.headline)
                        Spacer()
                    }
                }
            }
        }
        .navigationTitle(L10n.settingsAccountManagement)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    if storeManager.isPro || authManager.accounts.count < 1 {
                        showAddAccount = true
                    } else {
                        showPaywall = true
                    }
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showAddAccount) {
            NavigationStack {
                AddAccountView {
                    showAddAccount = false
                }
            }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView()
        }
        .confirmationDialog(L10n.settingsLogoutConfirmTitle, isPresented: $showLogoutConfirm, titleVisibility: .visible) {
            Button(L10n.settingsLogout, role: .destructive) {
                authManager.logout()
            }
            Button(L10n.cancel, role: .cancel) {}
        } message: {
            Text(L10n.settingsLogoutConfirmMessage)
        }
        .alert(L10n.edit, isPresented: $showEditNoteDialog) {
            TextField(L10n.accountNotePlaceholder, text: $editLabelInput)
            Button(L10n.save) {
                guard let accountId = editingAccountId else { return }
                authManager.updateAccountLabel(accountId, label: editLabelInput)
                editingAccountId = nil
            }
            Button(L10n.cancel, role: .cancel) {
                editingAccountId = nil
            }
        }
    }
}

private struct AddAccountView: View {

    @Environment(AuthManager.self) private var authManager
    @Environment(\.apiClient) private var apiClient
    @State private var tokenInput = ""
    @State private var labelInput = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showError = false
    let onDone: () -> Void

    private var canSubmit: Bool {
        !tokenInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isLoading
    }

    var body: some View {
        Form {
            Section {
                SecureField(L10n.accountTokenPlaceholder, text: $tokenInput)
                    .textContentType(.password)
                    .autocorrectionDisabled()
                    #if os(iOS) || os(visionOS)
                    .textInputAutocapitalization(.never)
                    #endif

                TextField(L10n.accountNotePlaceholder, text: $labelInput)
                    .autocorrectionDisabled()
            }
        }
        .navigationTitle(L10n.accountAddTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L10n.cancel) { onDone() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    Task { await addAccount() }
                } label: {
                    if isLoading {
                        ProgressView()
                    } else {
                        Text(L10n.accountAdd)
                    }
                }
                .disabled(!canSubmit)
            }
        }
        .alert(L10n.error, isPresented: $showError) {
            Button(L10n.ok) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func addAccount() async {
        let token = tokenInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty else { return }

        isLoading = true

        do {
            await apiClient.setToken(token)
            let response: APIResponse<TokenVerifyResult> = try await apiClient.request(.verifyToken)

            guard response.success, response.result.status == "active" else {
                await apiClient.setToken(authManager.currentToken())
                errorMessage = L10n.accountTokenVerifyFailed
                showError = true
                isLoading = false
                return
            }

            let label = labelInput.trimmingCharacters(in: .whitespacesAndNewlines)
            try authManager.addAccount(token: token, label: label)
            await apiClient.setToken(token)
            onDone()
        } catch {
            await apiClient.setToken(authManager.currentToken())
            errorMessage = error.localizedDescription
            showError = true
        }

        isLoading = false
    }
}
