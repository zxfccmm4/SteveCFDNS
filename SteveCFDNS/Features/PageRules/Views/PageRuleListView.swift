import SwiftUI

struct PageRuleListView: View {

    @State private var viewModel: PageRuleListViewModel
    @Namespace private var zoomNamespace
    @State private var showAddRule = false
    @State private var editingRule: PageRule?
    @State private var ruleToDelete: PageRule?
    private let repository: PageRuleRepository
    private let navigationZoomSourceID: RulesOverviewZoomSource?
    private let navigationZoomNamespace: Namespace.ID?
    private let refreshTitle = String(localized: "common.refresh", defaultValue: "刷新")

    init(
        repository: PageRuleRepository,
        navigationZoomSourceID: RulesOverviewZoomSource? = nil,
        navigationZoomNamespace: Namespace.ID? = nil
    ) {
        self.repository = repository
        self.navigationZoomSourceID = navigationZoomSourceID
        self.navigationZoomNamespace = navigationZoomNamespace
        _viewModel = State(initialValue: PageRuleListViewModel(repository: repository))
    }

    var body: some View {
        Group {
            if viewModel.isPermissionDenied {
                ContentUnavailableView(
                    L10n.pageRulesPermissionDeniedTitle,
                    systemImage: "exclamationmark.shield",
                    description: Text(L10n.pageRulesPermissionDeniedMessage)
                )
            } else {
                List {
                    if !viewModel.rules.isEmpty {
                        Section {
                            ForEach(viewModel.rules) { rule in
                                Button {
                                    editingRule = rule
                                } label: {
                                    PageRuleRowView(rule: rule)
                                        .adaptiveMatchedTransitionSource(id: rule.id, in: zoomNamespace)
                                }
                                .buttonStyle(.plain)
                                .swipeActions(edge: .leading, allowsFullSwipe: false) {
                                    Button {
                                        editingRule = rule
                                    } label: {
                                        Label(L10n.edit, systemImage: "pencil")
                                    }
                                    .tint(.accentColor)
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        ruleToDelete = rule
                                    } label: {
                                        Label(L10n.delete, systemImage: "trash")
                                    }
                                }
                            }
                        } footer: {
                            Text(
                                String(
                                    localized: "pageRules.legacyNotice",
                                    defaultValue: "Cloudflare 已逐步将传统页面规则迁移至现代 Rulesets（重定向、缓存与配置规则）。新规则建议优先在规则中心创建。"
                                )
                            )
                        }
                    }

                    if viewModel.isLoading && viewModel.rules.isEmpty {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                }
                .platformInsetGroupedListStyle()
                .adaptiveToolbarMinimization()
                .refreshable { await viewModel.refresh() }
                .overlay {
                    if !viewModel.isLoading && viewModel.rules.isEmpty && !viewModel.showError {
                        ContentUnavailableView {
                            Label(L10n.pageRulesEmpty, systemImage: "doc.text.magnifyingglass")
                        } description: {
                            Text(L10n.pageRulesEmptyHint)
                        } actions: {
                            Button(L10n.pageRulesAddTitle) {
                                showAddRule = true
                            }
                            .adaptiveProminentButtonStyle()
                        }
                    }
                }
            }
        }
        .navigationTitle(L10n.pageRulesTitle)
        .platformNavigationTitleDisplayModeInline()
        .toolbar {
            if !viewModel.isPermissionDenied {
                ToolbarItemGroup(placement: .platformPrimaryAction) {
                    Button(L10n.add, systemImage: "plus") {
                        showAddRule = true
                    }
                    .accessibilityLabel(L10n.add)
                }
                .adaptiveHighVisibilityPriority()
            }
        }
        .sensoryFeedback(.success, trigger: viewModel.deleteSuccessToken)
        .sensoryFeedback(.error, trigger: viewModel.deleteFailureToken)
        .sheet(isPresented: $showAddRule) {
            NavigationStack {
                PageRuleEditView(repository: repository) {
                    showAddRule = false
                    Task { await viewModel.refresh() }
                }
            }
        }
        .sheet(item: $editingRule) { rule in
            NavigationStack {
                PageRuleEditView(repository: repository, rule: rule) {
                    editingRule = nil
                    Task { await viewModel.refresh() }
                }
            }
            .adaptiveZoomNavigationTransition(sourceID: rule.id, in: zoomNamespace)
        }
        .confirmationDialog(
            ruleToDelete?.targetURL ?? L10n.delete,
            isPresented: Binding(
                get: { ruleToDelete != nil },
                set: { if !$0 { ruleToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(L10n.delete, role: .destructive) {
                if let rule = ruleToDelete {
                    ruleToDelete = nil
                    Task { await viewModel.deleteRule(rule) }
                }
            }
            Button(L10n.cancel, role: .cancel) {
                ruleToDelete = nil
            }
        } message: {
            Text(L10n.pageRuleDeleteConfirmMessage)
        }
        .task {
            if viewModel.rules.isEmpty {
                await viewModel.loadRules()
            }
        }
        .alert(L10n.error, isPresented: $viewModel.showError) {
            Button(L10n.retry) {
                Task { await viewModel.loadRules() }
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
        .adaptiveZoomNavigationTransition(
            sourceID: navigationZoomSourceID,
            in: navigationZoomNamespace
        )
    }
}

private struct PageRuleRowView: View {
    let rule: PageRule

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(rule.targetURL)
                    .font(.body)
                    .monospaced()
                    .lineLimit(1)

                Spacer()

                StatusBadge(
                    text: rule.isActive ? L10n.pageRulesEnabled : L10n.pageRulesDisabled,
                    tint: rule.isActive ? .green : .secondary,
                    showsDot: true
                )
            }

            Text(rule.actionSummary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            HStack(spacing: 12) {
                Text(L10n.pageRulesPriority(rule.priority))
                    .font(.caption)
                    .foregroundStyle(.tertiary)

                Text(rule.modifiedOn, style: .date)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            L10n.pageRulesA11y(
                rule.targetURL,
                rule.actionSummary,
                rule.isActive ? L10n.pageRulesEnabled : L10n.pageRulesDisabled
            )
        )
    }
}

#Preview("Page Rules") {
    NavigationStack {
        PageRuleListView(
            repository: PageRuleRepository(
                apiClient: CloudflareAPIClient(),
                zoneId: "preview-zone"
            )
        )
    }
}
