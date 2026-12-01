import SwiftUI

struct PhaseRulesListView: View {

    let phase: RulesetPhase
    private let apiClient: CloudflareAPIClient
    private let zoneId: String
    private let navigationZoomSourceID: RulesOverviewZoomSource?
    private let navigationZoomNamespace: Namespace.ID?

    @State private var viewModel: PhaseRulesListViewModel
    @Namespace private var zoomNamespace
    @State private var showAddRule = false
    @State private var editingRule: RulesetRule?
    @State private var ruleToDelete: RulesetRule?
    @State private var isReordering = false
    @State private var successFeedback = 0
    @State private var errorFeedback = 0

    init(
        apiClient: CloudflareAPIClient,
        zoneId: String,
        phase: RulesetPhase,
        navigationZoomSourceID: RulesOverviewZoomSource? = nil,
        navigationZoomNamespace: Namespace.ID? = nil
    ) {
        self.phase = phase
        self.apiClient = apiClient
        self.zoneId = zoneId
        self.navigationZoomSourceID = navigationZoomSourceID
        self.navigationZoomNamespace = navigationZoomNamespace
        let repo = PhaseRulesRepository(apiClient: apiClient, zoneId: zoneId, phase: phase)
        _viewModel = State(initialValue: PhaseRulesListViewModel(repository: repo))
    }

    var body: some View {
        List {
            if !viewModel.filteredRules.isEmpty {
                Section {
                    ForEach(viewModel.filteredRules) { rule in
                        PhaseRuleRowView(
                            rule: rule,
                            isReordering: isReordering,
                            onEdit: {
                                if !isReordering { editingRule = rule }
                            },
                            onToggle: {
                                Task {
                                    await viewModel.toggleRule(rule)
                                    reportOutcome()
                                }
                            }
                        )
                        .adaptiveMatchedTransitionSource(id: rule.id, in: zoomNamespace)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                ruleToDelete = rule
                            } label: {
                                Label(L10n.delete, systemImage: "trash")
                            }
                        }
                    }
                    .onMove { source, destination in
                        viewModel.moveRules(from: source, to: destination)
                    }
                } header: {
                    HStack {
                        Text("\(viewModel.filteredRules.count) \(L10n.rulesetsRulesSection)")
                            .monospacedDigit()
                            .contentTransition(.numericText(value: Double(viewModel.filteredRules.count)))
                        Spacer()
                        Text(L10n.rulesetsExecutionOrderNumber(phase.executionOrder + 1))
                            .monospacedDigit()
                    }
                    .font(.footnote)
                    .textCase(nil)
                } footer: {
                    Text(phase.displaySubtitle)
                }
            }
        }
        .overlay {
            if viewModel.isLoading && viewModel.rules.isEmpty {
                ProgressView()
            } else if isShowingUnavailablePhase {
                ContentUnavailableView(
                    L10n.rulesetsPhaseUnavailable,
                    systemImage: "exclamationmark.shield",
                    description: Text(viewModel.phaseUnavailableMessage ?? L10n.rulesetsPhaseUnavailableHint)
                )
            } else if isShowingNoRules {
                ContentUnavailableView {
                    Label(L10n.rulesetsRulesEmpty, systemImage: phase.iconName)
                } description: {
                    Text(phase.displaySubtitle)
                } actions: {
                    Button(L10n.rulesetsRuleCreateTitle) {
                        showAddRule = true
                    }
                    .buttonStyle(.borderedProminent)
                }
            } else if isShowingEmptyResults {
                ContentUnavailableView.search(text: viewModel.searchText)
            }
        }
        .adaptiveToolbarMinimization()
        .platformInsetGroupedListStyle()
        .navigationTitle(phase.displayTitle)
        .adaptiveNavigationSubtitle(L10n.rulesetsExecutionOrderNumber(phase.executionOrder + 1))
        .platformNavigationTitleDisplayModeInline()
        .searchable(text: $viewModel.searchText, prompt: L10n.rulesetsSearchPrompt)
        .adaptiveSearchToolbarMinimize()
        .refreshable { await viewModel.refresh() }
        .toolbar {
            if isReordering {
                ToolbarItemGroup(placement: .platformTopBarLeading) {
                    Button(L10n.cancel) {
                        viewModel.cancelReorder()
                        isReordering = false
                    }
                }
                ToolbarItemGroup(placement: .platformPrimaryAction) {
                    Button(L10n.save) {
                        isReordering = false
                        if viewModel.hasUnsavedOrder {
                            Task {
                                await viewModel.saveOrder()
                                reportOutcome()
                            }
                        }
                    }
                }
                .adaptiveHighVisibilityPriority()
            } else {
                ToolbarItemGroup(placement: .platformPrimaryAction) {
                    Button(L10n.add, systemImage: "plus") {
                        showAddRule = true
                    }
                    .accessibilityLabel(L10n.rulesetsRuleCreateTitle)
                    .disabled(viewModel.isPhaseUnavailable)
                }
                .adaptiveHighVisibilityPriority()
            }
        }
        .adaptiveToolbarOverflowMenu {
            Button {
                viewModel.beginReorder()
                isReordering = true
            } label: {
                Label(
                    String(localized: "rulesets.reorder", defaultValue: "排序规则"),
                    systemImage: "arrow.up.arrow.down"
                )
            }
            .disabled(isReordering || viewModel.rules.count <= 1 || viewModel.isPhaseUnavailable)
        }
        .platformListEditMode(isReordering: isReordering)
        .sheet(isPresented: $showAddRule) {
            NavigationStack {
                RuleEditView(
                    title: L10n.rulesetsRuleCreateTitle,
                    phase: phase.rawValue,
                    initialRule: nil,
                    apiClient: apiClient,
                    zoneId: zoneId,
                    onCreate: { body in
                        Task {
                            await viewModel.createRule(body)
                            showAddRule = false
                            reportOutcome()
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
                    phase: phase.rawValue,
                    initialRule: rule,
                    apiClient: apiClient,
                    zoneId: zoneId,
                    onCreate: nil,
                    onUpdate: { body in
                        Task {
                            await viewModel.updateRule(ruleId: rule.id, body: body)
                            editingRule = nil
                            reportOutcome()
                        }
                    },
                    onCancel: { editingRule = nil }
                )
            }
            .adaptiveZoomNavigationTransition(sourceID: rule.id, in: zoomNamespace)
        }
        .confirmationDialog(
            ruleToDelete?.description ?? L10n.delete,
            isPresented: Binding(
                get: { ruleToDelete != nil },
                set: { if !$0 { ruleToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(L10n.delete, role: .destructive) {
                if let rule = ruleToDelete {
                    ruleToDelete = nil
                    Task {
                        await viewModel.deleteRule(rule)
                        reportOutcome()
                    }
                }
            }
            Button(L10n.cancel, role: .cancel) {
                ruleToDelete = nil
            }
        } message: {
            Text(L10n.rulesetsRuleDeleteConfirmMessage)
        }
        .task {
            await viewModel.load()
        }
        .alert(L10n.error, isPresented: $viewModel.showError) {
            Button(L10n.retry) {
                Task { await viewModel.load() }
            }
            Button(L10n.cancel, role: .cancel) {
                viewModel.clearLoadError()
            }
        } message: {
            Text(viewModel.error?.localizedDescription ?? L10n.loadFailed)
        }
        .alert(L10n.error, isPresented: $viewModel.showActionError) {
            Button(L10n.ok) {
                viewModel.clearActionError()
            }
        } message: {
            Text(viewModel.actionErrorMessage ?? L10n.loadFailed)
        }
        .sensoryFeedback(.success, trigger: successFeedback)
        .sensoryFeedback(.error, trigger: errorFeedback)
        .adaptiveZoomNavigationTransition(
            sourceID: navigationZoomSourceID,
            in: navigationZoomNamespace
        )
    }

    private var phaseContextSection: some View {
        Section {
            Label {
                Text(phase.displaySubtitle)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: phase.iconName)
            }

            LabeledContent(
                L10n.rulesetsExecutionOrderTitle,
                value: L10n.rulesetsExecutionOrderNumber(phase.executionOrder + 1)
            )
        }
    }

    private var isShowingEmptyResults: Bool {
        !viewModel.isLoading && !viewModel.isPhaseUnavailable
            && !viewModel.rules.isEmpty && viewModel.filteredRules.isEmpty
    }

    private var isShowingNoRules: Bool {
        !viewModel.isLoading && !viewModel.isPhaseUnavailable && viewModel.rules.isEmpty
    }

    private var isShowingUnavailablePhase: Bool {
        !viewModel.isLoading && viewModel.isPhaseUnavailable
    }

    private func reportOutcome() {
        if viewModel.showActionError {
            errorFeedback += 1
        } else {
            successFeedback += 1
        }
    }
}

private struct PhaseRuleRowView: View {
    let rule: RulesetRule
    let isReordering: Bool
    let onEdit: () -> Void
    let onToggle: () -> Void

    private var displayTitle: String {
        if let desc = rule.description?.trimmingCharacters(in: .whitespacesAndNewlines), !desc.isEmpty {
            return desc
        }
        return RulesetActionPresentation.title(for: rule.action)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 12) {
                Button(action: onEdit) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(displayTitle)
                            .font(.body.weight(.medium))
                            .foregroundStyle(.primary)
                            .lineLimit(1)

                        HStack(spacing: 6) {
                            StatusBadge(
                                text: RulesetActionPresentation.title(for: rule.action),
                                tint: actionColor(for: rule.action),
                                showsDot: true
                            )

                            if let rl = rule.ratelimit {
                                StatusBadge(
                                    title: "\(rl.requestsPerPeriod) / \(rl.period)s",
                                    symbol: "speedometer",
                                    tint: .orange
                                )
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)

                if !isReordering {
                    Toggle(
                        "",
                        isOn: Binding(
                            get: { rule.enabled },
                            set: { _ in onToggle() }
                        )
                    )
                    .labelsHidden()
                    .accessibilityLabel(rule.enabled ? L10n.rulesetsEnabled : L10n.rulesetsDisabled)
                }
            }

            Button(action: onEdit) {
                Text(rule.expression)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Color.primary.opacity(0.04),
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 2)
    }

    private func actionColor(for action: String) -> Color {
        switch action.lowercased() {
        case "block": .red
        case "challenge", "js_challenge", "managed_challenge": .orange
        case "log": .blue
        case "skip": .gray
        case "redirect": .purple
        case "set_cache_settings": .teal
        case "compress_response": .cyan
        case "serve_error": .pink
        default: .secondary
        }
    }
}
#Preview("Phase Rules") {
    NavigationStack {
        PhaseRulesListView(
            apiClient: CloudflareAPIClient(),
            zoneId: "preview-zone",
            phase: .firewallCustom
        )
    }
}
