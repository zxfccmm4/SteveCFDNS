import SwiftUI

struct PageRuleEditView: View {

    private let repository: PageRuleRepository
    private let onDone: () -> Void

    @State private var urlPattern = ""
    @State private var selectedAction = "forwarding_url"
    @State private var actionValue = ""
    @State private var forwardStatusCode = 301
    @State private var status = "active"
    @State private var priority = 1
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showError = false
    @Environment(\.dismiss) private var dismiss

    private var availableActions: [(String, String)] {
        [
            ("forwarding_url", L10n.actionForwardURL),
            ("always_use_https", L10n.actionAlwaysHTTPS),
            ("cache_level", L10n.actionCacheLevel),
            ("ssl", L10n.actionSSLMode),
            ("browser_cache_ttl", L10n.actionBrowserTTL),
            ("security_level", L10n.actionSecurityLevel),
        ]
    }

    init(repository: PageRuleRepository, onDone: @escaping () -> Void) {
        self.repository = repository
        self.onDone = onDone
    }

    var body: some View {
        Form {
            Section {
                TextField(L10n.pageRulesMatchURL, text: $urlPattern)
                    .font(.system(.body, design: .monospaced))
                    .autocorrectionDisabled()
                    #if os(iOS) || os(visionOS)
                    .textInputAutocapitalization(.never)
                    #endif
            } header: {
                Text(L10n.pageRulesMatchURL)
            } footer: {
                Text(L10n.pageRulesWildcardHint)
            }

            Section(L10n.pageRulesActions) {
                Picker(L10n.pageRulesType, selection: $selectedAction) {
                    ForEach(availableActions, id: \.0) { action in
                        Text(action.1).tag(action.0)
                    }
                }

                if selectedAction == "forwarding_url" {
                    TextField(L10n.pageRulesTargetURL, text: $actionValue)
                        .font(.system(.body, design: .monospaced))
                        .autocorrectionDisabled()
                        #if os(iOS) || os(visionOS)
                        .textInputAutocapitalization(.never)
                        #endif

                    Picker(L10n.pageRulesStatusCode, selection: $forwardStatusCode) {
                        Text(L10n.pageRulesRedirect301).tag(301)
                        Text(L10n.pageRulesRedirect302).tag(302)
                    }
                } else if selectedAction == "cache_level" {
                    Picker(L10n.pageRulesCacheLevel, selection: $actionValue) {
                        Text(L10n.pageRulesCacheBypass).tag("bypass")
                        Text(L10n.pageRulesCacheBasic).tag("basic")
                        Text(L10n.pageRulesCacheSimplified).tag("simplified")
                        Text(L10n.pageRulesCacheAggressive).tag("aggressive")
                        Text(L10n.pageRulesCacheEverything).tag("cache_everything")
                    }
                } else if selectedAction == "ssl" {
                    Picker(L10n.pageRulesSSLMode, selection: $actionValue) {
                        Text(L10n.pageRulesModeOff).tag("off")
                        Text(L10n.pageRulesModeFlexible).tag("flexible")
                        Text(L10n.pageRulesModeFull).tag("full")
                        Text(L10n.pageRulesModeStrict).tag("strict")
                    }
                } else if selectedAction == "security_level" {
                    Picker(L10n.pageRulesSecurityLevel, selection: $actionValue) {
                        Text(L10n.pageRulesModeOff).tag("essentially_off")
                        Text(L10n.pageRulesSecurityLow).tag("low")
                        Text(L10n.pageRulesSecurityMedium).tag("medium")
                        Text(L10n.pageRulesSecurityHigh).tag("high")
                        Text(L10n.pageRulesSecurityUnderAttack).tag("under_attack")
                    }
                }
            }

            Section(L10n.pageRulesSettings) {
                Picker(L10n.pageRulesStatus, selection: $status) {
                    Text(L10n.pageRulesEnabled).tag("active")
                    Text(L10n.pageRulesDisabled).tag("disabled")
                }

                Stepper(L10n.pageRulesPriorityStepper(priority), value: $priority, in: 1...100)
            }
        }
        .navigationTitle(L10n.pageRulesAddTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L10n.cancel) { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    Task { await save() }
                } label: {
                    if isSaving { ProgressView() } else { Text(L10n.save) }
                }
                .disabled(urlPattern.trimmingCharacters(in: .whitespaces).isEmpty || isSaving)
            }
        }
        .alert(L10n.error, isPresented: $showError) {
            Button(L10n.ok) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func save() async {
        isSaving = true

        let target = PageRuleTarget(
            target: "url",
            constraint: PageRuleConstraint(type: "matches", value: urlPattern.trimmingCharacters(in: .whitespaces))
        )

        let action: PageRuleAction
        if selectedAction == "forwarding_url" {
            action = PageRuleAction(
                id: selectedAction,
                value: .forwarding(PageRuleActionValue.ForwardingValue(
                    url: actionValue.trimmingCharacters(in: .whitespaces),
                    statusCode: forwardStatusCode
                ))
            )
        } else if selectedAction == "always_use_https" {
            action = PageRuleAction(id: selectedAction, value: nil)
        } else {
            action = PageRuleAction(id: selectedAction, value: .string(actionValue))
        }

        let body = PageRuleCreateBody(
            targets: [target],
            actions: [action],
            status: status,
            priority: priority
        )

        do {
            try await repository.createRule(body)
            onDone()
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }

        isSaving = false
    }
}
