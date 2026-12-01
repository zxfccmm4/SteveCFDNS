import SwiftUI

/// Native macOS grouped-form sheet for creating or editing a DNS record (reuses shared `DNSRecordEditViewModel`).
struct MacDNSRecordEditorSheet: View {
    private struct TTLOption: Identifiable, Hashable {
        let label: String
        let value: Int
        var id: Int { value }
    }

    @Environment(\.dismiss) private var dismiss
    @AppStorage(DNSRecordPreferences.showSuggestionsKey)
    private var showSuggestions = DNSRecordPreferences.defaultShowSuggestions

    @State private var viewModel: DNSRecordEditViewModel
    @State private var showTypeChangeConfirmation = false
    private let onSave: () -> Void

    private static let quickTypes: [DNSRecordType] = [.A, .AAAA, .CNAME, .TXT, .MX, .NS]
    private static let moreTypes: [DNSRecordType] = [.SRV, .CAA, .PTR, .HTTPS, .SVCB, .TLSA, .SPF, .URI]

    private static let quickTTLs: [TTLOption] = [
        .init(label: "Auto", value: 1),
        .init(label: "1m", value: 60),
        .init(label: "5m", value: 300),
        .init(label: "1h", value: 3600),
        .init(label: "1d", value: 86400),
    ]

    private static let moreTTLs: [TTLOption] = DNSRecordEditViewModel.ttlOptions
        .filter { option in !quickTTLs.contains(where: { $0.value == option.1 }) }
        .map { TTLOption(label: $0.0, value: $0.1) }

    init(
        repository: DNSRecordRepository,
        record: DNSRecord? = nil,
        onSave: @escaping () -> Void
    ) {
        _viewModel = State(initialValue: DNSRecordEditViewModel(repository: repository, record: record))
        self.onSave = onSave
    }

    private var selectedTTLOption: Binding<TTLOption> {
        Binding(
            get: {
                if let match = (Self.quickTTLs + Self.moreTTLs).first(where: { $0.value == viewModel.ttl }) {
                    return match
                }
                return TTLOption(label: "\(viewModel.ttl)s", value: viewModel.ttl)
            },
            set: { viewModel.ttl = $0.value }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(viewModel.isEditing ? L10n.dnsEditTitle : L10n.dnsAddTitle)
                    .font(.headline)
                Spacer()
                if let zoneName = viewModel.zoneName, !zoneName.isEmpty {
                    MacStatusBadge(text: zoneName, tone: .neutral, monospaced: true)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            Divider()

            Form {
                Section(L10n.dnsRecordTypeSection) {
                    MacQuickChipPicker(
                        quickItems: Self.quickTypes,
                        moreItems: Self.moreTypes,
                        selection: $viewModel.selectedType,
                        title: \.rawValue,
                        tint: { MacStatusPalette.recordType($0).color }
                    )

                    if viewModel.isChangingType {
                        Label(L10n.dnsTypeChangeConfirmMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }

                if showSuggestions && !viewModel.suggestions.isEmpty {
                    Section(String(localized: "mac.dns.suggestions", defaultValue: "智能推荐值")) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(viewModel.suggestions) { suggestion in
                                    Button {
                                        viewModel.applySuggestion(suggestion)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Text(suggestion.content)
                                                .font(.caption.monospaced())
                                                .lineLimit(1)
                                            Text("\(suggestion.usageCount)×")
                                                .font(.caption2.monospacedDigit())
                                                .foregroundStyle(.secondary)
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Color.accentColor.opacity(0.1), in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                Section(L10n.dnsRecordInfoSection) {
                    VStack(alignment: .leading, spacing: 4) {
                        TextField(L10n.dnsNamePlaceholder, text: $viewModel.name)
                            .autocorrectionDisabled()
                        if let preview = viewModel.fullNamePreview {
                            Label(L10n.dnsNamePreview(preview), systemImage: "arrow.right.circle.fill")
                                .font(.caption)
                                .foregroundStyle(Color.accentColor)
                        } else if viewModel.nameIsFullDomain {
                            Label(L10n.dnsNameFullDomainMode, systemImage: "checkmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    TextField(contentPlaceholder, text: $viewModel.content)
                        .font(.body.monospaced())
                        .autocorrectionDisabled()

                    if let validation = viewModel.validationMessage {
                        Label(validation, systemImage: "exclamationmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }

                    if viewModel.showPriority {
                        TextField(L10n.dnsPriorityPlaceholder, text: $viewModel.priority)
                            .font(.body.monospacedDigit())
                    }

                    TextField(L10n.dnsNotePlaceholder, text: $viewModel.comment)
                }

                Section(L10n.dnsOptionsSection) {
                    LabeledContent("TTL") {
                        MacQuickChipPicker(
                            quickItems: Self.quickTTLs,
                            moreItems: Self.moreTTLs,
                            selection: selectedTTLOption,
                            title: \.label
                        )
                    }

                    if viewModel.selectedType.supportsProxy {
                        Toggle(L10n.dnsCloudflareProxy, isOn: $viewModel.proxied)
                    }

                    TextField(L10n.dnsTagsPlaceholder, text: $viewModel.tags)
                        .autocorrectionDisabled()
                }
            }
            .formStyle(.grouped)

            Divider()

            HStack {
                Spacer()
                Button(L10n.cancel, role: .cancel) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button {
                    if viewModel.isChangingType {
                        showTypeChangeConfirmation = true
                    } else {
                        commitSave()
                    }
                } label: {
                    HStack(spacing: 6) {
                        if viewModel.isLoading {
                            ProgressView().controlSize(.small)
                        }
                        Text(viewModel.isChangingType ? L10n.dnsSaveReplacement : L10n.save)
                    }
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut("s", modifiers: [.command])
                .disabled(!viewModel.canSubmit)
            }
            .padding(16)
        }
        .frame(width: 560, height: 560)
        .alert(L10n.error, isPresented: $viewModel.showError) {
            Button(L10n.ok, role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .alert(L10n.dnsTypeChangeConfirmTitle, isPresented: $showTypeChangeConfirmation) {
            Button(L10n.dnsSaveReplacement, role: .destructive) {
                commitSave()
            }
            Button(L10n.cancel, role: .cancel) {}
        } message: {
            Text(L10n.dnsTypeChangeConfirmMessage)
        }
    }

    private var contentPlaceholder: String {
        switch viewModel.selectedType {
        case .A: return "192.0.2.1"
        case .AAAA: return "2001:db8::1"
        case .CNAME, .NS, .MX: return "target.example.com"
        case .TXT: return "v=spf1 include:_spf.example.com ~all"
        default: return String(localized: "mac.dns.contentPlaceholder", defaultValue: "记录内容")
        }
    }

    private func commitSave() {
        Task {
            let saved = await viewModel.save()
            if saved {
                onSave()
                dismiss()
            }
        }
    }
}
