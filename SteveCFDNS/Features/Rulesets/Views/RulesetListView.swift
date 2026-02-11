import SwiftUI

struct RulesetListView: View {

    @State private var viewModel: RulesetListViewModel
    @State private var showCreateSheet = false
    private let repository: RulesetRepository

    init(repository: RulesetRepository) {
        self.repository = repository
        _viewModel = State(initialValue: RulesetListViewModel(repository: repository))
    }

    var body: some View {
        List {
            if !viewModel.rulesets.isEmpty {
                ForEach(viewModel.rulesets) { ruleset in
                    NavigationLink {
                        RulesetDetailView(repository: repository, ruleset: ruleset)
                    } label: {
                        RulesetRowView(ruleset: ruleset)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            Task { await viewModel.deleteRuleset(ruleset) }
                        } label: {
                            Label(L10n.delete, systemImage: "trash")
                        }
                    }
                }
            }

            if viewModel.isLoading {
                HStack {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
                .listRowSeparator(.hidden)
            }
        }
        .navigationTitle(L10n.rulesetsTitle)
        .refreshable { await viewModel.refresh() }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showCreateSheet = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .overlay {
            if !viewModel.isLoading && viewModel.rulesets.isEmpty {
                ContentUnavailableView(
                    L10n.rulesetsEmpty,
                    systemImage: "line.3.horizontal.decrease.circle",
                    description: Text(L10n.rulesetsEmptyHint)
                )
            }
        }
        .sheet(isPresented: $showCreateSheet) {
            NavigationStack {
                RulesetCreateView { body in
                    Task {
                        await viewModel.createRuleset(body)
                        showCreateSheet = false
                    }
                } onCancel: {
                    showCreateSheet = false
                }
            }
        }
        .task {
            if viewModel.rulesets.isEmpty {
                await viewModel.loadRulesets()
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 0) {
                if viewModel.showError {
                    ErrorBannerView(
                        message: viewModel.error?.localizedDescription ?? L10n.loadFailed,
                        actionTitle: L10n.retry,
                        action: { Task { await viewModel.loadRulesets() } },
                        onDismiss: { viewModel.clearLoadError() }
                    )
                }

                if viewModel.showActionError, let message = viewModel.actionErrorMessage {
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

private struct RulesetRowView: View {
    let ruleset: Ruleset

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(ruleset.name)
                    .font(.headline)
                    .lineLimit(1)
                Spacer()
                Text(ruleset.kind)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 6))
            }

            Text(ruleset.phase)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            HStack(spacing: 12) {
                Text(L10n.rulesetsRuleCount(ruleset.ruleCount))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                if let lastUpdated = ruleset.lastUpdated {
                    Text(lastUpdated, style: .date)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

private struct RulesetCreateView: View {
    @State private var name = ""
    @State private var description = ""
    @State private var selectedPhase = "http_request_firewall_custom"

    let onCreate: (RulesetCreateBody) -> Void
    let onCancel: () -> Void

    private let phases = [
        "http_request_firewall_custom",
        "http_request_transform",
        "http_request_late_transform",
    ]

    var body: some View {
        Form {
            Section(L10n.rulesetsCreateSectionBasic) {
                TextField(L10n.rulesetsName, text: $name)
                TextField(L10n.rulesetsDescription, text: $description)
            }

            Section(L10n.rulesetsPhase) {
                Picker(L10n.rulesetsPhase, selection: $selectedPhase) {
                    ForEach(phases, id: \.self) { phase in
                        Text(phase).tag(phase)
                    }
                }
            }
        }
        .navigationTitle(L10n.rulesetsCreateTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L10n.cancel) { onCancel() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(L10n.save) {
                    let body = RulesetCreateBody(
                        name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                        description: description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : description.trimmingCharacters(in: .whitespacesAndNewlines),
                        kind: "zone",
                        phase: selectedPhase,
                        rules: []
                    )
                    onCreate(body)
                }
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }
}
