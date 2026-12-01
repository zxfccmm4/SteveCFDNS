import SwiftData
import SwiftUI

@main
struct SteveCFDNSMacApp: App {
    @State private var authManager = AuthManager()
    @State private var appContainer = MacAppContainer()

    private let modelContainer = MacSwiftDataBootstrap.makeModelContainer()

    private var menuBarInsertedBinding: Binding<Bool> {
        Binding(
            get: { appContainer.showMenuBarExtra },
            set: { newValue in
                if appContainer.showMenuBarExtra != newValue {
                    appContainer.showMenuBarExtra = newValue
                }
            }
        )
    }

    var body: some Scene {
        WindowGroup("SteveCFDNS", id: MacSceneID.workspace) {
            MacMainWindowView()
                .environment(authManager)
                .environment(appContainer)
        }
        .defaultSize(width: 1340, height: 840)
        .windowResizability(.contentMinSize)
        .windowToolbarStyle(.unified(showsTitle: true))
        .modelContainer(modelContainer)
        .commands {
            SidebarCommands()
            InspectorCommands()
            ToolbarCommands()
            MacAppCommands(authManager: authManager, appContainer: appContainer)
        }

        WindowGroup(id: MacSceneID.zoneFocus, for: MacZoneWindowPayload.self) { $payload in
            if let payload {
                MacZoneFocusWindowView(payload: payload)
                    .environment(authManager)
                    .environment(appContainer)
            }
        }
        .defaultSize(width: 1080, height: 740)
        .windowResizability(.contentMinSize)
        .windowToolbarStyle(.unified(showsTitle: true))
        .modelContainer(modelContainer)

        Window(
            String(localized: "assistant.title", defaultValue: "Cloudflare 助手"),
            id: MacSceneID.assistant
        ) {
            MacAssistantWindowView()
                .environment(authManager)
                .environment(appContainer)
        }
        .defaultSize(width: 880, height: 700)
        .windowResizability(.contentMinSize)
        .defaultLaunchBehavior(.suppressed)
        .windowManagerRole(.associated)

        Window(
            String(localized: "mac.diagnostics.title", defaultValue: "诊断与日志"),
            id: MacSceneID.diagnostics
        ) {
            MacDiagnosticsWindowView()
                .environment(authManager)
                .environment(appContainer)
        }
        .defaultSize(width: 900, height: 620)
        .windowResizability(.contentMinSize)
        .defaultLaunchBehavior(.suppressed)
        .windowManagerRole(.associated)

        Settings {
            MacSettingsView()
                .environment(authManager)
                .environment(appContainer)
        }
        .windowResizability(.contentSize)
        .modelContainer(modelContainer)

        MenuBarExtra("SteveCFDNS", systemImage: "cloud.fill", isInserted: menuBarInsertedBinding) {
            MacMenuBarExtraView()
                .environment(authManager)
                .environment(appContainer)
        }
        .menuBarExtraStyle(.window)
    }
}
