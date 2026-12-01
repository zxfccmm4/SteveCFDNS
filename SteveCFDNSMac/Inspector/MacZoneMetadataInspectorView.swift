import SwiftUI

struct MacZoneMetadataInspectorView: View {
    @Environment(MacAppContainer.self) private var appContainer
    @Environment(\.openWindow) private var openWindow

    let zone: Zone
    @Bindable var detailViewModel: ZoneDetailViewModel
    @Bindable var coordinator: MacWindowCoordinator

    private var activeZone: Zone {
        detailViewModel.zone ?? zone
    }

    private var expiresOn: Date? {
        detailViewModel.domainExpiresOn ?? appContainer.zoneListStore.displayedExpiresOn(for: activeZone)
    }

    private var registeredOn: Date {
        detailViewModel.domainRegisteredOn ?? appContainer.zoneListStore.displayedRegisteredOn(for: activeZone)
    }

    var body: some View {
        Form {
            Section(L10n.zoneDetailsSection) {
                LabeledContent(String(localized: "mac.zone.name", defaultValue: "域名")) {
                    Text(activeZone.name)
                        .font(.callout.weight(.semibold))
                        .textSelection(.enabled)
                }

                LabeledContent(String(localized: "mac.zone.status", defaultValue: "状态")) {
                    MacStatusBadge(
                        text: activeZone.paused ? L10n.zonePaused : activeZone.status.displayName,
                        tone: activeZone.paused ? .warning : MacStatusPalette.zoneStatus(activeZone.status)
                    )
                }

                LabeledContent(String(localized: "mac.zone.plan", defaultValue: "套餐")) {
                    Text(activeZone.plan?.name ?? L10n.zonePlanFree)
                }

                LabeledContent(L10n.zoneAccount) {
                    Text(activeZone.account.name)
                }

                MacCopyableValueRow(label: "Zone ID", value: activeZone.id) {
                    coordinator.showToast("\(L10n.copied): Zone ID")
                }
            }

            Section(String(localized: "mac.inspector.lifecycle", defaultValue: "域名生命周期")) {
                LabeledContent(L10n.zoneRegisteredAt) {
                    Text(registeredOn.formatted(date: .abbreviated, time: .omitted))
                        .monospacedDigit()
                }

                LabeledContent(L10n.zoneExpiresAt) {
                    if let expiresOn {
                        Text(expiresOn.formatted(date: .abbreviated, time: .omitted))
                            .monospacedDigit()
                    } else {
                        Text(L10n.zoneExpirationUnavailable)
                            .foregroundStyle(.secondary)
                    }
                }

                Button {
                    Task {
                        await detailViewModel.refreshExpiration()
                        appContainer.zoneListStore.reloadLifecycleSnapshot()
                    }
                } label: {
                    HStack(spacing: 6) {
                        if detailViewModel.isLoadingDomainLifecycle {
                            ProgressView().controlSize(.small)
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                        Text(L10n.zoneRefreshExpirationInfo)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(detailViewModel.isLoadingDomainLifecycle)
            }

            if !activeZone.nameServers.isEmpty {
                Section(L10n.zoneNameServersTitle) {
                    ForEach(Array(activeZone.nameServers.enumerated()), id: \.offset) { index, ns in
                        MacCopyableValueRow(label: "NS \(index + 1)", value: ns) {
                            coordinator.showToast("\(L10n.copied): \(ns)")
                        }
                    }
                }
            }

            if !coordinator.isStandaloneZoneWindow {
                Section(String(localized: "mac.inspector.quickActions", defaultValue: "快捷操作")) {
                    Button {
                        openWindow(
                            id: MacSceneID.zoneFocus,
                            value: MacZoneWindowPayload(zoneID: activeZone.id, initialPanel: coordinator.activePanel)
                        )
                    } label: {
                        Label(
                            String(localized: "mac.zone.openInNewWindow", defaultValue: "在新窗口打开"),
                            systemImage: "macwindow.badge.plus"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .formStyle(.grouped)
    }
}
