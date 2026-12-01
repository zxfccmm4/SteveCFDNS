import SwiftUI

struct MacZoneOverviewView: View {
    @Environment(MacAppContainer.self) private var appContainer

    let zone: Zone
    @Bindable var viewModel: ZoneDetailViewModel
    @Bindable var coordinator: MacWindowCoordinator

    @State private var showDeleteZoneSheet = false
    @State private var deleteConfirmationInput = ""

    private var activeZone: Zone {
        viewModel.zone ?? zone
    }

    private var expiresOn: Date? {
        viewModel.domainExpiresOn ?? appContainer.zoneListStore.displayedExpiresOn(for: activeZone)
    }

    private var registeredOn: Date {
        viewModel.domainRegisteredOn ?? appContainer.zoneListStore.displayedRegisteredOn(for: activeZone)
    }

    private var daysUntilExpiration: Int? {
        guard let expiresOn else { return nil }
        return Calendar.current.dateComponents([.day], from: Date(), to: expiresOn).day
    }

    var body: some View {
        Form {
            Section {
                summaryMetricsGrid
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
            }

            edgeControlAndCacheSection
            domainDetailsSection
            nameServersSection
            dangerZoneSection
        }
        .formStyle(.grouped)
        .scrollEdgeEffectStyle(.soft, for: .top)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: zone.id) {
            await viewModel.loadIfNeeded()
            if let updated = viewModel.zone {
                appContainer.zoneListStore.updateZone(updated)
            }
        }
        .onChange(of: viewModel.showActivationCheckSuccess) { _, triggered in
            if triggered {
                viewModel.showActivationCheckSuccess = false
                coordinator.showToast(
                    String(localized: "mac.zone.activationCheckSent", defaultValue: "已向 Cloudflare 触发 NS 激活检查")
                )
            }
        }
        .onChange(of: viewModel.showError) { _, triggered in
            if triggered, let message = viewModel.errorMessage {
                viewModel.showError = false
                coordinator.showToast(message, systemImage: "exclamationmark.triangle.fill", tone: .critical)
            }
        }
        .onChange(of: viewModel.showDomainLifecycleError) { _, triggered in
            if triggered, let message = viewModel.domainLifecycleErrorMessage {
                viewModel.showDomainLifecycleError = false
                coordinator.showToast(message, systemImage: "exclamationmark.triangle.fill", tone: .warning)
            }
        }
        .sheet(isPresented: $showDeleteZoneSheet) {
            deleteZoneConfirmationSheet
        }
    }

    // MARK: - Top KPI Summary Strip

    private var summaryMetricsGrid: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 190), spacing: 12)],
            spacing: 12
        ) {
            MacKPITile(
                title: String(localized: "mac.zone.status", defaultValue: "运行状态"),
                value: activeZone.paused ? L10n.zonePaused : activeZone.status.displayName,
                subtitle: activeZone.developmentMode > 0
                    ? String(localized: "mac.zone.devModeShort", defaultValue: "开发模式已开启")
                    : activeZone.type.capitalized,
                systemImage: activeZone.paused ? "pause.circle.fill" : activeZone.status.iconName,
                tint: (activeZone.paused ? MacStatusPalette.Tone.warning : MacStatusPalette.zoneStatus(activeZone.status)).color,
                animationDelay: 0.0
            )

            MacKPITile(
                title: String(localized: "mac.zone.plan", defaultValue: "套餐方案"),
                value: activeZone.plan?.name ?? L10n.zonePlanFree,
                subtitle: activeZone.account.name,
                systemImage: "sparkles.rectangle.stack",
                tint: .accentColor,
                animationDelay: 0.05
            )

            MacKPITile(
                title: L10n.zoneExpiresAt,
                value: expiresOn.map { $0.formatted(date: .numeric, time: .omitted) } ?? "—",
                numericValue: daysUntilExpiration.map(Double.init),
                subtitle: {
                    if let days = daysUntilExpiration {
                        return days >= 0
                            ? String(localized: "mac.zone.daysLeft", defaultValue: "剩余 \(days) 天")
                            : String(localized: "mac.zone.expired", defaultValue: "已过期")
                    }
                    return L10n.zoneExpirationUnavailable
                }(),
                systemImage: "calendar",
                tint: (daysUntilExpiration ?? 999) <= 30 ? .orange : .teal,
                animationDelay: 0.10
            )

            MacKPITile(
                title: L10n.zoneNameServersTitle,
                value: "\(activeZone.nameServers.count) NS",
                numericValue: Double(activeZone.nameServers.count),
                subtitle: activeZone.nameServers.first ?? "—",
                systemImage: "server.rack",
                tint: .indigo,
                animationDelay: 0.15
            )
        }
    }

    // MARK: - Form Sections

    private var edgeControlAndCacheSection: some View {
        Section {
            Toggle(isOn: Binding(
                get: { !activeZone.paused },
                set: { _ in
                    Task {
                        await viewModel.togglePaused()
                        if let updated = viewModel.zone {
                            appContainer.zoneListStore.updateZone(updated)
                            coordinator.showToast(
                                updated.paused
                                    ? String(localized: "mac.zone.pausedToast", defaultValue: "已暂停 Cloudflare 代理")
                                    : String(localized: "mac.zone.resumedToast", defaultValue: "已恢复 Cloudflare 代理")
                            )
                        }
                    }
                }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "mac.zone.edgeProxy", defaultValue: "Cloudflare 边缘代理"))
                    Text(String(localized: "mac.zone.edgeProxy.desc", defaultValue: "关闭后流量将直接解析至源站，绕过 Cloudflare 安全与缓存。"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .disabled(viewModel.isTogglingPause)

            Toggle(isOn: Binding(
                get: { activeZone.developmentMode > 0 },
                set: { _ in
                    Task {
                        await viewModel.toggleDevelopmentMode()
                        if let updated = viewModel.zone {
                            appContainer.zoneListStore.updateZone(updated)
                            coordinator.showToast(
                                updated.developmentMode > 0
                                    ? String(localized: "mac.zone.devModeOn", defaultValue: "开发模式已开启")
                                    : String(localized: "mac.zone.devModeOff", defaultValue: "开发模式已关闭")
                            )
                        }
                    }
                }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "mac.zone.devMode", defaultValue: "开发模式"))
                    Text(String(localized: "mac.zone.devMode.desc", defaultValue: "临时绕过边缘缓存 3 小时，便于实时验证前端与源站变更。"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .disabled(viewModel.isTogglingDevelopmentMode)

            if activeZone.status != .active {
                LabeledContent(String(localized: "mac.zone.activationStatus", defaultValue: "NS 接入检查")) {
                    Button {
                        Task { await viewModel.triggerActivationCheck() }
                    } label: {
                        if viewModel.isCheckingActivation {
                            ProgressView().controlSize(.small)
                        } else {
                            Text(String(localized: "mac.zone.checkNS", defaultValue: "立即检查 NS 激活状态"))
                        }
                    }
                    .buttonStyle(.glassProminent)
                    .controlSize(.small)
                    .disabled(viewModel.isCheckingActivation)
                }
            }
        } header: {
            Text(String(localized: "mac.zone.edgeSection", defaultValue: "边缘控制与开关"))
        }
    }

    private var domainDetailsSection: some View {
        Section {
            MacCopyableValueRow(label: "Zone ID", value: activeZone.id) {
                coordinator.showToast("\(L10n.copied): Zone ID")
            }

            LabeledContent(L10n.zoneRegisteredAt) {
                Text(registeredOn.formatted(date: .abbreviated, time: .omitted))
                    .monospacedDigit()
            }

            LabeledContent(L10n.zoneExpiresAt) {
                HStack(spacing: 8) {
                    if viewModel.isLoadingDomainLifecycle {
                        ProgressView().controlSize(.small)
                    } else if let expiresOn {
                        Text(expiresOn.formatted(date: .abbreviated, time: .omitted))
                            .monospacedDigit()
                    } else {
                        Text(L10n.zoneExpirationUnavailable)
                            .foregroundStyle(.secondary)
                    }

                    Button {
                        Task {
                            await viewModel.refreshExpiration()
                            appContainer.zoneListStore.reloadLifecycleSnapshot()
                        }
                    } label: {
                        Label(L10n.zoneRefreshExpirationInfo, systemImage: "arrow.clockwise")
                            .labelStyle(.iconOnly)
                    }
                    .buttonStyle(.borderless)
                    .help(L10n.zoneRefreshExpirationInfo)
                    .disabled(viewModel.isLoadingDomainLifecycle)
                }
            }

            LabeledContent(L10n.zoneUpdatedAt) {
                Text(activeZone.modifiedOn.formatted(date: .abbreviated, time: .shortened))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        } header: {
            Text(L10n.zoneDetailsSection)
        }
    }

    private var nameServersSection: some View {
        Section {
            if activeZone.nameServers.isEmpty {
                Text(String(localized: "mac.zone.noNS", defaultValue: "暂无分配的名称服务器"))
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(activeZone.nameServers.enumerated()), id: \.offset) { index, ns in
                    MacCopyableValueRow(label: "NS \(index + 1)", value: ns) {
                        coordinator.showToast("\(L10n.copied): \(ns)")
                    }
                }
            }
        } header: {
            HStack {
                Text(L10n.zoneNameServersTitle)
                Spacer()
                if !activeZone.nameServers.isEmpty {
                    Button(String(localized: "mac.zone.copyAllNS", defaultValue: "复制全部 NS")) {
                        MacClipboard.copy(activeZone.nameServers.joined(separator: "\n"))
                        coordinator.showToast(
                            String(localized: "mac.zone.copiedAllNS", defaultValue: "已复制全部名称服务器")
                        )
                    }
                    .buttonStyle(.borderless)
                    .font(.caption)
                }
            }
        }
    }

    private var dangerZoneSection: some View {
        Section {
            LabeledContent {
                Button(role: .destructive) {
                    deleteConfirmationInput = ""
                    showDeleteZoneSheet = true
                } label: {
                    Text(String(localized: "mac.zone.deleteButton", defaultValue: "删除域名…"))
                }
                .buttonStyle(.bordered)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "mac.zone.deleteTitle", defaultValue: "从 Cloudflare 移除此域名"))
                    Text(String(localized: "mac.zone.deleteDesc", defaultValue: "此操作不可撤销，将移除该域名的 DNS、规则与 SSL 配置。"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text(String(localized: "mac.zone.dangerZone", defaultValue: "危险区域"))
        }
    }

    private var deleteZoneConfirmationSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.title2)
                    .foregroundStyle(.red)
                Text(String(localized: "mac.zone.deleteConfirmHeading", defaultValue: "确认删除域名"))
                    .font(.headline)
            }

            Text(
                String(
                    localized: "mac.zone.deleteConfirmBody",
                    defaultValue: "请输入完整域名「\(activeZone.name)」以确认从 Cloudflare 永久移除该域名。"
                )
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)

            TextField(activeZone.name, text: $deleteConfirmationInput)
                .textFieldStyle(.roundedBorder)
                .font(.body.monospaced())

            HStack {
                Spacer()
                Button(L10n.cancel, role: .cancel) {
                    showDeleteZoneSheet = false
                }
                .keyboardShortcut(.cancelAction)

                Button(role: .destructive) {
                    Task {
                        let deleted = await viewModel.deleteZone()
                        if deleted {
                            showDeleteZoneSheet = false
                            appContainer.zoneListStore.removeDeletedZone(id: activeZone.id)
                            appContainer.removeSession(zoneID: activeZone.id)
                            coordinator.showToast(
                                String(localized: "mac.zone.deletedToast", defaultValue: "已删除域名 \(activeZone.name)")
                            )
                        }
                    }
                } label: {
                    if viewModel.isDeletingZone {
                        ProgressView().controlSize(.small)
                    } else {
                        Text(L10n.delete)
                    }
                }
                .buttonStyle(.glassProminent)
                .disabled(
                    deleteConfirmationInput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                        != activeZone.name.lowercased()
                        || viewModel.isDeletingZone
                )
            }
        }
        .padding(22)
        .frame(width: 440)
    }
}
