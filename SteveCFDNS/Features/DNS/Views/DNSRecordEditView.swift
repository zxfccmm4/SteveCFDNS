import SwiftUI

// MARK: - DNS Record Edit View

struct DNSRecordEditView: View {

    @State private var viewModel: DNSRecordEditViewModel
    @Environment(\.dismiss) private var dismiss
    @AppStorage(DNSRecordPreferences.showSuggestionsKey) private var showSuggestions = DNSRecordPreferences.defaultShowSuggestions
    private let onSave: () -> Void
    @State private var showTypeChangeConfirmation = false
    @State private var successFeedback = 0
    @State private var errorFeedback = 0
    @State private var selectionFeedback = 0

    init(repository: DNSRecordRepository, record: DNSRecord? = nil, onSave: @escaping () -> Void) {
        _viewModel = State(initialValue: DNSRecordEditViewModel(repository: repository, record: record))
        self.onSave = onSave
    }

    var body: some View {
        Form {
            typeSection
            if viewModel.isChangingType {
                typeChangeNoticeSection
            }
            if showSuggestions && !viewModel.suggestions.isEmpty {
                suggestionsSection
            }
            recordSection
            optionsSection
        }
        .navigationTitle(viewModel.isEditing ? L10n.dnsEditTitle : L10n.dnsAddTitle)
        #if os(iOS) || os(visionOS)
        .platformNavigationTitleDisplayModeInline()
        #endif
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L10n.cancel) { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    if viewModel.isChangingType {
                        showTypeChangeConfirmation = true
                    } else {
                        commitSave()
                    }
                } label: {
                    if viewModel.isLoading {
                        ProgressView()
                    } else {
                        Text(saveButtonTitle)
                            .fontWeight(.semibold)
                    }
                }
                .disabled(!viewModel.canSubmit)
            }
        }
        .alert(L10n.error, isPresented: $viewModel.showError) {
            Button(L10n.ok) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .alert(L10n.dnsTypeChangeConfirmTitle, isPresented: $showTypeChangeConfirmation) {
            Button(L10n.dnsSaveReplacement, role: .destructive) { commitSave() }
            Button(L10n.cancel, role: .cancel) {}
        } message: {
            Text(L10n.dnsTypeChangeConfirmMessage)
        }
        .sensoryFeedback(.success, trigger: successFeedback)
        .sensoryFeedback(.error, trigger: errorFeedback)
        .sensoryFeedback(.selection, trigger: selectionFeedback)
    }

    // MARK: - Type

    private var typeSection: some View {
        Section(L10n.dnsRecordTypeSection) {
            Picker(L10n.dnsType, selection: $viewModel.selectedType) {
                ForEach(selectableTypes, id: \.self) { type in
                    HStack {
                        Image(systemName: type.iconName)
                        Text(type.rawValue)
                    }
                    .tag(type)
                }
            }
        }
    }

    // MARK: - Record

    private var recordSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 2) {
                TextField(L10n.dnsNamePlaceholder, text: $viewModel.name)
                    .autocorrectionDisabled()
                    #if os(iOS) || os(visionOS)
                    .platformTextInputAutocapitalizationNever()
                    #endif

                // Inline name preview — more visible than footer
                if let preview = viewModel.fullNamePreview {
                    namePreviewBadge(L10n.dnsNamePreview(preview), icon: "arrow.right.circle.fill", color: .accentColor)
                } else if viewModel.nameIsFullDomain {
                    namePreviewBadge(L10n.dnsNameFullDomainMode, icon: "checkmark.circle.fill", color: .secondary)
                } else if !viewModel.name.isEmpty {
                    Text(L10n.dnsNameInputHint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            TextField(contentPlaceholder, text: $viewModel.content)
                .font(.body.monospaced())
                .autocorrectionDisabled()
                #if os(iOS) || os(visionOS)
                .platformTextInputAutocapitalizationNever()
                #endif

            if let validationMessage = viewModel.validationMessage {
                Label(validationMessage, systemImage: "exclamationmark.circle.fill")
                    .font(.footnote)
                    .foregroundStyle(.orange)
            }

            if viewModel.showPriority {
                TextField(L10n.dnsPriorityPlaceholder, text: $viewModel.priority)
                    #if os(iOS) || os(visionOS)
                    .platformKeyboardTypeNumberPad()
                    #endif
            }

            TextField(L10n.dnsNotePlaceholder, text: $viewModel.comment)
        } header: {
            Text(L10n.dnsRecordInfoSection)
        }
    }

    private func namePreviewBadge(_ text: String, icon: String, color: Color) -> some View {
        Label(text, systemImage: icon)
            .font(.caption)
            .foregroundStyle(color)
            .padding(.top, 4)
    }

    // MARK: - Options

    private var optionsSection: some View {
        Section {
            Picker("TTL", selection: $viewModel.ttl) {
                ForEach(DNSRecordEditViewModel.ttlOptions, id: \.1) { option in
                    Text(option.0).tag(option.1)
                }
            }

            if viewModel.selectedType.supportsProxy {
                Toggle(L10n.dnsCloudflareProxy, isOn: $viewModel.proxied)
            }

            TextField(L10n.dnsTagsPlaceholder, text: $viewModel.tags)
                .autocorrectionDisabled()
                #if os(iOS) || os(visionOS)
                .platformTextInputAutocapitalizationNever()
                #endif
        } header: {
            Text(L10n.dnsOptionsSection)
        } footer: {
            Text(L10n.dnsTagsFooter)
        }
    }

    // MARK: - Suggestions

    @State private var appliedSuggestionId: String?

    private var suggestionsSection: some View {
        Section {
            ForEach(viewModel.suggestions) { suggestion in
                DNSSuggestionRow(
                    suggestion: suggestion,
                    isApplied: appliedSuggestionId == suggestion.id
                ) {
                    applySuggestion(suggestion)
                }
            }
        } header: {
            Text(L10n.dnsSuggestionsSection)
        }
    }

    private func applySuggestion(_ suggestion: DNSSuggestion) {
        appliedSuggestionId = suggestion.id
        viewModel.applySuggestion(suggestion)
        selectionFeedback += 1
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            appliedSuggestionId = nil
        }
    }

    private var contentPlaceholder: String {
        switch viewModel.selectedType {
        case .A: L10n.dnsContentPlaceholderA
        case .AAAA: L10n.dnsContentPlaceholderAAAA
        case .CNAME: L10n.dnsContentPlaceholderCNAME
        case .MX: L10n.dnsContentPlaceholderMX
        case .TXT: L10n.dnsContentPlaceholderTXT
        case .NS: L10n.dnsContentPlaceholderNS
        case .unknown(let value) where value.uppercased() == "URL": L10n.dnsContentPlaceholderURL
        default: L10n.dnsContentPlaceholderDefault
        }
    }

    private var selectableTypes: [DNSRecordType] {
        let base: [DNSRecordType] = [.A, .AAAA, .CNAME, .MX, .TXT, .NS, .SRV, .CAA, .PTR]
        guard let current = viewModel.editingRecord?.type, !base.contains(current) else { return base }
        return [current] + base
    }

    private var typeChangeNoticeSection: some View {
        Section {
            Label(L10n.dnsTypeChangeNotice, systemImage: "exclamationmark.triangle.fill")
                .font(.footnote)
                .foregroundStyle(.orange)
                .symbolRenderingMode(.hierarchical)
        }
    }

    private var saveButtonTitle: String {
        viewModel.isChangingType ? L10n.dnsSaveReplacement : (viewModel.isEditing ? L10n.save : L10n.add)
    }

    private func commitSave() {
        Task {
            if await viewModel.save() {
                successFeedback += 1
                dismiss()
                onSave()
            } else if viewModel.showError {
                errorFeedback += 1
            }
        }
    }
}
#Preview("DNS Record Edit") {
    NavigationStack {
        DNSRecordEditView(
            repository: DNSRecordRepository(
                apiClient: CloudflareAPIClient(),
                zoneId: "preview-zone",
                cacheManager: CacheManager.shared
            ),
            onSave: {}
        )
    }
}
