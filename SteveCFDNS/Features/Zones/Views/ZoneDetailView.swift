import SwiftUI

// MARK: - Zone Detail View

struct ZoneDetailView: View {

    @State private var viewModel: ZoneDetailViewModel
    @State private var showPurgeConfirm = false
    @Environment(\.apiClient) private var apiClient
    private let repository: ZoneRepository

    init(zone: Zone, repository: ZoneRepository) {
        self.repository = repository
        _viewModel = State(initialValue: ZoneDetailViewModel(zone: zone, repository: repository))
    }

    var body: some View {
        List {
            statusSection
            managementSection
            detailsSection
            nameServersSection
            cacheSection
        }
        .navigationTitle(viewModel.zone.name)
        .refreshable {
            await viewModel.refresh()
        }
        .alert(L10n.error, isPresented: $viewModel.showError) {
            Button(L10n.ok) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .alert(L10n.zoneCacheClearedTitle, isPresented: $viewModel.showPurgeSuccess) {
            Button(L10n.ok) {}
        } message: {
            Text(L10n.zoneCacheClearedMessage(viewModel.zone.name))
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
            Text(L10n.zonePurgeConfirmMessage(viewModel.zone.name))
        }
        .sheet(isPresented: $viewModel.showURLPurge) {
            urlPurgeSheet
        }
        .alert(L10n.zoneURLPurgeSuccessTitle, isPresented: $viewModel.showURLPurgeSuccess) {
            Button(L10n.ok) {}
        } message: {
            Text(L10n.zoneURLPurgeSuccessMessage)
        }
    }

    // MARK: - Status

    private var statusSection: some View {
        Section {
            HStack(spacing: 12) {
                Image(systemName: viewModel.zone.status.iconName)
                    .font(.title2)
                    .foregroundStyle(statusColor)
                    .frame(width: 36)

                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.zone.status.displayName)
                        .font(.headline)
                    Text(viewModel.zone.plan?.name ?? "Free")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if viewModel.zone.paused {
                    Text(L10n.zonePaused)
                        .font(.caption.bold())
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.orange.opacity(0.12), in: Capsule())
                }
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: - Management

    private var managementSection: some View {
        Section(L10n.zoneManagementSection) {
            NavigationLink {
                DNSRecordListView(
                    repository: DNSRecordRepository(
                        apiClient: apiClient,
                        zoneId: viewModel.zone.id,
                        cacheManager: .shared,
                        cacheScopeKey: repository.cacheScopeKey
                    )
                )
                .navigationTitle(L10n.dnsTitle)
            } label: {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.dnsTitle)
                        Text(L10n.dnsSubtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "globe.desk")
                        .foregroundStyle(.blue)
                }
            }

            NavigationLink {
                SSLSettingsView(
                    repository: SSLSettingsRepository(apiClient: apiClient, zoneId: viewModel.zone.id)
                )
            } label: {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.zoneSSLTitle)
                        Text(L10n.zoneSSLDesc)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "lock.shield")
                        .foregroundStyle(.green)
                }
            }

            NavigationLink {
                AnalyticsView(
                    repository: AnalyticsRepository(apiClient: apiClient, zoneId: viewModel.zone.id)
                )
            } label: {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.zoneAnalyticsTitle)
                        Text(L10n.zoneAnalyticsDesc)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "chart.xyaxis.line")
                        .foregroundStyle(.purple)
                }
            }

            NavigationLink {
                PageRuleListView(
                    repository: PageRuleRepository(apiClient: apiClient, zoneId: viewModel.zone.id)
                )
            } label: {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.pageRulesTitle)
                        Text(L10n.zonePageRulesDesc)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "arrow.triangle.branch")
                        .foregroundStyle(.orange)
                }
            }

            NavigationLink {
                FirewallListView(
                    repository: FirewallRepository(apiClient: apiClient, zoneId: viewModel.zone.id)
                )
            } label: {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.zoneFirewallTitle)
                        Text(L10n.zoneFirewallDesc)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "shield.lefthalf.filled")
                        .foregroundStyle(.red)
                }
            }

            NavigationLink {
                WorkerListView(
                    repository: WorkerRepository(apiClient: apiClient, accountId: viewModel.zone.account.id)
                )
            } label: {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.workersTitle)
                        Text(L10n.zoneWorkersDesc)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "hammer")
                        .foregroundStyle(.indigo)
                }
            }

            NavigationLink {
                RulesetListView(
                    repository: RulesetRepository(apiClient: apiClient, zoneId: viewModel.zone.id)
                )
            } label: {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.zoneRulesetsTitle)
                        Text(L10n.zoneRulesetsDesc)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                        .foregroundStyle(.mint)
                }
            }
        }
    }

    // MARK: - Details

    private var detailsSection: some View {
        Section(L10n.zoneDetailsSection) {
            LabeledContent(L10n.zoneType, value: viewModel.zone.type.capitalized)
            LabeledContent(L10n.zoneAccount, value: viewModel.zone.account.name)
            LabeledContent(L10n.zoneCreatedAt) {
                Text(viewModel.zone.createdOn, style: .date)
            }
            LabeledContent(L10n.zoneUpdatedAt) {
                Text(viewModel.zone.modifiedOn, style: .date)
            }
        }
    }

    // MARK: - Name Servers

    private var nameServersSection: some View {
        Section {
            ForEach(viewModel.zone.nameServers, id: \.self) { ns in
                HStack {
                    Image(systemName: "server.rack")
                        .foregroundStyle(.secondary)
                        .font(.caption)
                    Text(ns)
                        .font(.system(.body, design: .monospaced))
                }
            }

            if let originals = viewModel.zone.originalNameServers, !originals.isEmpty {
                DisclosureGroup(L10n.zoneOriginalNS) {
                    ForEach(originals, id: \.self) { ns in
                        Text(ns)
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        } header: {
            Text(L10n.zoneNameServersTitle)
        } footer: {
            Text(L10n.zoneNameServersFooter)
        }
    }

    // MARK: - Cache

    private var cacheSection: some View {
        Section {
            Button {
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
            .tint(.red)
            .disabled(viewModel.isPurging)

            Button {
                viewModel.showURLPurge = true
            } label: {
                Label(L10n.zonePurgeByURL, systemImage: "link.badge.plus")
            }
        } footer: {
            Text(L10n.zoneCacheFooter)
        }
    }

    // MARK: - URL Purge Sheet

    private var urlPurgeSheet: some View {
        NavigationStack {
            Form {
                Section {
                    TextEditor(text: $viewModel.purgeURLsText)
                        .font(.system(.body, design: .monospaced))
                        .frame(minHeight: 200)
                } header: {
                    Text(L10n.zoneURLInputTitle)
                } footer: {
                    Text(L10n.zoneURLInputFooter)
                }
            }
            .navigationTitle(L10n.zoneURLPurgeTitle)
            .navigationBarTitleDisplayMode(.inline)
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
                            Text(L10n.zonePurgeByURL)
                        }
                    }
                    .disabled(viewModel.purgeURLsText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isPurgingURLs)
                }
            }
        }
    }

    // MARK: - Helpers

    private var statusColor: Color {
        switch viewModel.zone.status {
        case .active: .green
        case .pending, .initializing: .orange
        case .moved: .blue
        case .deleted, .deactivated: .red
        }
    }
}
