import SwiftUI

struct MacAddZoneSheet: View {
    private struct AccountOption: Identifiable, Hashable {
        let id: String
        let name: String
    }

    @Environment(MacAppContainer.self) private var appContainer
    @Environment(\.dismiss) private var dismiss

    let onCreated: (String) -> Void

    @State private var domainName = ""
    @State private var selectedAccountID = ""
    @State private var isCreating = false
    @State private var errorMessage: String?

    private var accounts: [ZoneAccount] {
        appContainer.zoneListStore.mergedAccounts
    }

    private var accountOptions: [AccountOption] {
        accounts.map { AccountOption(id: $0.id, name: $0.name) }
    }

    private var selectedAccountOption: Binding<AccountOption> {
        Binding(
            get: {
                accountOptions.first(where: { $0.id == selectedAccountID })
                    ?? accountOptions.first
                    ?? AccountOption(id: "", name: "")
            },
            set: { selectedAccountID = $0.id }
        )
    }

    private var normalizedDomain: String {
        domainName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private var canSubmit: Bool {
        !normalizedDomain.isEmpty && !selectedAccountID.isEmpty && !isCreating
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(L10n.zoneAddTitle)
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            Divider()

            Form {
                Section {
                    TextField(L10n.zoneAddDomainExample, text: $domainName)
                        .autocorrectionDisabled()
                        .onSubmit { submit() }
                } header: {
                    Text(L10n.zoneSectionDomain)
                } footer: {
                    Text(L10n.zoneAddDomainHint)
                }

                Section {
                    if appContainer.zoneListStore.isLoadingAccounts && accounts.isEmpty {
                        HStack(spacing: 8) {
                            ProgressView().controlSize(.small)
                            Text(L10n.loading)
                                .foregroundStyle(.secondary)
                        }
                    } else if accounts.isEmpty {
                        Text(L10n.zoneAddAccountHint)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else if accountOptions.count <= 4 {
                        MacPillSelector(
                            items: accountOptions,
                            selection: selectedAccountOption,
                            title: \.name,
                            systemImage: { _ in "building.2" },
                            controlSize: .small
                        )
                    } else {
                        Menu {
                            ForEach(accountOptions) { option in
                                Button {
                                    selectedAccountID = option.id
                                } label: {
                                    HStack {
                                        Text(option.name)
                                        if option.id == selectedAccountID {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "building.2")
                                Text(selectedAccountOption.wrappedValue.name)
                                Image(systemName: "chevron.down")
                                    .font(.caption2.weight(.semibold))
                            }
                        }
                        .menuStyle(.borderedButton)
                    }
                } header: {
                    Text(L10n.zoneSectionAccount)
                }

                if let errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
            }
            .formStyle(.grouped)

            Divider()

            HStack {
                Spacer()
                Button(L10n.cancel, role: .cancel) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button {
                    submit()
                } label: {
                    HStack(spacing: 6) {
                        if isCreating {
                            ProgressView().controlSize(.small)
                        }
                        Text(L10n.zoneAddButton)
                    }
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(!canSubmit)
            }
            .padding(16)
        }
        .frame(width: 480, height: 350)
        .task {
            await appContainer.zoneListStore.loadCloudflareAccounts()
            if selectedAccountID.isEmpty {
                selectedAccountID = accounts.first?.id ?? ""
            }
        }
    }

    private func submit() {
        guard canSubmit else { return }
        let domain = normalizedDomain
        let accountID = selectedAccountID
        isCreating = true
        errorMessage = nil

        Task {
            do {
                try await appContainer.zoneListStore.createZone(name: domain, accountId: accountID)
                onCreated(domain)
                dismiss()
            } catch {
                errorMessage = "\(L10n.zoneAddFailed): \(error.localizedDescription)"
            }
            isCreating = false
        }
    }
}
