import SwiftUI

/// Native macOS Settings scene backed by `TabView` and `.windowResizability(.contentSize)`.
struct MacSettingsView: View {
    private enum SettingsTab: String, Hashable {
        case general
        case accounts
        case aiAssistant
        case diagnostics
        case about
    }

    @State private var selectedTab: SettingsTab = .general

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab(
                String(localized: "mac.settings.tab.general", defaultValue: "通用"),
                systemImage: "gearshape",
                value: SettingsTab.general
            ) {
                MacGeneralSettingsTab()
            }

            Tab(
                L10n.settingsAccountManagement,
                systemImage: "person.2",
                value: SettingsTab.accounts
            ) {
                MacAccountsSettingsTab()
            }

            Tab(
                String(localized: "settings.section.aiAssistant", defaultValue: "AI 助手"),
                systemImage: "sparkles",
                value: SettingsTab.aiAssistant
            ) {
                MacAISettingsTab()
            }

            Tab(
                String(localized: "mac.settings.tab.diagnostics", defaultValue: "诊断"),
                systemImage: "stethoscope",
                value: SettingsTab.diagnostics
            ) {
                MacDiagnosticsSettingsTab()
            }

            Tab(
                L10n.settingsAbout,
                systemImage: "info.circle",
                value: SettingsTab.about
            ) {
                MacAboutSettingsTab()
            }
        }
        .frame(width: 600)
        .frame(minHeight: 380, idealHeight: 460)
    }
}
