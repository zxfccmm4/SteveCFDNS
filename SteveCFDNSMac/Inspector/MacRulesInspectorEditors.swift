import SwiftUI

/// Dirty-state & revision-key protected inline inspector editor for a Ruleset Phase rule.
struct MacPhaseRuleInspectorEditor: View {
    let zone: Zone
    let phase: RulesetPhase
    let rule: RulesetRule
    let viewModel: PhaseRulesListViewModel
    @Bindable var coordinator: MacWindowCoordinator

    @State private var enabled: Bool
    @State private var descriptionText: String
    @State private var expressionText: String
    @State private var lastSyncedRevision: String
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(
        zone: Zone,
        phase: RulesetPhase,
        rule: RulesetRule,
        viewModel: PhaseRulesListViewModel,
        coordinator: MacWindowCoordinator
    ) {
        self.zone = zone
        self.phase = phase
        self.rule = rule
        self.viewModel = viewModel
        self.coordinator = coordinator
        _enabled = State(initialValue: rule.enabled)
        _descriptionText = State(initialValue: rule.description ?? "")
        _expressionText = State(initialValue: rule.expression)
        _lastSyncedRevision = State(initialValue: MacInspectorRevision.phaseRuleKey(rule))
    }

    private var currentRevision: String {
        MacInspectorRevision.phaseRuleKey(rule)
    }

    private var isDirty: Bool {
        enabled != rule.enabled
            || descriptionText.trimmingCharacters(in: .whitespacesAndNewlines) != (rule.description ?? "")
            || expressionText.trimmingCharacters(in: .whitespacesAndNewlines) != rule.expression
    }

    private var canSave: Bool {
        isDirty
            && !isSaving
            && !expressionText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Form {
            Section {
                LabeledContent(String(localized: "mac.rules.col.action", defaultValue: "动作")) {
                    MacStatusBadge(
                        text: RulesetActionPresentation.title(for: rule.action),
                        tone: MacStatusPalette.ruleAction(rule.action)
                    )
                }

                Toggle(L10n.rulesetsEnabled, isOn: $enabled)

                TextField(
                    String(localized: "mac.rules.col.description", defaultValue: "描述"),
                    text: $descriptionText
                )

                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.rulesetsExpression)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    TextEditor(text: $expressionText)
                        .font(.caption.monospaced())
                        .frame(minHeight: 88)
                        .scrollContentBackground(.hidden)
                        .padding(6)
                        .background(
                            Color(nsColor: .textBackgroundColor),
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(.separator, lineWidth: 1)
                        )
                }
            } header: {
                HStack {
                    Text(phase.displayTitle)
                    Spacer()
                    if isDirty {
                        MacStatusBadge(
                            text: String(localized: "mac.inspector.unsaved", defaultValue: "未保存"),
                            tone: .warning
                        )
                    }
                }
            }

            if let errorMessage {
                Section {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            Section {
                HStack(spacing: 8) {
                    Button(String(localized: "mac.inspector.revert", defaultValue: "还原")) {
                        syncFromRule()
                    }
                    .buttonStyle(.bordered)
                    .disabled(!isDirty || isSaving)

                    Spacer()

                    Button {
                        Task { await save() }
                    } label: {
                        HStack(spacing: 5) {
                            if isSaving { ProgressView().controlSize(.small) }
                            Text(L10n.save)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut("s", modifiers: [.command])
                    .disabled(!canSave)
                }

                Button {
                    coordinator.activeSheet = .phaseRuleEditor(zone: zone, phase: phase, rule: rule)
                } label: {
                    Label(
                        String(localized: "mac.inspector.rules.openBuilder", defaultValue: "完整条件构造器…"),
                        systemImage: "slider.horizontal.3"
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            Section(String(localized: "mac.inspector.metadata", defaultValue: "元数据")) {
                MacCopyableValueRow(label: "Rule ID", value: rule.id) {
                    coordinator.showToast("\(L10n.copied): Rule ID")
                }

                if let updated = rule.lastUpdated {
                    LabeledContent(L10n.zoneUpdatedAt) {
                        Text(updated.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .onChange(of: currentRevision) { _, newRevision in
            if newRevision != lastSyncedRevision && !isDirty {
                syncFromRule()
            }
        }
    }

    private func syncFromRule() {
        enabled = rule.enabled
        descriptionText = rule.description ?? ""
        expressionText = rule.expression
        errorMessage = nil
        lastSyncedRevision = currentRevision
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        let trimmedDescription = descriptionText.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedExpression = expressionText.trimmingCharacters(in: .whitespacesAndNewlines)

        let body = RulesetRuleUpdateBody(
            action: rule.action,
            expression: trimmedExpression,
            description: trimmedDescription.isEmpty ? nil : trimmedDescription,
            enabled: enabled,
            actionParameters: rule.actionParameters,
            ratelimit: rule.ratelimit
        )

        await viewModel.updateRule(ruleId: rule.id, body: body)
        if viewModel.showActionError {
            errorMessage = viewModel.actionErrorMessage
        } else {
            lastSyncedRevision = MacInspectorRevision.phaseRuleKey(rule)
            coordinator.showToast(String(localized: "mac.rules.updated", defaultValue: "规则已更新"))
        }
    }
}

/// Dirty-state & revision-key protected inline inspector editor for a Page Rule.
struct MacPageRuleInspectorEditor: View {
    let zone: Zone
    let rule: PageRule
    let repository: PageRuleRepository
    let viewModel: PageRuleListViewModel
    @Bindable var coordinator: MacWindowCoordinator

    @State private var targetURL: String
    @State private var isActive: Bool
    @State private var priority: Int
    @State private var lastSyncedRevision: String
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(
        zone: Zone,
        rule: PageRule,
        repository: PageRuleRepository,
        viewModel: PageRuleListViewModel,
        coordinator: MacWindowCoordinator
    ) {
        self.zone = zone
        self.rule = rule
        self.repository = repository
        self.viewModel = viewModel
        self.coordinator = coordinator
        _targetURL = State(initialValue: rule.targetURL)
        _isActive = State(initialValue: rule.isActive)
        _priority = State(initialValue: rule.priority)
        _lastSyncedRevision = State(initialValue: MacInspectorRevision.pageRuleKey(rule))
    }

    private var currentRevision: String {
        MacInspectorRevision.pageRuleKey(rule)
    }

    private var isDirty: Bool {
        targetURL.trimmingCharacters(in: .whitespacesAndNewlines) != rule.targetURL
            || isActive != rule.isActive
            || priority != rule.priority
    }

    private var canSave: Bool {
        isDirty
            && !isSaving
            && !targetURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Form {
            Section {
                TextField(L10n.pageRulesTargetURL, text: $targetURL)
                    .font(.callout.monospaced())
                    .autocorrectionDisabled()

                Toggle(L10n.pageRulesEnabled, isOn: $isActive)

                Stepper(
                    String(localized: "mac.pagerules.priorityValue", defaultValue: "优先级: \(priority)"),
                    value: $priority,
                    in: 1...100
                )

                LabeledContent(String(localized: "mac.pagerules.col.actions", defaultValue: "动作摘要")) {
                    Text(rule.actionSummary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                }
            } header: {
                HStack {
                    Text(L10n.pageRulesTitle)
                    Spacer()
                    if isDirty {
                        MacStatusBadge(
                            text: String(localized: "mac.inspector.unsaved", defaultValue: "未保存"),
                            tone: .warning
                        )
                    }
                }
            }

            if let errorMessage {
                Section {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            Section {
                HStack(spacing: 8) {
                    Button(String(localized: "mac.inspector.revert", defaultValue: "还原")) {
                        syncFromRule()
                    }
                    .buttonStyle(.bordered)
                    .disabled(!isDirty || isSaving)

                    Spacer()

                    Button {
                        Task { await save() }
                    } label: {
                        HStack(spacing: 5) {
                            if isSaving { ProgressView().controlSize(.small) }
                            Text(L10n.save)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut("s", modifiers: [.command])
                    .disabled(!canSave)
                }

                Button {
                    coordinator.activeSheet = .pageRuleEditor(zone: zone, rule: rule)
                } label: {
                    Label(
                        String(localized: "mac.inspector.openFullEditor", defaultValue: "在完整编辑器打开…"),
                        systemImage: "arrow.up.left.and.arrow.down.right"
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            Section(String(localized: "mac.inspector.metadata", defaultValue: "元数据")) {
                MacCopyableValueRow(label: "Rule ID", value: rule.id) {
                    coordinator.showToast("\(L10n.copied): Rule ID")
                }

                LabeledContent(L10n.zoneUpdatedAt) {
                    Text(rule.modifiedOn.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .onChange(of: currentRevision) { _, newRevision in
            if newRevision != lastSyncedRevision && !isDirty {
                syncFromRule()
            }
        }
    }

    private func syncFromRule() {
        targetURL = rule.targetURL
        isActive = rule.isActive
        priority = rule.priority
        errorMessage = nil
        lastSyncedRevision = currentRevision
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        let target = PageRuleTarget(
            target: "url",
            constraint: PageRuleConstraint(
                type: "matches",
                value: targetURL.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        )
        let body = PageRuleCreateBody(
            targets: [target],
            actions: rule.actions,
            status: isActive ? "active" : "disabled",
            priority: priority
        )

        do {
            try await repository.updateRule(ruleId: rule.id, body: body)
            await viewModel.refresh()
            lastSyncedRevision = MacInspectorRevision.pageRuleKey(rule)
            coordinator.showToast(String(localized: "mac.pagerules.updated", defaultValue: "Page Rule 已更新"))
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
