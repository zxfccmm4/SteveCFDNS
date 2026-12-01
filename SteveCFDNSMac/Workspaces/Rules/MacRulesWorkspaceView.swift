import SwiftUI

extension RulesetRule {
    nonisolated var macSortEnabledRank: Int { enabled ? 1 : 0 }
    nonisolated var macSortDescription: String { description ?? "" }
    nonisolated var macSortLastUpdated: Date { lastUpdated ?? .distantPast }
}

extension PageRule {
    nonisolated var macSortActiveRank: Int { isActive ? 1 : 0 }
}

struct MacRulesWorkspaceView: View {
    @Environment(\.openWindow) private var openWindow

    let zone: Zone
    let session: MacZoneSessionStore
    @Bindable var coordinator: MacWindowCoordinator

    @State private var phaseSortOrder: [KeyPathComparator<RulesetRule>] = [
        KeyPathComparator(\RulesetRule.macSortEnabledRank, order: .reverse),
    ]
    @State private var pageRuleSortOrder: [KeyPathComparator<PageRule>] = [
        KeyPathComparator(\PageRule.priority, order: .forward),
    ]

    /// Memoized sorted/filtered rule lists for O(1) table row selection.
    @State private var cachedPhaseRules: [RulesetRule] = []
    @State private var cachedPageRules: [PageRule] = []
    @State private var togglingRuleIDs: Set<String> = []

    private var overviewVM: RulesOverviewViewModel {
        session.rulesOverviewViewModel
    }

    private var phaseVM: PhaseRulesListViewModel {
        session.phaseRulesViewModel(for: coordinator.selectedRulesPhase)
    }

    private var pageRuleVM: PageRuleListViewModel {
        session.pageRuleViewModel
    }

    private var selectedCategory: RulesetPhaseCategory {
        coordinator.selectedRulesPhase.category
    }

    private var selectedCategoryBinding: Binding<RulesetPhaseCategory> {
        Binding(
            get: { coordinator.selectedRulesPhase.category },
            set: { newCategory in
                guard newCategory != coordinator.selectedRulesPhase.category else { return }
                let phases = newCategory.phases
                // Prefer a phase in this category that already has rules; otherwise pick the first phase.
                let preferred = phases.first { overviewVM.ruleCount(for: $0) > 0 } ?? phases.first
                if let preferred {
                    coordinator.selectedRulesPhase = preferred
                }
            }
        )
    }

    /// Full content fingerprint so edits, toggles, and reorders refresh the table immediately.
    private var phaseRulesFingerprint: String {
        phaseVM.rules.map { rule in
            "\(rule.id)|\(rule.enabled)|\(rule.action)|\(rule.description ?? "")|\(rule.expression)|\(rule.lastUpdated?.timeIntervalSince1970 ?? 0)"
        }
        .joined(separator: ";")
    }

    private var pageRulesFingerprint: String {
        pageRuleVM.rules.map { rule in
            "\(rule.id)|\(rule.status)|\(rule.priority)|\(rule.targetURL)|\(rule.actionSummary)|\(rule.modifiedOn.timeIntervalSince1970)"
        }
        .joined(separator: ";")
    }

    var body: some View {
        VStack(spacing: 0) {
            rulesControlBar
            if coordinator.rulesSurface == .rulesets {
                Divider().opacity(0.45)
                phaseSubBar
            }
            Divider().opacity(0.6)

            Group {
                switch coordinator.rulesSurface {
                case .rulesets:
                    phaseRulesContent
                case .pageRules:
                    pageRulesContent
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .overlay(alignment: .bottom) {
            errorOverlay
        }
        .task(id: zone.id) {
            await overviewVM.load()
        }
        .task(id: "\(zone.id)-\(coordinator.rulesSurface.rawValue)-\(coordinator.selectedRulesPhase.rawValue)") {
            if coordinator.rulesSurface == .rulesets {
                let targetPhase = coordinator.selectedRulesPhase
                await phaseVM.load()
                if !phaseVM.isPhaseUnavailable && phaseVM.error == nil {
                    overviewVM.updateRuleCount(for: targetPhase, count: phaseVM.rules.count)
                }
                recomputePhaseRules()
            } else {
                await pageRuleVM.loadRules()
                recomputePageRules()
            }
        }
        .onAppear {
            recomputePhaseRules()
            recomputePageRules()
        }
        .onChange(of: phaseRulesFingerprint) { _, _ in
            recomputePhaseRules()
            if !phaseVM.isPhaseUnavailable && phaseVM.error == nil {
                overviewVM.updateRuleCount(for: coordinator.selectedRulesPhase, count: phaseVM.rules.count)
            }
        }
        .onChange(of: pageRulesFingerprint) { _, _ in
            recomputePageRules()
        }
        .onChange(of: coordinator.rulesSearchText) { _, _ in
            recomputePhaseRules()
            recomputePageRules()
        }
        .onChange(of: phaseSortOrder) { _, _ in recomputePhaseRules() }
        .onChange(of: pageRuleSortOrder) { _, _ in recomputePageRules() }
    }

    private func recomputePhaseRules() {
        let query = coordinator.rulesSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = phaseVM.rules.filter { rule in
            guard !query.isEmpty else { return true }
            return (rule.description?.localizedCaseInsensitiveContains(query) ?? false)
                || rule.expression.localizedCaseInsensitiveContains(query)
                || rule.action.localizedCaseInsensitiveContains(query)
                || RulesetActionPresentation.title(for: rule.action).localizedCaseInsensitiveContains(query)
        }
        cachedPhaseRules = filtered.sorted(using: phaseSortOrder)
    }

    private func recomputePageRules() {
        let query = coordinator.rulesSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = pageRuleVM.rules.filter { rule in
            guard !query.isEmpty else { return true }
            return rule.targetURL.localizedCaseInsensitiveContains(query)
                || rule.actionSummary.localizedCaseInsensitiveContains(query)
                || rule.status.localizedCaseInsensitiveContains(query)
        }
        cachedPageRules = filtered.sorted(using: pageRuleSortOrder)
    }

    // MARK: - Top Control Bar (Surface Switcher + Mail-Inspired Category Picker)

    private var rulesControlBar: some View {
        HStack(spacing: 12) {
            MacPillSelector(
                items: MacRulesSurface.allCases,
                selection: $coordinator.rulesSurface,
                title: \.title,
                systemImage: { $0 == .rulesets ? "checklist" : "doc.text.magnifyingglass" },
                tint: { $0 == .rulesets ? .purple : .blue },
                badgeCount: { surface in
                    switch surface {
                    case .rulesets:
                        let count = overviewVM.totalRuleCount
                        return count > 0 ? count : nil
                    case .pageRules:
                        let count = pageRuleVM.rules.count
                        return count > 0 ? count : nil
                    }
                },
                controlSize: .small
            )

            if coordinator.rulesSurface == .rulesets {
                ScrollView(.horizontal, showsIndicators: false) {
                    MacMailCategoryPicker(
                        items: RulesetPhaseCategory.allCases,
                        selection: selectedCategoryBinding,
                        title: \.displayTitle,
                        systemImage: \.iconName,
                        tint: MacStatusPalette.ruleCategoryTint,
                        badgeCount: { category in
                            let count = overviewVM.ruleCount(for: category)
                            return count > 0 ? count : nil
                        },
                        collapsesUnselected: true,
                        controlSize: .small
                    )
                    .padding(.vertical, 2)
                }

                allPhasesMenu
            } else {
                Text(L10n.rulesLegacyPageRulesHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 8)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    // MARK: - Category Phases Sub-bar (Direct 1-Click Access to All 11 Phases)

    private var phaseSubBar: some View {
        let categoryTint = MacStatusPalette.ruleCategoryTint(selectedCategory)
        let phases = selectedCategory.phases

        return HStack(spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(phases) { phase in
                        let liveCount: Int = {
                            if phase == coordinator.selectedRulesPhase && !phaseVM.isLoading && !phaseVM.isPhaseUnavailable {
                                return phaseVM.rules.count
                            }
                            return overviewVM.ruleCount(for: phase)
                        }()

                        MacFilterPillButton(
                            title: phase.displayTitle,
                            systemImage: phase.iconName,
                            count: liveCount > 0 ? liveCount : nil,
                            isSelected: coordinator.selectedRulesPhase == phase,
                            tint: categoryTint
                        ) {
                            coordinator.selectedRulesPhase = phase
                        }
                    }
                }
                .padding(.vertical, 2)
            }

            Divider()
                .frame(height: 14)

            HStack(spacing: 6) {
                Text(L10n.rulesetsExecutionOrderNumber(coordinator.selectedRulesPhase.executionOrder + 1))
                    .font(.caption2.monospacedDigit().weight(.semibold))
                    .foregroundStyle(categoryTint)
                    .padding(.horizontal, 6.5)
                    .padding(.vertical, 2)
                    .background(categoryTint.opacity(0.12), in: Capsule())

                Text(coordinator.selectedRulesPhase.displaySubtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }

            Spacer(minLength: 4)

            if phaseVM.isLoading {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background(Color.primary.opacity(0.018))
    }

    private var allPhasesMenu: some View {
        Menu {
            ForEach(RulesetPhaseCategory.allCases) { category in
                Section(category.displayTitle) {
                    let summaries = overviewVM.phaseSummaries[category]
                        ?? category.phases.map { RulesOverviewViewModel.PhaseSummary(phase: $0, ruleCount: 0) }
                    ForEach(summaries) { summary in
                        Button {
                            withAnimation(.spring(duration: 0.34, bounce: 0.2)) {
                                coordinator.selectedRulesPhase = summary.phase
                            }
                        } label: {
                            HStack {
                                Label(
                                    summary.ruleCount > 0
                                        ? "\(summary.phase.displayTitle) (\(summary.ruleCount))"
                                        : summary.phase.displayTitle,
                                    systemImage: summary.phase.iconName
                                )
                                if summary.phase == coordinator.selectedRulesPhase {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "square.stack.3d.up")
                    .font(.caption)
                Text(String(localized: "mac.rules.allPhases", defaultValue: "全部阶段"))
                    .font(.caption.weight(.medium))
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.semibold))
            }
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 4.5)
            .background(Color.primary.opacity(0.055), in: Capsule())
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }

    // MARK: - Rulesets Table

    @ViewBuilder
    private var phaseRulesContent: some View {
        if phaseVM.isLoading && phaseVM.rules.isEmpty {
            VStack(spacing: 12) {
                ProgressView()
                Text(L10n.loading)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        } else if phaseVM.isPhaseUnavailable {
            ContentUnavailableView {
                Label(L10n.rulesetsPhaseUnavailable, systemImage: "lock.shield")
            } description: {
                Text(phaseVM.phaseUnavailableMessage ?? L10n.rulesetsPhaseUnavailableHint)
            } actions: {
                HStack(spacing: 10) {
                    Button(L10n.retry) {
                        Task {
                            await phaseVM.refresh()
                            if !phaseVM.isPhaseUnavailable && phaseVM.error == nil {
                                overviewVM.updateRuleCount(for: coordinator.selectedRulesPhase, count: phaseVM.rules.count)
                            }
                            recomputePhaseRules()
                        }
                    }
                    .buttonStyle(.glassProminent)

                    Button(L10n.permissionCheckPageTitle) {
                        openWindow(id: MacSceneID.diagnostics)
                    }
                    .buttonStyle(.glass)
                }
            }
        } else if cachedPhaseRules.isEmpty {
            ContentUnavailableView {
                Label(
                    phaseVM.rules.isEmpty ? coordinator.selectedRulesPhase.displayTitle : L10n.zoneNoMatch,
                    systemImage: coordinator.selectedRulesPhase.iconName
                )
            } description: {
                Text(
                    phaseVM.rules.isEmpty
                        ? "\(coordinator.selectedRulesPhase.displaySubtitle)\n\(L10n.rulesetsRulesEmptyHint)"
                        : L10n.zoneEmptyHintSearch
                )
            } actions: {
                if phaseVM.rules.isEmpty {
                    Button {
                        coordinator.activeSheet = .phaseRuleEditor(
                            zone: zone,
                            phase: coordinator.selectedRulesPhase,
                            rule: nil
                        )
                    } label: {
                        Label(L10n.rulesetsRuleCreateTitle, systemImage: "plus")
                    }
                    .buttonStyle(.glassProminent)
                } else {
                    Button(String(localized: "mac.dns.clearFilters", defaultValue: "清除筛选条件")) {
                        coordinator.rulesSearchText = ""
                    }
                    .buttonStyle(.glass)
                }
            }
        } else {
            Table(
                cachedPhaseRules,
                selection: $coordinator.selectedPhaseRuleIDs,
                sortOrder: $phaseSortOrder
            ) {
                TableColumn(
                    String(localized: "mac.rules.col.status", defaultValue: "状态"),
                    value: \.macSortEnabledRank
                ) { rule in
                    Toggle(
                        rule.enabled ? L10n.rulesetsEnabled : L10n.rulesetsDisabled,
                        isOn: Binding(
                            get: { rule.enabled },
                            set: { _ in
                                togglePhaseRule(rule)
                            }
                        )
                    )
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .disabled(togglingRuleIDs.contains(rule.id))
                }
                .width(min: 52, ideal: 60, max: 72)

                TableColumn(
                    String(localized: "mac.rules.col.description", defaultValue: "描述"),
                    value: \.macSortDescription
                ) { rule in
                    Text(
                        (rule.description?.isEmpty == false)
                            ? (rule.description ?? "")
                            : String(localized: "mac.rules.untitled", defaultValue: "未命名规则")
                    )
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                }
                .width(min: 140, ideal: 210)

                TableColumn(
                    String(localized: "mac.rules.col.action", defaultValue: "动作"),
                    value: \.action
                ) { rule in
                    MacStatusBadge(
                        text: RulesetActionPresentation.title(for: rule.action),
                        tone: MacStatusPalette.ruleAction(rule.action)
                    )
                }
                .width(min: 96, ideal: 120, max: 160)

                TableColumn(L10n.rulesetsExpression, value: \.expression) { rule in
                    Text(rule.expression)
                        .font(.callout.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .width(min: 200, ideal: 320)

                TableColumn(L10n.zoneUpdatedAt, value: \.macSortLastUpdated) { rule in
                    if let updated = rule.lastUpdated {
                        Text(updated.formatted(date: .numeric, time: .shortened))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    } else {
                        Text("—")
                            .foregroundStyle(.tertiary)
                    }
                }
                .width(min: 118, ideal: 138)
            }
            .tableStyle(.inset)
            .alternatingRowBackgrounds(.enabled)
            .scrollEdgeEffectStyle(.hard, for: .top)
            .contextMenu(forSelectionType: RulesetRule.ID.self) { selection in
                if let id = selection.first,
                   let rule = phaseVM.rules.first(where: { $0.id == id }) {
                    Button {
                        coordinator.activeSheet = .phaseRuleEditor(
                            zone: zone,
                            phase: coordinator.selectedRulesPhase,
                            rule: rule
                        )
                    } label: {
                        Label(L10n.edit, systemImage: "pencil")
                    }

                    Button {
                        togglePhaseRule(rule)
                    } label: {
                        Label(
                            rule.enabled ? L10n.rulesetsDisabled : L10n.rulesetsEnabled,
                            systemImage: rule.enabled ? "pause.circle" : "play.circle"
                        )
                    }

                    Button {
                        MacClipboard.copy(rule.expression)
                        coordinator.showToast("\(L10n.copied): \(L10n.rulesetsExpression)")
                    } label: {
                        Label(
                            String(localized: "mac.rules.copyExpression", defaultValue: "复制表达式"),
                            systemImage: "doc.on.doc"
                        )
                    }

                    Divider()

                    Button(role: .destructive) {
                        coordinator.pendingDeletePhaseRule = (zone, coordinator.selectedRulesPhase, rule)
                    } label: {
                        Label(L10n.delete, systemImage: "trash")
                    }
                } else {
                    Button {
                        coordinator.activeSheet = .phaseRuleEditor(
                            zone: zone,
                            phase: coordinator.selectedRulesPhase,
                            rule: nil
                        )
                    } label: {
                        Label(L10n.rulesetsRuleCreateTitle, systemImage: "plus")
                    }
                }
            } primaryAction: { selection in
                if let id = selection.first,
                   let rule = phaseVM.rules.first(where: { $0.id == id }) {
                    coordinator.activeSheet = .phaseRuleEditor(
                        zone: zone,
                        phase: coordinator.selectedRulesPhase,
                        rule: rule
                    )
                }
            }
        }
    }

    // MARK: - Page Rules Table

    @ViewBuilder
    private var pageRulesContent: some View {
        if pageRuleVM.isLoading && pageRuleVM.rules.isEmpty {
            VStack(spacing: 12) {
                ProgressView()
                Text(L10n.loading)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        } else if pageRuleVM.isPermissionDenied {
            ContentUnavailableView {
                Label(
                    String(localized: "mac.pagerules.permissionDenied", defaultValue: "缺少 Page Rules 权限"),
                    systemImage: "lock.shield"
                )
            } description: {
                Text(L10n.sslPermissionDeniedHint)
            } actions: {
                HStack(spacing: 10) {
                    Button(L10n.retry) {
                        Task {
                            await pageRuleVM.refresh()
                            recomputePageRules()
                        }
                    }
                    .buttonStyle(.glassProminent)

                    Button(L10n.permissionCheckPageTitle) {
                        openWindow(id: MacSceneID.diagnostics)
                    }
                    .buttonStyle(.glass)
                }
            }
        } else if cachedPageRules.isEmpty {
            ContentUnavailableView {
                Label(
                    pageRuleVM.rules.isEmpty ? L10n.pageRulesEmpty : L10n.zoneNoMatch,
                    systemImage: "doc.text.magnifyingglass"
                )
            } description: {
                Text(pageRuleVM.rules.isEmpty ? L10n.pageRulesEmptyHint : L10n.zoneEmptyHintSearch)
            } actions: {
                if pageRuleVM.rules.isEmpty {
                    Button {
                        coordinator.activeSheet = .pageRuleEditor(zone: zone, rule: nil)
                    } label: {
                        Label(String(localized: "mac.pagerules.new", defaultValue: "新建 Page Rule"), systemImage: "plus")
                    }
                    .buttonStyle(.glassProminent)
                } else {
                    Button(String(localized: "mac.dns.clearFilters", defaultValue: "清除筛选条件")) {
                        coordinator.rulesSearchText = ""
                    }
                    .buttonStyle(.glass)
                }
            }
        } else {
            Table(
                cachedPageRules,
                selection: $coordinator.selectedPageRuleID,
                sortOrder: $pageRuleSortOrder
            ) {
                TableColumn(
                    String(localized: "mac.pagerules.col.priority", defaultValue: "优先级"),
                    value: \.priority
                ) { rule in
                    Text("#\(rule.priority)")
                        .font(.callout.monospacedDigit().weight(.semibold))
                }
                .width(min: 62, ideal: 76, max: 96)

                TableColumn(
                    String(localized: "mac.rules.col.status", defaultValue: "状态"),
                    value: \.macSortActiveRank
                ) { rule in
                    Toggle(
                        rule.isActive ? L10n.pageRulesEnabled : L10n.pageRulesDisabled,
                        isOn: Binding(
                            get: { rule.isActive },
                            set: { _ in
                                togglePageRule(rule)
                            }
                        )
                    )
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .disabled(togglingRuleIDs.contains(rule.id))
                }
                .width(min: 52, ideal: 60, max: 72)

                TableColumn(L10n.pageRulesTargetURL, value: \.targetURL) { rule in
                    Text(rule.targetURL)
                        .font(.callout.monospaced())
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .width(min: 200, ideal: 300)

                TableColumn(
                    String(localized: "mac.pagerules.col.actions", defaultValue: "动作摘要"),
                    value: \.actionSummary
                ) { rule in
                    Text(rule.actionSummary)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .width(min: 160, ideal: 240)

                TableColumn(L10n.zoneUpdatedAt, value: \.modifiedOn) { rule in
                    Text(rule.modifiedOn.formatted(date: .numeric, time: .shortened))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .width(min: 118, ideal: 138)
            }
            .tableStyle(.inset)
            .alternatingRowBackgrounds(.enabled)
            .scrollEdgeEffectStyle(.hard, for: .top)
            .contextMenu(forSelectionType: PageRule.ID.self) { selection in
                if let id = selection.first,
                   let rule = pageRuleVM.rules.first(where: { $0.id == id }) {
                    Button {
                        coordinator.activeSheet = .pageRuleEditor(zone: zone, rule: rule)
                    } label: {
                        Label(L10n.edit, systemImage: "pencil")
                    }

                    Button {
                        togglePageRule(rule)
                    } label: {
                        Label(
                            rule.isActive ? L10n.pageRulesDisabled : L10n.pageRulesEnabled,
                            systemImage: rule.isActive ? "pause.circle" : "play.circle"
                        )
                    }

                    Button {
                        MacClipboard.copy(rule.targetURL)
                        coordinator.showToast("\(L10n.copied): \(rule.targetURL)")
                    } label: {
                        Label(String(localized: "mac.pagerules.copyURL", defaultValue: "复制匹配 URL"), systemImage: "doc.on.doc")
                    }

                    Divider()

                    Button(role: .destructive) {
                        coordinator.pendingDeletePageRule = (zone, rule)
                    } label: {
                        Label(L10n.delete, systemImage: "trash")
                    }
                } else {
                    Button {
                        coordinator.activeSheet = .pageRuleEditor(zone: zone, rule: nil)
                    } label: {
                        Label(String(localized: "mac.pagerules.new", defaultValue: "新建 Page Rule"), systemImage: "plus")
                    }
                }
            } primaryAction: { selection in
                if let id = selection.first,
                   let rule = pageRuleVM.rules.first(where: { $0.id == id }) {
                    coordinator.activeSheet = .pageRuleEditor(zone: zone, rule: rule)
                }
            }
        }
    }

    // MARK: - Inline Rule Toggling

    private func togglePhaseRule(_ rule: RulesetRule) {
        guard !togglingRuleIDs.contains(rule.id) else { return }
        togglingRuleIDs.insert(rule.id)
        let vm = phaseVM
        Task {
            await vm.toggleRule(rule)
            togglingRuleIDs.remove(rule.id)
            recomputePhaseRules()
            if !vm.showActionError {
                coordinator.showToast(rule.enabled ? L10n.rulesetsDisabled : L10n.rulesetsEnabled)
            }
        }
    }

    private func togglePageRule(_ rule: PageRule) {
        guard !togglingRuleIDs.contains(rule.id) else { return }
        togglingRuleIDs.insert(rule.id)
        let vm = pageRuleVM
        Task {
            await vm.toggleRule(rule)
            togglingRuleIDs.remove(rule.id)
            recomputePageRules()
            if !vm.showDeleteError {
                coordinator.showToast(rule.isActive ? L10n.pageRulesDisabled : L10n.pageRulesEnabled)
            }
        }
    }

    // MARK: - Error Banner Overlay

    @ViewBuilder
    private var errorOverlay: some View {
        let message: String? = {
            if coordinator.rulesSurface == .rulesets {
                if phaseVM.showActionError, let msg = phaseVM.actionErrorMessage { return msg }
                if phaseVM.showError, let err = phaseVM.error { return err.localizedDescription }
            } else {
                if pageRuleVM.showDeleteError, let msg = pageRuleVM.deleteError { return msg }
                if pageRuleVM.showError, let err = pageRuleVM.error { return err.localizedDescription }
            }
            return nil
        }()

        if let message {
            MacGlassErrorBanner(
                message: message,
                retryTitle: L10n.retry,
                onRetry: {
                    Task {
                        if coordinator.rulesSurface == .rulesets {
                            await phaseVM.refresh()
                            recomputePhaseRules()
                        } else {
                            await pageRuleVM.refresh()
                            recomputePageRules()
                        }
                    }
                },
                onDismiss: {
                    phaseVM.clearLoadError()
                    phaseVM.clearActionError()
                    pageRuleVM.clearLoadError()
                    pageRuleVM.clearActionError()
                }
            )
            .padding(.bottom, coordinator.toast == nil ? 16 : 62)
        }
    }
}
