import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct TokenPermissionCheckView: View {

    @State private var viewModel: TokenPermissionCheckViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isAppearing = false

    init(apiClient: CloudflareAPIClient) {
        _viewModel = State(initialValue: TokenPermissionCheckViewModel(apiClient: apiClient))
    }

    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()

            GeometryReader { _ in
                Circle()
                    .fill(Color.teal.opacity(0.05))
                    .frame(width: 360, height: 360)
                    .blur(radius: 120)
                    .offset(x: -80, y: -120)
            }

            ScrollView {
                VStack(spacing: 24) {
                    statusSection
                        .opacity(isAppearing ? 1 : 0)
                        .offset(y: transitionOffset(20))

                    if viewModel.hasRunCheck {
                        resultsSection
                            .opacity(isAppearing ? 1 : 0)
                            .offset(y: transitionOffset(25))

                        guidanceSection
                            .opacity(isAppearing ? 1 : 0)
                            .offset(y: transitionOffset(30))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 40)
            }
            .permissionScrollEdge()
        }
        .navigationTitle(L10n.permissionCheckPageTitle)
        .navigationBarTitleDisplayMode(.large)
        .task {
            withAnimation(appearanceAnimation) {
                isAppearing = true
            }
        }
        .alert(L10n.copied, isPresented: $viewModel.showCopySuccess) {
            Button(L10n.confirm) {}
        } message: {
            Text(L10n.copiedPermissionAdviceMessage)
        }
    }

    // MARK: - Status

    private var statusSection: some View {
        VStack(spacing: 16) {
            sectionHeader(L10n.permissionCheckPageTitle)

            GlassContainer {
                VStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L10n.permissionCheckDescription)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        if let timestamp = viewModel.displayCheckedAt {
                            HStack(spacing: 6) {
                                Image(systemName: "clock.fill")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                Text(L10n.permissionCheckLastRun(timestamp.formatted(date: .abbreviated, time: .standard)))
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                        }

                        if let summary = viewModel.snapshotChangeSummary {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .font(.caption2)
                                    .foregroundStyle(.blue)
                                Text(summary)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)

                    Divider()

                    Button {
                        Task { await viewModel.runCheck() }
                    } label: {
                        HStack(spacing: 8) {
                            if viewModel.isChecking {
                                ProgressView()
                                    .tint(.teal)
                            } else {
                                Image(systemName: "checkmark.shield.fill")
                                    .foregroundStyle(.teal)
                            }
                            Text(viewModel.isChecking ? L10n.permissionCheckRunning : L10n.permissionCheckRun)
                                .font(.body.weight(.medium))
                                .foregroundStyle(.primary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(14)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(GlassButtonStyle())
                    .disabled(viewModel.isChecking)
                }
            }

            Text(L10n.permissionCheckFooter)
                .font(.caption)
                .foregroundStyle(.tertiary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 8)
        }
    }

    // MARK: - Results

    private var resultsSection: some View {
        VStack(spacing: 24) {
            ForEach(viewModel.groupedSections) { section in
                VStack(spacing: 16) {
                    sectionHeader(section.title)

                    GlassContainer {
                        VStack(spacing: 0) {
                            ForEach(Array(section.items.enumerated()), id: \.element.id) { index, item in
                                if index > 0 {
                                    Divider().padding(.leading, 50)
                                }
                                resultRow(item)
                            }

                            if !section.minimalPermissions.isEmpty {
                                Divider()

                                VStack(alignment: .leading, spacing: 4) {
                                    ForEach(section.minimalPermissions, id: \.self) { permission in
                                        HStack(spacing: 6) {
                                            Circle()
                                                .fill(Color.orange.opacity(0.6))
                                                .frame(width: 4, height: 4)
                                            Text(permission.humanReadable)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(16)
                                .background(Color.orange.opacity(0.03))
                            }

                            if section.unverifiedCount > 0 {
                                if section.minimalPermissions.isEmpty {
                                    Divider()
                                }

                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(Color.blue.opacity(0.4))
                                        .frame(width: 4, height: 4)
                                    Text(L10n.permissionSectionUnverifiedHint(section.unverifiedCount))
                                        .font(.caption)
                                        .foregroundStyle(.tertiary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(16)
                                .background(Color.blue.opacity(0.03))
                            }
                        }
                    }
                }
            }
        }
    }

    private func resultRow(_ item: TokenCapabilityResult) -> some View {
        HStack(spacing: 16) {
            Circle()
                .fill(statusColor(item.status).opacity(0.1))
                .frame(width: 32, height: 32)
                .overlay(
                    Image(systemName: statusIcon(item.status))
                        .font(.caption)
                        .foregroundStyle(statusColor(item.status))
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)

                Text(item.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if item.status == .denied, let permission = item.suggestedPermission {
                    Text(L10n.permissionSuggested(permission))
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }

            Spacer()

            statusBadge(item.status)
        }
        .padding(16)
    }

    private func statusBadge(_ status: TokenCapabilityStatus) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(statusColor(status).opacity(0.75))
                .frame(width: 6, height: 6)
            Text(statusLabel(status))
                .font(.caption2.weight(.semibold))
        }
        .foregroundStyle(statusColor(status).opacity(0.82))
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(
            Capsule(style: .continuous)
                .fill(statusColor(status).opacity(0.11))
        )
    }

    // MARK: - Guidance

    private var guidanceSection: some View {
        VStack(spacing: 16) {
            sectionHeader(L10n.permissionFixAdvice)

            GlassContainer {
                VStack(spacing: 0) {
                    Text(viewModel.guidanceText)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)

                    Divider()

                    HStack(spacing: 0) {
                        Button {
                            copyToClipboard(viewModel.copyTextHumanReadable)
                            viewModel.showCopySuccess = true
                            HapticFeedback.success()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "doc.text")
                                    .font(.caption)
                                    .foregroundStyle(.blue)
                                Text(L10n.permissionCopyHumanReadable)
                                    .font(.callout.weight(.medium))
                                    .foregroundStyle(.primary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(GlassButtonStyle())

                        Divider().frame(height: 28)

                        Button {
                            copyToClipboard(viewModel.copyTextMachineReadable)
                            viewModel.showCopySuccess = true
                            HapticFeedback.success()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "curlybraces")
                                    .font(.caption)
                                    .foregroundStyle(.purple)
                                Text(L10n.permissionCopyMachineReadable)
                                    .font(.callout.weight(.medium))
                                    .foregroundStyle(.primary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(GlassButtonStyle())
                    }
                }
            }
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

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.bold))
            .textCase(.uppercase)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 8)
    }

    private var appearanceAnimation: Animation {
        reduceMotion ? .linear(duration: 0.01) : .spring(duration: 0.6, bounce: 0.3)
    }

    private func transitionOffset(_ value: CGFloat) -> CGFloat {
        if reduceMotion { return 0 }
        return isAppearing ? 0 : value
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

private extension View {
    @ViewBuilder
    func permissionScrollEdge() -> some View {
        if #available(iOS 26, *) {
            self.scrollEdgeEffectStyle(.soft, for: .top)
        } else {
            self
        }
    }
}

#Preview {
    NavigationStack {
        TokenPermissionCheckView(apiClient: CloudflareAPIClient())
    }
}
