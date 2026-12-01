import SwiftUI

struct AccountListView: View {

    @Environment(AuthManager.self) private var authManager
    @ScaledMetric(relativeTo: .body) private var avatarSize: CGFloat = 36
    @State private var showAddAccount = false
    @State private var showLogoutConfirm = false
    @State private var accountToEdit: StoredAccount?
    @State private var accountToDelete: StoredAccount?
    @State private var successFeedback = 0
    @State private var errorFeedback = 0
    @State private var selectionFeedback = 0
    private let zoomSourceID: SettingsZoomSource?
    private let zoomNamespace: Namespace.ID?

    init(
        zoomSourceID: SettingsZoomSource? = nil,
        zoomNamespace: Namespace.ID? = nil
    ) {
        self.zoomSourceID = zoomSourceID
        self.zoomNamespace = zoomNamespace
    }

    var body: some View {
        Form {
            Section {
                ForEach(authManager.accounts) { account in
                    Button {
                        authManager.switchAccount(to: account.id)
                        selectionFeedback += 1
                    } label: {
                        let isCurrent = authManager.currentAccountId == account.id
                        HStack(spacing: 12) {
                            accountAvatar(for: account.label, isCurrent: isCurrent)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(account.label)
                                    .font(.body.weight(isCurrent ? .medium : .regular))
                                    .foregroundStyle(.primary)
                                Text(account.createdAt, style: .date)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            .alignmentGuide(.listRowSeparatorLeading) { dimensions in
                                dimensions[.leading]
                            }

                            Spacer()

                            if isCurrent {
                                Image(systemName: "checkmark")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(.tint)
                                    .accessibilityLabel(Text(L10n.settingsCurrentAccount))
                            }
                        }
                        .padding(.vertical, 2)
                        .contentShape(Rectangle())
                    }
                    .accessibilityAddTraits(authManager.currentAccountId == account.id ? .isSelected : [])
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button {
                            accountToEdit = account
                        } label: {
                            Label(L10n.edit, systemImage: "pencil")
                        }
                        .tint(.blue)

                        if authManager.accounts.count > 1 {
                            Button(role: .destructive) {
                                accountToDelete = account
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
                    Text(L10n.settingsLogout)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .navigationTitle(L10n.settingsAccountManagement)
        .platformNavigationTitleDisplayModeInline()
        .toolbar {
            ToolbarItem(placement: .platformPrimaryAction) {
                Button {
                    showAddAccount = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel(Text(L10n.accountAdd))
            }
            .adaptiveHighVisibilityPriority()
        }
        .sheet(isPresented: $showAddAccount) {
            NavigationStack {
                AddAccountView {
                    showAddAccount = false
                }
            }
        }
        .sheet(item: $accountToEdit) { account in
            NavigationStack {
                EditAccountLabelView(account: account) { label in
                    authManager.updateAccountLabel(account.id, label: label)
                    accountToEdit = nil
                    successFeedback += 1
                }
            }
            .presentationDetents([.medium])
        }
        .confirmationDialog(L10n.settingsLogoutConfirmTitle, isPresented: $showLogoutConfirm, titleVisibility: .visible) {
            Button(L10n.settingsLogout, role: .destructive) {
                authManager.logout()
            }
            Button(L10n.cancel, role: .cancel) {}
        } message: {
            Text(L10n.settingsLogoutConfirmMessage)
        }
        .confirmationDialog(
            accountToDelete?.label ?? L10n.accountDelete,
            isPresented: Binding(
                get: { accountToDelete != nil },
                set: { if !$0 { accountToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(L10n.accountDelete, role: .destructive) {
                if let account = accountToDelete {
                    accountToDelete = nil
                    authManager.removeAccount(account.id)
                    successFeedback += 1
                }
            }
            Button(L10n.cancel, role: .cancel) {
                accountToDelete = nil
            }
        } message: {
            Text(L10n.accountDeleteConfirmMessage)
        }
        .sensoryFeedback(.success, trigger: successFeedback)
        .sensoryFeedback(.error, trigger: errorFeedback)
        .sensoryFeedback(.selection, trigger: selectionFeedback)
        .adaptiveZoomNavigationTransition(sourceID: zoomSourceID, in: zoomNamespace)
    }

    private func accountAvatar(for label: String, isCurrent: Bool) -> some View {
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let initial = trimmed.isEmpty ? nil : String(trimmed.prefix(1)).uppercased()
        let clampedSize = min(avatarSize, 52)

        return ZStack {
            if isCurrent {
                Circle()
                    .fill(Color.orange.gradient)
            } else {
                Circle()
                    .fill(Color.secondary.opacity(0.16))
            }

            if let initial {
                Text(initial)
                    .font(.system(.callout, design: .rounded, weight: .semibold))
                    .foregroundStyle(isCurrent ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
            } else {
                Image(systemName: "person.fill")
                    .font(.callout.weight(.medium))
                    .foregroundStyle(isCurrent ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
            }
        }
        .frame(width: clampedSize, height: clampedSize)
        .accessibilityHidden(true)
    }
}

private struct EditAccountLabelView: View {

    @Environment(\.dismiss) private var dismiss
    let account: StoredAccount
    let onSave: (String) -> Void
    @State private var labelInput: String

    init(account: StoredAccount, onSave: @escaping (String) -> Void) {
        self.account = account
        self.onSave = onSave
        _labelInput = State(initialValue: account.label)
    }

    var body: some View {
        Form {
            Section {
                TextField(L10n.accountNotePlaceholder, text: $labelInput)
                    .autocorrectionDisabled()
            }
        }
        .navigationTitle(L10n.edit)
        .platformNavigationTitleDisplayModeInline()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L10n.cancel) {
                    dismiss()
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(L10n.save) {
                    let trimmedLabel = labelInput.trimmingCharacters(in: .whitespacesAndNewlines)
                    dismiss()
                    onSave(trimmedLabel)
                }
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
    @State private var successFeedback = 0
    @State private var errorFeedback = 0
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
                    .platformTextInputAutocapitalizationNever()
                    #endif

                TextField(L10n.accountNotePlaceholder, text: $labelInput)
                    .autocorrectionDisabled()
            }
        }
        .navigationTitle(L10n.accountAddTitle)
        .platformNavigationTitleDisplayModeInline()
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
        .sensoryFeedback(.success, trigger: successFeedback)
        .sensoryFeedback(.error, trigger: errorFeedback)
    }

    private func addAccount() async {
        errorMessage = nil
        showError = false

        let token = LoginViewModel.normalizeTokenInput(tokenInput)
        guard !token.isEmpty else { return }
        if token != tokenInput {
            tokenInput = token
        }

        isLoading = true

        do {
            await apiClient.setToken(token)
            let verified = try await LoginViewModel.verifyTokenAndResolveScope(
                token: token,
                apiClient: apiClient
            )

            let label = labelInput.trimmingCharacters(in: .whitespacesAndNewlines)
            try authManager.addAccount(token: token, label: label, allowedZoneIds: verified.allowedZoneIds)
            await apiClient.setToken(nil)
            errorMessage = nil
            showError = false
            successFeedback += 1
            isLoading = false
            onDone()
        } catch {
            await apiClient.setToken(nil)
            guard !error.isCancellation else {
                isLoading = false
                return
            }
            errorMessage = error.localizedDescription
            showError = true
            errorFeedback += 1
            isLoading = false
        }
    }
}
