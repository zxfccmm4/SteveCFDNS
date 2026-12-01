import AssistantUI
import SwiftUI

struct MacSidebarView: View {
    @Environment(MacAppContainer.self) private var appContainer
    @Environment(\.openWindow) private var openWindow
    @Bindable var coordinator: MacWindowCoordinator

    @AppStorage(ZoneListPreferences.showExpirationInListKey)
    private var showExpirationInList = ZoneListPreferences.defaultShowExpirationInList

    @State private var cachedVisibleZones: [Zone] = []
    @State private var assistantController = CloudflareAssistantController.shared

    private var store: MacZoneListStore {
        appContainer.zoneListStore
    }

    private var activeAIProviderName: String {
        assistantController.activeProviderLabel
    }

    var body: some View {
        List(selection: $coordinator.sidebarSelection) {
            Section {
                assistantSidebarEntry
                    .tag(MacSidebarDestination.assistant)
                    .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8))
            }

            Section {
                filterStrip
                    .listRowInsets(EdgeInsets(top: 2, leading: 6, bottom: 4, trailing: 6))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }

            if store.isShowingStaleCache {
                HStack(spacing: 6) {
                    Image(systemName: "clock.badge.exclamationmark")
                        .foregroundStyle(.orange)
                    Text(String(localized: "mac.sidebar.staleCache", defaultValue: "离线缓存"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(String(localized: "common.refresh", defaultValue: "刷新")) {
                        Task { await store.refresh() }
                    }
                    .buttonStyle(.borderless)
                    .font(.caption)
                }
                .listRowSeparator(.hidden)
            }

            Section {
                if store.isLoading && store.zones.isEmpty {
                    HStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.small)
                        Text(L10n.loading)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 8)
                } else if cachedVisibleZones.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.zoneNoMatch)
                            .font(.callout.weight(.medium))
                            .foregroundStyle(.secondary)
                        Text(
                            coordinator.zoneSearchText.isEmpty
                                ? String(localized: "mac.sidebar.emptyFilter", defaultValue: "切换筛选条件或点击「+」添加域名")
                                : L10n.zoneEmptyHintSearch
                        )
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 8)
                } else {
                    ForEach(cachedVisibleZones) { zone in
                        MacSidebarZoneRow(
                            zone: zone,
                            expiresOn: store.displayedExpiresOn(for: zone),
                            isExpiringSoon: store.isExpiringSoon(zone),
                            showExpiration: showExpirationInList
                        )
                        .tag(MacSidebarDestination.zone(zone.id))
                        .contextMenu {
                            zoneContextMenu(for: zone)
                        }
                    }

                    if store.canLoadMore {
                        Button {
                            Task { await store.loadNextPage() }
                        } label: {
                            HStack {
                                Spacer()
                                if store.isLoading {
                                    ProgressView().controlSize(.small)
                                } else {
                                    Text(String(localized: "mac.sidebar.loadMore", defaultValue: "加载更多域名"))
                                        .font(.caption.weight(.medium))
                                }
                                Spacer()
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.borderless)
                    }
                }
            } header: {
                HStack(spacing: 6) {
                    Text(String(localized: "mac.sidebar.domains", defaultValue: "域名"))
                    Text("\(cachedVisibleZones.count)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.tertiary)
                        .contentTransition(.numericText(value: Double(cachedVisibleZones.count)))
                        .animation(.spring(duration: 0.36, bounce: 0.14), value: cachedVisibleZones.count)

                    Spacer()

                    sortMenu

                    Button {
                        coordinator.activeSheet = .addZone
                    } label: {
                        Image(systemName: "plus")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.borderless)
                    .help(L10n.zoneAddTitle)
                    .accessibilityLabel(L10n.zoneAddTitle)
                }
            }

            Section(String(localized: "mac.sidebar.accountSection", defaultValue: "账户级资源")) {
                Label(L10n.workersTitle, systemImage: "shippingbox")
                    .tag(MacSidebarDestination.workers)
            }
        }
        .listStyle(.sidebar)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            sidebarFooter
        }
        .onAppear {
            recomputeVisibleZones()
        }
        .onChange(of: store.zones) { _, _ in
            recomputeVisibleZones()
        }
        .onChange(of: store.sortOrder) { _, _ in
            recomputeVisibleZones()
        }
        .onChange(of: store.counts) { _, _ in
            recomputeVisibleZones()
        }
        .onChange(of: coordinator.zoneSmartFilter) { _, _ in
            recomputeVisibleZones()
        }
        .onChange(of: coordinator.zoneSearchText) { _, _ in
            recomputeVisibleZones()
        }
        .onChange(of: coordinator.sidebarSelection) { _, newValue in
            if case .zone(let zoneID) = newValue {
                appContainer.scheduleAdjacentDNSPrewarm(
                    selectedZoneID: zoneID,
                    visibleZones: cachedVisibleZones
                )
            }
        }
    }

    private func recomputeVisibleZones() {
        cachedVisibleZones = store.filteredZones(
            filter: coordinator.zoneSmartFilter,
            searchText: coordinator.zoneSearchText
        )
    }

    private var assistantSidebarEntry: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.accentColor.opacity(0.22),
                                Color.purple.opacity(0.20)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color.accentColor.opacity(0.28), lineWidth: 0.75)
                    )
                Image(systemName: "sparkles")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.accentColor, Color.purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(String(localized: "assistant.title", defaultValue: "Cloudflare 助手"))
                    .font(.callout.weight(.semibold))
                    .lineLimit(1)
                HStack(spacing: 4) {
                    AIProviderInlineIcon(
                        selection: assistantController.activeSelection,
                        providerStore: assistantController.manager.providerStore,
                        size: 11
                    )
                    Text(activeAIProviderName)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 4)

            Button {
                openWindow(id: MacSceneID.assistant)
            } label: {
                Image(systemName: "macwindow.badge.plus")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)
            .help(String(localized: "mac.assistant.openPopout", defaultValue: "在独立窗口中打开 (⇧⌘A)"))
        }
        .padding(.vertical, 3)
        .contextMenu {
            Button {
                coordinator.selectAssistant()
            } label: {
                Label(String(localized: "assistant.title", defaultValue: "Cloudflare 助手"), systemImage: "sparkles")
            }
            Button {
                openWindow(id: MacSceneID.assistant)
            } label: {
                Label(String(localized: "mac.assistant.openPopout", defaultValue: "在独立窗口中打开"), systemImage: "macwindow.badge.plus")
            }
        }
    }

    private var filterStrip: some View {
        MacMailCategoryPicker(
            items: MacZoneSmartFilter.allCases,
            selection: $coordinator.zoneSmartFilter,
            title: \.title,
            systemImage: \.systemImage,
            tint: { filter in
                switch filter {
                case .all: return .blue
                case .needsAttention: return .orange
                case .expiringSoon: return .indigo
                case .paused: return .red
                }
            },
            badgeCount: { filter in
                let count = store.counts.count(for: filter)
                return (count > 0 || filter == .all) ? count : nil
            },
            collapsesUnselected: true,
            fillWidth: true,
            controlSize: .small
        )
        .padding(.vertical, 2)
    }

    private var sortMenu: some View {
        Menu {
            ForEach(MacZoneSortOrder.allCases) { order in
                Button {
                    store.sortOrder = order
                } label: {
                    HStack {
                        Text(order.title)
                        if store.sortOrder == order {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            Image(systemName: "arrow.up.arrow.down")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .help(String(localized: "mac.sidebar.sortHelp", defaultValue: "切换域名排序方式"))
    }

    private var sidebarFooter: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 10) {
                if let lastRefreshed = store.lastRefreshedAt {
                    Text(lastRefreshed, style: .relative)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else {
                    Text("\(store.zones.count) \(L10n.mainTabZones)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    coordinator.activeSheet = .quickSwitcher
                } label: {
                    Image(systemName: "command")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
                .help(String(localized: "mac.menu.quickSwitch", defaultValue: "快速切换域名… (⌘K)"))

                SettingsLink {
                    Image(systemName: "gearshape")
                        .font(.callout)
                }
                .buttonStyle(.borderless)
                .help(L10n.settingsTitle)
                .accessibilityLabel(L10n.settingsTitle)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
        }
    }

    @ViewBuilder
    private func zoneContextMenu(for zone: Zone) -> some View {
        ForEach(MacZonePanel.allCases) { panel in
            Button {
                coordinator.selectZone(zone.id, panel: panel)
            } label: {
                Label(panel.title, systemImage: panel.systemImage)
            }
        }

        Divider()

        Button {
            openWindow(
                id: MacSceneID.zoneFocus,
                value: MacZoneWindowPayload(zoneID: zone.id, initialPanel: coordinator.activePanel)
            )
        } label: {
            Label(
                String(localized: "mac.zone.openInNewWindow", defaultValue: "在新窗口打开"),
                systemImage: "macwindow.badge.plus"
            )
        }

        Button {
            MacClipboard.copy(zone.name)
            coordinator.showToast("\(L10n.copied): \(zone.name)")
        } label: {
            Label(
                String(localized: "mac.zone.copyName", defaultValue: "复制域名"),
                systemImage: "doc.on.doc"
            )
        }

        Divider()

        Button {
            coordinator.activeSheet = .selectivePurge(zone)
        } label: {
            Label(
                String(localized: "mac.zone.selectivePurge", defaultValue: "选择性清除缓存…"),
                systemImage: "line.3.horizontal.decrease"
            )
        }

        Button {
            coordinator.pendingPurgeAllZone = zone
        } label: {
            Label(L10n.zonePurgeAllAction, systemImage: "trash")
        }

        Button {
            Task { await store.refresh() }
        } label: {
            Label(String(localized: "common.refresh", defaultValue: "刷新列表"), systemImage: "arrow.clockwise")
        }
    }
}

private struct MacSidebarZoneRow: View {
    let zone: Zone
    let expiresOn: Date?
    let isExpiringSoon: Bool
    let showExpiration: Bool

    private var statusTone: MacStatusPalette.Tone {
        if zone.paused { return .warning }
        return MacStatusPalette.zoneStatus(zone.status)
    }

    private var subtitleText: String {
        var parts: [String] = [zone.plan?.name ?? L10n.zonePlanFree]
        if zone.paused {
            parts.append(L10n.zonePaused)
        } else if zone.status != .active {
            parts.append(zone.status.displayName)
        }
        if showExpiration, let expiresOn {
            parts.append(expiresOn.formatted(date: .numeric, time: .omitted))
        }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 9) {
            Circle()
                .fill(statusTone.color)
                .frame(width: 7.5, height: 7.5)

            VStack(alignment: .leading, spacing: 2) {
                Text(zone.name)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                    .truncationMode(.middle)

                Text(subtitleText)
                    .font(.caption)
                    .foregroundStyle(isExpiringSoon ? .orange : .secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            if zone.paused {
                Image(systemName: "pause.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
            } else if zone.status != .active {
                Image(systemName: zone.status.iconName)
                    .font(.caption)
                    .foregroundStyle(statusTone.color)
            } else if isExpiringSoon {
                Image(systemName: "calendar.badge.exclamationmark")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .padding(.vertical, 2)
    }
}
