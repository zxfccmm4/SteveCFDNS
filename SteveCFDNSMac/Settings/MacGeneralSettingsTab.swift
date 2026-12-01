import SwiftUI

struct MacGeneralSettingsTab: View {
    @Environment(MacAppContainer.self) private var appContainer

    @AppStorage(ZoneListPreferences.filterByDNSManageabilityKey)
    private var filterByDNSManageability = ZoneListPreferences.defaultFilterByDNSManageability

    @AppStorage(ZoneListPreferences.showExpirationInListKey)
    private var showExpirationInList = ZoneListPreferences.defaultShowExpirationInList

    @AppStorage(DNSRecordPreferences.showSuggestionsKey)
    private var showDNSSuggestions = DNSRecordPreferences.defaultShowSuggestions

    @AppStorage(MacPreferencesKey.defaultZonePanel)
    private var defaultZonePanelRaw = MacZonePanel.dns.rawValue

    @AppStorage(MacPreferencesKey.autoRefreshZonesEnabled)
    private var autoRefreshZonesEnabled = true

    @State private var showClearCacheConfirm = false
    @State private var cacheClearedFeedback = false

    private var menuBarToggleBinding: Binding<Bool> {
        Binding(
            get: { appContainer.showMenuBarExtra },
            set: { appContainer.showMenuBarExtra = $0 }
        )
    }

    private var defaultPanelBinding: Binding<MacZonePanel> {
        Binding(
            get: { MacZonePanel(rawValue: defaultZonePanelRaw) ?? .dns },
            set: { defaultZonePanelRaw = $0.rawValue }
        )
    }

    var body: some View {
        Form {
            Section(String(localized: "mac.settings.general.display", defaultValue: "列表与显示")) {
                Toggle(L10n.settingsZoneFilterToggleTitle, isOn: $filterByDNSManageability)
                Toggle(L10n.settingsZoneListExpirationToggleTitle, isOn: $showExpirationInList)
                Toggle(L10n.settingsDNSSuggestionsToggleTitle, isOn: $showDNSSuggestions)

                Picker(
                    String(localized: "mac.settings.general.defaultPanel", defaultValue: "默认打开模块"),
                    selection: defaultPanelBinding
                ) {
                    ForEach(MacZonePanel.allCases) { panel in
                        Label(panel.title, systemImage: panel.systemImage)
                            .tag(panel)
                    }
                }
            }

            Section(String(localized: "mac.settings.general.desktop", defaultValue: "桌面与同步")) {
                Toggle(
                    String(localized: "mac.settings.general.autoRefresh", defaultValue: "每 12 小时自动刷新域名列表"),
                    isOn: $autoRefreshZonesEnabled
                )

                Toggle(isOn: menuBarToggleBinding) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "mac.settings.general.menuBar", defaultValue: "在菜单栏显示快捷状态图标"))
                        Text(String(localized: "mac.settings.general.menuBar.desc", defaultValue: "随时查看需关注域名并一键打开独立域名窗口或清除缓存。"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section(String(localized: "mac.settings.general.storage", defaultValue: "本地缓存")) {
                LabeledContent {
                    HStack(spacing: 10) {
                        if cacheClearedFeedback {
                            Label(
                                String(localized: "mac.settings.general.cacheCleared", defaultValue: "已清空"),
                                systemImage: "checkmark.circle.fill"
                            )
                            .font(.caption)
                            .foregroundStyle(.green)
                        }

                        Button(String(localized: "mac.settings.general.clearCache", defaultValue: "清除本地缓存…")) {
                            showClearCacheConfirm = true
                        }
                        .buttonStyle(.bordered)
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "mac.settings.general.cacheTitle", defaultValue: "离线域名、DNS 与生命周期缓存"))
                        Text(String(localized: "mac.settings.general.cacheDesc", defaultValue: "仅清除本机 SwiftData 与到期时间缓存，不影响已保存的 API Token。"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .onChange(of: filterByDNSManageability) { _, _ in
            Task { await appContainer.zoneListStore.refresh() }
        }
        .confirmationDialog(
            String(localized: "mac.settings.general.clearCacheConfirmTitle", defaultValue: "清除全部本地缓存？"),
            isPresented: $showClearCacheConfirm,
            titleVisibility: .visible
        ) {
            Button(String(localized: "mac.settings.general.clearCacheConfirm", defaultValue: "清除缓存"), role: .destructive) {
                appContainer.clearAllCaches()
                cacheClearedFeedback = true
                Task {
                    await appContainer.zoneListStore.refresh()
                    try? await Task.sleep(for: .seconds(2))
                    cacheClearedFeedback = false
                }
            }
            Button(L10n.cancel, role: .cancel) {}
        } message: {
            Text(String(localized: "mac.settings.general.clearCacheConfirmBody", defaultValue: "清除后将重新从 Cloudflare 拉取最新域名与 DNS 记录。"))
        }
    }
}
