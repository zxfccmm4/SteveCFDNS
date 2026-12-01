import SwiftUI

struct MacSignInView: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(MacAppContainer.self) private var appContainer
    @Environment(\.openWindow) private var openWindow

    @State private var viewModel = LoginViewModel()
    @State private var isTokenRevealed = false
    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case token
        case label
    }

    private static let apiTokensURL = URL(string: "https://dash.cloudflare.com/profile/api-tokens")

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color.accentColor.opacity(0.08),
                    Color(nsColor: .windowBackgroundColor),
                    Color.blue.opacity(0.06),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 24) {
                VStack(spacing: 12) {
                    Image("applogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 72, height: 72)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: .black.opacity(0.12), radius: 10, y: 4)

                    Text("SteveCFDNS")
                        .font(.title.weight(.bold))

                    Text(L10n.loginSubtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(L10n.loginTokenLabel)
                                .font(.subheadline.weight(.medium))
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

                        HStack(spacing: 8) {
                            Group {
                                if isTokenRevealed {
                                    TextField(L10n.loginTokenPlaceholder, text: $viewModel.tokenInput)
                                        .font(.body.monospaced())
                                } else {
                                    SecureField(L10n.loginTokenPlaceholder, text: $viewModel.tokenInput)
                                }
                            }
                            .textFieldStyle(.roundedBorder)
                            .autocorrectionDisabled()
                            .focused($focusedField, equals: .token)
                            .onSubmit { submitIfReady() }

                            Button {
                                isTokenRevealed.toggle()
                            } label: {
                                Label(
                                    isTokenRevealed
                                        ? String(localized: "mac.login.hideToken", defaultValue: "隐藏 Token")
                                        : String(localized: "mac.login.showToken", defaultValue: "显示 Token"),
                                    systemImage: isTokenRevealed ? "eye.slash" : "eye"
                                )
                                .labelStyle(.iconOnly)
                                .frame(width: 16, height: 16)
                            }
                            .buttonStyle(.bordered)
                            .help(
                                isTokenRevealed
                                    ? String(localized: "mac.login.hideToken", defaultValue: "隐藏 Token")
                                    : String(localized: "mac.login.showToken", defaultValue: "显示 Token")
                            )

                            if !viewModel.tokenInput.isEmpty {
                                Button {
                                    viewModel.tokenInput = ""
                                    viewModel.errorMessage = nil
                                    viewModel.showError = false
                                    focusedField = .token
                                } label: {
                                    Label(
                                        String(localized: "common.clear", defaultValue: "清空"),
                                        systemImage: "xmark"
                                    )
                                    .labelStyle(.iconOnly)
                                    .frame(width: 16, height: 16)
                                }
                                .buttonStyle(.bordered)
                                .help(String(localized: "common.clear", defaultValue: "清空"))
                            }

                            Button {
                                pasteTokenFromClipboard()
                            } label: {
                                Label(
                                    String(localized: "mac.login.paste", defaultValue: "粘贴"),
                                    systemImage: "doc.on.clipboard"
                                )
                            }
                            .buttonStyle(.bordered)
                            .help(String(localized: "mac.login.pasteReplaceHint", defaultValue: "从剪贴板粘贴并自动提取 API Token"))
                        }

                        if let warning = viewModel.inputWarning {
                            Label(warning.message, systemImage: "exclamationmark.triangle.fill")
                                .font(.caption)
                                .foregroundStyle(.orange)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.top, 2)
                        } else if viewModel.wasAutoCleaned {
                            Label(
                                String(
                                    localized: "mac.login.autoCleaned",
                                    defaultValue: "已识别并自动提取其中的 API Token（\(viewModel.normalizedToken.count) 位）。"
                                ),
                                systemImage: "checkmark.circle.fill"
                            )
                            .font(.caption)
                            .foregroundStyle(.green)
                            .padding(.top, 2)
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.loginNoteLabel)
                            .font(.subheadline.weight(.medium))

                        TextField(L10n.loginNotePlaceholder, text: $viewModel.labelInput)
                            .textFieldStyle(.roundedBorder)
                            .autocorrectionDisabled()
                            .focused($focusedField, equals: .label)
                            .onSubmit { submitIfReady() }
                    }

                    if viewModel.showError, let errorMessage = viewModel.errorMessage, !errorMessage.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "xmark.octagon.fill")
                                    .foregroundStyle(.red)
                                Text(errorMessage)
                                    .font(.caption)
                                    .foregroundStyle(.primary)
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            HStack {
                                Spacer()
                                Button {
                                    openWindow(id: MacSceneID.diagnostics)
                                } label: {
                                    Label(
                                        String(localized: "mac.login.openLogs", defaultValue: "查看诊断日志"),
                                        systemImage: "doc.text.magnifyingglass"
                                    )
                                    .font(.caption)
                                }
                                .buttonStyle(.link)
                            }
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.red.opacity(0.09), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(.red.opacity(0.28), lineWidth: 0.75)
                        )
                    }

                    Text(L10n.loginPermissionSectionFooter)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 12) {
                        if let apiTokensURL = Self.apiTokensURL {
                            Link(destination: apiTokensURL) {
                                Label(L10n.loginCreateTokenButton, systemImage: "arrow.up.right.square")
                                    .font(.callout)
                            }
                        }

                        Spacer()

                        Button {
                            submitIfReady()
                        } label: {
                            HStack(spacing: 8) {
                                if viewModel.isLoading {
                                    ProgressView()
                                        .controlSize(.small)
                                }
                                Text(L10n.loginSubmit)
                            }
                            .frame(minWidth: 92)
                        }
                        .buttonStyle(.glassProminent)
                        .keyboardShortcut(.defaultAction)
                        .disabled(!viewModel.canSubmit)
                    }
                    .padding(.top, 4)
                }
                .padding(24)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .frame(width: 500)
            }
            .padding(32)
        }
        .onAppear {
            focusedField = .token
        }
        .onChange(of: viewModel.tokenInput) { _, _ in
            if viewModel.showError {
                viewModel.showError = false
                viewModel.errorMessage = nil
            }
        }
    }

    private func pasteTokenFromClipboard() {
        guard let pasted = MacClipboard.readTrimmedString() else { return }
        let cleaned = LoginViewModel.normalizeTokenInput(pasted)
        viewModel.tokenInput = cleaned.isEmpty ? pasted : cleaned
        viewModel.showError = false
        viewModel.errorMessage = nil
    }

    private func submitIfReady() {
        guard viewModel.canSubmit else { return }
        Task {
            await viewModel.login(authManager: authManager, apiClient: appContainer.apiClient)
        }
    }
}
