import SwiftUI

/// Spotlight-style `⌘K` quick domain & module switcher with keyboard navigation.
struct MacQuickZoneSwitcherSheet: View {
    @Environment(MacAppContainer.self) private var appContainer
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismiss) private var dismiss

    @Bindable var coordinator: MacWindowCoordinator

    @State private var query = ""
    @State private var targetPanel: MacZonePanel = .dns
    @State private var highlightedZoneID: String?
    @FocusState private var isQueryFocused: Bool

    private var matchingZones: [Zone] {
        appContainer.zoneListStore.filteredZones(filter: .all, searchText: query)
    }

    private var activeZone: Zone? {
        if let id = highlightedZoneID,
           let match = matchingZones.first(where: { $0.id == id }) {
            return match
        }
        return matchingZones.first
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.title3)
                    .foregroundStyle(.secondary)

                TextField(
                    String(localized: "mac.quickSwitch.placeholder", defaultValue: "输入域名快速跳转…"),
                    text: $query
                )
                .textFieldStyle(.plain)
                .font(.title3)
                .focused($isQueryFocused)
                .onSubmit {
                    openHighlighted(inNewWindow: false)
                }

                Button(L10n.cancel) {
                    dismiss()
                }
                .buttonStyle(.borderless)
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)

            Divider()

            HStack(spacing: 10) {
                Text(String(localized: "mac.quickSwitch.openPanel", defaultValue: "目标模块"))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                MacPillSelector(
                    items: MacZonePanel.allCases,
                    selection: $targetPanel,
                    title: \.title,
                    systemImage: \.systemImage,
                    tint: MacStatusPalette.panelTint,
                    controlSize: .small
                )

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)

            Divider()

            if matchingZones.isEmpty {
                ContentUnavailableView(
                    L10n.zoneNoMatch,
                    systemImage: "magnifyingglass",
                    description: Text(L10n.zoneEmptyHintSearch)
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(matchingZones, selection: $highlightedZoneID) { zone in
                    HStack(spacing: 10) {
                        Circle()
                            .fill(
                                (zone.paused ? MacStatusPalette.Tone.warning : MacStatusPalette.zoneStatus(zone.status)).color
                            )
                            .frame(width: 8, height: 8)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(zone.name)
                                .font(.body.weight(.medium))
                            Text("\(zone.plan?.name ?? L10n.zonePlanFree) · \(zone.account.name)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        MacStatusBadge(
                            text: zone.paused ? L10n.zonePaused : zone.status.displayName,
                            tone: zone.paused ? .warning : MacStatusPalette.zoneStatus(zone.status)
                        )
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        highlightedZoneID = zone.id
                        openHighlighted(inNewWindow: false)
                    }
                }
                .listStyle(.inset)
            }

            Divider()

            HStack(spacing: 12) {
                Text("↩ \(String(localized: "mac.quickSwitch.jump", defaultValue: "切换"))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("⌘↩ \(String(localized: "mac.zone.openInNewWindow", defaultValue: "在新窗口打开"))")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                Button {
                    openHighlighted(inNewWindow: true)
                } label: {
                    Label(
                        String(localized: "mac.zone.openInNewWindow", defaultValue: "在新窗口打开"),
                        systemImage: "macwindow.badge.plus"
                    )
                }
                .buttonStyle(.glass)
                .controlSize(.small)
                .keyboardShortcut(.return, modifiers: [.command])
                .disabled(activeZone == nil)

                Button(String(localized: "mac.quickSwitch.open", defaultValue: "打开")) {
                    openHighlighted(inNewWindow: false)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.small)
                .disabled(activeZone == nil)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .frame(width: 560, height: 430)
        .onAppear {
            targetPanel = coordinator.activePanel
            highlightedZoneID = coordinator.selectedZoneID ?? matchingZones.first?.id
            isQueryFocused = true
        }
        .onChange(of: query) { _, _ in
            highlightedZoneID = matchingZones.first?.id
        }
        .onKeyPress(.downArrow) {
            moveHighlight(delta: 1)
            return .handled
        }
        .onKeyPress(.upArrow) {
            moveHighlight(delta: -1)
            return .handled
        }
    }

    private func moveHighlight(delta: Int) {
        guard !matchingZones.isEmpty else { return }
        if let currentID = highlightedZoneID,
           let idx = matchingZones.firstIndex(where: { $0.id == currentID }) {
            let nextIdx = max(0, min(matchingZones.count - 1, idx + delta))
            highlightedZoneID = matchingZones[nextIdx].id
        } else {
            highlightedZoneID = matchingZones.first?.id
        }
    }

    private func openHighlighted(inNewWindow: Bool) {
        guard let zone = activeZone else { return }
        if inNewWindow {
            openWindow(
                id: MacSceneID.zoneFocus,
                value: MacZoneWindowPayload(zoneID: zone.id, initialPanel: targetPanel)
            )
        } else {
            coordinator.selectZone(zone.id, panel: targetPanel)
        }
        dismiss()
    }
}
