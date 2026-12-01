import SwiftUI

/// Clean, uncluttered macOS 26 Tahoe window toolbar.
/// Domain modules and contextual actions live directly inside `MacZoneCommandHeader`,
/// keeping the window toolbar focused exclusively on global window chrome.
struct MacWindowToolbar: ToolbarContent {
    let authManager: AuthManager
    @Bindable var coordinator: MacWindowCoordinator
    let onOpenAssistant: () -> Void
    let onOpenDiagnostics: () -> Void

    var body: some ToolbarContent {
        if !coordinator.isStandaloneZoneWindow {
            ToolbarItem(placement: .navigation) {
                accountMenu
            }
        }

        macLowPriorityToolbarItem {
            Button {
                coordinator.triggerRefresh()
            } label: {
                Label(
                    String(localized: "common.refresh", defaultValue: "刷新"),
                    systemImage: "arrow.clockwise"
                )
            }
            .help(String(localized: "mac.toolbar.refreshHelp", defaultValue: "刷新当前工作区 (⌘R)"))
        }

        ToolbarSpacer(.fixed, placement: .primaryAction)

        ToolbarItem(placement: .primaryAction) {
            Button {
                onOpenDiagnostics()
            } label: {
                Label(
                    String(localized: "mac.diagnostics.title", defaultValue: "诊断与日志"),
                    systemImage: "stethoscope"
                )
            }
            .help(String(localized: "mac.toolbar.diagnosticsHelp", defaultValue: "打开诊断与日志 (⇧⌘L)"))
        }

        ToolbarItem(placement: .primaryAction) {
            Button {
                onOpenAssistant()
            } label: {
                Label(
                    String(localized: "mac.toolbar.assistantShort", defaultValue: "AI 助手"),
                    systemImage: "sparkles"
                )
                .labelStyle(.titleAndIcon)
            }
            .buttonStyle(.borderedProminent)
            .tint(coordinator.isShowingAssistant ? .purple : .accentColor)
            .help(
                coordinator.isShowingAssistant
                    ? String(localized: "mac.assistant.openPopout", defaultValue: "在独立窗口中打开 (⇧⌘A)")
                    : String(localized: "mac.toolbar.assistantHelp", defaultValue: "打开 Cloudflare 助手 (⌘0 / ⇧⌘A)")
            )
        }

        ToolbarSpacer(.fixed, placement: .primaryAction)

        macHighPriorityToolbarItem {
            Button {
                coordinator.isInspectorPresented.toggle()
            } label: {
                Label(
                    String(localized: "mac.toolbar.inspector", defaultValue: "检查器"),
                    systemImage: "sidebar.right"
                )
            }
            .help(String(localized: "mac.toolbar.inspectorHelp", defaultValue: "显示或隐藏检查器 (⌥⌘I)"))
        }
    }

    private var accountMenu: some View {
        Menu {
            Picker(
                L10n.settingsAccountManagement,
                selection: Binding(
                    get: { authManager.currentAccountId ?? "" },
                    set: { authManager.switchAccount(to: $0) }
                )
            ) {
                ForEach(authManager.accounts) { account in
                    Text(account.label).tag(account.id)
                }
            }
            .pickerStyle(.inline)

            Divider()

            Button {
                coordinator.activeSheet = .addAccount
            } label: {
                Label(L10n.accountAddTitle, systemImage: "person.badge.plus")
            }

            Button {
                coordinator.activeSheet = .addZone
            } label: {
                Label(L10n.zoneAddTitle, systemImage: "plus.circle")
            }
        } label: {
            Label(
                authManager.currentAccount?.label ?? L10n.settingsAccountManagement,
                systemImage: "person.crop.circle"
            )
            .labelStyle(.titleAndIcon)
        }
        .help(L10n.settingsAccountManagement)
    }
}
