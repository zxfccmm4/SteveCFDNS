import AssistantUI
import SwiftUI

/// macOS Settings tab for managing AI Providers and Cloudflare Skills via `AssistantUI`.
struct MacAISettingsTab: View {
    private enum SectionTab: String, CaseIterable {
        case providers
        case skills
    }

    @State private var selectedSection: SectionTab = .providers
    @State private var controller = CloudflareAssistantController.shared

    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $selectedSection) {
                Text(String(localized: "ai.providers.title", defaultValue: "AI 服务商"))
                    .tag(SectionTab.providers)
                Text(String(localized: "skills.title", defaultValue: "Cloudflare Skills"))
                    .tag(SectionTab.skills)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 8)

            Group {
                switch selectedSection {
                case .providers:
                    AssistantMacProvidersSheet(assistant: controller.manager)
                case .skills:
                    AssistantMacSkillsSheet(assistant: controller.manager)
                }
            }
            .assistantTheme(CloudflareAssistantController.appTheme)
        }
    }
}
