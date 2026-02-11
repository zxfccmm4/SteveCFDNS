import SwiftUI
import UniformTypeIdentifiers

// MARK: - DNS Record List View

struct DNSRecordListView: View {

    @State private var viewModel: DNSRecordListViewModel
    @State private var showAddRecord = false
    @State private var editingRecord: DNSRecord?
    @State private var showFileImporter = false
    private let repository: DNSRecordRepository

    init(repository: DNSRecordRepository) {
        self.repository = repository
        _viewModel = State(initialValue: DNSRecordListViewModel(repository: repository))
    }

    var body: some View {
        List {
            if !viewModel.filteredRecords.isEmpty {
                ForEach(viewModel.filteredRecords) { record in
                    DNSRecordRowView(record: record) {
                        Task { await viewModel.toggleProxy(record: record) }
                    } onEdit: {
                        editingRecord = record
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        editingRecord = record
                    }
                    .swipeActions(edge: .leading, allowsFullSwipe: false) {
                        Button {
                            editingRecord = record
                        } label: {
                            Label(L10n.edit, systemImage: "pencil")
                        }
                        .tint(.blue)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            Task { await viewModel.deleteRecord(record) }
                        } label: {
                            Label(L10n.delete, systemImage: "trash")
                        }
                    }
                }
            }

            if viewModel.isLoading {
                if viewModel.records.isEmpty {
                    ForEach(0..<8, id: \.self) { _ in
                        SkeletonDNSRow()
                            .listRowSeparator(.hidden)
                    }
                } else {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                    .listRowSeparator(.hidden)
                }
            }
        }
        .searchable(text: $viewModel.searchText, prompt: L10n.dnsSearchPrompt)
        .refreshable {
            await viewModel.refresh()
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showAddRecord = true
                } label: {
                    Image(systemName: "plus")
                }
            }

            ToolbarItem(placement: .secondaryAction) {
                Menu {
                    Button {
                        Task { await viewModel.exportRecords() }
                    } label: {
                        Label(L10n.dnsExportRecords, systemImage: "square.and.arrow.up")
                    }
                    .disabled(viewModel.isExporting)

                    Button {
                        showFileImporter = true
                    } label: {
                        Label(L10n.dnsImportRecords, systemImage: "square.and.arrow.down")
                    }
                    .disabled(viewModel.isImporting)

                    Divider()

                    Button(L10n.all) { viewModel.filterType = nil }
                    Divider()
                    ForEach([DNSRecordType.A, .AAAA, .CNAME, .MX, .TXT, .NS, .SRV, .CAA], id: \.self) { type in
                        Button(type.rawValue) { viewModel.filterType = type }
                    }
                } label: {
                    if viewModel.isExporting {
                        ProgressView()
                    } else {
                        Label(L10n.more, systemImage: viewModel.filterType == nil ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                    }
                }
            }
        }
        .overlay {
            if !viewModel.isLoading && viewModel.filteredRecords.isEmpty {
                ContentUnavailableView(
                    viewModel.searchText.isEmpty ? L10n.dnsEmpty : L10n.dnsNoMatch,
                    systemImage: viewModel.searchText.isEmpty ? "server.rack" : "doc.text.magnifyingglass",
                    description: Text(
                        viewModel.searchText.isEmpty
                            ? L10n.dnsEmptyHintAdd
                            : L10n.zoneEmptyHintSearch
                    )
                )
            }
        }
        .sheet(isPresented: $showAddRecord) {
            NavigationStack {
                DNSRecordEditView(repository: repository) {
                    showAddRecord = false
                    Task { await viewModel.refresh() }
                }
            }
        }
        .sheet(item: $editingRecord) { record in
            NavigationStack {
                DNSRecordEditView(repository: repository, record: record) {
                    editingRecord = nil
                    Task { await viewModel.refresh() }
                }
            }
        }
        .task {
            if viewModel.records.isEmpty {
                await viewModel.loadRecords()
            }
        }
        .sheet(isPresented: Binding(
            get: { viewModel.exportURL != nil },
            set: { if !$0 { viewModel.exportURL = nil } }
        )) {
            if let url = viewModel.exportURL {
                ShareSheetView(items: [url])
            }
        }
        .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.text, .plainText]) { result in
            switch result {
            case .success(let url):
                Task { await viewModel.importRecords(from: url) }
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
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 0) {
                if viewModel.showError {
                    ErrorBannerView(
                        message: viewModel.error?.localizedDescription ?? L10n.loadFailed,
                        actionTitle: L10n.retry,
                        action: { Task { await viewModel.loadRecords() } },
                        onDismiss: { viewModel.clearLoadError() }
                    )
                }

                if viewModel.showDeleteError, let message = viewModel.deleteError {
                    ErrorBannerView(
                        message: message,
                        actionTitle: nil,
                        action: nil,
                        onDismiss: { viewModel.clearActionError() }
                    )
                }
            }
        }
    }
}

// MARK: - DNS Record Row

private struct DNSRecordRowView: View {

    let record: DNSRecord
    let onToggleProxy: () -> Void
    let onEdit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: record.type.iconName)
                    .foregroundStyle(.secondary)
                    .font(.caption)
                    .frame(width: 20)
                    .accessibilityHidden(true)

                Text(record.type.rawValue)
                    .font(.caption.bold())
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.quaternary)
                    .clipShape(RoundedRectangle(cornerRadius: 4))

                Text(shortName)
                    .font(.body.weight(.medium))
                    .lineLimit(1)

                Spacer()

                if record.type.supportsProxy {
                    Button {
                        onToggleProxy()
                    } label: {
                        Image(systemName: "cloud.fill")
                            .foregroundStyle(record.proxied ? .orange : .gray)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(record.proxied ? L10n.dnsProxyOn : L10n.dnsProxyOff)
                    .accessibilityHint(L10n.dnsProxyHint)
                }

                Button {
                    onEdit()
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.dnsEditRecord)
            }

            Text(record.content)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .lineLimit(1)

            HStack(spacing: 12) {
                Text(L10n.dnsTTL(record.ttlDisplay))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)

                if let comment = record.comment, !comment.isEmpty {
                    Text(comment)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(L10n.dnsA11yRecord(record.type.rawValue, shortName, record.content, record.proxied ? L10n.dnsA11yProxySuffix : ""))
    }

    private var shortName: String {
        let name = record.name
        let zone = record.zoneName
        if name == zone { return "@" }
        if name.hasSuffix(".\(zone)") {
            return String(name.dropLast(zone.count + 1))
        }
        return name
    }
}
