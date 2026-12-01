import SwiftUI

/// Native macOS drag-and-drop reorder sheet for phase rules (replaces legacy `PhaseRulesListView` reorder sheet).
struct MacPhaseRuleReorderSheet: View {
    @Environment(\.dismiss) private var dismiss

    let phase: RulesetPhase
    @Bindable var viewModel: PhaseRulesListViewModel
    let onSaved: () -> Void

    @State private var isSaving = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "mac.rules.reorderTitle", defaultValue: "调整规则执行顺序"))
                        .font(.headline)
                    Text(phase.displayTitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(String(localized: "mac.rules.reorderHint", defaultValue: "拖拽行即可调整优先级"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            Divider()

            List {
                ForEach(Array(viewModel.orderedRules.enumerated()), id: \.element.id) { index, rule in
                    HStack(spacing: 12) {
                        Image(systemName: "line.3.horizontal")
                            .foregroundStyle(.tertiary)

                        Text("#\(index + 1)")
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 28, alignment: .trailing)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(
                                (rule.description?.isEmpty == false)
                                    ? (rule.description ?? "")
                                    : String(localized: "mac.rules.untitled", defaultValue: "未命名规则")
                            )
                            .font(.body.weight(.medium))
                            .lineLimit(1)

                            Text(rule.expression)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }

                        Spacer()

                        MacStatusBadge(
                            text: RulesetActionPresentation.title(for: rule.action),
                            tone: MacStatusPalette.ruleAction(rule.action)
                        )
                    }
                    .padding(.vertical, 4)
                }
                .onMove { source, destination in
                    viewModel.moveRules(from: source, to: destination)
                }
            }
            .listStyle(.inset)

            Divider()

            HStack {
                Spacer()
                Button(L10n.cancel, role: .cancel) {
                    viewModel.cancelReorder()
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button {
                    Task {
                        isSaving = true
                        await viewModel.saveOrder()
                        isSaving = false
                        if !viewModel.showActionError {
                            onSaved()
                            dismiss()
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        if isSaving {
                            ProgressView().controlSize(.small)
                        }
                        Text(L10n.save)
                    }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(!viewModel.hasUnsavedOrder || isSaving)
            }
            .padding(16)
        }
        .frame(width: 560, height: 460)
        .onAppear {
            viewModel.beginReorder()
        }
    }
}
