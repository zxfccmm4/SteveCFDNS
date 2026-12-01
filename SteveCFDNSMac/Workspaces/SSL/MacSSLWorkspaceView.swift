import SwiftUI

struct MacSSLWorkspaceView: View {
    private struct TLSVersionOption: Identifiable, Hashable {
        let value: String
        let label: String
        var id: String { value }
    }

    private static let tlsVersions: [TLSVersionOption] = [
        .init(value: "1.0", label: "1.0"),
        .init(value: "1.1", label: "1.1"),
        .init(value: "1.2", label: "1.2"),
        .init(value: "1.3", label: "1.3"),
    ]

    @Environment(\.openWindow) private var openWindow

    let zone: Zone
    @Bindable var viewModel: SSLSettingsViewModel
    @Bindable var coordinator: MacWindowCoordinator

    @State private var pendingDowngradeOff = false

    private var selectedTLSVersion: Binding<TLSVersionOption> {
        Binding(
            get: {
                Self.tlsVersions.first { $0.value == viewModel.minTLSVersion } ?? Self.tlsVersions[2]
            },
            set: { option in
                Task { await viewModel.setMinTLSVersion(option.value) }
            }
        )
    }

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.certificatePacks.isEmpty && !viewModel.isPermissionDenied {
                VStack(spacing: 12) {
                    ProgressView()
                    Text(L10n.loading)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if viewModel.isPermissionDenied {
                ContentUnavailableView {
                    Label(
                        String(localized: "mac.ssl.permissionDeniedTitle", defaultValue: "缺少 SSL/TLS 读取权限"),
                        systemImage: "lock.shield"
                    )
                } description: {
                    Text(L10n.sslPermissionDeniedHint)
                } actions: {
                    Button(L10n.permissionCheckPageTitle) {
                        openWindow(id: MacSceneID.diagnostics)
                    }
                    .buttonStyle(.glassProminent)
                }
            } else {
                Form {
                    encryptionModeSection
                    edgeCertificatesSection
                    certificatePacksSection
                }
                .formStyle(.grouped)
                .scrollEdgeEffectStyle(.soft, for: .top)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .overlay(alignment: .bottom) {
            if viewModel.showError, let message = viewModel.errorMessage {
                MacGlassErrorBanner(
                    message: message,
                    retryTitle: L10n.retry,
                    onRetry: { Task { await viewModel.load() } },
                    onDismiss: { viewModel.clearError() }
                )
                .padding(.bottom, coordinator.toast == nil ? 16 : 62)
            }
        }
        .task(id: zone.id) {
            await viewModel.load()
        }
        .onChange(of: viewModel.showSuccess) { _, succeeded in
            if succeeded {
                viewModel.showSuccess = false
                coordinator.showToast(L10n.sslUpdateSuccessMessage(viewModel.currentMode.displayName))
            }
        }
        .confirmationDialog(
            String(localized: "mac.ssl.downgradeOffTitle", defaultValue: "确认关闭 SSL/TLS 加密？"),
            isPresented: $pendingDowngradeOff,
            titleVisibility: .visible
        ) {
            Button(String(localized: "mac.ssl.confirmOff", defaultValue: "切换为 Off"), role: .destructive) {
                Task { await viewModel.apply(mode: .off) }
            }
            Button(L10n.cancel, role: .cancel) {}
        } message: {
            Text(String(localized: "mac.ssl.downgradeOffMessage", defaultValue: "切换为 Off 后将不再为 \(zone.name) 启用 HTTPS 加密传输。"))
        }
    }

    // MARK: - Sections

    private var encryptionModeSection: some View {
        Section {
            LabeledContent(L10n.sslCurrentMode) {
                HStack(spacing: 8) {
                    if viewModel.isSaving {
                        ProgressView().controlSize(.small)
                    }
                    MacStatusBadge(
                        text: viewModel.currentMode.displayName,
                        tone: MacStatusPalette.sslMode(viewModel.currentMode),
                        systemImage: "lock.shield.fill"
                    )
                }
            }

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10),
                ],
                spacing: 10
            ) {
                ForEach(SSLMode.allCases) { mode in
                    let isSelected = viewModel.currentMode == mode
                    let toneColor = MacStatusPalette.sslMode(mode).color

                    Button {
                        guard !isSelected, !viewModel.isSaving else { return }
                        if mode == .off {
                            pendingDowngradeOff = true
                        } else {
                            Task { await viewModel.apply(mode: mode) }
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 6) {
                                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(isSelected ? toneColor : .secondary)

                                Text(mode.displayName)
                                    .font(.callout.weight(.semibold))
                                    .foregroundStyle(.primary)

                                Spacer(minLength: 4)

                                if mode == .strict {
                                    MacStatusBadge(
                                        text: String(localized: "mac.ssl.recommended", defaultValue: "推荐"),
                                        tone: .positive
                                    )
                                }
                            }

                            Text(mode.descriptionText)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, minHeight: 84, alignment: .topLeading)
                        .background(
                            isSelected ? toneColor.opacity(0.09) : Color.primary.opacity(0.03),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(isSelected ? toneColor.opacity(0.55) : Color.primary.opacity(0.08), lineWidth: isSelected ? 1.5 : 0.75)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.isSaving)
                }
            }
            .padding(.vertical, 4)
        } header: {
            Text(L10n.sslSwitchMode)
        }
    }

    private var edgeCertificatesSection: some View {
        Section {
            Toggle(
                L10n.actionAlwaysHTTPS,
                isOn: Binding(
                    get: { viewModel.alwaysUseHTTPS },
                    set: { value in Task { await viewModel.setAlwaysUseHTTPS(value) } }
                )
            )
            .disabled(viewModel.isLoadingEdgeSettings)

            Toggle(
                L10n.configAutomaticHTTPSRewrites,
                isOn: Binding(
                    get: { viewModel.automaticHTTPSRewrites },
                    set: { value in Task { await viewModel.setAutomaticHTTPSRewrites(value) } }
                )
            )
            .disabled(viewModel.isLoadingEdgeSettings)

            Toggle(
                "TLS 1.3",
                isOn: Binding(
                    get: { viewModel.tls13 == "on" || viewModel.tls13 == "zrt" },
                    set: { enabled in Task { await viewModel.setTLS13(enabled ? "on" : "off") } }
                )
            )
            .disabled(viewModel.isLoadingEdgeSettings)

            LabeledContent(L10n.configMinTLSVersion) {
                MacPillSelector(
                    items: Self.tlsVersions,
                    selection: selectedTLSVersion,
                    title: { "TLS \($0.label)" },
                    controlSize: .small
                )
                .disabled(viewModel.isLoadingEdgeSettings)
            }
        } header: {
            HStack {
                Text(String(localized: "mac.ssl.edgeSettings", defaultValue: "边缘证书选项"))
                if viewModel.isLoadingEdgeSettings {
                    ProgressView().controlSize(.small)
                }
            }
        }
    }

    private var certificatePacksSection: some View {
        Section {
            if viewModel.isLoadingCerts && viewModel.certificatePacks.isEmpty {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text(L10n.loading)
                        .foregroundStyle(.secondary)
                }
            } else if viewModel.certificatePacks.isEmpty {
                Text(L10n.sslNoCertificatePacks)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(viewModel.certificatePacks) { pack in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            Text(pack.type.replacingOccurrences(of: "_", with: " ").capitalized)
                                .font(.body.weight(.semibold))

                            MacStatusBadge(
                                text: pack.statusDisplayName,
                                tone: MacStatusPalette.certificateStatus(pack.statusColor)
                            )

                            Spacer()

                            if let ca = pack.certificateAuthority, !ca.isEmpty {
                                Text(L10n.sslCA(ca))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            if let days = pack.validityDays {
                                Text(L10n.sslValidityDays(days))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }

                        if !pack.hosts.isEmpty {
                            HStack(spacing: 6) {
                                Text(pack.hosts.joined(separator: ", "))
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)
                                    .lineLimit(2)

                                Spacer(minLength: 6)

                                Button {
                                    let text = pack.hosts.joined(separator: ", ")
                                    MacClipboard.copy(text)
                                    coordinator.showToast("\(L10n.copied): \(text)")
                                } label: {
                                    Image(systemName: "doc.on.doc")
                                        .font(.caption)
                                }
                                .buttonStyle(.borderless)
                                .help(String(localized: "common.copy", defaultValue: "复制"))
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        } header: {
            Text(L10n.sslCertificatePacks)
        } footer: {
            Text(L10n.sslCertificatePacksFooter)
        }
    }
}
