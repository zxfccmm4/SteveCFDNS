import SwiftUI

// MARK: - DNS Record Edit View

struct DNSRecordEditView: View {

    @State private var viewModel: DNSRecordEditViewModel
    @Environment(\.dismiss) private var dismiss
    private let onSave: () -> Void

    init(repository: DNSRecordRepository, record: DNSRecord? = nil, onSave: @escaping () -> Void) {
        _viewModel = State(initialValue: DNSRecordEditViewModel(repository: repository, record: record))
        self.onSave = onSave
    }

    var body: some View {
        Form {
            typeSection
            recordSection
            optionsSection
        }
        .navigationTitle(viewModel.isEditing ? L10n.dnsEditTitle : L10n.dnsAddTitle)
        #if os(iOS) || os(visionOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L10n.cancel) { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(viewModel.isEditing ? L10n.save : L10n.add) {
                    Task {
                        if await viewModel.save() {
                            onSave()
                            dismiss()
                        }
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
    }

    // MARK: - Type

    private var typeSection: some View {
        Section(L10n.dnsRecordTypeSection) {
            if !viewModel.isEditing {
                Picker(L10n.dnsType, selection: $viewModel.selectedType) {
                    ForEach([DNSRecordType.A, .AAAA, .CNAME, .MX, .TXT, .NS, .SRV, .CAA, .PTR], id: \.self) { type in
                        HStack {
                            Image(systemName: type.iconName)
                            Text(type.rawValue)
                        }
                        .tag(type)
                    }
                }
            } else {
                LabeledContent(L10n.dnsType, value: viewModel.selectedType.rawValue)
            }
        }
    }

    // MARK: - Record

    private var recordSection: some View {
        Section(L10n.dnsRecordInfoSection) {
            TextField(L10n.dnsNamePlaceholder, text: $viewModel.name)
                .autocorrectionDisabled()
                #if os(iOS) || os(visionOS)
                .textInputAutocapitalization(.never)
                #endif

            TextField(contentPlaceholder, text: $viewModel.content)
                .autocorrectionDisabled()
                #if os(iOS) || os(visionOS)
                .textInputAutocapitalization(.never)
                #endif

            if viewModel.showPriority {
                TextField(L10n.dnsPriorityPlaceholder, text: $viewModel.priority)
                    #if os(iOS) || os(visionOS)
                    .keyboardType(.numberPad)
                    #endif
            }

            TextField(L10n.dnsNotePlaceholder, text: $viewModel.comment)
        }
    }

    // MARK: - Options

    private var optionsSection: some View {
        Section(L10n.dnsOptionsSection) {
            Picker("TTL", selection: $viewModel.ttl) {
                ForEach(DNSRecordEditViewModel.ttlOptions, id: \.1) { option in
                    Text(option.0).tag(option.1)
                }
            }

            if viewModel.selectedType.supportsProxy {
                Toggle(L10n.dnsCloudflareProxy, isOn: $viewModel.proxied)
            }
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
        default: L10n.dnsContentPlaceholderDefault
        }
    }
}
