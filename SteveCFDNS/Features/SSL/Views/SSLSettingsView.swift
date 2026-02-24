import SwiftUI

struct SSLSettingsView: View {
    @State private var viewModel: SSLSettingsViewModel

    init(repository: SSLSettingsRepository) {
        _viewModel = State(initialValue: SSLSettingsViewModel(repository: repository))
    }

    var body: some View {
        Group {
            if viewModel.isPermissionDenied {
                ContentUnavailableView(
                    "权限不足",
                    systemImage: "exclamationmark.shield",
                    description: Text(L10n.sslPermissionDeniedHint)
                )
            } else {
                List {
                    Section(L10n.sslCurrentMode) {
                        HStack {
                            Text(viewModel.currentMode.displayName)
                                .font(.headline)
                            Spacer()
                            if viewModel.isLoading || viewModel.isSaving {
                                ProgressView()
                            }
                        }
                        Text(viewModel.currentMode.descriptionText)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Section(L10n.sslSwitchMode) {
                        ForEach(SSLMode.allCases) { mode in
                            Button {
                                Task { await viewModel.apply(mode: mode) }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(mode.displayName)
                                        Text(mode.descriptionText)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if viewModel.currentMode == mode {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.green)
                                    }
                                }
                            }
                            .disabled(viewModel.isSaving || viewModel.currentMode == mode)
                        }
                    }
                    certificatePacksSection
                }
                .alert(L10n.sslUpdateSuccessTitle, isPresented: $viewModel.showSuccess) {
                    Button(L10n.ok) {}
                } message: {
                    Text(L10n.sslUpdateSuccessMessage(viewModel.currentMode.displayName))
                }
                .safeAreaInset(edge: .bottom) {
                    if viewModel.showError, let message = viewModel.errorMessage {
                        ErrorBannerView(
                            message: message,
                            actionTitle: L10n.retry,
                            action: { Task { await viewModel.load() } },
                            onDismiss: { viewModel.clearError() }
                        )
                    }
                }
            }
        }
        .navigationTitle(L10n.sslTitle)
        .task {
            await viewModel.load()
            if !viewModel.isPermissionDenied {
                await viewModel.loadCertificatePacks()
            }
        }
    }

    @ViewBuilder
    private var certificatePacksSection: some View {
        Section {
            if viewModel.isLoadingCerts {
                HStack {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
            } else if viewModel.certificatePacks.isEmpty {
                Text(L10n.sslNoCertificatePacks)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(viewModel.certificatePacks) { pack in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(pack.type.uppercased())
                                .font(.caption.bold())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.quaternary)
                                .clipShape(RoundedRectangle(cornerRadius: 4))

                            Spacer()

                            Text(pack.statusDisplayName)
                                .font(.caption.bold())
                                .foregroundStyle(colorForStatus(pack.statusColor))
                        }

                        ForEach(pack.hosts, id: \.self) { host in
                            Text(host)
                                .font(.system(.callout, design: .monospaced))
                        }

                        if let ca = pack.certificateAuthority {
                            Text(L10n.sslCA(ca))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        if let days = pack.validityDays {
                            Text(L10n.sslValidityDays(days))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        } header: {
            Text(L10n.sslCertificatePacks)
        } footer: {
            Text(L10n.sslCertificatePacksFooter)
        }
    }

    private func colorForStatus(_ status: String) -> Color {
        switch status {
        case "green": .green
        case "red": .red
        default: .orange
        }
    }
}
