import SwiftUI

struct MacDiagnosticsSettingsTab: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(MacAppContainer.self) private var appContainer
    @Environment(\.openWindow) private var openWindow

    @State private var lastCheckedAt: Date?
    @State private var deniedCount: Int = 0
    @State private var errorLogCount: Int = 0
    @State private var totalLogCount: Int = 0
    @State private var isRunningQuickProbe = false

    var body: some View {
        Form {
            Section(L10n.permissionCheckPageTitle) {
                LabeledContent(String(localized: "mac.diagnostics.lastCheck", defaultValue: "最近一次探测")) {
                    if let lastCheckedAt {
                        Text(lastCheckedAt.formatted(date: .abbreviated, time: .shortened))
                            .font(.callout.monospacedDigit())
                            .foregroundStyle(.secondary)
                    } else {
                        Text(String(localized: "mac.diagnostics.neverChecked", defaultValue: "尚未运行"))
                            .foregroundStyle(.secondary)
                    }
                }

                LabeledContent(String(localized: "mac.diagnostics.missingCount", defaultValue: "缺失能力项")) {
                    MacStatusBadge(
                        text: deniedCount == 0
                            ? String(localized: "mac.diagnostics.healthy", defaultValue: "未发现缺失")
                            : String(localized: "mac.diagnostics.deniedItems", defaultValue: "\(deniedCount) 项受限"),
                        tone: deniedCount == 0 ? .positive : .warning
                    )
                }

                HStack {
                    Button {
                        Task { await runQuickProbe() }
                    } label: {
                        HStack(spacing: 6) {
                            if isRunningQuickProbe {
                                ProgressView().controlSize(.small)
                            }
                            Text(isRunningQuickProbe ? L10n.permissionCheckRunning : L10n.permissionCheckRun)
                        }
                    }
                    .buttonStyle(.bordered)
                    .disabled(!authManager.isAuthenticated || isRunningQuickProbe)

                    Spacer()

                    Button(String(localized: "mac.diagnostics.openWindow", defaultValue: "打开诊断与日志窗口…")) {
                        openWindow(id: MacSceneID.diagnostics)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }

            Section(L10n.logsTitle) {
                LabeledContent(String(localized: "mac.diagnostics.totalLogs", defaultValue: "本地日志条目")) {
                    Text("\(totalLogCount)")
                        .font(.callout.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                LabeledContent(String(localized: "mac.diagnostics.errorLogs", defaultValue: "错误日志数")) {
                    MacStatusBadge(
                        text: "\(errorLogCount)",
                        tone: errorLogCount == 0 ? .positive : .critical
                    )
                }
            }
        }
        .formStyle(.grouped)
        .task(id: authManager.currentAccountId) {
            await refreshSnapshot()
        }
    }

    private func refreshSnapshot() async {
        let accountId = authManager.currentAccountId
        lastCheckedAt = PermissionCheckSnapshotStore.latestCheckedAt(accountId: accountId)
        deniedCount = PermissionCheckSnapshotStore.latestDeniedCapabilityIDs(accountId: accountId).count
        let entries = await AppLogger.shared.allEntries()
        totalLogCount = entries.count
        errorLogCount = entries.filter { $0.level == .error }.count
    }

    private func runQuickProbe() async {
        isRunningQuickProbe = true
        defer { isRunningQuickProbe = false }
        let vm = TokenPermissionCheckViewModel(apiClient: appContainer.apiClient)
        await vm.runCheck()
        await refreshSnapshot()
    }
}
