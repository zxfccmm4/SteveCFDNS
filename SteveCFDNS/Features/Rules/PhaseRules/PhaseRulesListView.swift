import SwiftUI

struct PhaseRulesListView: View {

    let phase: RulesetPhase

    @State private var viewModel: PhaseRulesListViewModel
    @State private var showAddRule = false
    @State private var editingRule: RulesetRule?
    @State private var isReordering = false

    init(apiClient: CloudflareAPIClient, zoneId: String, phase: RulesetPhase) {
        self.phase = phase
        let repo = PhaseRulesRepository(apiClient: apiClient, zoneId: zoneId, phase: phase)
        _viewModel = State(initialValue: PhaseRulesListViewModel(repository: repo))
    }

    var body: some View {
        List {
            Section {
                PhaseContextCard(phase: phase)
            }

            Section(L10n.rulesetsRulesSection) {
                if !viewModel.filteredRules.isEmpty {
                    ForEach(viewModel.filteredRules) { rule in
                        PhaseRuleRowView(rule: rule) {
                            Task { await viewModel.toggleRule(rule) }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if !isReordering { editingRule = rule }
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                Task { await viewModel.deleteRule(rule) }
                            } label: {
                                Label(L10n.delete, systemImage: "trash")
                            }
                        }
                    }
                    .onMove { source, destination in
                        viewModel.moveRules(from: source, to: destination)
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
        .listStyle(.insetGrouped)
        .navigationTitle(phase.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $viewModel.searchText, prompt: L10n.rulesetsSearchPrompt)
        .refreshable { await viewModel.refresh() }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                if isReordering {
                    Button(L10n.save) {
                        isReordering = false
                        if viewModel.hasUnsavedOrder {
                            Task { await viewModel.saveOrder() }
                        }
                    }
                    .fontWeight(.semibold)
                } else {
                    HStack(spacing: 16) {
                        if viewModel.rules.count > 1 {
                            Button {
                                viewModel.beginReorder()
                                isReordering = true
                            } label: {
                                Image(systemName: "arrow.up.arrow.down")
                            }
                        }

                        Button {
                            showAddRule = true
                        } label: {
                            Image(systemName: "plus")
                        }
                        .disabled(viewModel.isPhaseUnavailable)
                    }
                }
            }

            if isReordering {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.cancel) {
                        viewModel.cancelReorder()
                        isReordering = false
                    }
                }
            }
        }
        .environment(\.editMode, isReordering ? .constant(.active) : .constant(.inactive))
        .overlay {
            if !viewModel.isLoading && viewModel.isPhaseUnavailable {
                ContentUnavailableView(
                    L10n.rulesetsPhaseUnavailable,
                    systemImage: "exclamationmark.shield",
                    description: Text(viewModel.phaseUnavailableMessage ?? L10n.rulesetsPhaseUnavailableHint)
                )
            } else if !viewModel.isLoading && viewModel.rules.isEmpty {
                ContentUnavailableView(
                    L10n.rulesetsRulesEmpty,
                    systemImage: phase.iconName,
                    description: Text(L10n.rulesetsRulesEmptyHint)
                )
            } else if !viewModel.isLoading && !viewModel.rules.isEmpty && viewModel.filteredRules.isEmpty {
                ContentUnavailableView.search(text: viewModel.searchText)
            }
        }
        .sheet(isPresented: $showAddRule) {
            NavigationStack {
                RuleEditView(
                    title: L10n.rulesetsRuleCreateTitle,
                    phase: phase.rawValue,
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
                    phase: phase.rawValue,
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
            await viewModel.load()
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 0) {
                if viewModel.showError {
                    ErrorBannerView(
                        message: viewModel.error?.localizedDescription ?? L10n.loadFailed,
                        actionTitle: L10n.retry,
                        action: { Task { await viewModel.load() } },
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

private struct PhaseRuleRowView: View {
    let rule: RulesetRule
    let onToggle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 10) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(actionColor(for: rule.action).opacity(0.2))
                        .frame(width: 24, height: 24)
                        .overlay {
                            Image(systemName: "bolt.horizontal.fill")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(actionColor(for: rule.action))
                        }

                    Text(RulesetActionPresentation.title(for: rule.action))
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(actionColor(for: rule.action).opacity(0.15), in: Capsule())
                }

                Spacer(minLength: 10)

                Button {
                    onToggle()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: rule.enabled ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .font(.system(size: 13, weight: .semibold))
                        Text(rule.enabled ? L10n.rulesetsEnabled : L10n.rulesetsDisabled)
                            .font(.system(.caption, design: .rounded).weight(.semibold))
                    }
                    .foregroundStyle(rule.enabled ? .green : .secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.secondary.opacity(0.1), in: Capsule())
                }
                .buttonStyle(PhaseRuleToggleButtonStyle())
                .accessibilityLabel(rule.enabled ? L10n.rulesetsEnabled : L10n.rulesetsDisabled)
                .accessibilityHint(L10n.rulesetsToggleHint)
            }

            VStack(alignment: .leading, spacing: 6) {
                Label(L10n.rulesetsExpression, systemImage: "curlybraces")
                    .font(.system(.caption2, design: .rounded).weight(.semibold))
                    .foregroundStyle(.secondary)

                Text(rule.expression)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.primary)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.secondary.opacity(0.08))
                    )
                    .lineLimit(4)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let description = rule.description, !description.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "text.bubble")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 1)
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.14), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
        .accessibilityElement(children: .combine)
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

private struct PhaseRuleToggleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.snappy(duration: 0.14), value: configuration.isPressed)
    }
}

private struct PhaseContextCard: View {
    let phase: RulesetPhase

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(phase.displayTitle, systemImage: phase.iconName)
                .font(.headline)

            HStack(spacing: 8) {
                RulesetChip(text: phase.category.displayTitle, tint: .blue)
                RulesetChip(
                    text: L10n.rulesetsExecutionOrderNumber(phase.executionOrder + 1),
                    tint: .teal
                )
            }

            Text(phase.displaySubtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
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
