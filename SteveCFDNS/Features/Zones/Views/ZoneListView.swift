import SwiftUI

// MARK: - Zone List View

struct ZoneListView: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(ZoneListPreferences.showExpirationInListKey) private var zoneListShowExpirationInList = ZoneListPreferences.defaultShowExpirationInList
    @AppStorage(ZoneListPreferences.lastAutoRefreshTimestampKey) private var lastAutoRefreshTimestamp = 0.0
    @State private var viewModel: ZoneListViewModel
    @State private var autoRefreshTask: Task<Void, Never>?
    @State private var zoneToDelete: Zone?
    @State private var successFeedback = 0
    @State private var errorFeedback = 0
    @Namespace private var addZoneZoomNamespace
    private let repository: ZoneRepository
    private let zoomNamespace: Namespace.ID?
    private let autoRefreshInterval: TimeInterval = 12 * 60 * 60
    private let autoRefreshCheckIntervalNanoseconds: UInt64 = 30 * 60 * 1_000_000_000

    init(repository: ZoneRepository, zoomNamespace: Namespace.ID? = nil) {
        self.repository = repository
        self.zoomNamespace = zoomNamespace
        _viewModel = State(initialValue: ZoneListViewModel(repository: repository, cacheManager: .shared))
    }

    private var navigationSubtitleText: String {
        if let label = authManager.currentAccount?.label, !label.isEmpty {
            return label
        }
        return ""
    }

    var body: some View {
        return List {
            if viewModel.isShowingStaleCache {
                Section {
                    StaleCacheBannerView {
                        Task { await viewModel.refresh() }
                    }
                }
                .listRowBackground(Color.orange.opacity(0.08))
            }

            if viewModel.isLoading && viewModel.zones.isEmpty {
                Section {
                    ForEach(0..<6, id: \.self) { _ in
                        SkeletonZoneRow()
                    }
                }
            } else if !viewModel.visibleZones.isEmpty {
                Section {
                    ForEach(viewModel.visibleZones) { zone in
                        NavigationLink(value: AppRoute.zone(id: zone.id, name: zone.name)) {
                            ZoneRowView(
                                zone: zone,
                                registeredOn: viewModel.displayedRegisteredOn(for: zone),
                                expiresOn: viewModel.displayedExpiresOn(for: zone),
                                showExpirationInList: zoneListShowExpirationInList
                            )
                        }
                        .adaptiveMatchedTransitionSource(
                            id: AppRoute.zone(id: zone.id, name: zone.name),
                            in: zoomNamespace
                        )
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                zoneToDelete = zone
                            } label: {
                                Label(L10n.delete, systemImage: "trash")
                            }
                        }
                    }
                } header: {
                    if viewModel.visibleZones.count > 1 {
                        HStack {
                            Text("\(viewModel.visibleZones.count) \(L10n.mainTabZones)")
                                .monospacedDigit()
                                .contentTransition(.numericText(value: Double(viewModel.visibleZones.count)))
                            Spacer()
                            Text(viewModel.sortOption.localizedTitle)
                        }
                        .font(.footnote)
                        .textCase(nil)
                    }
                }
            }

            if viewModel.canLoadMore, !viewModel.isLoading {
                Section {
                    Button {
                        Task { await viewModel.loadNextPage() }
                    } label: {
                        Text(L10n.loadMore)
                            .frame(maxWidth: .infinity)
                    }
                }
            }

            if viewModel.isLoading && !viewModel.zones.isEmpty {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
        }
        .platformInsetGroupedListStyle()
        .adaptiveNavigationSubtitle(navigationSubtitleText)
        .searchable(text: $viewModel.searchText, prompt: L10n.zoneSearchPrompt)
        .adaptiveSearchToolbarMinimize()
        .refreshable {
            await viewModel.refresh()
            markRefreshCheckpoint()
        }
        .toolbar {
            ToolbarItemGroup(placement: .platformTopBarLeading) {
                if authManager.accounts.count > 1 {
                    Menu {
                        Picker(
                            String(localized: "zone.account.switch", defaultValue: "切换账户"),
                            selection: Binding(
                                get: { authManager.currentAccountId ?? "" },
                                set: { authManager.switchAccount(to: $0) }
                            )
                        ) {
                            ForEach(authManager.accounts) { account in
                                Text(account.label).tag(account.id)
                            }
                        }
                    } label: {
                        Label(
                            String(localized: "zone.account.switch", defaultValue: "切换账户"),
                            systemImage: "person.crop.circle"
                        )
                    }
                }
            }

            ToolbarItem(placement: .platformTopBarTrailing) {
                Menu {
                    Picker(
                        String(localized: "common.sort", defaultValue: "排序"),
                        selection: $viewModel.sortOption
                    ) {
                        ForEach(ZoneListSortOption.allCases) { option in
                            Text(option.localizedTitle).tag(option)
                        }
                    }
                } label: {
                    Label(
                        String(localized: "common.sort", defaultValue: "排序"),
                        systemImage: "arrow.up.arrow.down"
                    )
                }
            }

            if #available(iOS 26, macOS 26, *) {
                ToolbarSpacer(.fixed, placement: .platformTopBarTrailing)
            }

            ToolbarItem(placement: .platformPrimaryAction) {
                Button(L10n.zoneAddButton, systemImage: "plus") {
                    viewModel.showAddZone = true
                }
                .accessibilityLabel(L10n.zoneAddButton)
                .adaptiveMatchedTransitionSource(
                    id: "add-zone-button",
                    in: addZoneZoomNamespace,
                    appliesCardSurface: false
                )
            }
            .adaptiveHighVisibilityPriority()
        }
        .sheet(isPresented: $viewModel.showAddZone) {
            AddZoneSheet(viewModel: viewModel)
                .presentationDetents([.medium, .large])
                .adaptiveZoomNavigationTransition(
                    sourceID: "add-zone-button",
                    in: addZoneZoomNamespace
                )
        }
        .overlay {
            if !viewModel.isLoading && viewModel.visibleZones.isEmpty {
                if !viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    ContentUnavailableView.search(text: viewModel.searchText)
                } else {
                    ContentUnavailableView {
                        Label(L10n.zoneEmpty, systemImage: "globe")
                    } description: {
                        Text(L10n.zoneEmptyHintAdd)
                    } actions: {
                        Button(L10n.zoneAddButton) {
                            viewModel.showAddZone = true
                        }
                        .adaptiveProminentButtonStyle()
                    }
                }
            }
        }
        .task {
            if viewModel.zones.isEmpty {
                await viewModel.loadZones()
                if lastAutoRefreshTimestamp == 0 {
                    markRefreshCheckpoint()
                }
            }
        }
        .onAppear {
            startAutoRefreshMonitoring()
        }
        .onDisappear {
            stopAutoRefreshMonitoring()
        }
        .onChange(of: repository.zones) { _, zones in
            viewModel.apply(zones: zones)
        }
        .onChange(of: CacheManager.shared.domainLifecycleRevision) { _, _ in
            viewModel.syncCachedExpirations()
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            Task { await performScheduledRefreshIfNeeded() }
        }
        .alert(L10n.loadFailed, isPresented: $viewModel.showError) {
            Button(L10n.retry) {
                Task { await viewModel.loadZones() }
            }
            Button(L10n.cancel, role: .cancel) {}
        } message: {
            Text(viewModel.error?.localizedDescription ?? "")
        }
        .confirmationDialog(
            zoneToDelete.map { String(localized: "zone.delete.confirm.title", defaultValue: "删除域名 \($0.name)？") } ?? L10n.delete,
            isPresented: Binding(
                get: { zoneToDelete != nil },
                set: { if !$0 { zoneToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(L10n.delete, role: .destructive) {
                guard let zone = zoneToDelete else { return }
                zoneToDelete = nil
                Task {
                    if await viewModel.deleteZone(zone) {
                        successFeedback += 1
                    } else {
                        errorFeedback += 1
                    }
                }
            }
            Button(L10n.cancel, role: .cancel) { zoneToDelete = nil }
        } message: {
            Text(String(localized: "zone.delete.confirm.message", defaultValue: "从 Cloudflare 账户中移除该域名后，其 DNS 解析与边缘服务将立即停止。"))
        }
        .sensoryFeedback(.success, trigger: successFeedback)
        .sensoryFeedback(.error, trigger: errorFeedback)
        .adaptiveToolbarMinimization()
    }

    private func markRefreshCheckpoint() {
        lastAutoRefreshTimestamp = Date().timeIntervalSince1970
    }

    private func startAutoRefreshMonitoring() {
        guard autoRefreshTask == nil else { return }
        autoRefreshTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: autoRefreshCheckIntervalNanoseconds)
                guard !Task.isCancelled else { return }
                await performScheduledRefreshIfNeeded()
            }
        }
    }

    private func stopAutoRefreshMonitoring() {
        autoRefreshTask?.cancel()
        autoRefreshTask = nil
    }

    @MainActor
    private func performScheduledRefreshIfNeeded() async {
        guard lastAutoRefreshTimestamp > 0 else {
            markRefreshCheckpoint()
            return
        }

        let now = Date().timeIntervalSince1970
        guard now - lastAutoRefreshTimestamp >= autoRefreshInterval else { return }

        await viewModel.refresh()
        markRefreshCheckpoint()
    }

}


// MARK: - Add Zone Sheet

private struct AddZoneSheet: View {

    @Bindable var viewModel: ZoneListViewModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isDomainFocused: Bool

    private var canSubmit: Bool {
        !viewModel.newZoneName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && viewModel.selectedAccountId != nil
            && !viewModel.isCreating
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(L10n.zoneAddDomainExample, text: $viewModel.newZoneName)
                        .platformTextInputAutocapitalizationNever()
                        .autocorrectionDisabled()
                        .platformKeyboardTypeURL()
                        .focused($isDomainFocused)
                } header: {
                    Text(L10n.zoneSectionDomain)
                } footer: {
                    Text(L10n.zoneAddDomainHint)
                }

                if viewModel.accounts.count > 1 {
                    Section {
                        Picker(L10n.zonePickAccount, selection: accountBinding) {
                            ForEach(viewModel.accounts) { account in
                                Text(account.name).tag(account.id)
                            }
                        }
                    } header: {
                        Text(L10n.zoneSectionAccount)
                    } footer: {
                        Text(L10n.zoneAddAccountHint)
                    }
                }
            }
            .navigationTitle(L10n.zoneAddTitle)
            .platformNavigationTitleDisplayModeInline()
            .task {
                await viewModel.loadAccounts()
                isDomainFocused = true
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if viewModel.isCreating {
                        ProgressView()
                    } else {
                        Button(L10n.add) {
                            Task { await viewModel.createZone() }
                        }
                        .disabled(!canSubmit)
                    }
                }
            }
            .alert(L10n.zoneAddFailed, isPresented: $viewModel.showCreateError) {
                Button(L10n.ok) {}
            } message: {
                Text(viewModel.createError ?? "")
            }
        }
    }

    private var accountBinding: Binding<String> {
        Binding(
            get: { viewModel.selectedAccountId ?? "" },
            set: { viewModel.selectedAccountId = $0 }
        )
    }
}

// MARK: - Zone Row

private struct ZoneRowView: View {

    let zone: Zone
    let registeredOn: Date
    let expiresOn: Date?
    let showExpirationInList: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                NativeFeatureIconBadge(
                    systemName: zone.paused ? "pause.fill" : "globe",
                    tint: zone.paused ? .orange : statusColor
                )

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(zone.name)
                            .font(.body.weight(.medium))
                            .foregroundStyle(.primary)
                            .lineLimit(1)

                        if zone.paused {
                            StatusBadge(text: L10n.zonePaused, tint: .orange)
                        }
                    }

                    ZoneStatusSummary(
                        status: zone.status,
                        planTitle: zone.plan.map { localizedPlanName($0.name) }
                    )
                }

                Spacer(minLength: 4)
            }

            if showExpirationInList, let expiresOn, let targetProgress = expirationProgress {
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(L10n.zoneListExpiresAt(expiresOn.formatted(date: .abbreviated, time: .omitted)))
                            .foregroundStyle(.secondary)
                        Spacer(minLength: 8)
                        Text(expirationDaysRemainingText(for: expiresOn))
                            .monospacedDigit()
                            .fontWeight(.medium)
                            .foregroundStyle(expirationLabelColor(for: expiresOn))
                    }
                    .font(.caption)

                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.primary.opacity(0.08))
                            Capsule()
                                .fill(expirationProgressTint(for: expiresOn))
                                .frame(width: max(4, proxy.size.width * targetProgress))
                        }
                    }
                    .frame(height: 4)
                }
                .padding(.leading, 41)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(L10n.zoneRowA11y(zone.name, ZoneStatusBadge.title(for: zone.status), zone.paused ? L10n.zoneRowPausedSuffix : ""))
    }

    private func expirationDaysRemaining(for expiresOn: Date) -> Int {
        Calendar.current.dateComponents(
            [.day],
            from: Calendar.current.startOfDay(for: Date()),
            to: Calendar.current.startOfDay(for: expiresOn)
        ).day ?? 0
    }

    private func expirationLabelColor(for expiresOn: Date) -> Color {
        let days = expirationDaysRemaining(for: expiresOn)
        if days < 0 { return .red }
        if days <= 30 { return .orange }
        return .secondary
    }

    private var statusColor: Color {
        switch zone.status {
        case .active: .green
        case .pending, .initializing: .orange
        case .moved: .blue
        case .deleted, .deactivated: .red
        }
    }

    private func localizedPlanName(_ name: String) -> String {
        switch name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "free", "free website":
            return L10n.zonePlanFree
        default:
            return name
        }
    }

    private var expirationProgress: Double? {
        guard let expiresOn else { return nil }
        let start = registeredOn < expiresOn ? registeredOn : expiresOn.addingTimeInterval(-365 * 24 * 60 * 60)
        let total = expiresOn.timeIntervalSince(start)
        guard total > 0 else { return 0 }
        let elapsed = Date().timeIntervalSince(start)
        return min(max(elapsed / total, 0), 1)
    }

    private func expirationProgressTint(for expiresOn: Date) -> Color {
        let days = expirationDaysRemaining(for: expiresOn)
        if days < 0 || days <= 7 {
            return .red
        }
        if days <= 30 {
            return .orange
        }
        return .green
    }

    private func expirationDaysRemainingText(for expiresOn: Date) -> String {
        let days = expirationDaysRemaining(for: expiresOn)
        return days < 0 ? L10n.zoneExpired : L10n.zoneListDaysRemaining(days)
    }
}
