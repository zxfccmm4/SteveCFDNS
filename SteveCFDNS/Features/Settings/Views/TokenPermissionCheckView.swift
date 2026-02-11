import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct TokenPermissionCheckView: View {

    @State private var viewModel: TokenPermissionCheckViewModel

    init(apiClient: CloudflareAPIClient) {
        _viewModel = State(initialValue: TokenPermissionCheckViewModel(apiClient: apiClient))
    }

    var body: some View {
        List {
            statusSection
            if viewModel.hasRunCheck {
                resultsSection
                guidanceSection
            }
        }
        .navigationTitle(L10n.permissionCheckPageTitle)
        .alert(L10n.copied, isPresented: $viewModel.showCopySuccess) {
            Button(L10n.confirm) {}
        } message: {
            Text(L10n.copiedPermissionAdviceMessage)
        }
    }

    private var statusSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.permissionCheckDescription)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if let lastCheckedAt = viewModel.lastCheckedAt {
                    Text(L10n.permissionCheckLastRun(lastCheckedAt.formatted(date: .abbreviated, time: .standard)))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }

                Button {
                    Task { await viewModel.runCheck() }
                } label: {
                    HStack {
                        if viewModel.isChecking {
                            ProgressView()
                        }
                        Text(viewModel.isChecking ? L10n.permissionCheckRunning : L10n.permissionCheckRun)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.isChecking)
            }
            .padding(.vertical, 4)
        } footer: {
            Text(L10n.permissionCheckFooter)
        }
    }

    private var resultsSection: some View {
        Section(L10n.permissionCheckResults) {
            ForEach(viewModel.results) { item in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: iconName(for: item.status))
                        .foregroundStyle(color(for: item.status))
                        .frame(width: 20)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title)
                            .font(.body.weight(.medium))
                        Text(item.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if item.status == .denied, let permission = item.suggestedPermission {
                            Text(L10n.permissionSuggested(permission))
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var guidanceSection: some View {
        Section(L10n.permissionFixAdvice) {
            Text(viewModel.guidanceText)
                .font(.subheadline)

            Button {
                copyToClipboard(viewModel.guidanceText)
                viewModel.showCopySuccess = true
            } label: {
                Label(L10n.permissionCopyAdvice, systemImage: "doc.on.doc")
            }
        }
    }

    private func iconName(for status: TokenCapabilityStatus) -> String {
        switch status {
        case .granted: return "checkmark.circle.fill"
        case .denied: return "xmark.octagon.fill"
        case .skipped: return "minus.circle.fill"
        case .failed: return "exclamationmark.triangle.fill"
        }
    }

    private func color(for status: TokenCapabilityStatus) -> Color {
        switch status {
        case .granted: return .green
        case .denied: return .red
        case .skipped: return .secondary
        case .failed: return .orange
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
