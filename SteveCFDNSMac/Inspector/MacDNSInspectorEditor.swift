import SwiftUI

/// Dirty-state & revision-key protected inline DNS record inspector editor.
struct MacDNSInspectorEditor: View {
    private struct TTLOption: Identifiable, Hashable {
        let label: String
        let value: Int
        var id: Int { value }
    }

    let zone: Zone
    let record: DNSRecord
    let repository: DNSRecordRepository
    @Bindable var coordinator: MacWindowCoordinator

    @State private var selectedType: DNSRecordType
    @State private var name: String
    @State private var content: String
    @State private var ttl: Int
    @State private var proxied: Bool
    @State private var priorityText: String
    @State private var comment: String
    @State private var lastSyncedRevision: String
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showTypeChangeConfirm = false

    private static let quickTypes: [DNSRecordType] = [.A, .AAAA, .CNAME, .TXT, .MX]
    private static let moreTypes: [DNSRecordType] = [.NS, .SRV, .CAA, .PTR, .HTTPS, .SVCB]

    private static let quickTTLs: [TTLOption] = [
        .init(label: "Auto", value: 1),
        .init(label: "1m", value: 60),
        .init(label: "5m", value: 300),
        .init(label: "1h", value: 3600),
    ]
    private static let moreTTLs: [TTLOption] = DNSRecordEditViewModel.ttlOptions
        .filter { option in !quickTTLs.contains(where: { $0.value == option.1 }) }
        .map { TTLOption(label: $0.0, value: $0.1) }

    init(
        zone: Zone,
        record: DNSRecord,
        repository: DNSRecordRepository,
        coordinator: MacWindowCoordinator
    ) {
        self.zone = zone
        self.record = record
        self.repository = repository
        self.coordinator = coordinator
        _selectedType = State(initialValue: record.type)
        _name = State(initialValue: record.name)
        _content = State(initialValue: record.content)
        _ttl = State(initialValue: record.ttl)
        _proxied = State(initialValue: record.proxied)
        _priorityText = State(initialValue: record.priority.map(String.init) ?? "")
        _comment = State(initialValue: record.comment ?? "")
        _lastSyncedRevision = State(initialValue: MacInspectorRevision.dnsRecordKey(record))
    }

    private var currentRevision: String {
        MacInspectorRevision.dnsRecordKey(record)
    }

    private var isDirty: Bool {
        selectedType != record.type
            || name.trimmingCharacters(in: .whitespacesAndNewlines) != record.name
            || content.trimmingCharacters(in: .whitespacesAndNewlines) != record.content
            || ttl != record.ttl
            || (selectedType.supportsProxy && proxied != record.proxied)
            || priorityText.trimmingCharacters(in: .whitespacesAndNewlines) != (record.priority.map(String.init) ?? "")
            || comment.trimmingCharacters(in: .whitespacesAndNewlines) != (record.comment ?? "")
    }

    private var isChangingType: Bool {
        selectedType != record.type
    }

    private var canSave: Bool {
        isDirty
            && !isSaving
            && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var selectedTTLOption: Binding<TTLOption> {
        Binding(
            get: {
                if let match = (Self.quickTTLs + Self.moreTTLs).first(where: { $0.value == ttl }) {
                    return match
                }
                return TTLOption(label: "\(ttl)s", value: ttl)
            },
            set: { ttl = $0.value }
        )
    }

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.dnsType)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    MacQuickChipPicker(
                        quickItems: Self.quickTypes,
                        moreItems: Self.moreTypes,
                        selection: $selectedType,
                        title: \.rawValue,
                        tint: { MacStatusPalette.recordType($0).color }
                    )
                }

                if isChangingType {
                    Label(L10n.dnsTypeChangeConfirmMessage, systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }

                TextField(L10n.dnsNamePlaceholder, text: $name)
                    .autocorrectionDisabled()

                TextField(String(localized: "mac.dns.col.content", defaultValue: "内容"), text: $content)
                    .font(.callout.monospaced())
                    .autocorrectionDisabled()

                VStack(alignment: .leading, spacing: 6) {
                    Text("TTL")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    MacQuickChipPicker(
                        quickItems: Self.quickTTLs,
                        moreItems: Self.moreTTLs,
                        selection: selectedTTLOption,
                        title: \.label
                    )
                }

                if selectedType.supportsProxy {
                    Toggle(L10n.dnsCloudflareProxy, isOn: $proxied)
                }

                if selectedType == .MX || selectedType == .SRV || selectedType == .URI {
                    TextField(L10n.dnsPriorityPlaceholder, text: $priorityText)
                        .font(.callout.monospacedDigit())
                }

                TextField(L10n.dnsNotePlaceholder, text: $comment)
            } header: {
                HStack {
                    Text(String(localized: "mac.inspector.dns.quickEdit", defaultValue: "快速编辑"))
                    Spacer()
                    if isDirty {
                        MacStatusBadge(
                            text: String(localized: "mac.inspector.unsaved", defaultValue: "未保存"),
                            tone: .warning
                        )
                    }
                }
            }

            if let errorMessage {
                Section {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            Section {
                HStack(spacing: 8) {
                    Button(String(localized: "mac.inspector.revert", defaultValue: "还原")) {
                        syncFromRecord()
                    }
                    .buttonStyle(.bordered)
                    .disabled(!isDirty || isSaving)

                    Spacer()

                    Button {
                        if isChangingType {
                            showTypeChangeConfirm = true
                        } else {
                            Task { await saveChanges() }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            if isSaving {
                                ProgressView().controlSize(.small)
                            }
                            Text(L10n.save)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut("s", modifiers: [.command])
                    .disabled(!canSave)
                }

                Button {
                    coordinator.activeSheet = .dnsEditor(zone: zone, record: record)
                } label: {
                    Label(
                        String(localized: "mac.inspector.openFullEditor", defaultValue: "在完整编辑器打开…"),
                        systemImage: "arrow.up.left.and.arrow.down.right"
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            Section(String(localized: "mac.inspector.metadata", defaultValue: "元数据")) {
                MacCopyableValueRow(label: "Record ID", value: record.id) {
                    coordinator.showToast("\(L10n.copied): Record ID")
                }

                LabeledContent(L10n.zoneUpdatedAt) {
                    Text(record.modifiedOn.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .onChange(of: currentRevision) { _, newRevision in
            if newRevision != lastSyncedRevision && !isDirty {
                syncFromRecord()
            }
        }
        .alert(L10n.dnsTypeChangeConfirmTitle, isPresented: $showTypeChangeConfirm) {
            Button(L10n.dnsSaveReplacement, role: .destructive) {
                Task { await saveChanges() }
            }
            Button(L10n.cancel, role: .cancel) {}
        } message: {
            Text(L10n.dnsTypeChangeConfirmMessage)
        }
    }

    private func syncFromRecord() {
        selectedType = record.type
        name = record.name
        content = record.content
        ttl = record.ttl
        proxied = record.proxied
        priorityText = record.priority.map(String.init) ?? ""
        comment = record.comment ?? ""
        errorMessage = nil
        lastSyncedRevision = currentRevision
    }

    private func saveChanges() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedComment = comment.trimmingCharacters(in: .whitespacesAndNewlines)
        let parsedPriority = Int(priorityText.trimmingCharacters(in: .whitespacesAndNewlines))

        let update = DNSRecordUpdate(
            type: selectedType,
            name: trimmedName,
            content: trimmedContent,
            ttl: ttl,
            proxied: selectedType.supportsProxy ? proxied : nil,
            priority: (selectedType == .MX || selectedType == .SRV || selectedType == .URI) ? parsedPriority : nil,
            comment: trimmedComment.isEmpty ? nil : trimmedComment,
            tags: record.tags.isEmpty ? nil : record.tags
        )

        do {
            try await repository.updateRecord(record, with: update)
            lastSyncedRevision = MacInspectorRevision.dnsRecordKey(record)
            coordinator.showToast(String(localized: "mac.dns.updated", defaultValue: "DNS 记录已更新"))
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
