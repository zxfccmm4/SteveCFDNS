import SwiftUI

extension WorkerScript {
    nonisolated var macSortETag: String { etag ?? "" }
}

struct MacWorkersWorkspaceView: View {
    @Environment(MacAppContainer.self) private var appContainer
    @Bindable var coordinator: MacWindowCoordinator

    @State private var sortOrder: [KeyPathComparator<WorkerScript>] = [
        KeyPathComparator(\WorkerScript.modifiedOn, order: .reverse),
    ]

    private var accounts: [ZoneAccount] {
        appContainer.zoneListStore.mergedAccounts
    }

    private var activeAccount: ZoneAccount? {
        if let id = coordinator.selectedWorkersAccountID,
           let match = accounts.first(where: { $0.id == id }) {
            return match
        }
        return accounts.first
    }

    var body: some View {
        Group {
            if let account = activeAccount {
                MacWorkersAccountTableView(
                    account: account,
                    accounts: accounts,
                    viewModel: appContainer.workerViewModel(for: account.id),
                    coordinator: coordinator,
                    sortOrder: $sortOrder
                )
            } else if appContainer.zoneListStore.isLoadingAccounts || appContainer.zoneListStore.isLoading {
                VStack(spacing: 12) {
                    ProgressView()
                    Text(L10n.loading)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ContentUnavailableView {
                    Label(L10n.workersEmpty, systemImage: "shippingbox")
                } description: {
                    Text(String(localized: "mac.workers.noAccount", defaultValue: "未能识别可用的 Cloudflare Account，请先加载域名或确认 Token 具备 Account 权限。"))
                } actions: {
                    Button(L10n.retry) {
                        Task { await appContainer.zoneListStore.loadCloudflareAccounts() }
                    }
                    .buttonStyle(.glass)
                }
            }
        }
        .task {
            await appContainer.zoneListStore.loadCloudflareAccounts()
            if coordinator.selectedWorkersAccountID == nil {
                coordinator.selectedWorkersAccountID = accounts.first?.id
            }
        }
    }
}

private struct MacWorkersAccountTableView: View {
    private struct AccountItem: Identifiable, Hashable {
        let id: String
        let name: String
    }

    let account: ZoneAccount
    let accounts: [ZoneAccount]
    @Bindable var viewModel: WorkerListViewModel
    @Bindable var coordinator: MacWindowCoordinator
    @Binding var sortOrder: [KeyPathComparator<WorkerScript>]

    @State private var cachedScripts: [WorkerScript] = []

    private var accountItems: [AccountItem] {
        accounts.map { AccountItem(id: $0.id, name: $0.name) }
    }

    private var selectedAccountItem: Binding<AccountItem> {
        Binding(
            get: {
                let currentID = coordinator.selectedWorkersAccountID ?? account.id
                return accountItems.first(where: { $0.id == currentID })
                    ?? AccountItem(id: account.id, name: account.name)
            },
            set: { coordinator.selectedWorkersAccountID = $0.id }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                if accounts.count > 1 && accounts.count <= 4 {
                    MacPillSelector(
                        items: accountItems,
                        selection: selectedAccountItem,
                        title: \.name,
                        systemImage: { _ in "building.2" },
                        controlSize: .small
                    )
                } else if accounts.count > 4 {
                    Menu {
                        Picker(
                            L10n.zoneSectionAccount,
                            selection: Binding(
                                get: { coordinator.selectedWorkersAccountID ?? account.id },
                                set: { coordinator.selectedWorkersAccountID = $0 }
                            )
                        ) {
                            ForEach(accounts, id: \.id) { item in
                                Text(item.name).tag(item.id)
                            }
                        }
                        .pickerStyle(.inline)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "building.2")
                            Text(account.name)
                                .font(.callout.weight(.medium))
                            Image(systemName: "chevron.down")
                                .font(.caption2.weight(.semibold))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .glassEffect(.regular.interactive(), in: Capsule())
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                } else {
                    Label(account.name, systemImage: "building.2")
                        .font(.callout.weight(.semibold))
                }

                Spacer()

                Text("\(cachedScripts.count)/\(viewModel.scripts.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText(value: Double(cachedScripts.count)))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            Divider().opacity(0.6)

            Group {
                if viewModel.isLoading && viewModel.scripts.isEmpty {
                    MacWorkspaceLoadingView()
                } else if cachedScripts.isEmpty {
                    if !viewModel.scripts.isEmpty && !coordinator.workersSearchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        ContentUnavailableView.search(text: coordinator.workersSearchText)
                    } else {
                        ContentUnavailableView(
                            L10n.workersEmpty,
                            systemImage: "shippingbox",
                            description: Text(L10n.workersEmptyHint)
                        )
                    }
                } else {
                    Table(
                        cachedScripts,
                        selection: $coordinator.selectedWorkerID,
                        sortOrder: $sortOrder
                    ) {
                        TableColumn(
                            String(localized: "mac.workers.col.name", defaultValue: "脚本名称"),
                            value: \.name
                        ) { script in
                            Label(script.name, systemImage: "shippingbox.fill")
                                .font(.body.weight(.medium))
                                .lineLimit(1)
                        }
                        .width(min: 180, ideal: 240)

                        TableColumn("ID", value: \.id) { script in
                            Text(script.id)
                                .font(.callout.monospaced())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        .width(min: 160, ideal: 220)

                        TableColumn("ETag", value: \.macSortETag) { script in
                            Text(script.etag ?? "—")
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                        .width(min: 120, ideal: 180)

                        TableColumn(
                            String(localized: "mac.workers.col.created", defaultValue: "创建时间"),
                            value: \.createdOn
                        ) { script in
                            Text(script.createdOn.formatted(date: .numeric, time: .shortened))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        .width(min: 124, ideal: 145)

                        TableColumn(L10n.zoneUpdatedAt, value: \.modifiedOn) { script in
                            Text(script.modifiedOn.formatted(date: .numeric, time: .shortened))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        .width(min: 124, ideal: 145)
                    }
                    .tableStyle(.inset)
                    .alternatingRowBackgrounds(.enabled)
                    .scrollEdgeEffectStyle(.hard, for: .top)
                    .contextMenu(forSelectionType: WorkerScript.ID.self) { selection in
                        if let id = selection.first,
                           let script = viewModel.scripts.first(where: { $0.id == id }) {
                            Button {
                                MacClipboard.copy(script.name)
                                coordinator.showToast("\(L10n.copied): \(script.name)")
                            } label: {
                                Label(String(localized: "mac.workers.copyName", defaultValue: "复制脚本名"), systemImage: "doc.on.doc")
                            }

                            Button {
                                MacClipboard.copy(script.id)
                                coordinator.showToast("\(L10n.copied): \(script.id)")
                            } label: {
                                Label(String(localized: "mac.workers.copyID", defaultValue: "复制 Script ID"), systemImage: "number")
                            }

                            if let etag = script.etag, !etag.isEmpty {
                                Button {
                                    MacClipboard.copy(etag)
                                    coordinator.showToast("\(L10n.copied): ETag")
                                } label: {
                                    Label(String(localized: "mac.workers.copyETag", defaultValue: "复制 ETag"), systemImage: "tag")
                                }
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .overlay(alignment: .bottom) {
            if viewModel.showError, let error = viewModel.error {
                MacGlassErrorBanner(
                    message: error.localizedDescription,
                    retryTitle: L10n.retry,
                    onRetry: { Task { await viewModel.refresh() } },
                    onDismiss: { viewModel.clearError() }
                )
                .padding(.bottom, coordinator.toast == nil ? 16 : 62)
            }
        }
        .task(id: account.id) {
            await viewModel.loadScripts()
            recomputeScripts()
        }
        .onAppear { recomputeScripts() }
        .onChange(of: viewModel.scripts) { _, _ in recomputeScripts() }
        .onChange(of: coordinator.workersSearchText) { _, _ in recomputeScripts() }
        .onChange(of: sortOrder) { _, _ in recomputeScripts() }
    }

    private func recomputeScripts() {
        let query = coordinator.workersSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = viewModel.scripts.filter { script in
            guard !query.isEmpty else { return true }
            return script.name.localizedCaseInsensitiveContains(query)
                || script.id.localizedCaseInsensitiveContains(query)
                || (script.etag?.localizedCaseInsensitiveContains(query) ?? false)
        }
        cachedScripts = filtered.sorted(using: sortOrder)
    }
}
