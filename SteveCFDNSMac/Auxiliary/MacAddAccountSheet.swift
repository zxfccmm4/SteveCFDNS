import SwiftUI

/// Native macOS sheet for adding a Cloudflare API Token account.
/// Reuses `LoginViewModel` so token normalization, Account API Token fallback, and `allowedZoneIds` introspection are preserved.
struct MacAddAccountSheet: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(MacAppContainer.self) private var appContainer
    @Environment(\.dismiss) private var dismiss

    let onAdded: () -> Void

    @State private var viewModel = LoginViewModel()
    @State private var isTokenRevealed = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(L10n.accountAddTitle)
                    .font(.headline)
                Spacer()
                if !viewModel.normalizedToken.isEmpty {
                    Text(
                        String(
                            localized: "mac.login.tokenLength",
                            defaultValue: "\(viewModel.normalizedToken.count) 位"
                        )
                    )
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            Divider()

            Form {
                Section {
                    HStack(spacing: 8) {
                        Group {
                            if isTokenRevealed {
                                TextField(L10n.accountTokenPlaceholder, text: $viewModel.tokenInput)
                                    .font(.body.monospaced())
                            } else {
                                SecureField(L10n.accountTokenPlaceholder, text: $viewModel.tokenInput)
                            }
                        }
                        .autocorrectionDisabled()
                        .onSubmit { submit() }

                        Button {
                            isTokenRevealed.toggle()
                        } label: {
                            Image(systemName: isTokenRevealed ? "eye.slash" : "eye")
                        }
                        .buttonStyle(.glass)
                        .controlSize(.small)
                        .help(
                            isTokenRevealed
                                ? String(localized: "mac.login.hideToken", defaultValue: "隐藏 Token")
                                : String(localized: "mac.login.showToken", defaultValue: "显示 Token")
                        )

                        if !viewModel.tokenInput.isEmpty {
                            Button {
                                viewModel.tokenInput = ""
                                viewModel.showError = false
                                viewModel.errorMessage = nil
                            } label: {
                                Image(systemName: "xmark")
                            }
                            .buttonStyle(.glass)
                            .controlSize(.small)
                            .help(String(localized: "common.clear", defaultValue: "清空"))
                        }

                        Button {
                            if let pasted = MacClipboard.readTrimmedString() {
                                let cleaned = LoginViewModel.normalizeTokenInput(pasted)
                                viewModel.tokenInput = cleaned.isEmpty ? pasted : cleaned
                            }
                        } label: {
                            Label(
                                String(localized: "mac.login.paste", defaultValue: "粘贴"),
                                systemImage: "doc.on.clipboard"
                            )
                        }
                        .buttonStyle(.glass)
                        .controlSize(.small)
                    }

                    TextField(L10n.accountNotePlaceholder, text: $viewModel.labelInput)
                        .autocorrectionDisabled()
                        .onSubmit { submit() }
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        if let warning = viewModel.inputWarning {
                            Label(warning.message, systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                        } else if viewModel.wasAutoCleaned {
                            Label(
                                String(
                                    localized: "mac.login.autoCleaned",
                                    defaultValue: "已识别并自动提取其中的 API Token（\(viewModel.normalizedToken.count) 位）。"
                                ),
                                systemImage: "checkmark.circle.fill"
                            )
                            .foregroundStyle(.green)
                        }
                        Text(L10n.loginPermissionSectionFooter)
                    }
                }

                if viewModel.showError, let errorMessage = viewModel.errorMessage, !errorMessage.isEmpty {
                    Section {
                        Label(errorMessage, systemImage: "xmark.octagon.fill")
                            .font(.caption)
                            .foregroundStyle(.red)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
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
                        if viewModel.isLoading {
                            ProgressView().controlSize(.small)
                        }
                        Text(L10n.accountAdd)
                    }
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(!viewModel.canSubmit)
            }
            .padding(16)
        }
        .frame(width: 500, height: 340)
        .onChange(of: viewModel.tokenInput) { _, _ in
            if viewModel.showError {
                viewModel.showError = false
                viewModel.errorMessage = nil
            }
        }
    }

    private func submit() {
        guard viewModel.canSubmit else { return }
        Task {
            await viewModel.login(authManager: authManager, apiClient: appContainer.apiClient)
            if viewModel.loginDidSucceed {
                onAdded()
                dismiss()
            }
        }
    }
}
