import SwiftUI
#if canImport(UIKit)
import UIKit
#endif
#if canImport(EventKit)
import EventKit
#endif
#if canImport(EventKitUI)
import EventKitUI
#endif

struct ZoneDetailView: View {

    @State private var viewModel: ZoneDetailViewModel
    @State private var showPurgeConfirm = false
    @State private var showDeleteZoneConfirm = false
    @State private var calendarActionErrorMessage: String?
    @State private var showCalendarActionError = false
    @State private var successFeedback = 0
    @State private var errorFeedback = 0
    @State private var selectionFeedback = 0
    @State private var expirationBarRevealed = false
#if canImport(EventKit) && canImport(EventKitUI)
    @State private var calendarPresentationDraft: CalendarPresentationDraft?
    @State private var pendingCalendarPresentationDraft: CalendarPresentationDraft?
#endif
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let zoneID: String
    private let zoneName: String
    private let zoneRepository: ZoneRepository
    private let zoomNamespace: Namespace.ID?

    init(
        zoneID: String,
        zoneName: String,
        repository: ZoneRepository,
        zoomNamespace: Namespace.ID? = nil
    ) {
        self.zoneID = zoneID
        self.zoneName = zoneName
        self.zoneRepository = repository
        self.zoomNamespace = zoomNamespace
        _viewModel = State(initialValue: ZoneDetailViewModel(
            zoneID: zoneID,
            zoneName: zoneName,
            repository: repository,
            cacheManager: .shared
        ))
    }

    var body: some View {
        Group {
            if let zone = viewModel.zone {
                zoneForm(zone: zone)
            } else if viewModel.isRefreshing {
                ProgressView(L10n.dnsLoading)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ContentUnavailableView {
                    Label(L10n.loadFailed, systemImage: "exclamationmark.icloud")
                } description: {
                    Text(viewModel.errorMessage ?? L10n.loadFailed)
                } actions: {
                    Button(L10n.retry) {
                        Task { await viewModel.refresh() }
                    }
                }
            }
        }
        .navigationTitle(zoneName)
        .platformNavigationTitleDisplayModeInline()
        .task(id: zoneID) {
            await viewModel.loadIfNeeded()
        }
        .alert(L10n.error, isPresented: $viewModel.showError) {
            Button(L10n.retry) {
                Task { await viewModel.refresh() }
            }
            Button(L10n.cancel, role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? L10n.loadFailed)
        }
        .onChange(of: viewModel.showPurgeSuccess) { _, newValue in
            if newValue { successFeedback &+= 1 }
        }
        .onChange(of: viewModel.showURLPurgeSuccess) { _, newValue in
            if newValue { successFeedback &+= 1 }
        }
        .onChange(of: viewModel.showError) { _, newValue in
            if newValue { errorFeedback &+= 1 }
        }
        .sensoryFeedback(.success, trigger: successFeedback)
        .sensoryFeedback(.error, trigger: errorFeedback)
        .sensoryFeedback(.selection, trigger: selectionFeedback)
    }

    private func zoneForm(zone: Zone) -> some View {
        Form {
            statusSection(zone: zone)
            managementSection(zone: zone)
            quickControlsSection(zone: zone)
            expirationSection
            detailsSection(zone: zone)
            nameServersSection(zone: zone)
            cacheSection
            dangerZoneSection
        }
        .platformInsetGroupedListStyle()
        .adaptiveToolbarMinimization()
        .refreshable {
            await viewModel.refresh()
        }
        .alert(String(localized: "zone.activationCheck.title", defaultValue: "已发起激活检查"), isPresented: $viewModel.showActivationCheckSuccess) {
            Button(L10n.ok) {}
        } message: {
            Text(String(localized: "zone.activationCheck.message", defaultValue: "Cloudflare 正在后台验证该域名的权威 NS 服务器状态。"))
        }
        .confirmationDialog(
            String(localized: "zone.delete.confirm.title", defaultValue: "删除域名 \(zoneName)？"),
            isPresented: $showDeleteZoneConfirm,
            titleVisibility: .visible
        ) {
            Button(L10n.delete, role: .destructive) {
                Task {
                    if await viewModel.deleteZone() {
                        successFeedback &+= 1
                        dismiss()
                    }
                }
            }
            Button(L10n.cancel, role: .cancel) {}
        } message: {
            Text(String(localized: "zone.delete.confirm.message", defaultValue: "从 Cloudflare 账户中移除该域名后，其 DNS 解析与边缘服务将立即停止。"))
        }
        .alert(L10n.zoneExpirationLookupFailedTitle, isPresented: $viewModel.showDomainLifecycleError) {
            Button(L10n.ok) {}
        } message: {
            Text(viewModel.domainLifecycleErrorMessage ?? "")
        }
        .alert(L10n.zoneCacheClearedTitle, isPresented: $viewModel.showPurgeSuccess) {
            Button(L10n.ok) {}
        } message: {
            Text(L10n.zoneCacheClearedMessage(zoneName))
        }
        .confirmationDialog(
            L10n.zonePurgeConfirmTitle,
            isPresented: $showPurgeConfirm,
            titleVisibility: .visible
        ) {
            Button(L10n.zonePurgeAllAction, role: .destructive) {
                Task { await viewModel.purgeCache() }
            }
            Button(L10n.cancel, role: .cancel) {}
        } message: {
            Text(L10n.zonePurgeConfirmMessage(zoneName))
        }
        .sheet(isPresented: $viewModel.showURLPurge) {
            urlPurgeSheet
                .presentationDetents([.medium, .large])
        }
        .alert(L10n.zoneURLPurgeSuccessTitle, isPresented: $viewModel.showURLPurgeSuccess) {
            Button(L10n.ok) {}
        } message: {
            Text(L10n.zoneURLPurgeSuccessMessage)
        }
        .alert(L10n.zoneCalendarActionErrorTitle, isPresented: $showCalendarActionError) {
            Button(L10n.zoneCalendarOpenSystemSettingsAction) {
                openSystemSettings()
            }
            Button(L10n.ok) {}
        } message: {
            Text(calendarActionErrorMessage ?? L10n.zoneCalendarFallbackErrorMessage)
        }
#if canImport(EventKit) && canImport(EventKitUI)
        .sheet(item: $calendarPresentationDraft, onDismiss: clearCalendarDraft) { draft in
            CalendarEventEditSheet(eventStore: draft.eventStore, event: draft.event)
        }
#endif
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
#if canImport(EventKit) && canImport(EventKitUI)
            guard let pendingDraft = pendingCalendarPresentationDraft else { return }
            Task { @MainActor in
                await presentCalendarDraft(pendingDraft)
            }
#endif
        }
    }

    private func statusSection(zone: Zone) -> some View {
        Section {
            LabeledContent(String(localized: "zone.status.label", defaultValue: "状态")) {
                if zone.paused {
                    StatusBadge(
                        title: "\(L10n.zonePaused) · \(ZoneStatusBadge.title(for: zone.status))",
                        symbol: "pause.circle.fill",
                        tint: .orange
                    )
                } else {
                    ZoneStatusBadge(status: zone.status)
                }
            }

            if let plan = zone.plan {
                LabeledContent(String(localized: "zone.plan.label", defaultValue: "套餐")) {
                    Text(localizedPlanName(plan.name))
                        .foregroundStyle(.secondary)
                }
            }

            if zone.status != .active {
                Button {
                    Task {
                        await viewModel.triggerActivationCheck()
                        if viewModel.showActivationCheckSuccess { successFeedback &+= 1 }
                    }
                } label: {
                    HStack {
                        Label(
                            String(localized: "zone.activationCheck.action", defaultValue: "立即检查域名激活状态"),
                            systemImage: "checkmark.seal"
                        )
                        Spacer()
                        if viewModel.isCheckingActivation {
                            ProgressView()
                        }
                    }
                }
                .disabled(viewModel.isCheckingActivation)
            }
        }
    }

    private func quickControlsSection(zone: Zone) -> some View {
        Section {
            Toggle(isOn: Binding(
                get: { !zone.paused },
                set: { _ in
                    selectionFeedback &+= 1
                    Task {
                        await viewModel.togglePaused()
                        if !viewModel.showError { successFeedback &+= 1 }
                    }
                }
            )) {
                HStack(spacing: 12) {
                    NativeFeatureIconBadge(
                        systemName: zone.paused ? "pause.fill" : "bolt.horizontal.fill",
                        tint: zone.paused ? .gray : .orange
                    )
                    Text(String(localized: "zone.edgeProxy.title", defaultValue: "Cloudflare 边缘服务"))
                }
            }
            .disabled(viewModel.isTogglingPause)

            Toggle(isOn: Binding(
                get: { zone.developmentMode > 0 },
                set: { _ in
                    selectionFeedback &+= 1
                    Task {
                        await viewModel.toggleDevelopmentMode()
                        if !viewModel.showError { successFeedback &+= 1 }
                    }
                }
            )) {
                HStack(spacing: 12) {
                    NativeFeatureIconBadge(
                        systemName: "hammer.fill",
                        tint: .teal
                    )
                    Text(String(localized: "zone.devMode.title", defaultValue: "开发模式"))
                }
            }
            .disabled(viewModel.isTogglingDevelopmentMode)
        } header: {
            Text(String(localized: "zone.quickControls.section", defaultValue: "状态与快捷控制"))
        } footer: {
            Text(
                zone.paused
                    ? String(localized: "zone.edgeProxy.pausedHint", defaultValue: "已暂停：所有请求直接解析至源站，WAF 与 CDN 暂不生效")
                    : (zone.developmentMode > 0
                        ? String(localized: "zone.devMode.activeHint", defaultValue: "已开启：暂时绕过边缘缓存，便于实时调试源站改动")
                        : String(localized: "zone.devMode.inactiveHint", defaultValue: "开启后在 3 小时内临时绕过边缘缓存"))
            )
        }
    }

    private var expirationSection: some View {
        Section {
            if viewModel.isLoadingDomainLifecycle && viewModel.domainExpiresOn == nil {
                HStack(spacing: 10) {
                    ProgressView()
                    Text(String(localized: "zone.expiration.loading", defaultValue: "正在查询注册局到期信息…"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } else if let expiresOn = viewModel.domainExpiresOn {
                LabeledContent(L10n.zoneExpiresInDays) {
                    Text(expiresOn, style: .date)
                        .foregroundStyle(.secondary)
                }

                LabeledContent(L10n.zoneExpirationProgress) {
                    Text(expirationDaysRemainingText(for: expiresOn))
                        .monospacedDigit()
                        .foregroundStyle(expirationProgressTint == .green ? .secondary : expirationProgressTint)
                }

                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.primary.opacity(0.08))
                        Capsule()
                            .fill(expirationProgressTint.gradient)
                            .frame(width: max(6, proxy.size.width * expirationProgress))
                            .scaleEffect(
                                x: (reduceMotion || expirationBarRevealed) ? 1 : 0.02,
                                y: 1,
                                anchor: .leading
                            )
                    }
                }
                .onAppear {
                    guard !reduceMotion else {
                        expirationBarRevealed = true
                        return
                    }
                    withAnimation(.smooth(duration: 0.65, extraBounce: 0).delay(0.12)) {
                        expirationBarRevealed = true
                    }
                }
                .frame(height: 6)
                .listRowSeparator(.hidden, edges: .top)

                Menu {
                    Button {
                        addExpirationToCalendar(expiresOn, reminderLeadDays: 30)
                    } label: {
                        Label(L10n.zoneCalendarAddReminder30Days, systemImage: "calendar.badge.plus")
                    }

                    Button {
                        addExpirationToCalendar(expiresOn, reminderLeadDays: 7)
                    } label: {
                        Label(L10n.zoneCalendarAddReminder7Days, systemImage: "calendar.badge.clock")
                    }
                } label: {
                    Label(
                        String(localized: "zone.calendar.reminder", defaultValue: "添加日历续费提醒"),
                        systemImage: "calendar.badge.plus"
                    )
                }
            } else {
                HStack {
                    Text(L10n.zoneExpirationUnavailable)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        Task { await viewModel.refreshExpiration() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .frame(minWidth: DesignTokens.Size.minimumTapTarget, minHeight: DesignTokens.Size.minimumTapTarget)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(L10n.zoneRefreshExpirationInfo)
                }
            }
        } header: {
            HStack {
                Text(L10n.zoneExpiresAt)
                Spacer()
                if viewModel.domainExpiresOn != nil {
                    if viewModel.isLoadingDomainLifecycle {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Button {
                            Task { await viewModel.refreshExpiration() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.footnote.weight(.medium))
                                .padding(6)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(L10n.zoneRefreshExpirationInfo)
                    }
                }
            }
        } footer: {
            if viewModel.showStaleDomainLifecycleHint {
                Text(L10n.zoneDomainLifecycleStaleHint)
            }
        }
    }

    private func managementSection(zone: Zone) -> some View {
        let dnsRoute = AppRoute.dns(zoneID: zone.id, zoneName: zone.name)
        let sslRoute = AppRoute.ssl(zoneID: zone.id)
        let firewallRoute = AppRoute.firewall(zoneID: zone.id)
        let rulesRoute = AppRoute.rules(zoneID: zone.id)
        let analyticsRoute = AppRoute.analytics(zoneID: zone.id)
        let workersRoute = AppRoute.workers(zoneID: zone.id, accountID: zone.account.id)

        return Section(L10n.zoneManagementSection) {
            NavigationLink(value: dnsRoute) {
                NativeNavigationRowLabel(
                    title: L10n.dnsTitle,
                    subtitle: L10n.dnsSubtitle,
                    systemImage: "network",
                    tint: .blue
                )
            }
            .adaptiveMatchedTransitionSource(id: dnsRoute, in: zoomNamespace)

            NavigationLink(value: sslRoute) {
                NativeNavigationRowLabel(
                    title: L10n.zoneSSLTitle,
                    subtitle: L10n.zoneSSLDesc,
                    systemImage: "lock.fill",
                    tint: .green
                )
            }
            .adaptiveMatchedTransitionSource(id: sslRoute, in: zoomNamespace)

            NavigationLink(value: firewallRoute) {
                NativeNavigationRowLabel(
                    title: L10n.zoneFirewallTitle,
                    subtitle: L10n.zoneFirewallDesc,
                    systemImage: "shield.fill",
                    tint: .red
                )
            }
            .adaptiveMatchedTransitionSource(id: firewallRoute, in: zoomNamespace)

            NavigationLink(value: rulesRoute) {
                NativeNavigationRowLabel(
                    title: L10n.zoneRulesTitle,
                    subtitle: L10n.zoneRulesDesc,
                    systemImage: "slider.horizontal.3",
                    tint: .indigo
                )
            }
            .adaptiveMatchedTransitionSource(id: rulesRoute, in: zoomNamespace)

            NavigationLink(value: analyticsRoute) {
                NativeNavigationRowLabel(
                    title: L10n.zoneAnalyticsTitle,
                    subtitle: L10n.zoneAnalyticsDesc,
                    systemImage: "chart.bar.xaxis",
                    tint: .purple
                )
            }
            .adaptiveMatchedTransitionSource(id: analyticsRoute, in: zoomNamespace)

            NavigationLink(value: workersRoute) {
                NativeNavigationRowLabel(
                    title: L10n.workersTitle,
                    subtitle: L10n.zoneWorkersDesc,
                    systemImage: "cpu.fill",
                    tint: .orange
                )
            }
            .adaptiveMatchedTransitionSource(id: workersRoute, in: zoomNamespace)
        }
    }

    private func detailsSection(zone: Zone) -> some View {
        Section(L10n.zoneDetailsSection) {
            CopyableValueRow(label: "Zone ID", value: zone.id)
            LabeledContent(L10n.zoneType, value: zone.type.capitalized)
            LabeledContent(L10n.zoneAccount, value: zone.account.name)
            LabeledContent(
                L10n.zoneRegisteredAt,
                value: (viewModel.domainRegisteredOn ?? zone.createdOn).formatted(date: .abbreviated, time: .omitted)
            )
            LabeledContent(
                L10n.zoneUpdatedAt,
                value: zone.modifiedOn.formatted(date: .abbreviated, time: .omitted)
            )
        }
    }

    private func nameServersSection(zone: Zone) -> some View {
        Section {
            ForEach(Array(zone.nameServers.enumerated()), id: \.offset) { index, server in
                CopyableValueRow(label: "NS \(index + 1)", value: server)
            }

            if let originalServers = zone.originalNameServers, !originalServers.isEmpty {
                DisclosureGroup(L10n.zoneOriginalNS) {
                    ForEach(Array(originalServers.enumerated()), id: \.offset) { index, server in
                        CopyableValueRow(label: "\(L10n.zoneOriginalNS) \(index + 1)", value: server)
                    }
                }
            }
        } header: {
            Text(L10n.zoneNameServersTitle)
        } footer: {
            Text(L10n.zoneNameServersFooter)
        }
    }

    private var cacheSection: some View {
        Section {
            Button {
                viewModel.showURLPurge = true
            } label: {
                Label(String(localized: "zone.cache.selective", defaultValue: "按条件清除缓存 (URL / 前缀 / 主机 / Tag)"), systemImage: "sparkles.rectangle.stack")
            }

            Button(role: .destructive) {
                showPurgeConfirm = true
            } label: {
                HStack {
                    Label(L10n.zonePurgeAllAction, systemImage: "trash")
                    Spacer()
                    if viewModel.isPurging {
                        ProgressView()
                    }
                }
            }
            .disabled(viewModel.isPurging)
        } header: {
            Text(String(localized: "zone.cache.section", defaultValue: "边缘缓存管理"))
        } footer: {
            Text(L10n.zoneCacheFooter)
        }
    }

    private var dangerZoneSection: some View {
        Section {
            Button(role: .destructive) {
                showDeleteZoneConfirm = true
            } label: {
                HStack {
                    Label(String(localized: "zone.delete.action", defaultValue: "从 Cloudflare 移除此域名"), systemImage: "trash.circle")
                    Spacer()
                    if viewModel.isDeletingZone {
                        ProgressView()
                    }
                }
            }
            .disabled(viewModel.isDeletingZone)
        }
    }

    private var urlPurgeSheet: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(String(localized: "zone.cache.purgeMode", defaultValue: "清除维度"), selection: $viewModel.purgeKind) {
                        Text("URL").tag(SelectivePurgeKind.urls)
                        Text(String(localized: "zone.cache.mode.prefixes", defaultValue: "路径前缀")).tag(SelectivePurgeKind.prefixes)
                        Text(String(localized: "zone.cache.mode.hosts", defaultValue: "主机名")).tag(SelectivePurgeKind.hosts)
                        Text("Cache-Tag").tag(SelectivePurgeKind.tags)
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text(String(localized: "zone.cache.purgeMode", defaultValue: "清除维度"))
                }

                Section {
                    TextEditor(text: $viewModel.purgeURLsText)
                        .font(.body.monospaced())
                        .frame(minHeight: 180)
                        .platformTextInputAutocapitalizationNever()
                        .autocorrectionDisabled()
                } header: {
                    Text(selectivePurgeInputTitle)
                } footer: {
                    Text(selectivePurgeInputFooter)
                }
            }
            .navigationTitle(String(localized: "zone.cache.selective.title", defaultValue: "精准清除缓存"))
            .platformNavigationTitleDisplayModeInline()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.cancel) {
                        viewModel.showURLPurge = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task { await viewModel.purgeCacheByURLs() }
                    } label: {
                        if viewModel.isPurgingURLs {
                            ProgressView()
                        } else {
                            Text(L10n.confirm)
                        }
                    }
                    .adaptiveProminentButtonStyle()
                    .disabled(viewModel.purgeURLsText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isPurgingURLs)
                }
            }
        }
    }

    private var selectivePurgeInputTitle: String {
        switch viewModel.purgeKind {
        case .urls: return L10n.zoneURLInputTitle
        case .prefixes: return String(localized: "zone.cache.input.prefixes", defaultValue: "输入 URL 前缀（每行一个）")
        case .hosts: return String(localized: "zone.cache.input.hosts", defaultValue: "输入主机名（每行一个）")
        case .tags: return String(localized: "zone.cache.input.tags", defaultValue: "输入 Cache-Tag（每行一个）")
        }
    }

    private var selectivePurgeInputFooter: String {
        switch viewModel.purgeKind {
        case .urls:
            return L10n.zoneURLInputFooter
        case .prefixes:
            return String(localized: "zone.cache.footer.prefixes", defaultValue: "每行一个前缀（不含协议头），例如：\nwww.example.com/assets/js")
        case .hosts:
            return String(localized: "zone.cache.footer.hosts", defaultValue: "每行一个子域名主机，例如：\ncdn.example.com")
        case .tags:
            return String(localized: "zone.cache.footer.tags", defaultValue: "每行一个 Cache-Tag 响应头标识，例如：\nblog-posts")
        }
    }

    private var expirationProgress: Double {
        guard let expiresOn = viewModel.domainExpiresOn else { return 0 }
        let startDate = viewModel.domainRegisteredOn ?? viewModel.zone?.createdOn ?? .distantPast
        let total = expiresOn.timeIntervalSince(startDate)
        guard total > 0 else { return 0 }
        let elapsed = Date().timeIntervalSince(startDate)
        return min(max(elapsed / total, 0), 1)
    }

    private var expirationProgressTint: Color {
        let progressPercent = Int(expirationProgress * 100)
        if progressPercent >= 90 { return .red }
        if progressPercent >= 50 { return .orange }
        return .green
    }

    private func statusColor(for status: ZoneStatus) -> Color {
        switch status {
        case .active: .green
        case .pending, .initializing: .orange
        case .moved: .blue
        case .deleted, .deactivated: .red
        }
    }

    private func expirationDaysRemainingText(for expiresOn: Date) -> String {
        let days = remainingDays(until: expiresOn)
        return days < 0 ? L10n.zoneExpired : L10n.zoneDaysRemainingCompact(days)
    }

    private func remainingDays(until date: Date) -> Int {
        Calendar.current.dateComponents(
            [.day],
            from: Calendar.current.startOfDay(for: Date()),
            to: Calendar.current.startOfDay(for: date)
        ).day ?? 0
    }

    private func localizedPlanName(_ name: String) -> String {
        switch name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "free", "free website":
            return L10n.zonePlanFree
        default:
            return name
        }
    }

    private func copyToClipboard(_ text: String) {
#if canImport(UIKit)
        UIPasteboard.general.string = text
#elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
#endif
    }

    private func showCalendarError(_ message: String) {
        calendarActionErrorMessage = message
        showCalendarActionError = true
        errorFeedback &+= 1
    }

    private func openSystemSettings() {
#if canImport(UIKit)
        guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(settingsURL)
#endif
    }

    private func addExpirationToCalendar(_ expiresOn: Date, reminderLeadDays: Int) {
#if canImport(EventKit) && canImport(EventKitUI)
        Task { @MainActor in
            do {
                let eventStore = EKEventStore()
                let granted = try await requestCalendarAccess(using: eventStore)
                guard granted else {
                    showCalendarError(L10n.zoneCalendarPermissionDeniedMessage)
                    return
                }
                guard let defaultCalendar = eventStore.defaultCalendarForNewEvents else {
                    showCalendarError(L10n.zoneCalendarDefaultUnavailableMessage)
                    return
                }
                let event = EKEvent(eventStore: eventStore)
                event.calendar = defaultCalendar
                event.title = L10n.zoneCalendarEventTitle(zoneName)
                event.startDate = expiresOn
                event.endDate = expiresOn.addingTimeInterval(3600)
                event.notes = L10n.zoneCalendarEventNotes
                let leadDate = Calendar.current.date(byAdding: .day, value: -reminderLeadDays, to: expiresOn)
                if let leadDate {
                    let alarm = EKAlarm(absoluteDate: leadDate)
                    event.addAlarm(alarm)
                }
                await presentCalendarDraft(CalendarPresentationDraft(eventStore: eventStore, event: event))
            } catch {
                showCalendarError(error.localizedDescription)
            }
        }
#endif
    }

#if canImport(EventKit) && canImport(EventKitUI)
    @MainActor
    private func requestCalendarAccess(using eventStore: EKEventStore) async throws -> Bool {
        try await eventStore.requestWriteOnlyAccessToEvents()
    }

    @MainActor
    private func presentCalendarDraft(_ draft: CalendarPresentationDraft) async {
        pendingCalendarPresentationDraft = draft
        guard UIApplication.shared.applicationState == .active else { return }
        calendarPresentationDraft = draft
        pendingCalendarPresentationDraft = nil
    }

    private func clearCalendarDraft() {
        calendarPresentationDraft = nil
        pendingCalendarPresentationDraft = nil
    }
#endif
}

#if canImport(EventKit) && canImport(EventKitUI)
private struct CalendarPresentationDraft: Identifiable {
    let id = UUID()
    let eventStore: EKEventStore
    let event: EKEvent
}

private struct CalendarEventEditSheet: UIViewControllerRepresentable {
    let eventStore: EKEventStore
    let event: EKEvent

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let controller = EKEventEditViewController()
        controller.eventStore = eventStore
        controller.event = event
        controller.editViewDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: EKEventEditViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        func eventEditViewController(
            _ controller: EKEventEditViewController,
            didCompleteWith action: EKEventEditViewAction
        ) {
            controller.dismiss(animated: true)
        }
    }
}
#endif

#Preview("Zone Detail") {
    let previewAPIClient = CloudflareAPIClient()
    let previewRepository = ZoneRepository(
        apiClient: previewAPIClient,
        cacheManager: CacheManager.shared
    )

    NavigationStack {
        ZoneDetailView(
            zoneID: "preview-zone-id",
            zoneName: "example.com",
            repository: previewRepository
        )
    }
    .environment(\.apiClient, previewAPIClient)
}
