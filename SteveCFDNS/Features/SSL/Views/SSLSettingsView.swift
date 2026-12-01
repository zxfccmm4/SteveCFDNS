import SwiftUI

struct SSLSettingsView: View {
    @State private var viewModel: SSLSettingsViewModel
    @State private var selectedMode: SSLMode = .strict

    init(repository: SSLSettingsRepository) {
        _viewModel = State(initialValue: SSLSettingsViewModel(repository: repository))
    }

    var body: some View {
        Group {
            if viewModel.isPermissionDenied {
                ContentUnavailableView(
                    String(localized: "ssl.permission.denied.title", defaultValue: "权限不足"),
                    systemImage: "exclamationmark.shield",
                    description: Text(L10n.sslPermissionDeniedHint)
                )
            } else {
                Form {
                    sslModeChecklistSection
                    edgeSecuritySection
                    certificatePacksSection
                }
                .platformInsetGroupedListStyle()
                .adaptiveToolbarMinimization()
                .refreshable {
                    await viewModel.load()
                    if !viewModel.isPermissionDenied {
                        await viewModel.loadEdgeSettings()
                        await viewModel.loadCertificatePacks()
                    }
                }
                .alert(L10n.error, isPresented: $viewModel.showError) {
                    Button(L10n.retry) {
                        Task { await viewModel.load() }
                    }
                    Button(L10n.cancel, role: .cancel) {
                        viewModel.clearError()
                    }
                } message: {
                    Text(viewModel.errorMessage ?? L10n.loadFailed)
                }
            }
        }
        .navigationTitle(L10n.sslTitle)
        .platformNavigationTitleDisplayModeInline()
        .onChange(of: viewModel.currentMode) { _, newMode in
            selectedMode = newMode
        }
        .onChange(of: selectedMode) { _, newMode in
            guard newMode != viewModel.currentMode else { return }
            Task { await viewModel.apply(mode: newMode) }
        }
        .sensoryFeedback(.success, trigger: viewModel.successFeedbackToken)
        .sensoryFeedback(.error, trigger: viewModel.failureFeedbackToken)
        .task {
            await viewModel.load()
            if !viewModel.isPermissionDenied {
                await viewModel.loadEdgeSettings()
                await viewModel.loadCertificatePacks()
            }
        }
    }

    @ViewBuilder
    private var sslModeChecklistSection: some View {
        Section {
            ForEach(SSLMode.allCases) { mode in
                Button {
                    guard selectedMode != mode else { return }
                    selectedMode = mode
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(mode.displayName)
                                .font(.body.weight(selectedMode == mode ? .medium : .regular))
                                .foregroundStyle(.primary)

                            Text(mode.descriptionText)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 8)

                        if selectedMode == mode {
                            if viewModel.isSaving {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Image(systemName: "checkmark")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(.tint)
                            }
                        }
                    }
                    .padding(.vertical, 2)
                    .contentShape(Rectangle())
                }
                .accessibilityAddTraits(selectedMode == mode ? .isSelected : [])
                .disabled(viewModel.isSaving)
            }
        } header: {
            HStack {
                Text(L10n.sslSwitchMode)
                Spacer()
                if viewModel.isLoading {
                    ProgressView()
                        .controlSize(.small)
                }
            }
        }
    }

    @ViewBuilder
    private var edgeSecuritySection: some View {
        Section {
            Toggle(
                String(localized: "ssl.alwaysUseHTTPS", defaultValue: "始终使用 HTTPS"),
                isOn: Binding(
                    get: { viewModel.alwaysUseHTTPS },
                    set: { enabled in Task { await viewModel.setAlwaysUseHTTPS(enabled) } }
                )
            )
            .disabled(viewModel.currentMode == .off)

            Toggle(
                L10n.configAutomaticHTTPSRewrites,
                isOn: Binding(
                    get: { viewModel.automaticHTTPSRewrites },
                    set: { enabled in Task { await viewModel.setAutomaticHTTPSRewrites(enabled) } }
                )
            )

            Picker(
                String(localized: "ssl.tls13", defaultValue: "TLS 1.3"),
                selection: Binding(
                    get: { viewModel.tls13 },
                    set: { val in Task { await viewModel.setTLS13(val) } }
                )
            ) {
                Text(L10n.commonOn).tag("on")
                Text("0-RTT (zrt)").tag("zrt")
                Text(L10n.commonOff).tag("off")
            }

            Picker(
                L10n.configMinTLSVersion,
                selection: Binding(
                    get: { viewModel.minTLSVersion },
                    set: { val in Task { await viewModel.setMinTLSVersion(val) } }
                )
            ) {
                Text(L10n.tlsVersion10).tag("1.0")
                Text(L10n.tlsVersion11).tag("1.1")
                Text(L10n.tlsVersion12).tag("1.2")
                Text(L10n.tlsVersion13).tag("1.3")
            }
        } header: {
            Text(String(localized: "ssl.edgeCertificates.settings", defaultValue: "边缘证书安全增强"))
        } footer: {
            Text(String(localized: "ssl.edgeCertificates.footer", defaultValue: "对应 Cloudflare Edge Certificates 常用安全加固项，更改后立即生效。"))
        }
    }

    @ViewBuilder
    private var certificatePacksSection: some View {
        Section {
            if viewModel.isLoadingCerts {
                ProgressView()
                    .frame(maxWidth: .infinity)
            } else if viewModel.certificatePacks.isEmpty {
                Text(L10n.sslNoCertificatePacks)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(viewModel.certificatePacks) { pack in
                    CertificatePackRow(pack: pack)
                }
            }
        } header: {
            Text(L10n.sslCertificatePacks)
        } footer: {
            Text(L10n.sslCertificatePacksFooter)
        }
    }
}
