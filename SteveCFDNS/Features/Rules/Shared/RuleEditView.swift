import SwiftUI
import Network
#if canImport(AppKit)
import AppKit
#endif
#if canImport(UIKit)
import UIKit
#endif

struct RuleEditView: View {

    private static let regexCache = NSCache<NSString, NSRegularExpression>()
    private enum SubdomainUI {
        static var loadingText: String { L10n.rulesSubdomainLoading }
        static var emptyText: String { L10n.rulesSubdomainEmpty }
        static var pickerPlaceholder: String { L10n.rulesSubdomainPlaceholder }
        static var pickerPrompt: String { L10n.rulesSubdomainPrompt }
        static var accessibilityLabel: String { L10n.rulesSubdomainAccessibilityLabel }
        static var missingContextError: String { L10n.rulesSubdomainMissingContext }
        static let pickerIcon = "point.3.connected.trianglepath.dotted"
    }

    let title: String
    let phase: String?
    let initialRule: RulesetRule?
    let apiClient: CloudflareAPIClient?
    let zoneId: String?
    let onCreate: ((RulesetRuleCreateBody) -> Void)?
    let onUpdate: ((RulesetRuleUpdateBody) -> Void)?
    let onCancel: () -> Void
    let autoDismissOnUpdate: Bool

    @Environment(\.dismiss) private var dismiss

    @State private var action = "block"
    @State private var expression = ""
    @State private var expressionSelection = NSRange(location: 0, length: 0)
    @State private var description = ""
    @State private var enabled = true
    @State private var actionParametersJSON = ""

    @State private var originHost = ""
    @State private var originPort = ""
    @State private var hostHeader = ""
    @State private var sniValue = ""
    @State private var originTemplate: OriginRuleTemplate = .changePort
    @State private var useCustomExpression = false
    @State private var originMatchMode: OriginMatchMode = .custom
    @State private var conditionRows: [RuleConditionRow] = [.init()]
    @State private var dragTargetConditionRowID: UUID?
    @State private var regexTestInputs: [UUID: String] = [:]
    @State private var subdomainCandidates: [String] = []
    @State private var selectedSubdomain = ""
    @State private var isLoadingSubdomains = false
    @State private var subdomainLoadError: String?
    @State private var recentExpressionInsertions: [String] = []
    @FocusState private var focusedConditionValueRowID: UUID?
    @State private var showRegexTips = false
    @State private var showCountrySelector = false
    @State private var showClearConditionsConfirmation = false
    @State private var countrySelectionRowID: UUID?
    @State private var overrideHostHeader = false
    @State private var overrideSNI = false
    @State private var overrideDNSRecord = false
    @State private var overrideDestinationPort = false

    @State private var rewritePathValue = ""
    @State private var rewriteQueryValue = ""
    @State private var headerRewrites: [HeaderRewriteRow] = []

    @State private var redirectTargetURL = ""
    @State private var redirectStatusCode = 301
    @State private var redirectPreserveQueryString = true
    @State private var redirectUseExpression = false

    @State private var serveErrorContent = ""
    @State private var serveErrorContentType = "text/html"
    @State private var serveErrorStatusCode = 500

    @State private var compressAlgorithms: Set<String> = ["gzip", "brotli"]

    @State private var configAutomaticHTTPSRewrites: Bool?
    @State private var configBIC: Bool?
    @State private var configEmailObfuscation: Bool?
    @State private var configHotlinkProtection: Bool?
    @State private var configRocketLoader: Bool?
    @State private var configOpportunisticEncryption: Bool?
    @State private var configFonts: Bool?
    @State private var configDisableRUM: Bool?
    @State private var configDisableZaraz: Bool?
    @State private var configSecurityLevel: String?
    @State private var configSSL: String?
    @State private var configPolish: String?
    @State private var configMinTLSVersion: String?

    @State private var cacheEnabled: Bool?
    @State private var edgeTTLMode = "respect_origin"
    @State private var edgeTTLDefault = ""
    @State private var browserTTLMode = "respect_origin"
    @State private var browserTTLDefault = ""
    @State private var cacheRespectStrongEtags: Bool?
    @State private var cacheOriginErrorPagePassthru: Bool?
    @State private var cacheReserveEligible: Bool?

    @State private var rateLimitCharacteristics: Set<String> = ["ip.src", "cf.colo.id"]
    @State private var rateLimitPeriod = 60
    @State private var rateLimitRequestsPerPeriod = "100"
    @State private var rateLimitMitigationTimeout = 600
    @State private var rateLimitRequestsToOrigin = false

    @State private var wafBlockUseCustomResponse = false
    @State private var wafBlockStatusCode = 403
    @State private var wafBlockContentType = "text/plain"
    @State private var wafBlockContent = ""

    @State private var wafSkipCurrentRuleset = true
    @State private var wafSkipPhases: Set<String> = []
    @State private var wafSkipProducts: Set<String> = []
    @State private var wafSkipLogEnabled = true

    private let defaultActionOptions = [
        "block",
        "challenge",
        "js_challenge",
        "managed_challenge",
        "log",
        "skip",
    ]

    private var actionOptions: [String] {
        if phase == "http_request_origin" {
            return ["route"]
        }
        if isTransformPhase {
            return ["rewrite", "skip", "log"]
        }
        if phase == RulesetPhase.redirect.rawValue || phase == "http_request_redirect" {
            return ["redirect"]
        }
        if phase == "http_config_settings" {
            return ["set_config", "skip", "log"]
        }
        if phase == "http_request_cache_settings" {
            return ["set_cache_settings", "skip", "log"]
        }
        if phase == "http_response_compression" {
            return ["compress_response", "skip", "log"]
        }
        if phase == "http_custom_errors" {
            return ["serve_error", "skip", "log"]
        }
        if phase == "http_ratelimit" {
            return ["block", "challenge", "js_challenge", "managed_challenge", "log"]
        }
        if phase == "http_request_snippets" {
            return ["execute"]
        }
        return defaultActionOptions
    }

    private func normalizedAction(_ rawAction: String) -> String {
        let trimmed = rawAction.trimmingCharacters(in: .whitespacesAndNewlines)
        if actionOptions.contains(trimmed) {
            return trimmed
        }
        return actionOptions.first ?? defaultActionOptions.first ?? "block"
    }

    private var isTransformPhase: Bool {
        phase == "http_request_transform" || phase == "http_request_late_transform"
    }

    private var isOriginRouteMode: Bool {
        phase == "http_request_origin" && action == "route"
    }

    private var isTransformRewriteMode: Bool {
        isTransformPhase && action == "rewrite"
    }

    private var isRedirectMode: Bool {
        (phase == RulesetPhase.redirect.rawValue || phase == "http_request_redirect") && action == "redirect"
    }

    private var isConfigMode: Bool {
        phase == "http_config_settings" && action == "set_config"
    }

    private var isCacheSettingsMode: Bool {
        phase == "http_request_cache_settings" && action == "set_cache_settings"
    }

    private var isCompressMode: Bool {
        phase == "http_response_compression" && action == "compress_response"
    }

    private var isServeErrorMode: Bool {
        phase == "http_custom_errors" && action == "serve_error"
    }

    private var isRateLimitPhase: Bool {
        phase == "http_ratelimit"
    }

    private var isWAFBlockMode: Bool {
        (phase == "http_request_firewall_custom" || phase == "http_ratelimit") && action == "block"
    }

    private var isWAFSkipMode: Bool {
        action == "skip"
    }

    private var hasSpecializedForm: Bool {
        isOriginRouteMode || isTransformRewriteMode || isRedirectMode || isConfigMode || isCacheSettingsMode || isCompressMode || isServeErrorMode || isRateLimitPhase || isWAFBlockMode || isWAFSkipMode
    }

    private var showActionParametersValidationError: Bool {
        !hasSpecializedForm && !actionParametersJSON.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && parsedActionParameters == nil
    }

    private var parsedActionParameters: [String: RulesetJSONValue]? {
        let raw = actionParametersJSON.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else { return nil }
        return RulesetActionParametersCodec.decodeObject(from: raw)
    }

    private var activeExpression: String {
        if isOriginRouteMode && originMatchMode == .allRequests {
            return "true"
        }
        if !useCustomExpression {
            return generatedVisualExpression()
        }
        return expression
    }

    private var expressionValidationIssues: [String] {
        let trimmed = activeExpression.trimmingCharacters(in: .whitespacesAndNewlines)
        var issues: [String] = []

        if trimmed.isEmpty {
            issues.append(L10n.rulesetsExpressionRequired)
            return issues
        }

        var balance = 0
        var sawUnexpectedClosing = false
        for char in trimmed {
            if char == "(" {
                balance += 1
            } else if char == ")" {
                balance -= 1
                if balance < 0 {
                    sawUnexpectedClosing = true
                    break
                }
            }
        }

        if sawUnexpectedClosing {
            issues.append(L10n.rulesetsExpressionValidationUnexpectedClosingParen)
        } else if balance > 0 {
            issues.append(L10n.rulesetsExpressionValidationUnclosedParen)
        }

        let quoteCount = trimmed.filter { $0 == "\"" }.count
        if quoteCount % 2 != 0 {
            issues.append(L10n.rulesetsExpressionValidationUnclosedQuote)
        }

        let typoHints: [(String, String)] = [
            ("start_with", "starts_with"),
            ("contain ", "contains"),
            ("equals", "eq"),
            ("==", "eq"),
            ("!=", "ne"),
            ("&&", "and"),
            ("||", "or"),
        ]

        let lowercased = " \(trimmed.lowercased()) "
        for (wrong, correct) in typoHints where lowercased.contains(wrong) {
            issues.append(L10n.rulesetsExpressionValidationTypo(wrong, correct))
        }

        var unique: [String] = []
        for issue in issues where !unique.contains(issue) {
            unique.append(issue)
        }
        return unique
    }

    private var hasExpressionValidationErrors: Bool {
        !expressionValidationIssues.isEmpty || !conditionValidationIssues.isEmpty
    }

    private var conditionValidationIssues: [String] {
        guard !useCustomExpression, !(isOriginRouteMode && originMatchMode == .allRequests) else {
            return []
        }

        return conditionRows.compactMap { row -> String? in
            let trimmed = row.value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }

            let field = RuleConditionField(rawValue: row.field) ?? .host
            let op = RuleConditionOperator(rawValue: row.op) ?? .eq
            return conditionValidationMessage(for: field, op: op, value: trimmed)
        }
    }

    private var showExpressionBottomToolbar: Bool {
        useCustomExpression
    }

    private var templateHint: String {
        switch originTemplate {
        case .changePort: return L10n.rulesetsOriginTemplateChangePortHint
        case .changeOriginHost: return L10n.rulesetsOriginTemplateChangeHostHint
        case .overrideHostHeader: return L10n.rulesetsOriginTemplateHostHeaderHint
        case .overrideSNI: return L10n.rulesetsOriginTemplateSNIHint
        case .custom: return L10n.rulesetsOriginTemplateCustomHint
        }
    }

    private var conditionPhaseHint: String? {
        switch phase {
        case "http_request_firewall_custom":
            return L10n.rulesetsConditionPhaseHintWAF
        case "http_ratelimit":
            return L10n.rulesetsConditionPhaseHintRateLimit
        default:
            return nil
        }
    }

    private var originPreviewJSON: String {
        var payload: [String: Any] = [
            "action": "route",
            "enabled": enabled,
            "expression": activeExpression,
        ]

        let cleanDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanDescription.isEmpty {
            payload["description"] = cleanDescription
        }

        if let params = buildOriginRouteActionParameters(),
           let data = try? JSONEncoder().encode(params),
           let object = try? JSONSerialization.jsonObject(with: data) {
            payload["action_parameters"] = object
        }

        guard JSONSerialization.isValidJSONObject(payload),
              let data = try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted, .sortedKeys]),
              let text = String(data: data, encoding: .utf8)
        else {
            return "{}"
        }

        return text
    }

    private var fieldTokens: [ExpressionToken] {
        if phase == "http_request_origin" {
            return [
                .init(title: L10n.rulesetsExprFieldHost, token: "http.host"),
                .init(title: L10n.rulesetsExprFieldURI, token: "http.request.uri"),
                .init(title: L10n.rulesetsExprFieldPath, token: "http.request.uri.path"),
                .init(title: L10n.rulesetsExprFieldQuery, token: "http.request.uri.query"),
                .init(title: L10n.rulesetsExprFieldMethod, token: "http.request.method"),
                .init(title: L10n.rulesetsExprFieldCountry, token: "ip.geoip.country"),
                .init(title: L10n.rulesetsExprFieldSourceIP, token: "ip.src"),
                .init(title: L10n.rulesetsExprFieldUserAgent, token: "http.user_agent"),
            ]
        }

        if phase == "http_request_transform" || phase == "http_request_late_transform" {
            return [
                .init(title: L10n.rulesetsExprFieldPath, token: "http.request.uri.path"),
                .init(title: L10n.rulesetsExprFieldQuery, token: "http.request.uri.query"),
                .init(title: L10n.rulesetsExprFieldMethod, token: "http.request.method"),
                .init(title: L10n.rulesetsExprFieldUserAgent, token: "http.user_agent"),
            ]
        }

        return [
            .init(title: L10n.rulesetsExprFieldHost, token: "http.host"),
            .init(title: L10n.rulesetsExprFieldPath, token: "http.request.uri.path"),
            .init(title: L10n.rulesetsExprFieldMethod, token: "http.request.method"),
            .init(title: L10n.rulesetsExprFieldCountry, token: "ip.geoip.country"),
        ]
    }

    private let operatorTokens: [ExpressionToken] = [
        .init(title: L10n.rulesetsOriginOperatorEquals, token: "eq"),
        .init(title: L10n.rulesetsOriginOperatorNotEquals, token: "ne"),
        .init(title: L10n.rulesetsOriginOperatorInSet, token: "in"),
        .init(title: L10n.rulesetsOriginOperatorContains, token: "contains"),
        .init(title: L10n.rulesetsOriginOperatorStartsWith, token: "starts_with"),
        .init(title: L10n.rulesetsOriginOperatorEndsWith, token: "ends_with"),
        .init(title: L10n.rulesetsOriginOperatorMatches, token: "matches"),
        .init(title: L10n.rulesetsLogicalAnd, token: "and"),
        .init(title: L10n.rulesetsLogicalOr, token: "or"),
        .init(title: L10n.rulesetsExprOperatorParentheses, token: "()"),
    ]

    private var conditionCardSpacing: CGFloat {
        conditionRows.count > 4 ? 8 : 12
    }

    private var conditionSectionLabelFont: Font {
        .system(.footnote, design: .rounded).weight(.semibold)
    }

    private var valueTokens: [ExpressionToken] {
        [
            .init(title: L10n.rulesetsExprValueExampleHost, token: "\"example.com\""),
            .init(title: L10n.rulesetsExprValueAPIPath, token: "\"/api/\""),
            .init(title: L10n.rulesetsExprValueGET, token: "\"GET\""),
            .init(title: L10n.rulesetsExprValuePOST, token: "\"POST\""),
            .init(title: L10n.rulesetsExprValueUS, token: "\"US\""),
            .init(title: L10n.rulesetsExprValueCN, token: "\"CN\""),
            .init(title: L10n.rulesetsExprValueIP, token: "1.1.1.1"),
            .init(title: L10n.rulesetsExprValueSet, token: "{\"US\" \"CN\"}"),
        ]
    }

    init(
        title: String,
        phase: String?,
        initialRule: RulesetRule?,
        apiClient: CloudflareAPIClient? = nil,
        zoneId: String? = nil,
        autoDismissOnUpdate: Bool = true,
        onCreate: ((RulesetRuleCreateBody) -> Void)?,
        onUpdate: ((RulesetRuleUpdateBody) -> Void)?,
        onCancel: @escaping () -> Void
    ) {
        self.title = title
        self.phase = phase
        self.initialRule = initialRule
        self.apiClient = apiClient
        self.zoneId = zoneId
        self.autoDismissOnUpdate = autoDismissOnUpdate
        self.onCreate = onCreate
        self.onUpdate = onUpdate
        self.onCancel = onCancel
    }

    var body: some View {
        Form {
            Section {
                Picker(L10n.rulesetsAction, selection: $action) {
                    ForEach(actionOptions, id: \.self) { option in
                        Text(RulesetActionPresentation.title(for: option))
                            .tag(option)
                    }
                }
                .pickerStyle(.menu)
                .accessibilityLabel(L10n.rulesetsAction)

                Toggle(L10n.rulesetsEnabled, isOn: $enabled)
                    .accessibilityLabel(L10n.rulesetsEnabled)
            } header: {
                Text(L10n.rulesetsRuleSection)
            } footer: {
                Text(actionHint(action))
            }

            Section(L10n.rulesetsOriginBuilderConditionTitle) {
                if isOriginRouteMode {
                    Picker(L10n.rulesetsOriginTemplate, selection: $originTemplate) {
                        ForEach(OriginRuleTemplate.allCases, id: \.self) { template in
                            Text(template.title)
                                .tag(template)
                        }
                    }
                    .pickerStyle(.menu)

                    Text(templateHint)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Picker(L10n.rulesetsOriginMatchModeTitle, selection: $originMatchMode) {
                        Text(L10n.rulesetsOriginMatchModeCustom).tag(OriginMatchMode.custom)
                        Text(L10n.rulesetsOriginMatchModeAllRequests).tag(OriginMatchMode.allRequests)
                    }
                    .pickerStyle(.segmented)
                }

                if isOriginRouteMode && originMatchMode == .allRequests {
                    Text(L10n.rulesetsOriginMatchModeAllRequestsHint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text(L10n.rulesetsOriginConditionLead)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let conditionPhaseHint {
                        Text(conditionPhaseHint)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Picker(
                        L10n.rulesetsOriginExpressionInputMode,
                        selection: Binding(
                            get: { useCustomExpression ? OriginExpressionInputMode.raw : .visual },
                            set: { useCustomExpression = ($0 == .raw) }
                        )
                    ) {
                        Text(L10n.rulesetsOriginExpressionInputModeVisual).tag(OriginExpressionInputMode.visual)
                        Text(L10n.rulesetsOriginExpressionInputModeRaw).tag(OriginExpressionInputMode.raw)
                    }
                    .pickerStyle(.segmented)

                    if useCustomExpression {
                        expressionEditorBlock
                    } else {
                        VStack(spacing: conditionCardSpacing) {
                            ForEach(conditionRows.indices, id: \.self) { index in
                                conditionRowCard($conditionRows[index], rowIndex: index)
                            }
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 10) {
                                Button {
                                    withAnimation(.snappy(duration: 0.22)) {
                                        conditionRows.append(.init(join: "and"))
                                    }
                                } label: {
                                    Label(L10n.rulesetsOriginConditionAdd, systemImage: "plus.circle.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                }
                                .adaptiveProminentButtonStyle()

                                Menu {
                                    Button(role: .destructive) {
                                        showClearConditionsConfirmation = true
                                    } label: {
                                        Label(L10n.rulesetsOriginConditionClearAll, systemImage: "trash")
                                    }
                                } label: {
                                    Label(L10n.rulesetsOriginConditionClearAll, systemImage: "ellipsis.circle")
                                        .labelStyle(.iconOnly)
                                }
                                .adaptiveBorderlessButtonStyle()
                                .accessibilityLabel(L10n.rulesetsOriginConditionClearAll)
                                .disabled(conditionRows.count <= 1)
                            }

                            Label(L10n.rulesetsOriginConditionActionsHint, systemImage: "info.circle")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 4)
                        }
                        .padding(10)
                        .background(
                            Color.platformSecondarySystemGroupedBackground,
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )

                        Text(activeExpression)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color.secondary.opacity(0.08))
                            )
                    }
                }
            }

            if isOriginRouteMode {
                Section(L10n.rulesetsOriginBuilderActionTitle) {
                            Text(L10n.rulesetsOriginActionLead)
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            if originTemplate == .changePort {
                                OriginOverrideRow(
                                    title: L10n.rulesetsOriginDestinationPort,
                                    keepLabel: L10n.rulesetsOriginKeep,
                                    overrideLabel: L10n.rulesetsOriginOverride,
                                    isOverride: $overrideDestinationPort,
                                    value: $originPort,
                                    placeholder: L10n.rulesetsOriginDestinationPort,
                                    lockOverride: true
                                )
                            } else if originTemplate == .changeOriginHost {
                                OriginOverrideRow(
                                    title: L10n.rulesetsOriginDNSRecord,
                                    keepLabel: L10n.rulesetsOriginKeep,
                                    overrideLabel: L10n.rulesetsOriginOverride,
                                    isOverride: $overrideDNSRecord,
                                    value: $originHost,
                                    placeholder: L10n.rulesetsOriginDestinationHost,
                                    lockOverride: true
                                )

                                OriginOverrideRow(
                                    title: L10n.rulesetsOriginDestinationPort,
                                    keepLabel: L10n.rulesetsOriginKeep,
                                    overrideLabel: L10n.rulesetsOriginOverride,
                                    isOverride: $overrideDestinationPort,
                                    value: $originPort,
                                    placeholder: L10n.rulesetsOriginDestinationPort,
                                    lockOverride: true
                                )
                            } else if originTemplate == .overrideHostHeader {
                                OriginOverrideRow(
                                    title: L10n.rulesetsOriginHostHeader,
                                    keepLabel: L10n.rulesetsOriginKeep,
                                    overrideLabel: L10n.rulesetsOriginOverride,
                                    isOverride: $overrideHostHeader,
                                    value: $hostHeader,
                                    placeholder: L10n.rulesetsOriginHostHeader,
                                    lockOverride: true
                                )
                            } else if originTemplate == .overrideSNI {
                                OriginOverrideRow(
                                    title: L10n.rulesetsOriginSNI,
                                    keepLabel: L10n.rulesetsOriginKeep,
                                    overrideLabel: L10n.rulesetsOriginOverride,
                                    isOverride: $overrideSNI,
                                    value: $sniValue,
                                    placeholder: L10n.rulesetsOriginSNI,
                                    lockOverride: true
                                )
                            } else {
                                OriginOverrideRow(
                                    title: L10n.rulesetsOriginHostHeader,
                                    keepLabel: L10n.rulesetsOriginKeep,
                                    overrideLabel: L10n.rulesetsOriginOverride,
                                    isOverride: $overrideHostHeader,
                                    value: $hostHeader,
                                    placeholder: L10n.rulesetsOriginHostHeader
                                )

                                OriginOverrideRow(
                                    title: L10n.rulesetsOriginSNI,
                                    keepLabel: L10n.rulesetsOriginKeep,
                                    overrideLabel: L10n.rulesetsOriginOverride,
                                    isOverride: $overrideSNI,
                                    value: $sniValue,
                                    placeholder: L10n.rulesetsOriginSNI
                                )

                                OriginOverrideRow(
                                    title: L10n.rulesetsOriginDNSRecord,
                                    keepLabel: L10n.rulesetsOriginKeep,
                                    overrideLabel: L10n.rulesetsOriginOverride,
                                    isOverride: $overrideDNSRecord,
                                    value: $originHost,
                                    placeholder: L10n.rulesetsOriginDestinationHost
                                )

                                OriginOverrideRow(
                                    title: L10n.rulesetsOriginDestinationPort,
                                    keepLabel: L10n.rulesetsOriginKeep,
                                    overrideLabel: L10n.rulesetsOriginOverride,
                                    isOverride: $overrideDestinationPort,
                                    value: $originPort,
                                    placeholder: L10n.rulesetsOriginDestinationPort
                                )
                            }
                }

                Section(L10n.rulesetsOriginBuilderPreviewTitle) {
                            Text(originPreviewJSON)
                                .font(.caption.monospaced())
                                .textSelection(.enabled)
                                .foregroundStyle(.secondary)
                }
            }

            Section {
                TextField(L10n.rulesetsDescriptionPlaceholder, text: $description, axis: .vertical)
                    .lineLimit(3...6)
                    .accessibilityLabel(L10n.rulesetsDescription)
            } header: {
                Text(L10n.rulesetsDescription)
            }

            if !isOriginRouteMode, isTransformRewriteMode {
                Section {
                    TextField(L10n.rulesetsTransformURIPathValue, text: $rewritePathValue)
                        .platformTextInputAutocapitalizationNever()
                        .autocorrectionDisabled(true)
                    TextField(L10n.rulesetsTransformURIQueryValue, text: $rewriteQueryValue)
                        .platformTextInputAutocapitalizationNever()
                        .autocorrectionDisabled(true)
                } header: {
                    Text(L10n.rulesetsTransformURIRewrite)
                } footer: {
                    Text(L10n.rulesetsTransformURIRewriteHint)
                }

                Section {
                    if headerRewrites.isEmpty {
                        Text(L10n.rulesetsTransformHeaderEmpty)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach($headerRewrites) { $row in
                            VStack(alignment: .leading, spacing: 8) {
                                TextField(L10n.rulesetsTransformHeaderName, text: $row.name)
                                    .platformTextInputAutocapitalizationNever()
                                    .autocorrectionDisabled(true)

                                Picker(L10n.rulesetsTransformHeaderOperation, selection: $row.operation) {
                                    Text(L10n.rulesetsTransformHeaderOperationSet).tag("set")
                                    Text(L10n.rulesetsTransformHeaderOperationRemove).tag("remove")
                                }
                                .pickerStyle(.segmented)

                                if row.operation == "set" {
                                    TextField(L10n.rulesetsTransformHeaderValue, text: $row.value)
                                        .platformTextInputAutocapitalizationNever()
                                        .autocorrectionDisabled(true)
                                }

                                Button(role: .destructive) {
                                    headerRewrites.removeAll { $0.id == row.id }
                                } label: {
                                    Label(L10n.delete, systemImage: "trash")
                                }
                                .buttonStyle(.borderless)
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    Button {
                        headerRewrites.append(.init())
                    } label: {
                        Label(L10n.rulesetsTransformHeaderAdd, systemImage: "plus")
                    }
                } header: {
                    Text(L10n.rulesetsTransformHeaderRewrite)
                } footer: {
                    Text(L10n.rulesetsTransformHeaderRewriteHint)
                }
            } else if isRedirectMode {
                redirectFormSections
            } else if isServeErrorMode {
                serveErrorFormSections
            } else if isCompressMode {
                compressFormSections
            } else if isConfigMode {
                configFormSections
            } else if isCacheSettingsMode {
                cacheSettingsFormSections
            } else if isRateLimitPhase || isWAFBlockMode || isWAFSkipMode {
                if isRateLimitPhase {
                    rateLimitFormSections
                }
                if isWAFBlockMode {
                    wafBlockFormSection
                } else if isWAFSkipMode {
                    wafSkipFormSection
                }
            } else {
                Section {
                    TextField(L10n.rulesetsActionParametersJSONPlaceholder, text: $actionParametersJSON, axis: .vertical)
                        .lineLimit(4...10)
                        .font(.footnote.monospaced())
                        .platformTextInputAutocapitalizationNever()
                        .autocorrectionDisabled(true)
                } header: {
                    Text(L10n.rulesetsActionParameters)
                } footer: {
                    if showActionParametersValidationError {
                        Text(L10n.rulesetsActionParametersInvalid)
                            .foregroundStyle(.red)
                    } else {
                        Text(L10n.rulesetsActionParametersHint)
                    }
                }
            }

            if let phase {
                Section(L10n.rulesetsExecutionOrderTitle) {
                    Text(RulesExecutionOrderPresentation.phaseContextText(for: phase) ?? L10n.rulesetsPhaseGenericHint)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        #if os(macOS)
        .formStyle(.grouped)
        #endif
        .platformInsetGroupedListStyle()
        .navigationTitle(title)
        .platformNavigationTitleDisplayModeInline()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L10n.cancel) { onCancel() }
                #if os(macOS)
                .keyboardShortcut(.cancelAction)
                #endif
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(L10n.save) {
                    save()
                }
                .disabled(hasExpressionValidationErrors || showActionParametersValidationError)
                #if os(macOS)
                .keyboardShortcut("s", modifiers: [.command])
                #endif
            }
        }
        .onAppear {
            action = normalizedAction(action)

            if let initialRule {
                action = normalizedAction(initialRule.action)
                expression = initialRule.expression
                description = initialRule.description ?? ""
                enabled = initialRule.enabled
                let trimmedExpression = initialRule.expression.trimmingCharacters(in: .whitespacesAndNewlines)
                originMatchMode = trimmedExpression == "true" ? .allRequests : .custom
                if trimmedExpression == "true", isOriginRouteMode {
                    useCustomExpression = false
                } else if let parsed = parseExpressionToConditionRows(trimmedExpression) {
                    conditionRows = parsed
                    useCustomExpression = false
                } else {
                    useCustomExpression = true
                }

                if phase == "http_request_origin", initialRule.action == "route" {
                    populateOriginRouteFields(from: initialRule.actionParameters)
                    originTemplate = deriveOriginTemplate(from: initialRule.actionParameters)
                } else if isTransformPhase, initialRule.action == "rewrite" {
                    populateTransformRewriteFields(from: initialRule.actionParameters)
                } else if isRedirectMode {
                    populateRedirectFields(from: initialRule.actionParameters)
                } else if isServeErrorMode {
                    populateServeErrorFields(from: initialRule.actionParameters)
                } else if isCompressMode {
                    populateCompressFields(from: initialRule.actionParameters)
                } else if isConfigMode {
                    populateConfigFields(from: initialRule.actionParameters)
                } else if isCacheSettingsMode {
                    populateCacheSettingsFields(from: initialRule.actionParameters)
                } else if isRateLimitPhase || isWAFBlockMode || isWAFSkipMode {
                    if let rl = initialRule.ratelimit {
                        populateRateLimitFields(from: rl)
                    }
                    if isWAFBlockMode {
                        populateWAFBlockFields(from: initialRule.actionParameters)
                    } else if isWAFSkipMode {
                        populateWAFSkipFields(from: initialRule.actionParameters)
                    }
                } else if let actionParameters = initialRule.actionParameters {
                    actionParametersJSON = RulesetActionParametersCodec.encodeObject(actionParameters)
                }
            } else if phase == "http_request_origin" {
                action = "route"
                originTemplate = .changePort
                useCustomExpression = false
                originMatchMode = .custom
                applyTemplateDefaults(.changePort)
            } else if isTransformPhase {
                action = "rewrite"
            } else if phase == RulesetPhase.redirect.rawValue || phase == "http_request_redirect" {
                action = "redirect"
            } else if phase == "http_config_settings" {
                action = "set_config"
            } else if phase == "http_request_cache_settings" {
                action = "set_cache_settings"
            } else if phase == "http_response_compression" {
                action = "compress_response"
            } else if phase == "http_custom_errors" {
                action = "serve_error"
            } else if phase == "http_request_snippets" {
                action = "execute"
            }

            normalizeConditionRowsForPhase()
            action = normalizedAction(action)
        }
        .onChange(of: action) { _, newAction in
            let safeAction = normalizedAction(newAction)
            if safeAction != newAction {
                action = safeAction
                return
            }

            if newAction == "route", phase == "http_request_origin" {
                actionParametersJSON = ""
            } else if newAction == "rewrite", isTransformPhase {
                actionParametersJSON = ""
            } else if newAction == "redirect" || newAction == "set_config" || newAction == "set_cache_settings" || newAction == "compress_response" || newAction == "serve_error" {
                actionParametersJSON = ""
            }
        }
        .onChange(of: originTemplate) { _, newTemplate in
            applyTemplateDefaults(newTemplate)
        }
        .sheet(isPresented: $showCountrySelector, onDismiss: {
            countrySelectionRowID = nil
        }) {
            NavigationStack {
                CountrySelectorSheet(
                    selectedCode: selectedCountryBinding(),
                    countries: RuleConditionValueOptions.countryOptions,
                    commonCountryCodes: RuleConditionValueOptions.commonCountryCodes
                )
            }
        }
        .safeAreaInset(edge: .bottom) {
            if showExpressionBottomToolbar {
                expressionBottomToolbar
            }
        }
        .alert(L10n.rulesetsOriginConditionClearAllConfirmTitle, isPresented: $showClearConditionsConfirmation) {
            Button(L10n.cancel, role: .cancel) {}
            Button(L10n.rulesetsOriginConditionClearAll, role: .destructive) {
                clearAllConditionRows()
            }
        } message: {
            Text(L10n.rulesetsOriginConditionClearAllConfirmMessage)
        }
    }

    @ViewBuilder
    private func regexTestHelper(rowID: UUID, pattern: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(L10n.rulesetsOriginRegexTestTitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Button {
                    showRegexTips.toggle()
                } label: {
                    Image(systemName: "info.circle")
                        .font(.footnote)
                        .frame(minWidth: DesignTokens.Size.minimumTapTarget, minHeight: DesignTokens.Size.minimumTapTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(String(localized: "rulesets.regexTips.accessibility", defaultValue: "正则语法提示"))
                .popover(isPresented: $showRegexTips) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.rulesetsRegexTipsTitle)
                            .font(.subheadline.bold())
                        Group {
                            Text(L10n.rulesetsRegexTipsDot)
                            Text(L10n.rulesetsRegexTipsStar)
                            Text(L10n.rulesetsRegexTipsPlus)
                            Text(L10n.rulesetsRegexTipsQuestion)
                            Text(L10n.rulesetsRegexTipsCaret)
                            Text(L10n.rulesetsRegexTipsDollar)
                            Text(L10n.rulesetsRegexTipsCharClass)
                            Text(L10n.rulesetsRegexTipsAlternation)
                            Text(L10n.rulesetsRegexTipsShorthand)
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    .padding()
                    .frame(minWidth: 200)
                }
            }

            TextField(
                L10n.rulesetsOriginRegexTestPlaceholder,
                text: Binding(
                    get: { regexTestInputs[rowID, default: ""] },
                    set: { regexTestInputs[rowID] = $0 }
                )
            )
            .platformTextInputAutocapitalizationNever()
            .autocorrectionDisabled(true)
            .font(.footnote.monospaced())

            let sample = regexTestInputs[rowID, default: ""].trimmingCharacters(in: .whitespacesAndNewlines)
            if !sample.isEmpty {
                switch regexTestResult(pattern: pattern, sample: sample) {
                case .matched:
                    Label(L10n.rulesetsOriginRegexTestMatched, systemImage: "checkmark.circle.fill")
                        .font(.caption2)
                        .foregroundStyle(.green)
                case .notMatched:
                    Label(L10n.rulesetsOriginRegexTestNotMatched, systemImage: "minus.circle")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                case .invalidPattern:
                    Label(L10n.rulesetsOriginRegexTestInvalidPattern, systemImage: "exclamationmark.triangle.fill")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }
        }
    }

    @ViewBuilder
    private func conditionRowCard(_ rowBinding: Binding<RuleConditionRow>, rowIndex: Int) -> some View {
        let row = rowBinding.wrappedValue
        let selectedField = RuleConditionField(rawValue: row.field) ?? .host
        let selectedOperator = RuleConditionOperator(rawValue: row.op) ?? .eq

        VStack(alignment: .leading, spacing: 12) {
            if rowIndex > 0 {
                HStack(spacing: 8) {
                    Text(L10n.rulesetsOriginConditionJoin)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Picker(L10n.rulesetsOriginConditionJoin, selection: rowBinding.join) {
                        Text(L10n.rulesetsLogicalAnd).tag("and")
                        Text(L10n.rulesetsLogicalOr).tag("or")
                    }
                    .pickerStyle(.segmented)
                }
            }

            HStack(spacing: 8) {
                Text(L10n.rulesetsOriginConditionCardTitle(rowIndex + 1))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Image(systemName: "line.3.horizontal")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Color.secondary.opacity(0.14), in: Capsule())
                    .draggable(row.id.uuidString)
                Spacer()
                Button(role: .destructive) {
                    conditionRows.removeAll { $0.id == row.id }
                    if conditionRows.isEmpty {
                        conditionRows = [.init()]
                    }
                } label: {
                    Label(L10n.rulesetsOriginConditionDelete, systemImage: "trash")
                        .labelStyle(.iconOnly)
                }
                .buttonStyle(.borderless)
                .disabled(conditionRows.count == 1)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.rulesetsOriginConditionField)
                    .font(conditionSectionLabelFont)
                    .foregroundStyle(.secondary.opacity(0.9))
                Picker(L10n.rulesetsOriginConditionField, selection: rowBinding.field) {
                    ForEach(Array(RuleConditionField.groupedFields(for: phase).enumerated()), id: \.offset) { _, group in
                        if group.group == .all {
                            ForEach(group.fields, id: \.self) { field in
                                Text(conditionFieldTitle(field)).tag(field.rawValue)
                            }
                        } else {
                            Section(conditionFieldGroupTitle(group.group)) {
                                ForEach(group.fields, id: \.self) { field in
                                    Text(conditionFieldTitle(field)).tag(field.rawValue)
                                }
                            }
                        }
                    }
                }
                .pickerStyle(.menu)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.rulesetsOriginConditionOperator)
                    .font(conditionSectionLabelFont)
                    .foregroundStyle(.secondary.opacity(0.9))
                Picker(L10n.rulesetsOriginConditionOperator, selection: rowBinding.op) {
                    ForEach(RuleConditionOperator.options(for: row.field), id: \.self) { op in
                        Text(conditionOperatorTitle(op, field: RuleConditionField(rawValue: row.field) ?? .host)).tag(op.rawValue)
                    }
                }
                .pickerStyle(.menu)
            }
            .onChange(of: row.field) { _, newField in
                let allowed = RuleConditionOperator.options(for: newField)
                withAnimation(.snappy(duration: 0.2)) {
                    if !allowed.contains(where: { $0.rawValue == rowBinding.wrappedValue.op }) {
                        rowBinding.wrappedValue.op = allowed.first?.rawValue ?? RuleConditionOperator.eq.rawValue
                    }
                }

                if RuleConditionField(rawValue: newField) == .method,
                   !RuleConditionValueOptions.methodOptions.contains(rowBinding.wrappedValue.value) {
                    rowBinding.wrappedValue.value = ""
                }

                if RuleConditionField(rawValue: newField) == .country {
                    let countryCodes = Set(RuleConditionValueOptions.countryOptions.map(\.code))
                    if !countryCodes.contains(rowBinding.wrappedValue.value) {
                        rowBinding.wrappedValue.value = ""
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.rulesetsOriginConditionValue)
                    .font(conditionSectionLabelFont)
                    .foregroundStyle(.secondary.opacity(0.9))

                if selectedField == .method {
                    Picker(L10n.rulesetsOriginConditionValue, selection: rowBinding.value) {
                        Text(L10n.rulesetsOriginConditionValueAny).tag("")
                        ForEach(RuleConditionValueOptions.methodOptions, id: \.self) { method in
                            Text(method).tag(method)
                        }
                    }
                    .pickerStyle(.menu)
                } else if selectedField == .country {
                    Button {
                        openCountrySelector(for: row.id)
                    } label: {
                        HStack {
                            Text(countryDisplayText(for: row.value))
                                .foregroundStyle(row.value.isEmpty ? .secondary : .primary)
                            Spacer()
                            Image(systemName: "chevron.up.chevron.down")
                                .foregroundStyle(.secondary)
                                .font(.caption)
                        }
                    }
                    .buttonStyle(.bordered)
                } else {
                    if selectedField == .host {
                        TextField(originValuePlaceholder(for: selectedField, op: selectedOperator), text: rowBinding.value)
                            .textFieldStyle(.roundedBorder)
                            .controlSize(.large)
                            .platformTextInputAutocapitalizationNever()
                            .autocorrectionDisabled(true)
                            .font(.footnote.monospaced())
                            .focused($focusedConditionValueRowID, equals: row.id)
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(
                                        focusedConditionValueRowID == row.id ? Color.accentColor.opacity(0.5) : Color.clear,
                                        lineWidth: focusedConditionValueRowID == row.id ? 1.8 : 0
                                    )
                                    .padding(.vertical, -2)
                                    .animation(.snappy(duration: 0.18), value: focusedConditionValueRowID == row.id)
                            }
                            .onAppear {
                                if subdomainCandidates.isEmpty && !isLoadingSubdomains {
                                    Task { await loadSubdomainCandidates() }
                                }
                            }

                        Group {
                            if isLoadingSubdomains {
                                HStack(spacing: 8) {
                                    ProgressView()
                                        .controlSize(.small)
                                    Text(SubdomainUI.loadingText)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            } else if let subdomainLoadError {
                                HStack(spacing: 8) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundStyle(.orange)
                                    Text(subdomainLoadError)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                    Spacer(minLength: 8)
                                    Button {
                                        Task { await loadSubdomainCandidates() }
                                    } label: {
                                        Image(systemName: "arrow.clockwise")
                                            .font(.caption.weight(.semibold))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(String(localized: "rulesets.subdomains.refresh", defaultValue: "刷新子域名"))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            } else if subdomainCandidates.isEmpty {
                                HStack(spacing: 8) {
                                    Image(systemName: "tray")
                                        .foregroundStyle(.secondary)
                                    Text(SubdomainUI.emptyText)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Spacer(minLength: 8)
                                    Button {
                                        Task { await loadSubdomainCandidates() }
                                    } label: {
                                        Image(systemName: "arrow.clockwise")
                                            .font(.caption.weight(.semibold))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(String(localized: "rulesets.subdomains.refresh", defaultValue: "刷新子域名"))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            } else {
                                HStack(spacing: 10) {
                                    Picker(selection: Binding(
                                        get: { selectedSubdomain },
                                        set: { newValue in
                                            selectedSubdomain = newValue
                                            let host = canonicalHost(newValue)
                                            if !host.isEmpty {
                                                rowBinding.wrappedValue.op = RuleConditionOperator.eq.rawValue
                                                rowBinding.wrappedValue.value = host
                                            }
                                        }
                                    )) {
                                        Text(SubdomainUI.pickerPlaceholder).tag("")
                                        ForEach(subdomainCandidates, id: \.self) { host in
                                            Text(host).tag(host)
                                        }
                                    } label: {
                                        HStack(spacing: 10) {
                                            Image(systemName: SubdomainUI.pickerIcon)
                                                .font(.subheadline.weight(.semibold))
                                                .frame(width: 28, height: 28)
                                                .background(.thinMaterial, in: Circle())
                                            Text(selectedSubdomain.isEmpty ? SubdomainUI.pickerPrompt : selectedSubdomain)
                                                .font(.subheadline.weight(.medium))
                                                .lineLimit(1)
                                                .truncationMode(.middle)
                                            Spacer(minLength: 0)
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .contentShape(Rectangle())
                                        .accessibilityLabel(SubdomainUI.accessibilityLabel)
                                    }
                                    .pickerStyle(.menu)
                                    .buttonStyle(.plain)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .layoutPriority(1)

                                    Button {
                                        Task { await loadSubdomainCandidates() }
                                    } label: {
                                        Image(systemName: "arrow.clockwise")
                                            .font(.caption.weight(.semibold))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(String(localized: "rulesets.subdomains.refresh", defaultValue: "刷新子域名"))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(Color.secondary.opacity(0.16), lineWidth: 0.8)
                                )
                                .onAppear {
                                    let currentHost = canonicalHost(rowBinding.wrappedValue.value)
                                    if !currentHost.isEmpty, subdomainCandidates.contains(currentHost) {
                                        selectedSubdomain = currentHost
                                    }
                                    if subdomainCandidates.isEmpty && !isLoadingSubdomains {
                                        Task { await loadSubdomainCandidates() }
                                    }
                                }
                            }
                        }
                        .contentTransition(.opacity)
                        .animation(.snappy(duration: 0.22), value: isLoadingSubdomains)
                        .animation(.snappy(duration: 0.22), value: subdomainLoadError)
                        .animation(.snappy(duration: 0.22), value: subdomainCandidates.count)
                    } else {
                        TextField(originValuePlaceholder(for: selectedField, op: selectedOperator), text: rowBinding.value)
                            .textFieldStyle(.roundedBorder)
                            .controlSize(.large)
                            .platformTextInputAutocapitalizationNever()
                            .autocorrectionDisabled(true)
                            .font(.footnote.monospaced())
                            .focused($focusedConditionValueRowID, equals: row.id)
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(
                                        focusedConditionValueRowID == row.id ? Color.accentColor.opacity(0.5) : Color.clear,
                                        lineWidth: focusedConditionValueRowID == row.id ? 1.8 : 0
                                    )
                                    .padding(.vertical, -2)
                                    .animation(.snappy(duration: 0.18), value: focusedConditionValueRowID == row.id)
                            }
                    }

                    if let hint = originValueGuidance(for: selectedField, op: selectedOperator) {
                        Text(hint)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    if selectedOperator == .matches {
                        regexTestHelper(rowID: row.id, pattern: row.value)
                    }

                    let trimmedValue = row.value.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmedValue.isEmpty,
                       let message = conditionValidationMessage(for: selectedField, op: selectedOperator, value: trimmedValue) {
                        Label(message, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }
            }
        }
        .padding(14)
        .background(
            Color.platformSecondarySystemGroupedBackground,
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(
                    dragTargetConditionRowID == row.id ? Color.accentColor.opacity(0.4) : Color.clear,
                    lineWidth: dragTargetConditionRowID == row.id ? 1.35 : 0
                )
        )
        .animation(.snappy(duration: 0.22), value: dragTargetConditionRowID == row.id)
        .dropDestination(
            for: String.self,
            action: { items, _ in
                guard let first = items.first,
                      let draggedID = UUID(uuidString: first)
                else { return false }
                reorderConditionRows(draggedID: draggedID, targetID: row.id)
                return true
            },
            isTargeted: { isTargeted in
                if isTargeted {
                    dragTargetConditionRowID = row.id
                } else if dragTargetConditionRowID == row.id {
                    dragTargetConditionRowID = nil
                }
            }
        )
    }

    private func canonicalHost<S: StringProtocol>(_ raw: S) -> String {
        var host = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        while host.hasPrefix(".") { host.removeFirst() }
        while host.hasSuffix(".") { host.removeLast() }
        return host
    }

    private func loadSubdomainCandidates() async {
        guard let apiClient, let zoneId else {
            subdomainLoadError = SubdomainUI.missingContextError
            return
        }

        isLoadingSubdomains = true
        subdomainLoadError = nil
        do {
            var page = 1
            var totalPages = 1
            var names: Set<String> = []

            repeat {
                let response: APIResponse<[DNSRecord]> = try await apiClient.request(
                    .listDNSRecords(zoneId: zoneId, page: page, perPage: 100)
                )
                for record in response.result {
                    let host = canonicalHost(record.name)
                    if !host.isEmpty {
                        names.insert(host)
                    }
                }
                totalPages = max(totalPages, response.resultInfo?.totalPages ?? 1)
                page += 1
            } while page <= totalPages

            subdomainCandidates = names.sorted()
        } catch {
            if !error.isCancellation {
                subdomainLoadError = error.localizedDescription
            }
        }
        isLoadingSubdomains = false
    }

    private func regexTestResult(pattern: String, sample: String) -> RegexTestResult {
        guard let regex = compiledRegex(for: pattern) else {
            return .invalidPattern
        }

        let range = NSRange(location: 0, length: (sample as NSString).length)
        return regex.firstMatch(in: sample, options: [], range: range) == nil ? .notMatched : .matched
    }

    private func compiledRegex(for pattern: String) -> NSRegularExpression? {
        let key = pattern as NSString
        if let cached = Self.regexCache.object(forKey: key) {
            return cached
        }

        guard let compiled = try? NSRegularExpression(pattern: pattern) else {
            return nil
        }

        Self.regexCache.setObject(compiled, forKey: key)
        return compiled
    }

    @ViewBuilder
    private var expressionBottomToolbar: some View {
        AdaptiveGlassEffectContainer(spacing: 8) {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    Menu {
                        ForEach(fieldTokens) { item in
                            Button(item.title) { insertExpressionToken(item.token) }
                        }
                    } label: {
                        Label(L10n.rulesetsExpressionInsertField, systemImage: "text.cursor")
                    }
                    .adaptiveGlassButtonStyle()

                    Menu {
                        ForEach(operatorTokens) { item in
                            Button(item.title) { insertExpressionToken(item.token) }
                        }
                    } label: {
                        Label(L10n.rulesetsExpressionInsertOperator, systemImage: "slider.horizontal.3")
                    }
                    .adaptiveGlassButtonStyle()

                    Menu {
                        ForEach(valueTokens) { item in
                            Button(item.title) { insertExpressionToken(item.token) }
                        }
                    } label: {
                        Label(L10n.rulesetsExpressionInsertValue, systemImage: "character.textbox")
                    }
                    .adaptiveGlassButtonStyle()

                    Menu {
                        ForEach(ExpressionQuickSnippet.forPhase(phase), id: \.id) { snippet in
                            Button(snippet.title) { insertExpressionSnippet(snippet.value) }
                        }
                    } label: {
                        Label(L10n.rulesetsExpressionQuickSnippets, systemImage: "sparkles")
                    }
                    .adaptiveGlassButtonStyle()

                    if !recentExpressionInsertions.isEmpty {
                        Menu {
                            ForEach(recentExpressionInsertions, id: \.self) { item in
                                Button(recentInsertionTitle(item)) {
                                    insertExpressionSnippet(item)
                                }
                            }
                        } label: {
                            Label(L10n.rulesetsExpressionRecent, systemImage: "clock.arrow.circlepath")
                        }
                        .adaptiveGlassButtonStyle()
                    }

                    Button(role: .destructive) {
                        expression = ""
                        expressionSelection = NSRange(location: 0, length: 0)
                    } label: {
                        Label(L10n.rulesetsExpressionClear, systemImage: "trash")
                    }
                    .adaptiveGlassButtonStyle()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .scrollIndicators(.hidden)
        }
    }

    @ViewBuilder
    private var expressionEditorBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.rulesetsExpressionEditorHint)
                .font(.caption)
                .foregroundStyle(.secondary)

            ExpressionTextView(text: $expression, selectedRange: $expressionSelection)
                .frame(minHeight: 150)
                .padding(6)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.secondary.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color.secondary.opacity(0.18), lineWidth: 1)
                )
                .accessibilityLabel(L10n.rulesetsExpression)

            VStack(alignment: .leading, spacing: 4) {
                if expressionValidationIssues.isEmpty {
                    Label(L10n.rulesetsExpressionValidationOK, systemImage: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                } else {
                    ForEach(expressionValidationIssues, id: \.self) { issue in
                        Label(issue, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }
            }
        }
    }

    private func save() {
        let selectedAction = normalizedAction(action)
        if selectedAction != action {
            action = selectedAction
        }

        let normalizedDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDescription = normalizedDescription.isEmpty ? nil : normalizedDescription
        let normalizedExpression = activeExpression.trimmingCharacters(in: .whitespacesAndNewlines)
        let actionParameters = buildActionParameters()
        let ratelimit = isRateLimitPhase ? buildRateLimitObject() : nil

        if initialRule == nil {
            let body = RulesetRuleCreateBody(
                action: selectedAction,
                expression: normalizedExpression,
                description: cleanDescription,
                enabled: enabled,
                actionParameters: actionParameters,
                ratelimit: ratelimit
            )
            onCreate?(body)
        } else {
            let body = RulesetRuleUpdateBody(
                action: selectedAction,
                expression: normalizedExpression,
                description: cleanDescription,
                enabled: enabled,
                actionParameters: actionParameters,
                ratelimit: ratelimit
            )
            onUpdate?(body)
            if autoDismissOnUpdate {
                dismiss()
            }
        }
    }

    private func generatedVisualExpression() -> String {
        RuleExpressionEngine.buildExpression(from: conditionRows)
    }

    private func parseExpressionToConditionRows(_ expression: String) -> [RuleConditionRow]? {
        RuleExpressionEngine.parseExpression(expression)
    }

    private func originValuePlaceholder(for field: RuleConditionField, op: RuleConditionOperator) -> String {
        if op == .matches {
            return L10n.rulesetsOriginConditionPlaceholderRegex
        }

        switch field {
        case .host:
            return L10n.rulesetsOriginConditionPlaceholderHost
        case .uri:
            return L10n.rulesetsOriginConditionPlaceholderURI
        case .path:
            return L10n.rulesetsOriginConditionPlaceholderPath
        case .method:
            return L10n.rulesetsOriginConditionPlaceholderMethod
        case .query:
            return L10n.rulesetsOriginConditionPlaceholderQuery
        case .country:
            return L10n.rulesetsOriginConditionPlaceholderCountry
        case .sourceIP:
            return op == .in
                ? L10n.rulesetsOriginConditionPlaceholderSourceIPList
                : L10n.rulesetsOriginConditionPlaceholderSourceIP
        case .userAgent:
            return L10n.rulesetsOriginConditionPlaceholderUserAgent
        }
    }

    private func originValueGuidance(for field: RuleConditionField, op: RuleConditionOperator) -> String? {
        if op == .matches {
            return L10n.rulesetsOriginConditionGuidanceRegex
        }

        if field == .sourceIP && op == .in {
            return L10n.rulesetsOriginConditionGuidanceSourceIPList
        }

        return nil
    }

    private func conditionValidationMessage(for field: RuleConditionField, op: RuleConditionOperator, value: String) -> String? {
        if op == .matches {
            if compiledRegex(for: value) == nil {
                return L10n.rulesetsOriginConditionValidationRegex
            }
        }

        switch field {
        case .host:
            if value.contains(" ") {
                return L10n.rulesetsOriginConditionValidationHost
            }
        case .path:
            if (op == .eq || op == .contains || op == .startsWith || op == .endsWith), !value.hasPrefix("/") {
                return L10n.rulesetsOriginConditionValidationPath
            }
        case .uri:
            if (op == .eq || op == .contains || op == .startsWith || op == .endsWith), !(value.hasPrefix("/") || value.hasPrefix("http://") || value.hasPrefix("https://")) {
                return L10n.rulesetsOriginConditionValidationURI
            }
        case .sourceIP:
            if op == .in {
                let tokens = RuleExpressionEngine.sourceIPListTokens(from: value)
                if tokens.isEmpty || tokens.contains(where: { !isValidIPOrCIDR($0) }) {
                    return L10n.rulesetsOriginConditionValidationSourceIPList
                }
            } else if op == .eq || op == .ne {
                if !isValidIPOrCIDR(value) {
                    return L10n.rulesetsOriginConditionValidationSourceIP
                }
            }
        default:
            break
        }

        return nil
    }

    private func conditionFieldTitle(_ field: RuleConditionField) -> String {
        switch field {
        case .host: return L10n.rulesetsExprFieldHost
        case .uri: return L10n.rulesetsExprFieldURI
        case .path: return L10n.rulesetsExprFieldPath
        case .method: return L10n.rulesetsExprFieldMethod
        case .query: return L10n.rulesetsExprFieldQuery
        case .country: return L10n.rulesetsExprFieldCountry
        case .sourceIP: return L10n.rulesetsExprFieldSourceIP
        case .userAgent: return L10n.rulesetsExprFieldUserAgent
        }
    }

    private func conditionOperatorTitle(_ op: RuleConditionOperator, field: RuleConditionField) -> String {
        switch (field, op) {
        case (_, .eq): return L10n.rulesetsOperatorContextIsEqualTo
        case (_, .ne): return L10n.rulesetsOperatorContextDoesNotEqual
        case (_, .in): return L10n.rulesetsOperatorContextIsIn
        case (.host, .contains), (.uri, .contains), (.path, .contains), (.query, .contains), (.userAgent, .contains):
            return L10n.rulesetsOperatorContextContains
        case (_, .startsWith): return L10n.rulesetsOperatorContextStartsWith
        case (_, .endsWith): return L10n.rulesetsOperatorContextEndsWith
        case (_, .matches): return L10n.rulesetsOperatorContextMatchesRegex
        default: return op.rawValue
        }
    }

    private func conditionFieldGroupTitle(_ group: RuleConditionFieldGroup) -> String {
        switch group {
        case .recommended:
            return L10n.rulesetsConditionFieldGroupRecommended
        case .request:
            return L10n.rulesetsConditionFieldGroupRequest
        case .client:
            return L10n.rulesetsConditionFieldGroupClient
        case .geography:
            return L10n.rulesetsConditionFieldGroupGeography
        case .all:
            return ""
        }
    }

    private func isValidIPOrCIDR(_ raw: String) -> Bool {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }

        if let ipv4 = IPv4Address(trimmed), ipv4.rawValue.count == 4 {
            return true
        }
        if let ipv6 = IPv6Address(trimmed), ipv6.rawValue.count == 16 {
            return true
        }

        let parts = trimmed.split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return false }

        let base = String(parts[0])
        let prefixRaw = String(parts[1])
        guard let prefix = Int(prefixRaw) else { return false }

        if let ipv4 = IPv4Address(base), ipv4.rawValue.count == 4 {
            return (0...32).contains(prefix)
        }
        if let ipv6 = IPv6Address(base), ipv6.rawValue.count == 16 {
            return (0...128).contains(prefix)
        }

        return false
    }

    private func insertExpressionSnippet(_ snippet: String) {
        recordRecentExpressionInsertion(snippet)

        let trimmed = expression.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            expression = snippet
            expressionSelection = NSRange(location: (snippet as NSString).length, length: 0)
            return
        }

        var insertion = snippet
        let context = insertionContext()
        if context.needsLeadingSpace { insertion = " " + insertion }
        if context.needsTrailingSpace { insertion += " " }
        replaceSelection(with: insertion)
    }

    private func selectedCountryBinding() -> Binding<String> {
        Binding(
            get: {
                guard let rowID = countrySelectionRowID,
                      let index = conditionRows.firstIndex(where: { $0.id == rowID })
                else { return "" }
                return conditionRows[index].value
            },
            set: { newValue in
                guard let rowID = countrySelectionRowID,
                      let index = conditionRows.firstIndex(where: { $0.id == rowID })
                else { return }
                conditionRows[index].value = newValue
            }
        )
    }

    private func openCountrySelector(for rowID: UUID) {
        countrySelectionRowID = rowID
        showCountrySelector = true
    }

    private func reorderConditionRows(draggedID: UUID, targetID: UUID) {
        guard draggedID != targetID,
              let sourceIndex = conditionRows.firstIndex(where: { $0.id == draggedID }),
              let targetIndex = conditionRows.firstIndex(where: { $0.id == targetID })
        else { return }

        let item = conditionRows.remove(at: sourceIndex)
        let destinationIndex = targetIndex > sourceIndex ? targetIndex - 1 : targetIndex
        conditionRows.insert(item, at: destinationIndex)
        dragTargetConditionRowID = nil
    }

    private func clearAllConditionRows() {
        conditionRows = [.init()]
        regexTestInputs.removeAll()
        dragTargetConditionRowID = nil
        normalizeConditionRowsForPhase()
    }

    private func normalizeConditionRowsForPhase() {
        let available = RuleConditionField.availableFields(for: phase)
        guard let fallbackField = available.first else { return }

        if conditionRows.isEmpty {
            conditionRows = [.init(field: fallbackField.rawValue)]
            return
        }

        for index in conditionRows.indices {
            if !available.contains(where: { $0.rawValue == conditionRows[index].field }) {
                conditionRows[index].field = fallbackField.rawValue
            }

            let ops = RuleConditionOperator.options(for: conditionRows[index].field)
            if !ops.contains(where: { $0.rawValue == conditionRows[index].op }) {
                conditionRows[index].op = ops.first?.rawValue ?? RuleConditionOperator.eq.rawValue
            }
        }
    }

    private func countryDisplayText(for code: String) -> String {
        guard !code.isEmpty else { return L10n.rulesetsOriginConditionValueAny }
        guard let item = RuleConditionValueOptions.countryOptions.first(where: { $0.code == code }) else {
            return code
        }
        return L10n.rulesetsCountryDisplay(item.code, item.name)
    }

    private func insertExpressionToken(_ token: String) {
        recordRecentExpressionInsertion(token)

        if token == "()" {
            replaceSelection(with: "()", cursorOffset: 1)
            return
        }

        if token == ")" {
            replaceSelection(with: ")")
            return
        }

        if token == "(" {
            var insertion = "("
            let context = insertionContext()
            if context.needsLeadingSpace {
                insertion = " " + insertion
            }
            if context.needsTrailingSpace {
                insertion += " "
            }
            replaceSelection(with: insertion)
            return
        }

        var insertion = token
        let context = insertionContext()
        if context.needsLeadingSpace {
            insertion = " " + insertion
        }
        if context.needsTrailingSpace {
            insertion += " "
        }
        replaceSelection(with: insertion)
    }

    private func replaceSelection(with replacement: String, cursorOffset: Int? = nil) {
        let safeRange = clampedSelection(in: expression)
        let text = expression as NSString
        expression = text.replacingCharacters(in: safeRange, with: replacement)
        let offset = cursorOffset ?? (replacement as NSString).length
        expressionSelection = NSRange(location: safeRange.location + offset, length: 0)
    }

    private func clampedSelection(in text: String) -> NSRange {
        let length = (text as NSString).length
        let location = min(max(expressionSelection.location, 0), length)
        let maxLength = max(0, length - location)
        let selectedLength = min(max(expressionSelection.length, 0), maxLength)
        return NSRange(location: location, length: selectedLength)
    }

    private func insertionContext() -> (needsLeadingSpace: Bool, needsTrailingSpace: Bool) {
        let safeRange = clampedSelection(in: expression)
        let text = expression as NSString
        let length = text.length

        let previousChar: Character? = {
            guard safeRange.location > 0 else { return nil }
            return UnicodeScalar(text.character(at: safeRange.location - 1)).map(Character.init) ?? " "
        }()

        let nextChar: Character? = {
            guard safeRange.location < length else { return nil }
            return UnicodeScalar(text.character(at: safeRange.location)).map(Character.init) ?? " "
        }()

        let needsLeadingSpace = {
            guard let previousChar else { return false }
            return !previousChar.isWhitespace && previousChar != "(" && previousChar != "["
        }()

        let needsTrailingSpace = {
            guard let nextChar else { return false }
            return !nextChar.isWhitespace && nextChar != ")" && nextChar != "]"
        }()

        return (needsLeadingSpace, needsTrailingSpace)
    }

    private func recordRecentExpressionInsertion(_ raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        recentExpressionInsertions.removeAll(where: { $0 == trimmed })
        recentExpressionInsertions.insert(trimmed, at: 0)
        if recentExpressionInsertions.count > 5 {
            recentExpressionInsertions = Array(recentExpressionInsertions.prefix(5))
        }
    }

    private func recentInsertionTitle(_ raw: String) -> String {
        let compact = raw.replacingOccurrences(of: "\n", with: " ")
        if compact.count <= 30 { return compact }
        return String(compact.prefix(30)) + "..."
    }

    private func buildActionParameters() -> [String: RulesetJSONValue]? {
        if isOriginRouteMode {
            return buildOriginRouteActionParameters()
        }
        if isTransformRewriteMode {
            return buildTransformRewriteActionParameters()
        }
        if isRedirectMode {
            return buildRedirectActionParameters()
        }
        if isServeErrorMode {
            return buildServeErrorActionParameters()
        }
        if isCompressMode {
            return buildCompressActionParameters()
        }
        if isConfigMode {
            return buildConfigActionParameters()
        }
        if isCacheSettingsMode {
            return buildCacheSettingsActionParameters()
        }
        if isWAFBlockMode {
            return buildWAFBlockActionParameters()
        }
        if isWAFSkipMode {
            return buildWAFSkipActionParameters()
        }
        return parsedActionParameters
    }

    private func buildTransformRewriteActionParameters() -> [String: RulesetJSONValue]? {
        let trimmedPath = rewritePathValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedQuery = rewriteQueryValue.trimmingCharacters(in: .whitespacesAndNewlines)

        var result: [String: RulesetJSONValue] = [:]

        var uriObject: [String: RulesetJSONValue] = [:]
        if !trimmedPath.isEmpty {
            uriObject["path"] = .object(["value": .string(trimmedPath)])
        }
        if !trimmedQuery.isEmpty {
            uriObject["query"] = .object(["value": .string(trimmedQuery)])
        }
        if !uriObject.isEmpty {
            result["uri"] = .object(uriObject)
        }

        var headersObject: [String: RulesetJSONValue] = [:]
        for row in headerRewrites {
            let name = row.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { continue }

            if row.operation == "remove" {
                headersObject[name] = .object(["operation": .string("remove")])
            } else {
                let value = row.value.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !value.isEmpty else { continue }
                headersObject[name] = .object([
                    "operation": .string("set"),
                    "value": .string(value),
                ])
            }
        }
        if !headersObject.isEmpty {
            result["headers"] = .object(headersObject)
        }

        return result.isEmpty ? nil : result
    }

    private func buildOriginRouteActionParameters() -> [String: RulesetJSONValue]? {
        let trimmedOriginHost = originHost.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedOriginPort = originPort.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedHostHeader = hostHeader.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedSNI = sniValue.trimmingCharacters(in: .whitespacesAndNewlines)

        var result: [String: RulesetJSONValue] = [:]
        var originObject: [String: RulesetJSONValue] = [:]

        let includeOriginHost = overrideDNSRecord || originTemplate == .changeOriginHost || originTemplate == .custom
        let includeOriginPort = overrideDestinationPort || originTemplate == .changePort || originTemplate == .changeOriginHost || originTemplate == .custom
        let includeHostHeader = overrideHostHeader || originTemplate == .overrideHostHeader || originTemplate == .custom
        let includeSNI = overrideSNI || originTemplate == .overrideSNI || originTemplate == .custom

        if includeOriginHost && !trimmedOriginHost.isEmpty {
            originObject["host"] = .string(trimmedOriginHost)
        }

        if includeOriginPort, let port = Int(trimmedOriginPort), port > 0 {
            originObject["port"] = .number(Double(port))
        }

        if !originObject.isEmpty {
            result["origin"] = .object(originObject)
        }

        if includeHostHeader && !trimmedHostHeader.isEmpty {
            result["host_header"] = .string(trimmedHostHeader)
        }

        if includeSNI && !trimmedSNI.isEmpty {
            result["sni"] = .object(["value": .string(trimmedSNI)])
        }

        return result.isEmpty ? nil : result
    }

    private func populateOriginRouteFields(from actionParameters: [String: RulesetJSONValue]?) {
        guard let actionParameters else { return }

        if case .object(let originObject)? = actionParameters["origin"] {
            if case .string(let host)? = originObject["host"] {
                originHost = host
            }
            if case .number(let port)? = originObject["port"] {
                originPort = String(Int(port))
            }
        }

        if case .string(let value)? = actionParameters["host_header"] {
            hostHeader = value
            overrideHostHeader = true
        }

        if case .object(let sniObject)? = actionParameters["sni"],
           case .string(let value)? = sniObject["value"] {
            sniValue = value
            overrideSNI = true
        }

        if !originHost.isEmpty { overrideDNSRecord = true }
        if !originPort.isEmpty { overrideDestinationPort = true }
    }

    private func deriveOriginTemplate(from actionParameters: [String: RulesetJSONValue]?) -> OriginRuleTemplate {
        guard let actionParameters else { return .changePort }

        let hasHost: Bool = {
            if case .object(let origin)? = actionParameters["origin"], case .string? = origin["host"] { return true }
            return false
        }()

        let hasPort: Bool = {
            if case .object(let origin)? = actionParameters["origin"], case .number? = origin["port"] { return true }
            return false
        }()

        let hasHostHeader: Bool = {
            if case .string? = actionParameters["host_header"] { return true }
            return false
        }()

        let hasSNI: Bool = {
            if case .object(let sni)? = actionParameters["sni"], case .string? = sni["value"] { return true }
            return false
        }()

        if hasPort && !hasHost && !hasHostHeader && !hasSNI {
            return .changePort
        }
        if hasHost && !hasHostHeader && !hasSNI {
            return .changeOriginHost
        }
        if hasHostHeader && !hasSNI && !hasHost {
            return .overrideHostHeader
        }
        if hasSNI && !hasHostHeader && !hasHost {
            return .overrideSNI
        }
        return .custom
    }

    private func populateTransformRewriteFields(from actionParameters: [String: RulesetJSONValue]?) {
        guard let actionParameters else { return }

        if case .object(let uriObject)? = actionParameters["uri"] {
            if case .object(let pathObject)? = uriObject["path"],
               case .string(let value)? = pathObject["value"] {
                rewritePathValue = value
            }

            if case .object(let queryObject)? = uriObject["query"],
               case .string(let value)? = queryObject["value"] {
                rewriteQueryValue = value
            }
        }

        if case .object(let headersObject)? = actionParameters["headers"] {
            var rows: [HeaderRewriteRow] = []
            for (name, configValue) in headersObject {
                guard case .object(let config) = configValue else { continue }
                let operation: String = {
                    if case .string(let v)? = config["operation"] { return v }
                    return "set"
                }()

                let value: String = {
                    if case .string(let v)? = config["value"] { return v }
                    return ""
                }()

                rows.append(.init(name: name, operation: operation == "remove" ? "remove" : "set", value: value))
            }
            headerRewrites = rows.sorted(by: { $0.name < $1.name })
        }
    }

    private func actionHint(_ action: String) -> String {
        switch action {
        case "block": return L10n.rulesetsActionBlockHint
        case "challenge", "js_challenge", "managed_challenge": return L10n.rulesetsActionChallengeHint
        case "log": return L10n.rulesetsActionLogHint
        case "skip": return L10n.rulesetsActionSkipHint
        case "route": return L10n.rulesetsActionRouteHint
        case "rewrite": return L10n.rulesetsActionRewriteHint
        case "redirect": return L10n.rulesetsActionRedirectHint
        case "set_config": return L10n.rulesetsActionConfigHint
        case "set_cache_settings": return L10n.rulesetsActionCacheHint
        case "compress_response": return L10n.rulesetsActionCompressHint
        case "serve_error": return L10n.rulesetsActionServeErrorHint
        default: return L10n.rulesetsActionGenericHint
        }
    }

    // MARK: - Redirect Form

    @ViewBuilder
    private var redirectFormSections: some View {
        Section {
            Toggle(L10n.rulesetsRedirectUseExpression, isOn: $redirectUseExpression)

            if redirectUseExpression {
                TextField(L10n.rulesetsRedirectExpressionPlaceholder, text: $redirectTargetURL, axis: .vertical)
                    .lineLimit(2...4)
                    .font(.footnote.monospaced())
                    .platformTextInputAutocapitalizationNever()
                    .autocorrectionDisabled(true)
            } else {
                TextField(L10n.rulesetsRedirectURLPlaceholder, text: $redirectTargetURL)
                    .platformTextInputAutocapitalizationNever()
                    .autocorrectionDisabled(true)
                    .platformKeyboardTypeURL()
            }
        } header: {
            Text(L10n.rulesetsRedirectTargetURL)
        } footer: {
            Text(redirectUseExpression ? L10n.rulesetsRedirectExpressionHint : L10n.rulesetsRedirectURLHint)
        }

        Section {
            Picker(L10n.rulesetsRedirectStatusCode, selection: $redirectStatusCode) {
                Text("301 – \(L10n.rulesetsRedirectPermanent)").tag(301)
                Text("302 – \(L10n.rulesetsRedirectTemporary)").tag(302)
                Text("307 – \(L10n.rulesetsRedirectTemporaryStrict)").tag(307)
                Text("308 – \(L10n.rulesetsRedirectPermanentStrict)").tag(308)
            }

            Toggle(L10n.rulesetsRedirectPreserveQuery, isOn: $redirectPreserveQueryString)
        } header: {
            Text(L10n.rulesetsRedirectOptions)
        }
    }

    private func buildRedirectActionParameters() -> [String: RulesetJSONValue]? {
        let trimmedURL = redirectTargetURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedURL.isEmpty else { return nil }

        var targetURL: [String: RulesetJSONValue] = [:]
        if redirectUseExpression {
            targetURL["expression"] = .string(trimmedURL)
        } else {
            targetURL["value"] = .string(trimmedURL)
        }

        let fromValue: [String: RulesetJSONValue] = [
            "target_url": .object(targetURL),
            "status_code": .number(Double(redirectStatusCode)),
            "preserve_query_string": .bool(redirectPreserveQueryString),
        ]

        return ["from_value": .object(fromValue)]
    }

    private func populateRedirectFields(from actionParameters: [String: RulesetJSONValue]?) {
        guard let actionParameters,
              case .object(let fromValue)? = actionParameters["from_value"] else { return }

        if case .object(let targetURL)? = fromValue["target_url"] {
            if case .string(let expr)? = targetURL["expression"] {
                redirectTargetURL = expr
                redirectUseExpression = true
            } else if case .string(let val)? = targetURL["value"] {
                redirectTargetURL = val
                redirectUseExpression = false
            }
        }

        if case .number(let code)? = fromValue["status_code"] {
            redirectStatusCode = Int(code)
        }

        if case .bool(let preserve)? = fromValue["preserve_query_string"] {
            redirectPreserveQueryString = preserve
        }
    }

    // MARK: - Serve Error Form

    @ViewBuilder
    private var serveErrorFormSections: some View {
        Section {
            TextField(L10n.serveErrorContentPlaceholder, text: $serveErrorContent, axis: .vertical)
                .lineLimit(4...12)
                .font(.footnote.monospaced())
                .platformTextInputAutocapitalizationNever()
                .autocorrectionDisabled(true)
        } header: {
            Text(L10n.serveErrorContent)
        } footer: {
            Text(L10n.serveErrorContentHint)
        }

        Section {
            Picker(L10n.serveErrorContentType, selection: $serveErrorContentType) {
                Text(L10n.contentTypeTextHTML).tag("text/html")
                Text(L10n.contentTypeTextPlain).tag("text/plain")
                Text(L10n.contentTypeApplicationJSON).tag("application/json")
                Text(L10n.contentTypeTextXML).tag("text/xml")
            }
        }

        Section {
            Picker(L10n.serveErrorStatusCode, selection: $serveErrorStatusCode) {
                ForEach([400, 403, 404, 500, 502, 503, 504], id: \.self) { code in
                    Text("\(code)").tag(code)
                }
            }
        } footer: {
            Text(L10n.serveErrorStatusCodeHint)
        }
    }

    private func buildServeErrorActionParameters() -> [String: RulesetJSONValue]? {
        let trimmedContent = serveErrorContent.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedContent.isEmpty else { return nil }

        return [
            "content": .string(trimmedContent),
            "content_type": .string(serveErrorContentType),
            "status_code": .number(Double(serveErrorStatusCode)),
        ]
    }

    private func populateServeErrorFields(from actionParameters: [String: RulesetJSONValue]?) {
        guard let actionParameters else { return }

        if case .string(let content) = actionParameters["content"] {
            serveErrorContent = content
        }
        if case .string(let contentType) = actionParameters["content_type"] {
            serveErrorContentType = contentType
        }
        if case .number(let code) = actionParameters["status_code"] {
            serveErrorStatusCode = Int(code)
        }
    }

    // MARK: - Compress Response Form

    @ViewBuilder
    private var compressFormSections: some View {
        Section {
            ForEach(["gzip", "brotli", "zstd", "none", "auto", "default"], id: \.self) { algo in
                Toggle(algo, isOn: Binding(
                    get: { compressAlgorithms.contains(algo) },
                    set: { isOn in
                        if isOn {
                            compressAlgorithms.insert(algo)
                        } else {
                            compressAlgorithms.remove(algo)
                        }
                    }
                ))
            }
        } header: {
            Text(L10n.compressAlgorithms)
        } footer: {
            Text(L10n.compressAlgorithmsHint)
        }
    }

    private func buildCompressActionParameters() -> [String: RulesetJSONValue]? {
        guard !compressAlgorithms.isEmpty else { return nil }

        let ordered = ["gzip", "brotli", "zstd"]
        let tail = ["none", "auto", "default"]
        var algorithms: [RulesetJSONValue] = []
        for algo in ordered where compressAlgorithms.contains(algo) {
            algorithms.append(.object(["name": .string(algo)]))
        }
        for algo in tail where compressAlgorithms.contains(algo) {
            algorithms.append(.object(["name": .string(algo)]))
        }

        return ["algorithms": .array(algorithms)]
    }

    private func populateCompressFields(from actionParameters: [String: RulesetJSONValue]?) {
        guard let actionParameters,
              case .array(let algorithms) = actionParameters["algorithms"] else { return }

        compressAlgorithms = []
        for item in algorithms {
            if case .object(let dict) = item,
               case .string(let name) = dict["name"] {
                compressAlgorithms.insert(name)
            }
        }
    }

    // MARK: - Configuration Rules Form

    @ViewBuilder
    private var configFormSections: some View {
        Section {
            optionalBoolToggle(L10n.configAutomaticHTTPSRewrites, binding: $configAutomaticHTTPSRewrites)
            optionalBoolToggle(L10n.configBIC, binding: $configBIC)
            optionalBoolToggle(L10n.configEmailObfuscation, binding: $configEmailObfuscation)
            optionalBoolToggle(L10n.configHotlinkProtection, binding: $configHotlinkProtection)
            optionalBoolToggle(L10n.configRocketLoader, binding: $configRocketLoader)
            optionalBoolToggle(L10n.configOpportunisticEncryption, binding: $configOpportunisticEncryption)
            optionalBoolToggle(L10n.configFonts, binding: $configFonts)
            optionalBoolToggle(L10n.configDisableRUM, binding: $configDisableRUM)
            optionalBoolToggle(L10n.configDisableZaraz, binding: $configDisableZaraz)
        } header: {
            Text(L10n.configBooleanSettings)
        } footer: {
            Text(L10n.configBooleanSettingsHint)
        }

        Section {
            optionalStringPicker(L10n.configSecurityLevel, selection: $configSecurityLevel, options: [
                ("off", L10n.securityLevelOff), ("essentially_off", L10n.securityLevelEssentiallyOff), ("under_attack", L10n.securityLevelUnderAttack),
            ])
            optionalStringPicker(L10n.configSSL, selection: $configSSL, options: [
                ("off", L10n.sslModeOff), ("flexible", L10n.sslModeFlexible), ("full", L10n.sslModeFull), ("strict", L10n.sslModeStrict), ("origin_pull", L10n.sslModeOriginPull),
            ])
            optionalStringPicker(L10n.configPolish, selection: $configPolish, options: [
                ("off", L10n.polishModeOff), ("lossless", L10n.polishModeLossless), ("lossy", L10n.polishModeLossy), ("webp", L10n.polishModeWebP),
            ])
            optionalStringPicker(L10n.configMinTLSVersion, selection: $configMinTLSVersion, options: [
                ("1.0", L10n.tlsVersion10), ("1.1", L10n.tlsVersion11), ("1.2", L10n.tlsVersion12), ("1.3", L10n.tlsVersion13),
            ])
        } header: {
            Text(L10n.configAdvancedSettings)
        }
    }

    private func optionalBoolToggle(_ label: String, binding: Binding<Bool?>) -> some View {
        HStack {
            Text(label)
            Spacer()
            Picker("", selection: binding) {
                Text(L10n.nonePlaceholder).tag(Bool?.none)
                Text(L10n.commonOn).tag(Bool?.some(true))
                Text(L10n.commonOff).tag(Bool?.some(false))
            }
            .pickerStyle(.segmented)
            .frame(width: 140)
        }
    }

    private func optionalStringPicker(_ label: String, selection: Binding<String?>, options: [(String, String)]) -> some View {
        Picker(label, selection: selection) {
            Text(L10n.nonePlaceholder).tag(String?.none)
            ForEach(options, id: \.0) { value, display in
                Text(display).tag(String?.some(value))
            }
        }
    }

    private func buildConfigActionParameters() -> [String: RulesetJSONValue]? {
        var result: [String: RulesetJSONValue] = [:]

        let boolMappings: [(Bool?, String)] = [
            (configAutomaticHTTPSRewrites, "automatic_https_rewrites"),
            (configBIC, "bic"),
            (configEmailObfuscation, "email_obfuscation"),
            (configHotlinkProtection, "hotlink_protection"),
            (configRocketLoader, "rocket_loader"),
            (configOpportunisticEncryption, "opportunistic_encryption"),
            (configFonts, "fonts"),
            (configDisableRUM, "disable_rum"),
            (configDisableZaraz, "disable_zaraz"),
        ]
        for (value, key) in boolMappings {
            if let value { result[key] = .bool(value) }
        }

        let stringMappings: [(String?, String)] = [
            (configSecurityLevel, "security_level"),
            (configSSL, "ssl"),
            (configPolish, "polish"),
            (configMinTLSVersion, "min_tls_version"),
        ]
        for (value, key) in stringMappings {
            if let value { result[key] = .string(value) }
        }

        return result.isEmpty ? nil : result
    }

    private func populateConfigFields(from actionParameters: [String: RulesetJSONValue]?) {
        guard let actionParameters else { return }

        if case .bool(let val) = actionParameters["automatic_https_rewrites"] { configAutomaticHTTPSRewrites = val }
        if case .bool(let val) = actionParameters["bic"] { configBIC = val }
        if case .bool(let val) = actionParameters["email_obfuscation"] { configEmailObfuscation = val }
        if case .bool(let val) = actionParameters["hotlink_protection"] { configHotlinkProtection = val }
        if case .bool(let val) = actionParameters["rocket_loader"] { configRocketLoader = val }
        if case .bool(let val) = actionParameters["opportunistic_encryption"] { configOpportunisticEncryption = val }
        if case .bool(let val) = actionParameters["fonts"] { configFonts = val }
        if case .bool(let val) = actionParameters["disable_rum"] { configDisableRUM = val }
        if case .bool(let val) = actionParameters["disable_zaraz"] { configDisableZaraz = val }

        if case .string(let val) = actionParameters["security_level"] { configSecurityLevel = val }
        if case .string(let val) = actionParameters["ssl"] { configSSL = val }
        if case .string(let val) = actionParameters["polish"] { configPolish = val }
        if case .string(let val) = actionParameters["min_tls_version"] { configMinTLSVersion = val }
    }

    // MARK: - Cache Settings Form

    @ViewBuilder
    private var cacheSettingsFormSections: some View {
        Section {
            optionalBoolToggle(L10n.cacheEligibility, binding: $cacheEnabled)
        } header: {
            Text(L10n.cacheCacheControl)
        }

        Section {
            Picker(L10n.cacheEdgeTTLMode, selection: $edgeTTLMode) {
                Text(L10n.cacheModeRespectOrigin).tag("respect_origin")
                Text(L10n.cacheModeOverrideOrigin).tag("override_origin")
                Text(L10n.cacheModeBypassByDefault).tag("bypass_by_default")
            }
            if edgeTTLMode == "override_origin" || edgeTTLMode == "bypass_by_default" {
                TextField(L10n.cacheTTLSeconds, text: $edgeTTLDefault)
                    .platformKeyboardTypeNumberPad()
            }
        } header: {
            Text(L10n.cacheEdgeTTL)
        }

        Section {
            Picker(L10n.cacheBrowserTTLMode, selection: $browserTTLMode) {
                Text(L10n.cacheModeRespectOrigin).tag("respect_origin")
                Text(L10n.cacheModeOverrideOrigin).tag("override_origin")
                Text(L10n.cacheModeBypas).tag("bypass")
            }
            if browserTTLMode == "override_origin" {
                TextField(L10n.cacheTTLSeconds, text: $browserTTLDefault)
                    .platformKeyboardTypeNumberPad()
            }
        } header: {
            Text(L10n.cacheBrowserTTL)
        }

        Section {
            optionalBoolToggle(L10n.cacheRespectStrongEtags, binding: $cacheRespectStrongEtags)
            optionalBoolToggle(L10n.cacheOriginErrorPagePassthru, binding: $cacheOriginErrorPagePassthru)
            optionalBoolToggle(L10n.cacheReserveEligible, binding: $cacheReserveEligible)
        } header: {
            Text(L10n.cacheAdvancedOptions)
        }
    }

    private func buildCacheSettingsActionParameters() -> [String: RulesetJSONValue]? {
        var result: [String: RulesetJSONValue] = [:]

        if let cacheEnabled {
            result["cache"] = .bool(cacheEnabled)
        }

        var edgeTTL: [String: RulesetJSONValue] = ["mode": .string(edgeTTLMode)]
        if let seconds = Int(edgeTTLDefault), seconds > 0 {
            edgeTTL["default"] = .number(Double(seconds))
        }
        if edgeTTLMode != "respect_origin" || edgeTTL.count > 1 {
            result["edge_ttl"] = .object(edgeTTL)
        }

        var browserTTL: [String: RulesetJSONValue] = ["mode": .string(browserTTLMode)]
        if let seconds = Int(browserTTLDefault), seconds > 0 {
            browserTTL["default"] = .number(Double(seconds))
        }
        if browserTTLMode != "respect_origin" || browserTTL.count > 1 {
            result["browser_ttl"] = .object(browserTTL)
        }

        if let val = cacheRespectStrongEtags { result["respect_strong_etags"] = .bool(val) }
        if let val = cacheOriginErrorPagePassthru { result["origin_error_page_passthru"] = .bool(val) }
        if let val = cacheReserveEligible { result["cache_reserve"] = .object(["eligible": .bool(val)]) }

        return result.isEmpty ? nil : result
    }

    private func populateCacheSettingsFields(from actionParameters: [String: RulesetJSONValue]?) {
        guard let actionParameters else { return }

        if case .bool(let val) = actionParameters["cache"] { cacheEnabled = val }

        if case .object(let edgeTTL) = actionParameters["edge_ttl"] {
            if case .string(let mode) = edgeTTL["mode"] { edgeTTLMode = mode }
            if case .number(let val) = edgeTTL["default"] { edgeTTLDefault = String(Int(val)) }
        }

        if case .object(let browserTTL) = actionParameters["browser_ttl"] {
            if case .string(let mode) = browserTTL["mode"] { browserTTLMode = mode }
            if case .number(let val) = browserTTL["default"] { browserTTLDefault = String(Int(val)) }
        }

        if case .bool(let val) = actionParameters["respect_strong_etags"] { cacheRespectStrongEtags = val }
        if case .bool(let val) = actionParameters["origin_error_page_passthru"] { cacheOriginErrorPagePassthru = val }

        if case .object(let reserve) = actionParameters["cache_reserve"],
           case .bool(let val) = reserve["eligible"] {
            cacheReserveEligible = val
        }
    }

    // MARK: - Rate Limit & WAF Specialized Forms

    @ViewBuilder
    private var rateLimitFormSections: some View {
        Section {
            ForEach([
                ("ip.src", String(localized: "ratelimit.char.ip", defaultValue: "客户端 IP (ip.src)")),
                ("cf.colo.id", String(localized: "ratelimit.char.colo", defaultValue: "数据中心节点 (cf.colo.id)")),
                ("http.host", String(localized: "ratelimit.char.host", defaultValue: "请求主机 (http.host)")),
            ], id: \.0) { key, title in
                Toggle(title, isOn: Binding(
                    get: { rateLimitCharacteristics.contains(key) },
                    set: { isOn in
                        if isOn {
                            rateLimitCharacteristics.insert(key)
                        } else if rateLimitCharacteristics.count > 1 {
                            rateLimitCharacteristics.remove(key)
                        }
                    }
                ))
            }
        } header: {
            Text(String(localized: "ratelimit.characteristics.title", defaultValue: "速率统计维度"))
        } footer: {
            Text(String(localized: "ratelimit.characteristics.hint", defaultValue: "Cloudflare 按所选维度聚合计算请求频率（至少保留一项）。"))
        }

        Section {
            LabeledContent(String(localized: "ratelimit.requestsPerPeriod", defaultValue: "周期内最大请求数")) {
                TextField("100", text: $rateLimitRequestsPerPeriod)
                    .multilineTextAlignment(.trailing)
                    .platformKeyboardTypeNumberPad()
                    .frame(maxWidth: 120)
            }

            Picker(String(localized: "ratelimit.period", defaultValue: "统计周期"), selection: $rateLimitPeriod) {
                Text("10s").tag(10)
                Text("1m (60s)").tag(60)
                Text("2m (120s)").tag(120)
                Text("5m (300s)").tag(300)
                Text("10m (600s)").tag(600)
                Text("1h (3600s)").tag(3600)
            }

            Picker(String(localized: "ratelimit.mitigationTimeout", defaultValue: "触发后处置时长"), selection: $rateLimitMitigationTimeout) {
                Text("10s").tag(10)
                Text("1m (60s)").tag(60)
                Text("5m (300s)").tag(300)
                Text("10m (600s)").tag(600)
                Text("1h (3600s)").tag(3600)
                Text("1d (86400s)").tag(86400)
            }

            Toggle(String(localized: "ratelimit.requestsToOrigin", defaultValue: "仅统计回源请求（忽略缓存命中）"), isOn: $rateLimitRequestsToOrigin)
        } header: {
            Text(String(localized: "ratelimit.threshold.title", defaultValue: "速率阈值与处置"))
        }
    }

    @ViewBuilder
    private var wafBlockFormSection: some View {
        Section {
            Toggle(String(localized: "waf.block.customResponse", defaultValue: "自定义拦截响应"), isOn: $wafBlockUseCustomResponse)

            if wafBlockUseCustomResponse {
                Picker(L10n.serveErrorStatusCode, selection: $wafBlockStatusCode) {
                    ForEach([400, 401, 403, 404, 429, 500, 502, 503], id: \.self) { code in
                        Text("\(code)").tag(code)
                    }
                }

                Picker(L10n.serveErrorContentType, selection: $wafBlockContentType) {
                    Text(L10n.contentTypeTextPlain).tag("text/plain")
                    Text(L10n.contentTypeApplicationJSON).tag("application/json")
                    Text(L10n.contentTypeTextHTML).tag("text/html")
                    Text(L10n.contentTypeTextXML).tag("text/xml")
                }

                TextField(L10n.serveErrorContentPlaceholder, text: $wafBlockContent, axis: .vertical)
                    .lineLimit(3...8)
                    .font(.footnote.monospaced())
                    .platformTextInputAutocapitalizationNever()
                    .autocorrectionDisabled(true)
            }
        } header: {
            Text(String(localized: "waf.block.responseSection", defaultValue: "拦截响应设置"))
        } footer: {
            Text(String(localized: "waf.block.responseHint", defaultValue: "默认返回 Cloudflare 标准拦截页；开启后可返回自定义状态码与响应正文。"))
        }
    }

    @ViewBuilder
    private var wafSkipFormSection: some View {
        Section {
            Toggle(String(localized: "waf.skip.currentRuleset", defaultValue: "跳过当前阶段剩余规则"), isOn: $wafSkipCurrentRuleset)
            Toggle(String(localized: "waf.skip.logging", defaultValue: "记录命中事件日志"), isOn: $wafSkipLogEnabled)
        } header: {
            Text(String(localized: "waf.skip.scopeSection", defaultValue: "跳过范围"))
        }

        Section {
            ForEach([
                ("http_ratelimit", L10n.rulesPhaseRateLimit),
                ("http_request_firewall_managed", String(localized: "waf.skip.phase.managed", defaultValue: "托管 WAF 规则 (Managed WAF)")),
                ("http_request_sbfm", String(localized: "waf.skip.phase.sbfm", defaultValue: "超级爬虫管理 (Super Bot Fight Mode)")),
            ], id: \.0) { phaseKey, title in
                Toggle(title, isOn: Binding(
                    get: { wafSkipPhases.contains(phaseKey) },
                    set: { isOn in
                        if isOn { wafSkipPhases.insert(phaseKey) } else { wafSkipPhases.remove(phaseKey) }
                    }
                ))
            }
        } header: {
            Text(String(localized: "waf.skip.phasesSection", defaultValue: "跳过的后续规则阶段 (Phases)"))
        }

        Section {
            ForEach([
                ("zoneLockdown", "Zone Lockdown"),
                ("uaBlock", "User Agent Blocking"),
                ("bic", "Browser Integrity Check"),
                ("hot", "Hotlink Protection"),
                ("securityLevel", "Security Level"),
                ("rateLimit", "Rate Limiting (Legacy)"),
                ("waf", "Managed Rules (Legacy)"),
            ], id: \.0) { prodKey, title in
                Toggle(title, isOn: Binding(
                    get: { wafSkipProducts.contains(prodKey) },
                    set: { isOn in
                        if isOn { wafSkipProducts.insert(prodKey) } else { wafSkipProducts.remove(prodKey) }
                    }
                ))
            }
        } header: {
            Text(String(localized: "waf.skip.productsSection", defaultValue: "跳过的安全产品 (Products)"))
        }
    }

    private func buildRateLimitObject() -> RulesetRateLimit {
        let chars = rateLimitCharacteristics.isEmpty ? ["ip.src", "cf.colo.id"] : Array(rateLimitCharacteristics).sorted()
        let reqs = max(Int(rateLimitRequestsPerPeriod.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 100, 1)
        return RulesetRateLimit(
            characteristics: chars,
            period: rateLimitPeriod,
            requestsPerPeriod: reqs,
            mitigationTimeout: rateLimitMitigationTimeout,
            countingExpression: nil,
            requestsToOrigin: rateLimitRequestsToOrigin ? true : nil
        )
    }

    private func populateRateLimitFields(from ratelimit: RulesetRateLimit) {
        if !ratelimit.characteristics.isEmpty {
            rateLimitCharacteristics = Set(ratelimit.characteristics)
        }
        rateLimitPeriod = ratelimit.period
        rateLimitRequestsPerPeriod = String(ratelimit.requestsPerPeriod)
        rateLimitMitigationTimeout = ratelimit.mitigationTimeout
        rateLimitRequestsToOrigin = ratelimit.requestsToOrigin ?? false
    }

    private func buildWAFBlockActionParameters() -> [String: RulesetJSONValue]? {
        guard wafBlockUseCustomResponse else { return nil }
        let trimmed = wafBlockContent.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return [
            "response": .object([
                "status_code": .number(Double(wafBlockStatusCode)),
                "content_type": .string(wafBlockContentType),
                "content": .string(trimmed),
            ]),
        ]
    }

    private func populateWAFBlockFields(from actionParameters: [String: RulesetJSONValue]?) {
        guard let actionParameters,
              case .object(let resp)? = actionParameters["response"] else {
            wafBlockUseCustomResponse = false
            return
        }
        wafBlockUseCustomResponse = true
        if case .number(let code)? = resp["status_code"] {
            wafBlockStatusCode = Int(code)
        }
        if case .string(let ct)? = resp["content_type"] {
            wafBlockContentType = ct
        }
        if case .string(let content)? = resp["content"] {
            wafBlockContent = content
        }
    }

    private func buildWAFSkipActionParameters() -> [String: RulesetJSONValue]? {
        var result: [String: RulesetJSONValue] = [:]
        if wafSkipCurrentRuleset {
            result["ruleset"] = .string("current")
        }
        if !wafSkipPhases.isEmpty {
            result["phases"] = .array(wafSkipPhases.sorted().map { .string($0) })
        }
        if !wafSkipProducts.isEmpty {
            result["products"] = .array(wafSkipProducts.sorted().map { .string($0) })
        }
        if !wafSkipLogEnabled {
            result["logging"] = .object(["enabled": .bool(false)])
        }
        return result.isEmpty ? ["ruleset": .string("current")] : result
    }

    private func populateWAFSkipFields(from actionParameters: [String: RulesetJSONValue]?) {
        guard let actionParameters else { return }
        if case .string(let rs)? = actionParameters["ruleset"] {
            wafSkipCurrentRuleset = (rs == "current")
        } else {
            wafSkipCurrentRuleset = false
        }
        if case .array(let phases)? = actionParameters["phases"] {
            wafSkipPhases = Set(phases.compactMap {
                if case .string(let s) = $0 { return s }
                return nil
            })
        }
        if case .array(let products)? = actionParameters["products"] {
            wafSkipProducts = Set(products.compactMap {
                if case .string(let s) = $0 { return s }
                return nil
            })
        }
        if case .object(let logging)? = actionParameters["logging"],
           case .bool(let enabled)? = logging["enabled"] {
            wafSkipLogEnabled = enabled
        }
    }

    private func applyTemplateDefaults(_ template: OriginRuleTemplate) {
        switch template {
        case .changePort:
            overrideHostHeader = false
            overrideSNI = false
            overrideDNSRecord = false
            overrideDestinationPort = true
        case .changeOriginHost:
            overrideHostHeader = false
            overrideSNI = false
            overrideDNSRecord = true
            overrideDestinationPort = true
        case .overrideHostHeader:
            overrideHostHeader = true
            overrideSNI = false
            overrideDNSRecord = false
            overrideDestinationPort = false
        case .overrideSNI:
            overrideHostHeader = false
            overrideSNI = true
            overrideDNSRecord = false
            overrideDestinationPort = false
        case .custom:
            break
        }
    }
}

#Preview("Rule Edit") {
    NavigationStack {
        RuleEditView(
            title: "Create Rule",
            phase: "http_request_firewall_custom",
            initialRule: nil,
            onCreate: nil,
            onUpdate: nil,
            onCancel: {}
        )
    }
}
