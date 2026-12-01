import SwiftUI

struct MacSelectivePurgeSheet: View {
    @Environment(\.dismiss) private var dismiss

    let zone: Zone
    @Bindable var viewModel: ZoneDetailViewModel
    let onSuccess: () -> Void

    private var itemCount: Int {
        viewModel.purgeURLsText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .count
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(String(localized: "mac.purge.modeHeader", defaultValue: "选择性清除缓存"))
                    .font(.headline)
                Spacer()
                MacStatusBadge(text: zone.name, tone: .neutral, monospaced: true)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            Divider()

            Form {
                Section {
                    MacPillSelector(
                        items: SelectivePurgeKind.allCases,
                        selection: $viewModel.purgeKind,
                        title: title(for:),
                        systemImage: symbol(for:)
                    )

                    Text(hint(for: viewModel.purgeKind))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text(String(localized: "mac.purge.kind", defaultValue: "清除维度"))
                }

                Section {
                    TextEditor(text: $viewModel.purgeURLsText)
                        .font(.callout.monospaced())
                        .frame(minHeight: 150)
                        .scrollContentBackground(.hidden)
                        .padding(6)
                        .background(
                            Color(nsColor: .textBackgroundColor),
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(.separator, lineWidth: 1)
                        )
                } header: {
                    HStack {
                        Text(String(localized: "mac.purge.targetsHeader", defaultValue: "目标列表（每行一项）"))
                        Spacer()
                        Text("\(itemCount)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .contentTransition(.numericText(value: Double(itemCount)))
                            .animation(.spring(duration: 0.3, bounce: 0.14), value: itemCount)
                    }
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
                    Task {
                        await viewModel.purgeCacheByURLs()
                        if viewModel.showURLPurgeSuccess {
                            viewModel.showURLPurgeSuccess = false
                            onSuccess()
                            dismiss()
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        if viewModel.isPurgingURLs {
                            ProgressView().controlSize(.small)
                        }
                        Text(String(localized: "mac.purge.submit", defaultValue: "执行清除"))
                    }
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(itemCount == 0 || viewModel.isPurgingURLs)
            }
            .padding(16)
        }
        .frame(width: 540, height: 440)
        .alert(L10n.error, isPresented: $viewModel.showError) {
            Button(L10n.ok, role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private func title(for kind: SelectivePurgeKind) -> String {
        switch kind {
        case .urls: return "URL"
        case .prefixes: return String(localized: "mac.purge.kind.prefixes", defaultValue: "前缀")
        case .hosts: return String(localized: "mac.purge.kind.hosts", defaultValue: "主机名")
        case .tags: return "Cache-Tag"
        }
    }

    private func symbol(for kind: SelectivePurgeKind) -> String {
        switch kind {
        case .urls: return "link"
        case .prefixes: return "folder"
        case .hosts: return "globe"
        case .tags: return "tag"
        }
    }

    private func hint(for kind: SelectivePurgeKind) -> String {
        switch kind {
        case .urls:
            return String(localized: "mac.purge.hint.urls", defaultValue: "每行输入一个完整 URL，例如 https://\(zone.name)/app.js")
        case .prefixes:
            return String(localized: "mac.purge.hint.prefixes", defaultValue: "每行输入一个路径前缀（Enterprise），例如 \(zone.name)/static/")
        case .hosts:
            return String(localized: "mac.purge.hint.hosts", defaultValue: "每行输入一个主机名（Enterprise），例如 cdn.\(zone.name)")
        case .tags:
            return String(localized: "mac.purge.hint.tags", defaultValue: "每行输入一个 Cache-Tag（Enterprise），例如 product-123")
        }
    }
}
