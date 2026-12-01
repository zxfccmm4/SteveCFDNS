import Foundation
import Network
import SwiftUI
#if canImport(AppKit)
import AppKit
#endif
#if canImport(UIKit)
import UIKit
#endif

struct HeaderRewriteRow: Identifiable {
    let id: UUID
    var name: String
    var operation: String
    var value: String

    init(id: UUID = UUID(), name: String = "", operation: String = "set", value: String = "") {
        self.id = id
        self.name = name
        self.operation = operation
        self.value = value
    }
}

enum OriginRuleTemplate: CaseIterable {
    case changePort
    case changeOriginHost
    case overrideHostHeader
    case overrideSNI
    case custom

    var title: String {
        switch self {
        case .changePort: return L10n.rulesetsOriginTemplateChangePort
        case .changeOriginHost: return L10n.rulesetsOriginTemplateChangeHost
        case .overrideHostHeader: return L10n.rulesetsOriginTemplateHostHeader
        case .overrideSNI: return L10n.rulesetsOriginTemplateSNI
        case .custom: return L10n.rulesetsOriginTemplateCustom
        }
    }

    var showsDestinationHost: Bool {
        self == .changeOriginHost || self == .custom
    }

    var showsDestinationPort: Bool {
        self == .changePort || self == .changeOriginHost || self == .custom
    }

    var showsHostHeader: Bool {
        self == .overrideHostHeader || self == .custom
    }

    var showsSNI: Bool {
        self == .overrideSNI || self == .custom
    }
}

enum OriginMatchMode {
    case custom
    case allRequests
}

enum OriginExpressionInputMode {
    case visual
    case raw
}

struct OriginOverrideRow: View {
    let title: String
    let keepLabel: String
    let overrideLabel: String
    @Binding var isOverride: Bool
    @Binding var value: String
    let placeholder: String
    var lockOverride = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.medium))

            if lockOverride {
                Text(overrideLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Picker(title, selection: $isOverride) {
                    Text(keepLabel).tag(false)
                    Text(overrideLabel).tag(true)
                }
                .pickerStyle(.segmented)
            }

            if lockOverride || isOverride {
                TextField(placeholder, text: $value)
                    .platformTextInputAutocapitalizationNever()
                    .autocorrectionDisabled(true)
            }
        }
    }
}


enum RegexTestResult {
    case matched
    case notMatched
    case invalidPattern
}

struct CountrySelectorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedCode: String
    let countries: [RuleConditionValueOptions.CountryOption]
    let commonCountryCodes: [String]

    @State private var searchText = ""

    private var filteredCountries: [RuleConditionValueOptions.CountryOption] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return countries }
        return countries.filter {
            $0.code.localizedCaseInsensitiveContains(query)
                || $0.name.localizedCaseInsensitiveContains(query)
        }
    }

    private var commonCountries: [RuleConditionValueOptions.CountryOption] {
        let set = Set(commonCountryCodes)
        return filteredCountries.filter { set.contains($0.code) }
    }

    private var otherCountries: [RuleConditionValueOptions.CountryOption] {
        let set = Set(commonCountryCodes)
        return filteredCountries.filter { !set.contains($0.code) }
    }

    var body: some View {
        List {
            Section {
                Button {
                    selectedCode = ""
                    dismiss()
                } label: {
                    HStack {
                        Text(L10n.rulesetsOriginConditionValueAny)
                        Spacer()
                        if selectedCode.isEmpty {
                            Image(systemName: "checkmark")
                                .foregroundStyle(.tint)
                        }
                    }
                }
            }

            if !commonCountries.isEmpty {
                Section(L10n.rulesetsCountrySelectorCommon) {
                    ForEach(commonCountries) { item in
                        countryRow(item)
                    }
                }
            }

            Section(L10n.rulesetsCountrySelectorAll) {
                ForEach(otherCountries) { item in
                    countryRow(item)
                }
            }
        }
        .searchable(text: $searchText, prompt: L10n.rulesetsCountrySelectorSearchPrompt)
        .navigationTitle(L10n.rulesetsCountrySelectorTitle)
        .platformNavigationTitleDisplayModeInline()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L10n.cancel) { dismiss() }
            }
        }
        #if os(macOS)
        .frame(minWidth: 380, minHeight: 460)
        #endif
    }

    @ViewBuilder
    private func countryRow(_ item: RuleConditionValueOptions.CountryOption) -> some View {
        Button {
            selectedCode = item.code
            dismiss()
        } label: {
            HStack {
                Text(L10n.rulesetsCountryDisplay(item.code, item.name))
                Spacer()
                if selectedCode == item.code {
                    Image(systemName: "checkmark")
                        .foregroundStyle(.tint)
                }
            }
        }
    }
}

struct ExpressionQuickSnippet: Identifiable {
    let id: String
    let title: String
    let value: String

    static func forPhase(_ phase: String?) -> [ExpressionQuickSnippet] {
        if phase == "http_request_origin" {
            return [
                .init(id: "path-admin", title: L10n.rulesetsExprSnippetPathAdmin, value: "http.request.uri.path starts_with \"/admin\""),
                .init(id: "host-eq", title: L10n.rulesetsExprSnippetHostEquals, value: "http.host eq \"example.com\""),
                .init(id: "method-get", title: L10n.rulesetsExprSnippetMethodGet, value: "http.request.method eq \"GET\""),
            ]
        }

        if phase == "http_request_transform" || phase == "http_request_late_transform" {
            return [
                .init(id: "path-api", title: L10n.rulesetsExprSnippetPathAPI, value: "http.request.uri.path starts_with \"/api/\""),
                .init(id: "query-lang", title: L10n.rulesetsExprSnippetQueryLang, value: "http.request.uri.query contains \"lang=\""),
                .init(id: "header-ua", title: L10n.rulesetsExprSnippetHeaderUA, value: "http.user_agent contains \"Mozilla\""),
            ]
        }

        return [
            .init(id: "ip-country", title: L10n.rulesetsExprSnippetCountry, value: "ip.geoip.country eq \"US\""),
            .init(id: "path-login", title: L10n.rulesetsExprSnippetPathLogin, value: "http.request.uri.path eq \"/login\""),
            .init(id: "method-post", title: L10n.rulesetsExprSnippetMethodPost, value: "http.request.method eq \"POST\""),
        ]
    }
}

struct ExpressionToken: Identifiable {
    let id = UUID()
    let title: String
    let token: String
}

struct ExpressionTokenRow: View {
    let title: String
    let tokens: [ExpressionToken]
    let onTap: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)

            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(tokens) { item in
                        Button(item.title) {
                            onTap(item.token)
                        }
                        .adaptiveBorderlessButtonStyle()
                        .controlSize(.small)
                    }
                }
                .padding(.vertical, 1)
            }
            .scrollIndicators(.hidden)
        }
    }
}

#if canImport(AppKit)
struct ExpressionTextView: NSViewRepresentable {
    @Binding var text: String
    @Binding var selectedRange: NSRange

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true

        let textView = NSTextView(frame: .zero)
        textView.delegate = context.coordinator
        textView.isEditable = true
        textView.isSelectable = true
        textView.isRichText = false
        textView.importsGraphics = false
        textView.allowsUndo = true
        textView.drawsBackground = false
        textView.backgroundColor = .clear
        textView.font = NSFont.monospacedSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        textView.textColor = .labelColor
        textView.textContainerInset = NSSize(width: 4, height: 8)
        textView.isHorizontallyResizable = false
        textView.isVerticallyResizable = true
        textView.maxSize = NSSize(
            width: CGFloat.greatestFiniteMagnitude,
            height: CGFloat.greatestFiniteMagnitude
        )
        textView.autoresizingMask = [.width]
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.containerSize = NSSize(
            width: 0,
            height: CGFloat.greatestFiniteMagnitude
        )
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isAutomaticDataDetectionEnabled = false
        textView.isAutomaticLinkDetectionEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.isContinuousSpellCheckingEnabled = false
        textView.isGrammarCheckingEnabled = false
        textView.string = text
        textView.setSelectedRange(clampedRange(selectedRange, for: text))

        scrollView.documentView = textView
        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        guard let textView = nsView.documentView as? NSTextView else { return }

        if textView.string != text {
            textView.string = text
        }

        let clamped = clampedRange(selectedRange, for: text)
        let current = textView.selectedRange()
        if current.location != clamped.location || current.length != clamped.length {
            textView.setSelectedRange(clamped)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    private func clampedRange(_ range: NSRange, for text: String) -> NSRange {
        let length = (text as NSString).length
        let location = min(max(range.location, 0), length)
        let selectedLength = min(max(range.length, 0), max(0, length - location))
        return NSRange(location: location, length: selectedLength)
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        private var parent: ExpressionTextView

        init(_ parent: ExpressionTextView) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            parent.text = textView.string
            parent.selectedRange = textView.selectedRange()
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            parent.selectedRange = textView.selectedRange()
        }
    }
}
#elseif canImport(UIKit)
struct ExpressionTextView: UIViewRepresentable {
    @Binding var text: String
    @Binding var selectedRange: NSRange

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.delegate = context.coordinator
        view.font = UIFont.monospacedSystemFont(ofSize: UIFont.preferredFont(forTextStyle: .body).pointSize, weight: .regular)
        view.autocorrectionType = .no
        view.autocapitalizationType = .none
        view.smartQuotesType = .no
        view.smartDashesType = .no
        view.smartInsertDeleteType = .no
        view.backgroundColor = .clear
        view.inputAssistantItem.leadingBarButtonGroups = []
        view.inputAssistantItem.trailingBarButtonGroups = []
        view.text = text
        view.selectedRange = selectedRange
        return view
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        if uiView.text != text {
            uiView.text = text
        }

        let clamped = clampedRange(selectedRange, for: text)
        if uiView.selectedRange.location != clamped.location || uiView.selectedRange.length != clamped.length {
            uiView.selectedRange = clamped
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    private func clampedRange(_ range: NSRange, for text: String) -> NSRange {
        let length = (text as NSString).length
        let location = min(max(range.location, 0), length)
        let selectedLength = min(max(range.length, 0), max(0, length - location))
        return NSRange(location: location, length: selectedLength)
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        private var parent: ExpressionTextView

        init(_ parent: ExpressionTextView) {
            self.parent = parent
        }

        func textViewDidChange(_ textView: UITextView) {
            parent.text = textView.text
            parent.selectedRange = textView.selectedRange
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            parent.selectedRange = textView.selectedRange
        }
    }
}
#else
struct ExpressionTextView: View {
    @Binding var text: String
    @Binding var selectedRange: NSRange

    var body: some View {
        TextEditor(text: $text)
            .font(.body.monospaced())
    }
}
#endif

enum RulesetActionParametersCodec {
    nonisolated static func encodeObject(_ object: [String: RulesetJSONValue]) -> String {
        guard let anyObject = toAny(object),
              JSONSerialization.isValidJSONObject(anyObject),
              let data = try? JSONSerialization.data(withJSONObject: anyObject, options: [.prettyPrinted, .sortedKeys]),
              let text = String(data: data, encoding: .utf8)
        else {
            return ""
        }
        return text
    }

    nonisolated static func decodeObject(from text: String) -> [String: RulesetJSONValue]? {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data),
              let object = json as? [String: Any]
        else {
            return nil
        }
        return fromAnyObject(object)
    }

    nonisolated private static func toAny(_ object: [String: RulesetJSONValue]) -> [String: Any]? {
        var result: [String: Any] = [:]
        for (key, value) in object {
            guard let converted = toAny(value) else { return nil }
            result[key] = converted
        }
        return result
    }

    nonisolated private static func toAny(_ value: RulesetJSONValue) -> Any? {
        switch value {
        case .string(let v): return v
        case .number(let v): return v
        case .bool(let v): return v
        case .null: return NSNull()
        case .array(let values):
            var output: [Any] = []
            for item in values {
                guard let converted = toAny(item) else { return nil }
                output.append(converted)
            }
            return output
        case .object(let object):
            return toAny(object)
        }
    }

    nonisolated private static func fromAnyObject(_ object: [String: Any]) -> [String: RulesetJSONValue] {
        var result: [String: RulesetJSONValue] = [:]
        for (key, value) in object {
            result[key] = fromAny(value)
        }
        return result
    }

nonisolated private static func fromAny(_ value: Any) -> RulesetJSONValue {
        if value is NSNull { return .null }
        if let v = value as? Bool { return .bool(v) }
        if let v = value as? String { return .string(v) }
        if let v = value as? Int { return .number(Double(v)) }
        if let v = value as? Double { return .number(v) }
        if let v = value as? [Any] { return .array(v.map(fromAny)) }
        if let v = value as? [String: Any] { return .object(fromAnyObject(v)) }
        return .null
    }
}
