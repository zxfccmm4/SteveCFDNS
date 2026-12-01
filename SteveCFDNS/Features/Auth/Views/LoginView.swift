import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct LoginView: View {

    @Environment(AuthManager.self) private var authManager
    @Environment(\.apiClient) private var apiClient
    @State private var viewModel = LoginViewModel()
    @State private var showPermissionGuide = false
    @State private var successFeedback = 0
    @State private var errorFeedback = 0

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 12) {
                        Image("applogo")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 76, height: 76)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(.primary.opacity(0.10), lineWidth: 0.5)
                            }
                            .accessibilityHidden(true)

                        VStack(spacing: 4) {
                            Text("SteveCFDNS")
                                .font(.title2.bold())
                                .foregroundStyle(.primary)

                            Text(L10n.loginSubtitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12)
                    .padding(.bottom, 4)
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

                Section {
                    HStack(spacing: 10) {
                        Image(systemName: "key.fill")
                            .foregroundStyle(.secondary)
                            .frame(width: 20)

                        SecureField(L10n.loginTokenPlaceholder, text: $viewModel.tokenInput)
                            .textContentType(.password)
                            .autocorrectionDisabled()
                            .platformTextInputAutocapitalizationNever()

                        if viewModel.tokenInput.isEmpty {
                            Button {
                                pasteTokenFromClipboard()
                            } label: {
                                Image(systemName: "doc.on.clipboard")
                                    .foregroundStyle(.secondary)
                                    .frame(minWidth: DesignTokens.Size.minimumTapTarget, minHeight: DesignTokens.Size.minimumTapTarget)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel(String(localized: "common.paste", defaultValue: "粘贴"))
                        } else {
                            Button {
                                viewModel.tokenInput = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.tertiary)
                                    .frame(minWidth: DesignTokens.Size.minimumTapTarget, minHeight: DesignTokens.Size.minimumTapTarget)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel(L10n.cancel)
                        }
                    }

                    HStack(spacing: 10) {
                        Image(systemName: "tag.fill")
                            .foregroundStyle(.secondary)
                            .frame(width: 20)

                        TextField(L10n.loginNotePlaceholder, text: $viewModel.labelInput)
                            .autocorrectionDisabled()
                    }
                } header: {
                    Text(L10n.loginTokenLabel)
                }

                Section {
                    Button(action: login) {
                        ZStack {
                            Text(L10n.loginSubmit)
                                .font(.headline)
                                .opacity(viewModel.isLoading ? 0 : 1)

                            if viewModel.isLoading {
                                ProgressView()
                                    .tint(.white)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                    }
                    .adaptiveGlassProminentButtonStyle()
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .disabled(!viewModel.canSubmit)
                    .accessibilityLabel(L10n.loginSubmit)
                    .accessibilityHint(L10n.loginSubmitHint)
                }
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                .listRowBackground(Color.clear)

                Section {
                    Link(destination: URL(string: "https://dash.cloudflare.com/profile/api-tokens")!) {
                        HStack {
                            NativeNavigationRowLabel(
                                title: L10n.loginCreateTokenButton,
                                subtitle: "dash.cloudflare.com",
                                systemImage: "safari.fill",
                                tint: .blue
                            )
                            Spacer()
                            Image(systemName: "arrow.up.forward")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }

                    Button {
                        showPermissionGuide = true
                    } label: {
                        HStack {
                            NativeNavigationRowLabel(
                                title: L10n.loginHelpTitle,
                                subtitle: LoginPermission.required.map(\.title).joined(separator: " · "),
                                systemImage: "checkmark.shield.fill",
                                tint: .green
                            )
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .buttonStyle(.plain)
                } header: {
                    Text(L10n.loginPermissionSectionTitle)
                } footer: {
                    Text(L10n.loginPermissionSectionFooter)
                }
            }
            .platformInsetGroupedListStyle()
            .navigationTitle(L10n.loginTitle)
            .platformNavigationTitleDisplayModeInline()
            .alert(L10n.error, isPresented: $viewModel.showError) {
                Button(L10n.ok) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .sheet(isPresented: $showPermissionGuide) {
                NavigationStack {
                    PermissionGuideView()
                }
            }
            .sensoryFeedback(.success, trigger: successFeedback)
            .sensoryFeedback(.error, trigger: errorFeedback)
        }
    }

    private func pasteTokenFromClipboard() {
        #if canImport(UIKit)
        if let text = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
            viewModel.tokenInput = text
        }
        #elseif canImport(AppKit)
        if let text = NSPasteboard.general.string(forType: .string)?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
            viewModel.tokenInput = text
        }
        #endif
    }

    private func login() {
        Task {
            await viewModel.login(authManager: authManager, apiClient: apiClient)
            if viewModel.showError {
                errorFeedback += 1
            } else if viewModel.loginDidSucceed {
                successFeedback += 1
            }
        }
    }
}

private enum LoginPermission {
    static var required: [Permission] {
        [
            Permission(title: "Zone Read", detail: String(localized: "login.permission.zoneRead.detail", defaultValue: "Zone 列表读取，App 核心入口")),
            Permission(title: "DNS Edit", detail: String(localized: "login.permission.dnsEdit.detail", defaultValue: "DNS 记录增删改查")),
            Permission(title: "Zone Settings Read", detail: String(localized: "login.permission.zoneSettingsRead.detail", defaultValue: "读取 SSL/TLS 等安全设置")),
            Permission(title: "Analytics Read", detail: String(localized: "login.permission.analyticsRead.detail", defaultValue: "流量统计与 Widget 数据")),
        ]
    }

    static var optional: [Permission] {
        [
            Permission(title: "API Tokens Read", detail: String(localized: "login.permission.apiTokensRead.detail", defaultValue: "权限自检与 Zone 范围识别")),
            Permission(title: "Cache Purge", detail: String(localized: "login.permission.cachePurge.detail", defaultValue: "快捷指令与 Zone 缓存清理")),
            Permission(title: "Page Rules Read", detail: String(localized: "login.permission.pageRulesRead.detail", defaultValue: "Page Rules 列表与管理")),
            Permission(title: "Rulesets Read", detail: String(localized: "login.permission.rulesetsRead.detail", defaultValue: "各 Phase Rulesets 读取")),
        ]
    }

    struct Permission {
        let title: String
        let detail: String
    }
}

private struct PermissionGuideView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section(L10n.loginHelpTitle) {
                Text(L10n.loginHelpStep)
            }

            Section(L10n.loginStepSectionTitle) {
                Label(L10n.loginStep1, systemImage: "1.circle.fill")
                Label(L10n.loginStep2, systemImage: "2.circle.fill")
                Label(L10n.loginStep3, systemImage: "3.circle.fill")
                Label(L10n.loginStep4, systemImage: "4.circle.fill")
                Label(L10n.loginStep5, systemImage: "5.circle.fill")
            }

            Section {
                ForEach(LoginPermission.required, id: \.title) { permission in
                    LabeledContent(permission.title, value: permission.detail)
                }
            } footer: {
                Text(L10n.loginPermissionSectionFooter)
            }

            Section {
                ForEach(LoginPermission.optional, id: \.title) { permission in
                    LabeledContent(permission.title, value: permission.detail)
                }
            } footer: {
                Text(L10n.loginPermissionOptionalFooter)
            }

            Section {
                Link(destination: URL(string: "https://dash.cloudflare.com/profile/api-tokens")!) {
                    Label(L10n.loginCreateTokenButton, systemImage: "arrow.up.right.square")
                }
            }
        }
        .navigationTitle(L10n.loginHelpTitle)
        .platformNavigationTitleDisplayModeInline()
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(L10n.done) {
                    dismiss()
                }
            }
        }
    }
}

#Preview("Login") {
    LoginView()
        .environment(AuthManager())
}
