import SwiftUI

/// Standalone focused single-zone window (`WindowGroup(id: MacSceneID.zoneFocus, for: MacZoneWindowPayload.self)`).
struct MacZoneFocusWindowView: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(MacAppContainer.self) private var appContainer
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismiss) private var dismiss

    let payload: MacZoneWindowPayload

    @State private var coordinator: MacWindowCoordinator

    init(payload: MacZoneWindowPayload) {
        self.payload = payload
        _coordinator = State(
            initialValue: MacWindowCoordinator(
                initialDestination: .zone(payload.zoneID),
                initialPanel: payload.initialPanel,
                isStandaloneZoneWindow: true
            )
        )
    }

    private var zone: Zone? {
        appContainer.zoneListStore.zone(for: payload.zoneID)
    }

    private var searchBinding: Binding<String> {
        Binding(
            get: { coordinator.activeSearchText },
            set: { coordinator.activeSearchText = $0 }
        )
    }

    private var subtitleText: String {
        guard let zone else { return "" }
        var parts = [zone.plan?.name ?? L10n.zonePlanFree]
        parts.append(zone.paused ? L10n.zonePaused : zone.status.displayName)
        if zone.developmentMode > 0 {
            parts.append(String(localized: "mac.zone.devModeShort", defaultValue: "开发模式"))
        }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        Group {
            if !authManager.isAuthenticated {
                ContentUnavailableView(
                    String(localized: "mac.focus.signedOut", defaultValue: "当前未登录"),
                    systemImage: "person.crop.circle.badge.xmark",
                    description: Text(String(localized: "mac.focus.signedOut.desc", defaultValue: "请先在主窗口登录 Cloudflare 账户。"))
                )
            } else if let zone {
                NavigationStack {
                    MacZoneDetailContentRouter(
                        zone: zone,
                        session: appContainer.session(for: zone),
                        coordinator: coordinator,
                        onExportBIND: { exportBIND(for: zone) }
                    )
                    .navigationTitle(zone.name)
                    .navigationSubtitle(subtitleText)
                    .toolbarTitleMenu {
                        MacZoneTitleMenuContent(
                            zone: zone,
                            coordinator: coordinator,
                            appContainer: appContainer,
                            allowOpenNewWindow: false,
                            openWindow: openWindow
                        )
                    }
                }
                .searchable(
                    text: searchBinding,
                    isPresented: $coordinator.isSearchPresented,
                    placement: .toolbar,
                    prompt: Text(coordinator.activeSearchPrompt)
                )
                .toolbar {
                    MacWindowToolbar(
                        authManager: authManager,
                        coordinator: coordinator,
                        onOpenAssistant: {
                            openWindow(id: MacSceneID.assistant)
                        },
                        onOpenDiagnostics: { openWindow(id: MacSceneID.diagnostics) }
                    )
                }
                .inspector(isPresented: $coordinator.isInspectorPresented) {
                    MacInspectorHostView(
                        coordinator: coordinator,
                        selectedZone: zone
                    )
                    .inspectorColumnWidth(min: 280, ideal: 320, max: 380)
                }
                .focusedSceneValue(\.windowCoordinator, coordinator)
                .modifier(
                    MacWindowSharedPresentations(
                        coordinator: coordinator,
                        appContainer: appContainer,
                        selectedZone: zone
                    )
                )
            } else {
                ContentUnavailableView {
                    Label(
                        String(localized: "mac.focus.zoneUnavailable", defaultValue: "未找到该域名"),
                        systemImage: "globe.badge.chevron.backward"
                    )
                } description: {
                    Text(String(localized: "mac.focus.zoneUnavailable.desc", defaultValue: "该域名可能已被删除，或不属于当前活动账户。"))
                } actions: {
                    Button(String(localized: "common.close", defaultValue: "关闭窗口")) {
                        dismiss()
                    }
                    .buttonStyle(.glassProminent)
                }
            }
        }
        .frame(minWidth: 800, minHeight: 560)
        .onChange(of: coordinator.refreshTrigger) { _, _ in
            guard let zone else { return }
            Task { await refreshZone(zone) }
        }
    }

    private func exportBIND(for zone: Zone) {
        let session = appContainer.session(for: zone)
        Task {
            let ok = await session.dnsViewModel.exportRecords()
            if ok, let url = session.dnsViewModel.exportURL,
               let content = try? String(contentsOf: url, encoding: .utf8) {
                coordinator.prepareBINDExport(zoneName: zone.name, content: content)
            }
        }
    }

    private func refreshZone(_ zone: Zone) async {
        let session = appContainer.session(for: zone)
        switch coordinator.activePanel {
        case .overview:
            await session.detailViewModel.refresh(forceLifecycle: true)
            if let updated = session.detailViewModel.zone {
                appContainer.zoneListStore.updateZone(updated)
            }
        case .dns:
            await session.dnsViewModel.refresh()
        case .rules:
            if coordinator.rulesSurface == .rulesets {
                async let overview: Void = session.rulesOverviewViewModel.refresh()
                async let phase: Void = session.phaseRulesViewModel(for: coordinator.selectedRulesPhase).refresh()
                _ = await (overview, phase)
            } else {
                await session.pageRuleViewModel.refresh()
            }
        case .ssl:
            await session.sslViewModel.load()
        case .analytics:
            await session.analyticsViewModel.load()
        }
    }
}
