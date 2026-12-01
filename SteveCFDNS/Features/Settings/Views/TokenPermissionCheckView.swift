import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct TokenPermissionCheckView: View {

    @State private var viewModel: TokenPermissionCheckViewModel
    @State private var copySuccessFeedback = 0

    init(apiClient: CloudflareAPIClient) {
        _viewModel = State(initialValue: TokenPermissionCheckViewModel(apiClient: apiClient))
    }

    var body: some View {
        Form {
            statusSection

            if viewModel.hasRunCheck {
                resultsSections

                Section(L10n.permissionFixAdvice) {
                    guidanceSection
                }
            }
        }
        .navigationTitle(L10n.permissionCheckPageTitle)
        .platformNavigationTitleDisplayModeInline()
        .alert(L10n.copied, isPresented: $viewModel.showCopySuccess) {
            Button(L10n.confirm) {}
        } message: {
            Text(L10n.copiedPermissionAdviceMessage)
        }
        .sensoryFeedback(.success, trigger: copySuccessFeedback)
    }

    // MARK: - Status

    private var statusSection: some View {
        Section {
            LabeledContent(String(localized: "permission.check.lastRun", defaultValue: "上次检测")) {
                if let timestamp = viewModel.displayCheckedAt {
                    Text(timestamp.formatted(date: .abbreviated, time: .shortened))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                } else {
                    Text(String(localized: "permission.check.notRun", defaultValue: "尚未检测"))
                        .foregroundStyle(.secondary)
                }
            }
            if let summary = viewModel.snapshotChangeSummary {
                Label(summary, systemImage: "arrow.triangle.2.circlepath")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button(action: runCheck) {
                HStack {
                    Spacer()
                    if viewModel.isChecking {
                        ProgressView()
                            .padding(.trailing, 6)
                        Text(L10n.permissionCheckRunning)
                    } else {
                        Label(L10n.permissionCheckRun, systemImage: "checkmark.shield.fill")
                            .fontWeight(.semibold)
                    }
                    Spacer()
                }
            }
            .disabled(viewModel.isChecking)
        } header: {
            Text(L10n.permissionCheckDescription)
                .font(.footnote)
                .textCase(nil)
        } footer: {
            Text(L10n.permissionCheckFooter)
        }
    }

    private func runCheck() {
        Task { await viewModel.runCheck() }
    }

    // MARK: - Results

    private var resultsSections: some View {
        ForEach(viewModel.groupedSections) { section in
            Section(section.title) {
                ForEach(section.items) { item in
                    resultRow(item)
                }

                if !section.minimalPermissions.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(section.minimalPermissions, id: \.self) { permission in
                            Label(
                                title: {
                                    Text(permission.humanReadable)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                },
                                icon: {
                                    Circle()
                                        .fill(Color.orange.opacity(0.6))
                                        .frame(width: 4, height: 4)
                                }
                            )
                        }
                    }
                }

                if section.unverifiedCount > 0 {
                    Label(
                        L10n.permissionSectionUnverifiedHint(section.unverifiedCount),
                        systemImage: "questionmark.circle"
                    )
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                }
            }
        }
    }

    private func resultRow(_ item: TokenCapabilityResult) -> some View {
        LabeledContent {
            statusBadge(item.status)
        } label: {
            Label(
                title: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title)
                            .font(.body)
                        Text(item.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if item.status == .denied, let permission = item.suggestedPermission {
                            Text(L10n.permissionSuggested(permission))
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        }
                    }
                },
                icon: {
                    Image(systemName: statusIcon(item.status))
                        .foregroundStyle(statusColor(item.status))
                }
            )
        }
    }

    private func statusBadge(_ status: TokenCapabilityStatus) -> some View {
        StatusBadge(
            text: statusLabel(status),
            tint: statusColor(status),
            showsDot: true
        )
        .accessibilityLabel(statusLabel(status))
    }

    // MARK: - Guidance

    @ViewBuilder
    private var guidanceSection: some View {
        Text(viewModel.guidanceText)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .lineSpacing(3)

        Button {
            copyToClipboard(viewModel.copyTextHumanReadable)
            viewModel.showCopySuccess = true
            copySuccessFeedback += 1
        } label: {
            Label(L10n.permissionCopyHumanReadable, systemImage: "doc.on.doc")
        }

        Button {
            copyToClipboard(viewModel.copyTextMachineReadable)
            viewModel.showCopySuccess = true
            copySuccessFeedback += 1
        } label: {
            Label(L10n.permissionCopyMachineReadable, systemImage: "curlybraces")
        }
    }

    // MARK: - Helpers

    private func statusIcon(_ status: TokenCapabilityStatus) -> String {
        switch status {
        case .granted: "checkmark.circle.fill"
        case .denied: "xmark.circle.fill"
        case .skipped: "minus.circle.fill"
        case .failed: "exclamationmark.triangle.fill"
        case .unverified: "questionmark.circle.fill"
        }
    }

    private func statusColor(_ status: TokenCapabilityStatus) -> Color {
        switch status {
        case .granted: .green
        case .denied: .red
        case .skipped: .secondary
        case .failed: .orange
        case .unverified: .blue
        }
    }

    private func statusLabel(_ status: TokenCapabilityStatus) -> String {
        switch status {
        case .granted: L10n.settingsStatusEnabled
        case .denied: L10n.permissionStatusDenied
        case .skipped: L10n.permissionStatusSkipped
        case .failed: L10n.permissionStatusFailed
        case .unverified: L10n.permissionStatusUnverified
        }
    }

    private func copyToClipboard(_ text: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }
}

#Preview {
    NavigationStack {
        TokenPermissionCheckView(apiClient: CloudflareAPIClient())
    }
}
