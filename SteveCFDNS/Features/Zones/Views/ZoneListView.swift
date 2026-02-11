import SwiftUI

// MARK: - Zone List View

struct ZoneListView: View {

    @State private var viewModel: ZoneListViewModel

    init(repository: ZoneRepository) {
        _viewModel = State(initialValue: ZoneListViewModel(repository: repository))
    }

    var body: some View {
        List {
            ForEach(viewModel.filteredZones) { zone in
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
        .refreshable {
            await viewModel.refresh()
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    viewModel.showAddZone = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $viewModel.showAddZone) {
            AddZoneSheet(viewModel: viewModel)
        }
        .overlay {
            if !viewModel.isLoading && viewModel.filteredZones.isEmpty {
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
                    TextField("example.com", text: $viewModel.newZoneName)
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
                        Text(plan.name)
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
}
