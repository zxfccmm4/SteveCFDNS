import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct LogsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var viewModel = LogsViewModel()
    @State private var searchText = ""
    @State private var copiedToastTrigger = 0
    @State private var toastMessage: String?
    @State private var successFeedback = 0
    @State private var showInsightSheet = false
    @State private var showClearConfirm = false

    private var refreshTitle: String {
        String(localized: "logs.refresh", defaultValue: "刷新")
    }

    private var displayedEntries: [AppLogEntry] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return viewModel.filteredEntries }
        return viewModel.filteredEntries.filter { entry in
            entry.message.localizedCaseInsensitiveContains(query)
                || entry.category.localizedCaseInsensitiveContains(query)
                || (entry.details?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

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
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))

            if !viewModel.isLoading && !displayedEntries.isEmpty {
                Section {
                    ForEach(displayedEntries) { entry in
                        logRow(entry)
                    }
                } header: {
                    Text("\(displayedEntries.count)")
                        .font(.footnote)
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(displayedEntries.count)))
                }
            }
        }
        .navigationTitle(L10n.logsTitle)
        .platformInsetGroupedListStyle()
        .searchable(
            text: $searchText,
            prompt: String(localized: "logs.search.prompt", defaultValue: "搜索日志消息、分类或详情…")
        )
        .adaptiveSearchToolbarMinimize()
        .adaptiveToolbarMinimization()
        .refreshable {
            await viewModel.load()
        }
        .overlay {
            if viewModel.isLoading && viewModel.entries.isEmpty {
                ProgressView()
            } else if !viewModel.isLoading && displayedEntries.isEmpty {
                if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    ContentUnavailableView(
                        L10n.logsEmpty,
                        systemImage: "doc.text.magnifyingglass",
                        description: Text(String(localized: "logs.empty.description", defaultValue: "调整级别筛选或稍后重试。"))
                    )
                }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .platformTopBarTrailing) {
                Button(refreshTitle, systemImage: "arrow.clockwise") {
                    Task { await viewModel.load() }
                }
                .accessibilityLabel(Text(refreshTitle))

                Button {
                    showInsightSheet = true
                } label: {
                    Label(
                        String(localized: "ai.logs.insight.button", defaultValue: "智能摘要"),
                        systemImage: "sparkles"
                    )
                }
                .disabled(displayedEntries.isEmpty)

                if let exportURL = viewModel.exportURL {
                    ShareLink(item: exportURL) {
                        Label(
                            String(localized: "logs.share.export", defaultValue: "分享导出文件"),
                            systemImage: "square.and.arrow.up"
                        )
                    }
                }
            }
            .adaptiveHighVisibilityPriority()
        }
        .adaptiveToolbarOverflowMenu {
            Button(L10n.logsExportText, systemImage: "doc.text") {
                Task { await viewModel.prepareExport(.text) }
            }
            Button(L10n.logsExportJSON, systemImage: "curlybraces") {
                Task { await viewModel.prepareExport(.json) }
            }
            Button(L10n.logsCopyLatestError, systemImage: "exclamationmark.triangle") {
                Task {
                    if let text = await viewModel.loadLatestErrorText() {
                        copyToClipboard(text)
                        showToast(L10n.logsLatestCopied)
                    }
                }
            }
            .disabled(!viewModel.entries.contains(where: { $0.level == .error }))

            Button(L10n.logsClear, systemImage: "trash", role: .destructive) {
                showClearConfirm = true
            }
            .disabled(viewModel.entries.isEmpty)
        }
        .overlay(alignment: .bottom) {
            if let toastMessage {
                Label(toastMessage, systemImage: "checkmark.circle.fill")
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .adaptiveGlassBackground(in: Capsule(), fallback: .ultraThinMaterial)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .padding(.bottom, 12)
            }
        }
        .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: toastMessage)
        .sensoryFeedback(.success, trigger: successFeedback)
        .task {
            await viewModel.load()
        }
        .task(id: copiedToastTrigger) {
            guard copiedToastTrigger > 0 else { return }
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            toastMessage = nil
        }
        .confirmationDialog(
            String(localized: "logs.clear.confirm.title", defaultValue: "清空全部诊断日志？"),
            isPresented: $showClearConfirm,
            titleVisibility: .visible
        ) {
            Button(L10n.logsClear, role: .destructive) {
                Task { await viewModel.clear() }
            }
            Button(L10n.cancel, role: .cancel) {}
        }
        .sheet(isPresented: $showInsightSheet) {
            LogInsightSheet(entries: displayedEntries)
        }
    }

    private func showToast(_ message: String) {
        toastMessage = message
        copiedToastTrigger &+= 1
        successFeedback &+= 1
    }

    private func logRow(_ entry: AppLogEntry) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                StatusBadge(
                    text: entry.level.rawValue.uppercased(),
                    tint: levelColor(entry.level),
                    showsDot: true
                )
                Text(entry.category)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(entry.timestamp.formatted(date: .abbreviated, time: .standard))
                    .font(.caption2)
                    .monospacedDigit()
                    .foregroundStyle(.tertiary)
            }
            Text(entry.message)
                .font(.body)
            if let details = entry.details, !details.isEmpty {
                Text(details)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
        }
        .padding(.vertical, 2)
        .contextMenu {
            Button {
                let details = entry.details.map { "\n\($0)" } ?? ""
                copyToClipboard("[\(entry.level.rawValue.uppercased())] [\(entry.category)] \(entry.message)\(details)")
                showToast(L10n.copied)
            } label: {
                Label(String(localized: "common.copy", defaultValue: "复制日志"), systemImage: "doc.on.doc")
            }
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
