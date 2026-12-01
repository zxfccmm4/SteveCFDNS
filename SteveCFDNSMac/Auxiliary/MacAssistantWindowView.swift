import AssistantUI
import SwiftUI

/// Native macOS AI Cloudflare Assistant powered by `AssistantKit` & `AssistantUI`.
struct MacAssistantWindowView: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(MacAppContainer.self) private var appContainer

    var isEmbedded: Bool = false

    @State private var controller = CloudflareAssistantController.shared

    var body: some View {
        Group {
            if !authManager.isAuthenticated {
                ContentUnavailableView(
                    String(localized: "mac.assistant.signedOut", defaultValue: "请先登录账户"),
                    systemImage: "person.crop.circle.badge.exclamationmark",
                    description: Text(String(localized: "mac.assistant.signedOut.desc", defaultValue: "登录后即可通过 AI 助手查询域名、DNS、SSL、WAF 与流量统计。"))
                )
            } else {
                AssistantMacView(
                    assistant: controller.manager,
                    scopeToolbarContent: {
                        CloudflareZoneScopePicker(controller: controller)
                    },
                    leadingComposerSettings: { EmptyView() },
                    extraAttachActions: { EmptyView() },
                    welcomeSubtitle: {
                        Text(String(localized: "assistant.welcome.subtitle", defaultValue: "查询域名、DNS、SSL/TLS、WAF 与流量，写操作需内联审批"))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                )
                .assistantTheme(CloudflareAssistantController.appTheme)
            }
        }
        .frame(minWidth: isEmbedded ? 620 : 680, minHeight: isEmbedded ? 480 : 560)
        .navigationTitle(isEmbedded ? "" : String(localized: "assistant.title", defaultValue: "Cloudflare 助手"))
        .task(id: authManager.currentAccountId) {
            guard authManager.isAuthenticated else { return }
            controller.configure(apiClient: appContainer.apiClient, zones: appContainer.zoneListStore.zones)
            await controller.refreshAvailableZonesIfNeeded()
        }
        .onAppear {
            guard authManager.isAuthenticated else { return }
            controller.configure(apiClient: appContainer.apiClient, zones: appContainer.zoneListStore.zones)
        }
        .onChange(of: appContainer.zoneListStore.zones) { _, updated in
            if !updated.isEmpty {
                controller.updateAvailableZones(updated)
            }
        }
    }
}
