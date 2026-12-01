import SwiftUI

struct PageRuleEditView: View {

    private let repository: PageRuleRepository
    private let initialRule: PageRule?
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
    @State private var successFeedback = 0
    @State private var errorFeedback = 0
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

    init(repository: PageRuleRepository, rule: PageRule? = nil, onDone: @escaping () -> Void) {
        self.repository = repository
        self.initialRule = rule
        self.onDone = onDone
    }

    var body: some View {
        Form {
            Section {
                TextField(L10n.pageRulesMatchURL, text: $urlPattern)
                    .font(.body)
                    .monospaced()
                    .autocorrectionDisabled()
                    #if os(iOS) || os(visionOS)
                    .platformTextInputAutocapitalizationNever()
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
                        .font(.body)
                        .monospaced()
                        .autocorrectionDisabled()
                        #if os(iOS) || os(visionOS)
                        .platformTextInputAutocapitalizationNever()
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
                } else if selectedAction == "browser_cache_ttl" {
                    Picker(L10n.actionBrowserTTL, selection: $actionValue) {
                        Text("30m").tag("1800")
                        Text("1h").tag("3600")
                        Text("2h").tag("7200")
                        Text("4h").tag("14400")
                        Text("1d").tag("86400")
                        Text("7d").tag("604800")
                        Text("30d").tag("2592000")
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
        #if os(macOS)
        .formStyle(.grouped)
        #endif
        .navigationTitle(
            initialRule == nil
                ? L10n.pageRulesAddTitle
                : String(localized: "pagerules.edit.title", defaultValue: "编辑 Page Rule")
        )
        .platformNavigationTitleDisplayModeInline()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L10n.cancel) { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    Task { await save() }
                } label: {
                    if isSaving {
                        ProgressView()
                    } else {
                        Text(L10n.save)
                    }
                }
                .disabled(urlPattern.trimmingCharacters(in: .whitespaces).isEmpty || isSaving)
                .adaptiveProminentButtonStyle()
            }
        }
        .task {
            populateFromInitialRuleIfNeeded()
        }
        .onChange(of: selectedAction) { _, newAction in
            ensureValidActionValue(for: newAction)
        }
        .alert(L10n.error, isPresented: $showError) {
            Button(L10n.ok) {}
        } message: {
            Text(errorMessage ?? "")
        }
        .sensoryFeedback(.success, trigger: successFeedback)
        .sensoryFeedback(.error, trigger: errorFeedback)
    }

    private func save() async {
        isSaving = true
        showError = false
        errorMessage = nil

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
        } else if selectedAction == "browser_cache_ttl" {
            let ttl = Int(actionValue.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 14400
            action = PageRuleAction(id: selectedAction, value: .int(ttl))
        } else {
            ensureValidActionValue(for: selectedAction)
            action = PageRuleAction(id: selectedAction, value: .string(actionValue))
        }

        let body = PageRuleCreateBody(
            targets: [target],
            actions: [action],
            status: status,
            priority: priority
        )

        do {
            if let initialRule {
                try await repository.updateRule(ruleId: initialRule.id, body: body)
            } else {
                try await repository.createRule(body)
            }
            successFeedback += 1
            dismiss()
            onDone()
        } catch {
            guard !error.isCancellation else {
                isSaving = false
                return
            }
            errorMessage = error.localizedDescription
            showError = true
            errorFeedback += 1
        }

        isSaving = false
    }

    private func populateFromInitialRuleIfNeeded() {
        guard let initialRule else { return }
        guard urlPattern.isEmpty, actionValue.isEmpty else { return }

        urlPattern = initialRule.targetURL
        status = initialRule.status
        priority = initialRule.priority

        if let action = initialRule.actions.first {
            selectedAction = action.id
            switch action.value {
            case .string(let string):
                actionValue = string
            case .int(let number):
                actionValue = "\(number)"
            case .bool(let bool):
                actionValue = bool ? "true" : "false"
            case .forwarding(let forwarding):
                actionValue = forwarding.url
                forwardStatusCode = forwarding.statusCode
            case .dictionary(let dictionary):
                actionValue = dictionary.values.joined(separator: ", ")
            case .none:
                actionValue = ""
            }
        }
    }

    private func ensureValidActionValue(for actionId: String) {
        switch actionId {
        case "cache_level":
            let valid = ["bypass", "basic", "simplified", "aggressive", "cache_everything"]
            if !valid.contains(actionValue) { actionValue = "basic" }
        case "ssl":
            let valid = ["off", "flexible", "full", "strict"]
            if !valid.contains(actionValue) { actionValue = "full" }
        case "security_level":
            let valid = ["essentially_off", "low", "medium", "high", "under_attack"]
            if !valid.contains(actionValue) { actionValue = "medium" }
        case "browser_cache_ttl":
            let valid = ["1800", "3600", "7200", "14400", "86400", "604800", "2592000"]
            if !valid.contains(actionValue) { actionValue = "14400" }
        case "always_use_https":
            actionValue = ""
        default:
            break
        }
    }
}
#Preview("Page Rule Edit") {
    let previewAPIClient = CloudflareAPIClient()
    let previewRepository = PageRuleRepository(
        apiClient: previewAPIClient,
        zoneId: "preview-zone-id"
    )

    NavigationStack {
        PageRuleEditView(repository: previewRepository) {}
    }
}
