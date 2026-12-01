import SwiftUI

/// Optional opt-in MenuBarExtra window (disabled by default; reads existing `MacZoneListStore` without extra polling).
struct MacMenuBarExtraView: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(MacAppContainer.self) private var appContainer
    @Environment(\.openWindow) private var openWindow

    @State private var statusMessage: String?
    @State private var statusIsError = false
    @State private var pendingPurgeZone: Zone?

    private var store: MacZoneListStore {
        appContainer.zoneListStore
    }

    private var attentionZones: [Zone] {
        store.filteredZones(filter: .needsAttention, searchText: "")
    }

    private var previewZones: [Zone] {
        if !attentionZones.isEmpty {
            return Array(attentionZones.prefix(6))
        }
        return Array(store.filteredZones(filter: .all, searchText: "").prefix(6))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("SteveCFDNS")
                        .font(.headline)
                    Text(authManager.currentAccount?.label ?? String(localized: "mac.menubar.signedOut", defaultValue: "未登录"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if authManager.isAuthenticated {
                    Button {
                        Task { await store.refresh() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .buttonStyle(.borderless)
                    .disabled(store.isLoading)
                }
            }
            .padding(14)

            Divider()

            if !authManager.isAuthenticated {
                VStack(spacing: 10) {
                    Text(String(localized: "mac.menubar.signInPrompt", defaultValue: "请打开主窗口登录 Cloudflare 账户。"))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button(String(localized: "mac.menubar.openMain", defaultValue: "打开主窗口")) {
                        openWindow(id: MacSceneID.workspace)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding()
            } else {
                HStack(spacing: 8) {
                    MacStatusBadge(
                        text: String(localized: "mac.menubar.totalZones", defaultValue: "域名 \(store.counts.all)"),
                        tone: .neutral
                    )
                    MacStatusBadge(
                        text: String(localized: "mac.menubar.attentionZones", defaultValue: "需关注 \(store.counts.needsAttention)"),
                        tone: store.counts.needsAttention > 0 ? .warning : .positive
                    )
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)

                Divider()

                if previewZones.isEmpty {
                    Text(L10n.zoneNoMatch)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(spacing: 2) {
                            ForEach(previewZones) { zone in
                                HStack(spacing: 8) {
                                    Circle()
                                        .fill(
                                            (zone.paused ? MacStatusPalette.Tone.warning : MacStatusPalette.zoneStatus(zone.status)).color
                                        )
                                        .frame(width: 7, height: 7)

                                    Text(zone.name)
                                        .font(.callout.weight(.medium))
                                        .lineLimit(1)
                                        .truncationMode(.middle)

                                    Spacer(minLength: 4)

                                    Button {
                                        openWindow(
                                            id: MacSceneID.zoneFocus,
                                            value: MacZoneWindowPayload(zoneID: zone.id, initialPanel: .dns)
                                        )
                                    } label: {
                                        Image(systemName: "macwindow")
                                            .font(.caption)
                                    }
                                    .buttonStyle(.borderless)
                                    .help(String(localized: "mac.zone.openInNewWindow", defaultValue: "在新窗口打开"))

                                    Button {
                                        pendingPurgeZone = zone
                                    } label: {
                                        Label(L10n.zonePurgeAllAction, systemImage: "trash")
                                            .labelStyle(.iconOnly)
                                            .font(.caption)
                                    }
                                    .buttonStyle(.borderless)
                                    .help(L10n.zonePurgeAllAction)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                if let pendingZone = pendingPurgeZone {
                    Divider()
                    HStack(spacing: 8) {
                        Text(String(localized: "mac.menubar.purgeConfirm", defaultValue: "清除 \(pendingZone.name) 全部缓存？"))
                            .font(.caption.weight(.medium))
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer(minLength: 4)
                        Button(L10n.cancel) {
                            pendingPurgeZone = nil
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)

                        Button(L10n.confirm, role: .destructive) {
                            let target = pendingZone
                            pendingPurgeZone = nil
                            Task {
                                let session = appContainer.session(for: target)
                                await session.detailViewModel.purgeCache()
                                if session.detailViewModel.showError {
                                    statusIsError = true
                                    statusMessage = session.detailViewModel.errorMessage ?? L10n.loadFailed
                                } else {
                                    statusIsError = false
                                    statusMessage = "\(L10n.zoneCacheClearedTitle): \(target.name)"
                                }
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.mini)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.orange.opacity(0.08))
                } else if let statusMessage {
                    Divider()
                    Text(statusMessage)
                        .font(.caption)
                        .foregroundStyle(statusIsError ? .red : .green)
                        .lineLimit(2)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                }
            }

            Divider()

            HStack {
                Button(String(localized: "mac.menubar.openMain", defaultValue: "打开主窗口")) {
                    openWindow(id: MacSceneID.workspace)
                }
                .buttonStyle(.borderless)

                Spacer()

                SettingsLink {
                    Text(L10n.settingsTitle)
                }
                .buttonStyle(.borderless)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
        .frame(width: 320, height: 360)
    }
}
