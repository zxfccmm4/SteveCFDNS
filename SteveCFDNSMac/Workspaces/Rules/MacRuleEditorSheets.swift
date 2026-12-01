import SwiftUI

/// Native macOS sheet wrapper around shared 11-phase `RuleEditView` (preserves 100% of rule builders).
/// Manages async saving state and surfaces Cloudflare validation/permission errors directly inside the sheet.
struct MacPhaseRuleEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let zone: Zone
    let phase: RulesetPhase
    let initialRule: RulesetRule?
    let apiClient: CloudflareAPIClient
    let viewModel: PhaseRulesListViewModel
    let overviewViewModel: RulesOverviewViewModel
    let onSaved: () -> Void

    @State private var isSaving = false
    @State private var saveErrorMessage: String?

    var body: some View {
        NavigationStack {
            RuleEditView(
                title: initialRule == nil ? L10n.rulesetsRuleCreateTitle : L10n.rulesetsRuleEditTitle,
                phase: phase.rawValue,
                initialRule: initialRule,
                apiClient: apiClient,
                zoneId: zone.id,
                autoDismissOnUpdate: false,
                onCreate: initialRule == nil ? { body in
                    guard !isSaving else { return }
                    Task { await submitCreate(body) }
                } : nil,
                onUpdate: initialRule != nil ? { body in
                    guard !isSaving, let ruleId = initialRule?.id else { return }
                    Task { await submitUpdate(ruleId: ruleId, body: body) }
                } : nil,
                onCancel: {
                    if !isSaving {
                        dismiss()
                    }
                }
            )
            .disabled(isSaving)
        }
        .overlay {
            if isSaving {
                ZStack {
                    Color.black.opacity(0.12)
                    HStack(spacing: 10) {
                        ProgressView()
                            .controlSize(.small)
                        Text(String(localized: "mac.rules.saving", defaultValue: "正在保存规则…"))
                            .font(.callout.weight(.medium))
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .glassEffect(.regular, in: Capsule())
                }
                .transition(.opacity)
            }
        }
        .overlay(alignment: .bottom) {
            if let saveErrorMessage {
                MacGlassErrorBanner(
                    message: saveErrorMessage,
                    retryTitle: nil,
                    onRetry: nil,
                    onDismiss: {
                        self.saveErrorMessage = nil
                        viewModel.clearActionError()
                    }
                )
                .padding(.bottom, 16)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: isSaving)
        .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: saveErrorMessage != nil)
        .frame(minWidth: 640, idealWidth: 700, minHeight: 580, idealHeight: 680)
    }

    @MainActor
    private func submitCreate(_ body: RulesetRuleCreateBody) async {
        isSaving = true
        saveErrorMessage = nil
        await viewModel.createRule(body)
        isSaving = false

        if viewModel.showActionError {
            saveErrorMessage = viewModel.actionErrorMessage ?? L10n.loadFailed
            return
        }

        overviewViewModel.updateRuleCount(for: phase, count: viewModel.rules.count)
        onSaved()
        dismiss()
    }

    @MainActor
    private func submitUpdate(ruleId: String, body: RulesetRuleUpdateBody) async {
        isSaving = true
        saveErrorMessage = nil
        await viewModel.updateRule(ruleId: ruleId, body: body)
        isSaving = false

        if viewModel.showActionError {
            saveErrorMessage = viewModel.actionErrorMessage ?? L10n.loadFailed
            return
        }

        overviewViewModel.updateRuleCount(for: phase, count: viewModel.rules.count)
        onSaved()
        dismiss()
    }
}

/// Native macOS sheet wrapper around shared `PageRuleEditView`.
struct MacPageRuleEditorSheet: View {
    let repository: PageRuleRepository
    let rule: PageRule?
    let onSaved: () -> Void

    var body: some View {
        NavigationStack {
            PageRuleEditView(repository: repository, rule: rule, onDone: onSaved)
        }
        .frame(minWidth: 500, idealWidth: 540, minHeight: 440, idealHeight: 500)
    }
}
