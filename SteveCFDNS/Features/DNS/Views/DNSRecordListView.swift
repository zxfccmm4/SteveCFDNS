import SwiftUI
import UniformTypeIdentifiers

// MARK: - DNS Record List View

private enum RecordSheet: Identifiable {
    case add
    case edit(DNSRecord)

    var id: String {
        switch self {
        case .add: return "add"
        case .edit(let record): return "edit-\(record.id)"
        }
    }

    var zoomSourceRecordID: String? {
        switch self {
        case .add:
            return nil
        case .edit(let record):
            return record.id
        }
    }
}

struct DNSRecordListView: View {

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.adaptiveAppearsActive) private var appearsActive
    @Environment(\.accessibilityShowBorders) private var showBorders
    @State private var viewModel: DNSRecordListViewModel
    @Namespace private var zoomNamespace
    @State private var activeSheet: RecordSheet?
    @State private var showFileImporter = false
    @State private var recordToToggleProxy: DNSRecord?
    @State private var recordToDelete: DNSRecord?
    @State private var successFeedback = 0
    @State private var errorFeedback = 0
    private let repository: DNSRecordRepository

    init(repository: DNSRecordRepository) {
        self.repository = repository
        _viewModel = State(initialValue: DNSRecordListViewModel(repository: repository))
    }

    private var addRecordButton: some View {
        Button(L10n.add, systemImage: "plus") {
            activeSheet = .add
        }
        .accessibilityLabel(L10n.dnsAddTitle)
    }

    private var proxyAlertBinding: Binding<Bool> {
        Binding(
            get: { recordToToggleProxy != nil },
            set: { if !$0 { recordToToggleProxy = nil } }
        )
    }

    private var proxyAlertTitle: String {
        recordToToggleProxy.map { L10n.dnsProxyConfirmTitle($0.proxied) } ?? ""
    }

    private var proxyAlertMessage: String {
        recordToToggleProxy.map { L10n.dnsProxyConfirmMessage($0.name, $0.proxied) } ?? ""
    }

    private var deleteDialogBinding: Binding<Bool> {
        Binding(
            get: { recordToDelete != nil },
            set: { if !$0 { recordToDelete = nil } }
        )
    }

    private var deleteDialogTitle: String {
        recordToDelete.map { L10n.dnsDeleteConfirmTitle($0.name) } ?? ""
    }

    private func confirmProxyToggle() {
        guard let record = recordToToggleProxy else { return }
        recordToToggleProxy = nil
        Task {
            if await viewModel.toggleProxy(record: record) { successFeedback += 1 }
        }
    }

    private func confirmDelete() {
        guard let record = recordToDelete else { return }
        recordToDelete = nil
        Task {
            if await viewModel.deleteRecord(record) { successFeedback += 1 }
        }
    }

    var body: some View {
        let rows = viewModel.filteredRecords

        return List {
            if viewModel.isShowingStaleCache {
                Section {
                    StaleCacheBannerView {
                        Task { await viewModel.refresh() }
                    }
                }
                .listRowBackground(Color.orange.opacity(0.08))
            }

            if !viewModel.isInitialLoading && !viewModel.records.isEmpty {
                Section {
                    typeFilterStrip
                }
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 4, trailing: 0))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }

            if viewModel.isInitialLoading {
                Section {
                    ForEach(0..<8, id: \.self) { _ in
                        SkeletonDNSRow()
                    }
                }
            } else if !rows.isEmpty {
                Section {
                    ForEach(rows) { record in
                        DNSRecordRowView(record: record, zoomNamespace: zoomNamespace) {
                            recordToToggleProxy = record
                        } onEdit: {
                            activeSheet = .edit(record)
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            Button {
                                activeSheet = .edit(record)
                            } label: {
                                Label(L10n.edit, systemImage: "pencil")
                            }
                            .tint(.accentColor)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                recordToDelete = record
                            } label: {
                                Label(L10n.delete, systemImage: "trash")
                            }
                        }
                    }
                } header: {
                    Text("\(rows.count) \(L10n.dnsTitle)")
                        .font(.footnote)
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(rows.count)))
                        .textCase(nil)
                }
            }

            if viewModel.canLoadMore, !viewModel.isInitialLoading {
                Section {
                    if viewModel.isBackgroundLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else {
                        Button {
                            Task { await viewModel.loadNextPage() }
                        } label: {
                            Text(L10n.loadMore)
                                .frame(maxWidth: .infinity)
                        }
                        .disabled(viewModel.isLoading)
                    }
                }
            }
        }
        .platformInsetGroupedListStyle()
        .navigationTitle(L10n.dnsTitle)
        .platformNavigationTitleDisplayModeInline()
        .searchable(text: $viewModel.searchText, prompt: L10n.dnsSearchPrompt)
        .adaptiveSearchToolbarMinimize()
        .refreshable {
            await viewModel.refresh()
        }
        .overlay {
            if !viewModel.isInitialLoading && rows.isEmpty && !viewModel.showError {
                if !viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !viewModel.hasActiveFilters {
                    ContentUnavailableView.search(text: viewModel.searchText)
                } else {
                    ContentUnavailableView {
                        Label(emptyTitle, systemImage: emptyIcon)
                    } description: {
                        Text(emptyDescription)
                    } actions: {
                        if viewModel.hasActiveFilters {
                            Button(L10n.dnsClearFilters) {
                                viewModel.clearFilters()
                            }
                            .adaptiveProminentButtonStyle()
                        } else if viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Button(L10n.dnsAddTitle) {
                                activeSheet = .add
                            }
                            .adaptiveProminentButtonStyle()
                        }
                    }
                }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .platformPrimaryAction) {
                addRecordButton
            }
            .adaptiveHighVisibilityPriority()
        }
        .adaptiveToolbarOverflowMenu {
            Button {
                showFileImporter = true
            } label: {
                Label(L10n.dnsImportRecords, systemImage: "square.and.arrow.down")
            }
            .disabled(viewModel.isImporting)

            if let exportURL = viewModel.exportURL {
                ShareLink(item: exportURL) {
                    Label(L10n.dnsExportRecords, systemImage: "square.and.arrow.up")
                }
            } else {
                Button {
                    Task {
                        if await viewModel.exportRecords() { successFeedback += 1 }
                    }
                } label: {
                    Label(L10n.dnsExportRecords, systemImage: "square.and.arrow.up")
                }
                .disabled(viewModel.isExporting)
            }
        }
        .adaptiveToolbarMinimization()
        .onChange(of: viewModel.showDeleteError) { _, newValue in
            if newValue { errorFeedback += 1 }
        }
        .sensoryFeedback(.success, trigger: successFeedback)
        .sensoryFeedback(.error, trigger: errorFeedback)
        .sheet(item: $activeSheet) { sheet in
            NavigationStack {
                switch sheet {
                case .add:
                    DNSRecordEditView(repository: repository) {
                        activeSheet = nil
                        Task { await viewModel.refresh() }
                    }
                case .edit(let record):
                    DNSRecordEditView(repository: repository, record: record) {
                        activeSheet = nil
                        Task { await viewModel.refresh() }
                    }
                }
            }
            .adaptiveZoomNavigationTransition(
                sourceID: sheet.zoomSourceRecordID,
                in: zoomNamespace
            )
        }
        .task {
            if viewModel.records.isEmpty {
                await viewModel.loadRecords()
            }
        }
        .task(id: viewModel.exportURL) {
            if viewModel.exportURL != nil { successFeedback += 1 }
        }
        .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.text, .plainText]) { result in
            switch result {
            case .success(let url):
                Task {
                    if await viewModel.importRecords(from: url) { successFeedback += 1 }
                }
            case .failure(let error):
                viewModel.deleteError = error.localizedDescription
                viewModel.showDeleteError = true
            }
        }
        .alert(L10n.dnsImportSuccessTitle, isPresented: $viewModel.showImportSuccess) {
            Button(L10n.ok) {}
        } message: {
            Text(L10n.dnsImportSuccessMessage)
        }
        .alert(proxyAlertTitle, isPresented: proxyAlertBinding) {
            Button(L10n.confirm, action: confirmProxyToggle)
            Button(L10n.cancel, role: .cancel) { recordToToggleProxy = nil }
        } message: {
            Text(proxyAlertMessage)
        }
        .confirmationDialog(deleteDialogTitle, isPresented: deleteDialogBinding, titleVisibility: .visible) {
            Button(L10n.delete, role: .destructive, action: confirmDelete)
            Button(L10n.cancel, role: .cancel) { recordToDelete = nil }
        } message: {
            Text(L10n.dnsDeleteConfirmMessage)
        }
        .alert(L10n.error, isPresented: $viewModel.showError) {
            Button(L10n.retry) {
                Task { await viewModel.loadRecords() }
            }
            Button(L10n.cancel, role: .cancel) {
                viewModel.clearLoadError()
            }
        } message: {
            Text(viewModel.error?.localizedDescription ?? L10n.loadFailed)
        }
        .alert(L10n.error, isPresented: $viewModel.showDeleteError) {
            Button(L10n.ok) {
                viewModel.clearActionError()
            }
        } message: {
            Text(viewModel.deleteError ?? L10n.loadFailed)
        }
    }

    private var availableFilterTypes: [DNSRecordType] {
        let preferred: [DNSRecordType] = [.A, .AAAA, .CNAME, .TXT, .MX, .NS, .SRV, .CAA, .PTR]
        let present = Set(viewModel.records.map(\.type))
        let matched = preferred.filter { present.contains($0) }
        return matched.isEmpty ? [.A, .AAAA, .CNAME, .TXT, .MX] : matched
    }

    private var typeFilterStrip: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                filterChip(title: L10n.all, isSelected: viewModel.filterType == nil) {
                    withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                        viewModel.filterType = nil
                    }
                }

                ForEach(availableFilterTypes, id: \.self) { type in
                    filterChip(title: type.rawValue, isSelected: viewModel.filterType == type) {
                        withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                            viewModel.filterType = (viewModel.filterType == type) ? nil : type
                        }
                    }
                }
            }
            .padding(.horizontal, 4)
        }
        .scrollIndicators(.hidden)
    }

    private func filterChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        let activeFill = appearsActive ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(Color.secondary.opacity(0.22))
        let activeForeground: Color = appearsActive ? .white : .primary

        return Button(action: action) {
            Text(title)
                .font(.subheadline.weight(isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? activeForeground : .primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    isSelected ? activeFill : AnyShapeStyle(Color.platformSecondarySystemGroupedBackground),
                    in: Capsule()
                )
                .overlay {
                    if showBorders && !isSelected {
                        Capsule()
                            .strokeBorder(Color.primary.opacity(0.25), lineWidth: 0.75)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var emptyTitle: String {
        if viewModel.hasActiveFilters { return L10n.dnsFilteredEmpty }
        return viewModel.searchText.isEmpty ? L10n.dnsEmpty : L10n.dnsNoMatch
    }

    private var emptyIcon: String {
        if viewModel.hasActiveFilters { return "line.3.horizontal.decrease.circle" }
        return viewModel.searchText.isEmpty ? "server.rack" : "doc.text.magnifyingglass"
    }

    private var emptyDescription: String {
        if viewModel.hasActiveFilters { return L10n.dnsFilteredEmptyHint }
        return viewModel.searchText.isEmpty ? L10n.dnsEmptyHintAdd : L10n.zoneEmptyHintSearch
    }
}


#Preview("DNS Records") {
    NavigationStack {
        DNSRecordListView(
            repository: DNSRecordRepository(
                apiClient: CloudflareAPIClient(),
                zoneId: "preview-zone",
                cacheManager: CacheManager.shared
            )
        )
    }
}
