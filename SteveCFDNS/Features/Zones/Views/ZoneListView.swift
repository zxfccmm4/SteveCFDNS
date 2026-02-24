import SwiftUI

// MARK: - Zone List View

struct ZoneListView: View {

    @Environment(AuthManager.self) private var authManager
    @Environment(StoreManager.self) private var storeManager
    @Environment(\.apiClient) private var apiClient
    @State private var viewModel: ZoneListViewModel
    @State private var showPaywall = false

    private var visibleZones: [Zone] {
        if storeManager.isPro {
            return viewModel.filteredZones
        }

        guard let firstZoneId = viewModel.zones.first?.id else {
            return []
        }

        return viewModel.filteredZones.filter { $0.id == firstZoneId }
    }

    init(repository: ZoneRepository) {
        _viewModel = State(initialValue: ZoneListViewModel(repository: repository))
    }

    var body: some View {
        List {
            ForEach(visibleZones) { zone in
                NavigationLink(value: zone) {
                    ZoneRowView(zone: zone)
                }
                .task {
                    await viewModel.loadMoreIfNeeded(currentZone: zone)
                }
            }

            if viewModel.isLoading {
                if viewModel.zones.isEmpty {
                    ForEach(0..<6, id: \.self) { _ in
                        SkeletonZoneRow()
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
        .searchable(text: $viewModel.searchText, prompt: L10n.zoneSearchPrompt)
        .searchToolbarBehaviorIfAvailable()
        .refreshable {
            await viewModel.refresh()
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                if authManager.accounts.count > 1 {
                    Menu {
                        ForEach(authManager.accounts) { account in
                            Button {
                                authManager.switchAccount(to: account.id)
                                Task { await apiClient.setToken(authManager.currentToken()) }
                            } label: {
                                if authManager.currentAccountId == account.id {
                                    Label(account.label, systemImage: "checkmark.circle.fill")
                                } else {
                                    Text(account.label)
                                }
                            }
                        }
                    } label: {
                        Image(systemName: "person.crop.circle")
                    }
                } else {
                    EmptyView()
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    if storeManager.isPro || viewModel.zones.count < 1 {
                        viewModel.showAddZone = true
                    } else {
                        showPaywall = true
                    }
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $viewModel.showAddZone) {
            AddZoneSheet(viewModel: viewModel)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView()
        }

        .overlay {
            if !viewModel.isLoading && visibleZones.isEmpty {
                ContentUnavailableView(
                    viewModel.searchText.isEmpty ? L10n.zoneEmpty : L10n.zoneNoMatch,
                    systemImage: viewModel.searchText.isEmpty ? "globe" : "magnifyingglass",
                    description: Text(
                        viewModel.searchText.isEmpty
                            ? L10n.zoneEmptyHintAdd
                            : L10n.zoneEmptyHintSearch
                    )
                )
            }
        }
        .task {
            if viewModel.zones.isEmpty {
                await viewModel.loadZones()
            }
        }
        .alert(L10n.loadFailed, isPresented: $viewModel.showError) {
            Button(L10n.retry) {
                Task { await viewModel.loadZones() }
            }
            Button(L10n.cancel, role: .cancel) {}
        } message: {
            Text(viewModel.error?.localizedDescription ?? "")
        }
    }
}

private extension View {
    @ViewBuilder
    func searchToolbarBehaviorIfAvailable() -> some View {
        if #available(iOS 26.0, *) {
            self.searchToolbarBehavior(.minimize)
        } else {
            self
        }
    }
}

// MARK: - Add Zone Sheet

private struct AddZoneSheet: View {

    @Bindable var viewModel: ZoneListViewModel
    @Environment(\.dismiss) private var dismiss

    private var canSubmit: Bool {
        !viewModel.newZoneName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && viewModel.selectedAccountId != nil
            && !viewModel.isCreating
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(L10n.zoneSectionDomain) {
                    TextField(L10n.zoneExampleDomain, text: $viewModel.newZoneName)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                }

                if viewModel.accounts.count > 1 {
                    Section(L10n.zoneSectionAccount) {
                        Picker(L10n.zonePickAccount, selection: accountBinding) {
                            ForEach(viewModel.accounts) { account in
                                Text(account.name).tag(account.id)
                            }
                        }
                    }
                }
            }
            .navigationTitle(L10n.zoneAddTitle)
            .navigationBarTitleDisplayMode(.inline)
            .task {
                await viewModel.loadAccounts()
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

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: zone.status.iconName)
                .foregroundStyle(statusColor)
                .font(.title3)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(zone.name)
                    .font(.body.weight(.medium))

                HStack(spacing: 8) {
                    Text(zone.status.displayName)
                        .font(.caption)
                        .foregroundStyle(statusColor)

                    if let plan = zone.plan {
                        Text(localizedPlanName(plan.name))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            if zone.paused {
                Image(systemName: "pause.circle.fill")
                    .foregroundStyle(.orange)
                    .font(.caption)
                    .accessibilityLabel(L10n.zonePaused)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(L10n.zoneRowA11y(zone.name, zone.status.displayName, zone.paused ? L10n.zoneRowPausedSuffix : ""))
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
}
