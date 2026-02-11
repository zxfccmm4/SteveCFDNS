import SwiftUI

struct RulesetDetailView: View {

    let repository: RulesetRepository
    let ruleset: Ruleset

    @State private var viewModel: RulesetDetailViewModel
    @State private var showAddRule = false
    @State private var editingRule: RulesetRule?

    init(repository: RulesetRepository, ruleset: Ruleset) {
        self.repository = repository
        self.ruleset = ruleset
        _viewModel = State(initialValue: RulesetDetailViewModel(repository: repository, rulesetId: ruleset.id))
    }

    var body: some View {
        List {
            Section(L10n.rulesetsInfoSection) {
                LabeledContent(L10n.rulesetsName, value: ruleset.name)
                LabeledContent(L10n.rulesetsKind, value: ruleset.kind)
                LabeledContent(L10n.rulesetsPhase, value: ruleset.phase)
                if let description = ruleset.description, !description.isEmpty {
                    LabeledContent(L10n.rulesetsDescription, value: description)
                }
            }

            Section(L10n.rulesetsRulesSection) {
                if !viewModel.rules.isEmpty {
                    ForEach(viewModel.rules) { rule in
                        Button {
                            editingRule = rule
                        } label: {
                            RulesetRuleRowView(rule: rule)
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                Task { await viewModel.deleteRule(rule) }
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
        }
        .navigationTitle(ruleset.name)
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await viewModel.refresh() }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showAddRule = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .overlay {
            if !viewModel.isLoading && viewModel.rules.isEmpty {
                ContentUnavailableView(
                    L10n.rulesetsRulesEmpty,
                    systemImage: "line.3.horizontal.decrease.circle",
                    description: Text(L10n.rulesetsRulesEmptyHint)
                )
            }
        }
        .sheet(isPresented: $showAddRule) {
            NavigationStack {
                RuleEditView(
                    title: L10n.rulesetsRuleCreateTitle,
                    initialRule: nil,
                    onCreate: { body in
                        Task {
                            await viewModel.createRule(body)
                            showAddRule = false
                        }
                    },
                    onUpdate: nil,
                    onCancel: { showAddRule = false }
                )
            }
        }
        .sheet(item: $editingRule) { rule in
            NavigationStack {
                RuleEditView(
                    title: L10n.rulesetsRuleEditTitle,
                    initialRule: rule,
                    onCreate: nil,
                    onUpdate: { body in
                        Task { await viewModel.updateRule(ruleId: rule.id, body: body) }
                    },
                    onCancel: { editingRule = nil }
                )
            }
        }
        .task {
            await viewModel.loadRules()
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 0) {
                if viewModel.showError {
                    ErrorBannerView(
                        message: viewModel.error?.localizedDescription ?? L10n.loadFailed,
                        actionTitle: L10n.retry,
                        action: { Task { await viewModel.loadRules() } },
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

private struct RulesetRuleRowView: View {
    let rule: RulesetRule

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(rule.action)
                    .font(.subheadline.bold())
                Spacer()
                Text(rule.enabled ? L10n.rulesetsEnabled : L10n.rulesetsDisabled)
                    .font(.caption.bold())
                    .foregroundStyle(rule.enabled ? .green : .secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background((rule.enabled ? Color.green : Color.secondary).opacity(0.12), in: RoundedRectangle(cornerRadius: 6))
            }

            Text(rule.expression)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .lineLimit(2)

            if let description = rule.description, !description.isEmpty {
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 2)
    }
}
