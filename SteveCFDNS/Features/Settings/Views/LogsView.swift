import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct LogsView: View {
    @State private var viewModel = LogsViewModel()
    @State private var showCopiedToast = false

    var body: some View {
        List {
            Section {
                Picker(L10n.logsLevel, selection: $viewModel.levelFilter) {
                    Text(L10n.all).tag(nil as AppLogLevel?)
                    Text(L10n.logsInfo).tag(AppLogLevel.info as AppLogLevel?)
                    Text(L10n.logsWarning).tag(AppLogLevel.warning as AppLogLevel?)
                    Text(L10n.logsError).tag(AppLogLevel.error as AppLogLevel?)
                }
                .pickerStyle(.segmented)
                .onChange(of: viewModel.levelFilter) { _, _ in
                    Task { await viewModel.load() }
                }
            }

            if viewModel.filteredEntries.isEmpty {
                Section {
                    ContentUnavailableView(L10n.logsEmpty, systemImage: "doc.text.magnifyingglass")
                }
            } else {
                Section {
                    ForEach(viewModel.filteredEntries) { entry in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(entry.level.rawValue.uppercased())
                                    .font(.caption.bold())
                                    .foregroundStyle(levelColor(entry.level))
                                Text(entry.category)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Text(entry.message)
                                .font(.body)
                            if let details = entry.details, !details.isEmpty {
                                Text(details)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)
                            }
                            Text(entry.timestamp.formatted(date: .abbreviated, time: .standard))
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
            }
        }
        .navigationTitle(L10n.logsTitle)
        .toolbar {
            if let exportURL = viewModel.exportURL {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: exportURL) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Section {
                        Button(L10n.logsExportText, systemImage: "doc.text") {
                            Task { await viewModel.prepareExport(.text) }
                        }
                        Button(L10n.logsExportJSON, systemImage: "curlybraces") {
                            Task { await viewModel.prepareExport(.json) }
                        }
                    }

                    Section {
                        Button(L10n.logsCopyLatestError, systemImage: "exclamationmark.triangle") {
                            Task {
                                if let text = await viewModel.loadLatestErrorText() {
                                    copyToClipboard(text)
                                    showCopiedToast = true
                                }
                            }
                        }
                        .disabled(!viewModel.entries.contains(where: { $0.level == .error }))
                    }

                    Section {
                        Button(L10n.logsClear, systemImage: "trash", role: .destructive) {
                            Task { await viewModel.clear() }
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .disabled(viewModel.entries.isEmpty)
            }
        }
        .overlay(alignment: .bottom) {
            if showCopiedToast {
                Text(L10n.logsLatestCopied)
                    .font(.footnote.bold())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .padding(.bottom, 12)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                            withAnimation(.easeOut(duration: 0.2)) {
                                showCopiedToast = false
                            }
                        }
                    }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: showCopiedToast)
        .task {
            await viewModel.load()
        }
    }

    private func levelColor(_ level: AppLogLevel) -> Color {
        switch level {
        case .info: return .blue
        case .warning: return .orange
        case .error: return .red
        }
    }

    private func copyToClipboard(_ text: String) {
#if canImport(UIKit)
        UIPasteboard.general.string = text
#elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
#endif
    }
}
