import SwiftUI

struct RuleEditView: View {

    let title: String
    let initialRule: RulesetRule?
    let onCreate: ((RulesetRuleCreateBody) -> Void)?
    let onUpdate: ((RulesetRuleUpdateBody) -> Void)?
    let onCancel: () -> Void

    @State private var action = "block"
    @State private var expression = ""
    @State private var description = ""
    @State private var enabled = true

    private let actionOptions = [
        "block",
        "challenge",
        "js_challenge",
        "managed_challenge",
        "log",
        "skip",
    ]

    var body: some View {
        Form {
            Section(L10n.rulesetsRuleSection) {
                Picker(L10n.rulesetsAction, selection: $action) {
                    ForEach(actionOptions, id: \.self) { option in
                        Text(option).tag(option)
                    }
                }

                Toggle(L10n.rulesetsEnabled, isOn: $enabled)
            }

            Section(L10n.rulesetsExpression) {
                TextField(L10n.rulesetsExpressionPlaceholder, text: $expression, axis: .vertical)
                    .lineLimit(3...8)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
            }

            Section(L10n.rulesetsDescription) {
                TextField(L10n.rulesetsDescriptionPlaceholder, text: $description, axis: .vertical)
                    .lineLimit(2...5)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L10n.cancel) { onCancel() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(L10n.save) {
                    save()
                }
                .disabled(expression.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .onAppear {
            if let initialRule {
                action = initialRule.action
                expression = initialRule.expression
                description = initialRule.description ?? ""
                enabled = initialRule.enabled
            }
        }
    }

    private func save() {
        let normalizedDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDescription = normalizedDescription.isEmpty ? nil : normalizedDescription

        if initialRule == nil {
            let body = RulesetRuleCreateBody(
                action: action,
                expression: expression.trimmingCharacters(in: .whitespacesAndNewlines),
                description: cleanDescription,
                enabled: enabled,
                actionParameters: nil
            )
            onCreate?(body)
        } else {
            let body = RulesetRuleUpdateBody(
                action: action,
                expression: expression.trimmingCharacters(in: .whitespacesAndNewlines),
                description: cleanDescription,
                enabled: enabled,
                actionParameters: nil
            )
            onUpdate?(body)
            onCancel()
        }
    }
}
