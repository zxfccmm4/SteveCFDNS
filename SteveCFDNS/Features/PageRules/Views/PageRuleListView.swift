import SwiftUI

struct PageRuleListView: View {

    @State private var viewModel: PageRuleListViewModel
    @State private var showAddRule = false
    private let repository: PageRuleRepository

    init(repository: PageRuleRepository) {
        self.repository = repository
        _viewModel = State(initialValue: PageRuleListViewModel(repository: repository))
    }

    var body: some View {
        List {
            if !viewModel.rules.isEmpty {
                ForEach(viewModel.rules) { rule in
                    PageRuleRowView(rule: rule)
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
        .navigationTitle(L10n.pageRulesTitle)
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
                    L10n.pageRulesEmpty,
                    systemImage: "doc.text.magnifyingglass",
                    description: Text(L10n.pageRulesEmptyHint)
                )
            }
        }
        .sheet(isPresented: $showAddRule) {
            NavigationStack {
                PageRuleEditView(repository: repository) {
                    showAddRule = false
                    Task { await viewModel.refresh() }
                }
            }
        }
        .task {
            if viewModel.rules.isEmpty {
                await viewModel.loadRules()
            }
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

private struct PageRuleRowView: View {
    let rule: PageRule

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(rule.targetURL)
                    .font(.system(.body, design: .monospaced))
                    .lineLimit(1)

                Spacer()

                Text(rule.isActive ? L10n.pageRulesEnabled : L10n.pageRulesDisabled)
                    .font(.caption.bold())
                    .foregroundStyle(rule.isActive ? .green : .secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(rule.isActive ? Color.green.opacity(0.12) : Color.secondary.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }

            Text(rule.actionSummary)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            HStack(spacing: 12) {
                Text(L10n.pageRulesPriority(rule.priority))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)

                Text(rule.modifiedOn, style: .date)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(L10n.pageRulesA11y(rule.targetURL, rule.actionSummary, rule.isActive ? L10n.pageRulesEnabled : L10n.pageRulesDisabled))
    }
}
