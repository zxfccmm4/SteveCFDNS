import SwiftUI

struct MacDNSWorkspaceView: View {
    let zone: Zone
    let repository: DNSRecordRepository
    @Bindable var viewModel: DNSRecordListViewModel
    @Bindable var coordinator: MacWindowCoordinator
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var sortOrder: [KeyPathComparator<DNSRecord>] = MacDNSFilterEngine.defaultSortOrder
    @SceneStorage("mac.dns.table.customization")
    private var columnCustomization: TableColumnCustomization<DNSRecord>

    /// Memoized table dataset & type counts — avoids O(N log N) filtering/sorting on row selection or hover.
    @State private var cachedDisplayedRecords: [DNSRecord] = []
    @State private var cachedPresentTypes: [(type: DNSRecordType, count: Int)] = []

    private var selectedRecords: [DNSRecord] {
        guard !coordinator.selectedDNSRecordIDs.isEmpty else { return [] }
        return viewModel.records.filter { coordinator.selectedDNSRecordIDs.contains($0.id) }
    }

    private var eligibleProxyTargets: [DNSRecord] {
        selectedRecords.filter { $0.type.supportsProxy }
    }

    var body: some View {
        VStack(spacing: 0) {
            filterControlBar
            Divider().opacity(0.6)

            if viewModel.isShowingStaleCache {
                MacStaleCacheBanner {
                    Task { await viewModel.refresh() }
                }
                Divider().opacity(0.6)
            }

            contentArea
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .overlay(alignment: .bottom) {
            bottomOverlay
        }
        .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: selectedRecords.count >= 2)
        .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: coordinator.toast != nil)
        .task(id: zone.id) {
            await viewModel.loadRecords()
            recomputeAll()
        }
        .onAppear {
            recomputeAll()
        }
        .onChange(of: viewModel.records) { _, newRecords in
            let validIDs = Set(newRecords.map(\.id))
            let pruned = coordinator.selectedDNSRecordIDs.intersection(validIDs)
            if pruned != coordinator.selectedDNSRecordIDs {
                coordinator.selectedDNSRecordIDs = pruned
            }
            recomputeAll()
        }
        .onChange(of: coordinator.dnsSearchText) { _, _ in
            recomputeDisplayedRecords()
        }
        .onChange(of: coordinator.dnsFilterType) { _, _ in
            recomputeDisplayedRecords()
        }
        .onChange(of: coordinator.dnsProxyFilter) { _, _ in
            recomputeDisplayedRecords()
        }
        .onChange(of: sortOrder) { _, _ in
            recomputeDisplayedRecords()
        }
        .onChange(of: viewModel.showImportSuccess) { _, imported in
            if imported {
                viewModel.showImportSuccess = false
                coordinator.showToast(L10n.dnsImportSuccessMessage)
            }
        }
    }

    private func recomputeAll() {
        cachedPresentTypes = MacDNSFilterEngine.presentRecordTypes(in: viewModel.records)
        recomputeDisplayedRecords()
    }

    private func recomputeDisplayedRecords() {
        cachedDisplayedRecords = MacDNSFilterEngine.filterAndSort(
            records: viewModel.records,
            searchText: coordinator.dnsSearchText,
            filterType: coordinator.dnsFilterType,
            proxyFilter: coordinator.dnsProxyFilter,
            sortOrder: sortOrder
        )
    }

    // MARK: - Top Filter Bar

    private var filterControlBar: some View {
        HStack(spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    MacFilterPillButton(
                        title: L10n.all,
                        count: viewModel.records.count,
                        isSelected: coordinator.dnsFilterType == nil
                    ) {
                        coordinator.dnsFilterType = nil
                    }

                    ForEach(cachedPresentTypes, id: \.type) { item in
                        MacFilterPillButton(
                            title: item.type.rawValue,
                            count: item.count,
                            isSelected: coordinator.dnsFilterType == item.type,
                            tint: MacStatusPalette.recordType(item.type).color
                        ) {
                            coordinator.dnsFilterType = (coordinator.dnsFilterType == item.type) ? nil : item.type
                        }
                    }
                }
                .padding(.vertical, 2)
            }

            MacPillSelector(
                items: MacDNSProxyFilter.allCases,
                selection: $coordinator.dnsProxyFilter,
                title: \.title,
                systemImage: { option in
                    switch option {
                    case .all: return "line.3.horizontal.decrease"
                    case .proxied: return "cloud.fill"
                    case .dnsOnly: return "cloud"
                    }
                },
                tint: { option in
                    option == .proxied ? .orange : .primary
                },
                controlSize: .small
            )

            Text("\(cachedDisplayedRecords.count)/\(viewModel.records.count)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .contentTransition(.numericText(value: Double(cachedDisplayedRecords.count)))
                .animation(reduceMotion ? nil : .spring(duration: 0.34, bounce: 0.14), value: cachedDisplayedRecords.count)
                .frame(minWidth: 38, alignment: .trailing)

            if viewModel.canLoadMore {
                Button {
                    Task { await viewModel.loadNextPage() }
                } label: {
                    HStack(spacing: 5) {
                        if viewModel.isBackgroundLoading {
                            ProgressView().controlSize(.small)
                        }
                        Text(String(localized: "mac.dns.loadMore", defaultValue: "加载更多"))
                            .font(.caption)
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(viewModel.isBackgroundLoading)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 7)
    }

    // MARK: - Main Table / States

    @ViewBuilder
    private var contentArea: some View {
        if viewModel.isInitialLoading {
            MacWorkspaceLoadingView()
        } else if cachedDisplayedRecords.isEmpty {
            if !viewModel.records.isEmpty
                && !coordinator.dnsSearchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && coordinator.dnsFilterType == nil
                && coordinator.dnsProxyFilter == .all {
                ContentUnavailableView.search(text: coordinator.dnsSearchText)
            } else {
                ContentUnavailableView {
                    Label(
                        viewModel.records.isEmpty ? L10n.dnsEmpty : L10n.zoneNoMatch,
                        systemImage: "globe"
                    )
                } description: {
                    Text(
                        viewModel.records.isEmpty
                            ? L10n.dnsEmptyHintAdd
                            : String(localized: "mac.dns.emptyFilterHint", defaultValue: "尝试调整类型、代理状态或搜索关键词。")
                    )
                } actions: {
                    if viewModel.records.isEmpty {
                        Button(String(localized: "mac.dns.newRecord", defaultValue: "新建 DNS 记录")) {
                            coordinator.activeSheet = .dnsEditor(zone: zone, record: nil)
                        }
                        .buttonStyle(.borderedProminent)
                    } else {
                        Button(String(localized: "mac.dns.clearFilters", defaultValue: "清除筛选条件")) {
                            coordinator.dnsFilterType = nil
                            coordinator.dnsProxyFilter = .all
                            coordinator.dnsSearchText = ""
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }
        } else {
            recordsTable
        }
    }

    private var recordsTable: some View {
        Table(
            cachedDisplayedRecords,
            selection: $coordinator.selectedDNSRecordIDs,
            sortOrder: $sortOrder,
            columnCustomization: $columnCustomization
        ) {
            TableColumn(
                String(localized: "mac.dns.col.type", defaultValue: "类型"),
                value: \.macSortType
            ) { record in
                MacStatusBadge(
                    text: record.type.rawValue,
                    tone: MacStatusPalette.recordType(record.type),
                    monospaced: true
                )
            }
            .width(min: 62, ideal: 76, max: 96)
            .customizationID("type")

            TableColumn(
                String(localized: "mac.dns.col.name", defaultValue: "名称"),
                value: \.name
            ) { record in
                Text(record.name)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .width(min: 140, ideal: 210)
            .customizationID("name")

            TableColumn(
                String(localized: "mac.dns.col.content", defaultValue: "内容"),
                value: \.content
            ) { record in
                Text(record.content)
                    .font(.callout.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .width(min: 180, ideal: 270)
            .customizationID("content")

            TableColumn(
                String(localized: "mac.dns.col.proxy", defaultValue: "代理"),
                value: \.macSortProxyRank
            ) { record in
                if record.type.supportsProxy {
                    MacStatusBadge(
                        text: record.proxied ? L10n.dnsProxyOn : L10n.dnsProxyOff,
                        tone: MacStatusPalette.proxy(supported: true, enabled: record.proxied),
                        systemImage: record.proxied ? "cloud.fill" : "cloud"
                    )
                } else {
                    Text("—")
                        .foregroundStyle(.tertiary)
                }
            }
            .width(min: 84, ideal: 102, max: 124)
            .customizationID("proxy")

            TableColumn("TTL", value: \.ttl) { record in
                Text(record.ttlDisplay)
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .width(min: 58, ideal: 72, max: 96)
            .customizationID("ttl")

            TableColumn(
                L10n.zoneUpdatedAt,
                value: \.modifiedOn
            ) { record in
                Text(record.modifiedOn.formatted(date: .numeric, time: .shortened))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .width(min: 118, ideal: 140)
            .customizationID("modified")

            TableColumn(
                String(localized: "mac.dns.col.priority", defaultValue: "优先级"),
                value: \.macSortPriority
            ) { record in
                if let priority = record.priority {
                    Text("\(priority)")
                        .font(.callout.monospacedDigit())
                } else {
                    Text("—")
                        .foregroundStyle(.tertiary)
                }
            }
            .width(min: 60, ideal: 74, max: 96)
            .customizationID("priority")
            .defaultVisibility(.hidden)

            TableColumn(
                String(localized: "mac.dns.col.comment", defaultValue: "备注"),
                value: \.macSortComment
            ) { record in
                Text(record.comment ?? "")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .width(min: 100, ideal: 160)
            .customizationID("comment")
            .defaultVisibility(.hidden)

            TableColumn(
                String(localized: "mac.dns.col.tags", defaultValue: "标签"),
                value: \.macSortTags
            ) { record in
                Text(record.tags.joined(separator: ", "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .width(min: 90, ideal: 140)
            .customizationID("tags")
            .defaultVisibility(.hidden)
        }
        .tableStyle(.inset)
        .alternatingRowBackgrounds(.enabled)
        .scrollEdgeEffectStyle(.hard, for: .top)
        .contextMenu(forSelectionType: DNSRecord.ID.self) { selection in
            tableContextMenu(for: selection)
        } primaryAction: { selection in
            if selection.count == 1,
               let id = selection.first,
               let record = viewModel.records.first(where: { $0.id == id }) {
                coordinator.activeSheet = .dnsEditor(zone: zone, record: record)
            }
        }
    }

    @ViewBuilder
    private func tableContextMenu(for selection: Set<DNSRecord.ID>) -> some View {
        let targets = viewModel.records.filter { selection.contains($0.id) }
        if targets.count == 1, let record = targets.first {
            Button {
                coordinator.activeSheet = .dnsEditor(zone: zone, record: record)
            } label: {
                Label(L10n.edit, systemImage: "pencil")
            }

            if record.type.supportsProxy {
                Button {
                    Task {
                        let ok = await viewModel.toggleProxy(record: record)
                        if ok {
                            coordinator.showToast(record.proxied ? L10n.dnsProxyOff : L10n.dnsProxyOn)
                        }
                    }
                } label: {
                    Label(
                        record.proxied
                            ? String(localized: "mac.dns.disableProxy", defaultValue: "关闭代理")
                            : String(localized: "mac.dns.enableProxy", defaultValue: "开启代理"),
                        systemImage: record.proxied ? "cloud" : "cloud.fill"
                    )
                }
            }

            Divider()

            Button {
                MacClipboard.copy(record.name)
                coordinator.showToast("\(L10n.copied): \(record.name)")
            } label: {
                Label(String(localized: "mac.dns.copyName", defaultValue: "复制名称"), systemImage: "doc.on.doc")
            }

            Button {
                MacClipboard.copy(record.content)
                coordinator.showToast("\(L10n.copied): \(record.content)")
            } label: {
                Label(String(localized: "mac.dns.copyContent", defaultValue: "复制内容"), systemImage: "doc.on.clipboard")
            }

            Divider()

            Button(role: .destructive) {
                coordinator.pendingDeleteDNSRecords = (zone, [record])
            } label: {
                Label(L10n.delete, systemImage: "trash")
            }
        } else if targets.count > 1 {
            let proxyable = targets.filter { $0.type.supportsProxy }
            if !proxyable.isEmpty {
                Button {
                    runBatchProxy(records: proxyable, proxied: true)
                } label: {
                    Label(
                        String(localized: "mac.dns.batchEnableProxy", defaultValue: "批量开启代理"),
                        systemImage: "cloud.fill"
                    )
                }

                Button {
                    runBatchProxy(records: proxyable, proxied: false)
                } label: {
                    Label(
                        String(localized: "mac.dns.batchDisableProxy", defaultValue: "批量关闭代理"),
                        systemImage: "cloud"
                    )
                }

                Divider()
            }

            Button(role: .destructive) {
                coordinator.pendingDeleteDNSRecords = (zone, targets)
            } label: {
                Label(
                    String(localized: "mac.dns.batchDeleteMenu", defaultValue: "删除选中的 \(targets.count) 条记录"),
                    systemImage: "trash"
                )
            }
        } else {
            Button {
                coordinator.activeSheet = .dnsEditor(zone: zone, record: nil)
            } label: {
                Label(String(localized: "mac.dns.newRecord", defaultValue: "新建 DNS 记录"), systemImage: "plus")
            }
        }
    }

    // MARK: - Floating Liquid Glass Overlays

    @ViewBuilder
    private var bottomOverlay: some View {
        VStack(spacing: 10) {
            if let errorMessage = activeErrorMessage {
                MacGlassErrorBanner(
                    message: errorMessage,
                    retryTitle: L10n.retry,
                    onRetry: { Task { await viewModel.refresh() } },
                    onDismiss: {
                        viewModel.clearLoadError()
                        viewModel.clearActionError()
                    }
                )
            }

            if selectedRecords.count >= 2 {
                MacFloatingBatchBar(
                    summaryText: String(
                        localized: "mac.dns.selectedCount",
                        defaultValue: "已选 \(selectedRecords.count) 条记录"
                    ),
                    isWorking: coordinator.batchOperationInProgress,
                    onClearSelection: { coordinator.selectedDNSRecordIDs.removeAll() }
                ) {
                    if !eligibleProxyTargets.isEmpty {
                        Button {
                            runBatchProxy(records: eligibleProxyTargets, proxied: true)
                        } label: {
                            Label(
                                String(localized: "mac.dns.batchProxyOnShort", defaultValue: "开启代理"),
                                systemImage: "cloud.fill"
                            )
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .disabled(coordinator.batchOperationInProgress)

                        Button {
                            runBatchProxy(records: eligibleProxyTargets, proxied: false)
                        } label: {
                            Label(
                                String(localized: "mac.dns.batchProxyOffShort", defaultValue: "仅 DNS"),
                                systemImage: "cloud"
                            )
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .disabled(coordinator.batchOperationInProgress)
                    }

                    Button(role: .destructive) {
                        coordinator.pendingDeleteDNSRecords = (zone, selectedRecords)
                    } label: {
                        Label(L10n.delete, systemImage: "trash")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(coordinator.batchOperationInProgress)
                }
            }
        }
        .padding(.bottom, coordinator.toast == nil ? 16 : 62)
    }

    private var activeErrorMessage: String? {
        if viewModel.showDeleteError, let deleteError = viewModel.deleteError {
            return deleteError
        }
        if viewModel.showError, let loadError = viewModel.error {
            return loadError.localizedDescription
        }
        return nil
    }

    private func runBatchProxy(records: [DNSRecord], proxied: Bool) {
        Task {
            coordinator.batchOperationInProgress = true
            let outcome = await repository.batchUpdateProxy(records: records, proxied: proxied)
            coordinator.batchOperationInProgress = false
            if outcome.failed == 0 {
                coordinator.showToast(
                    String(
                        localized: "mac.dns.batchProxyDone",
                        defaultValue: "已更新 \(outcome.succeeded) 条记录"
                    )
                )
            } else {
                coordinator.showToast(
                    outcome.firstErrorMessage ?? L10n.error,
                    systemImage: "exclamationmark.triangle.fill",
                    tone: .warning
                )
            }
        }
    }
}
