import SwiftUI
import UniformTypeIdentifiers

extension AppLogLevel {
    nonisolated var macSortRank: Int {
        switch self {
        case .error: return 2
        case .warning: return 1
        case .info: return 0
        }
    }

    nonisolated var displayTitle: String {
        switch self {
        case .info: return L10n.logsInfo
        case .warning: return L10n.logsWarning
        case .error: return L10n.logsError
        }
    }
}

extension AppLogEntry {
    nonisolated var macSortLevelRank: Int { level.macSortRank }
}

/// Dedicated standalone Diagnostics & Logs window (`⇧⌘L`) with macOS 26 Liquid Glass navigation.
struct MacDiagnosticsWindowView: View {
    private enum Surface: String, CaseIterable, Identifiable {
        case permissions
        case logs

        var id: String { rawValue }

        var title: String {
            switch self {
            case .permissions: return L10n.permissionCheckPageTitle
            case .logs: return L10n.logsTitle
            }
        }

        var systemImage: String {
            switch self {
            case .permissions: return "checkmark.shield"
            case .logs: return "doc.text.magnifyingglass"
            }
        }
    }

    private enum LogLevelFilter: String, CaseIterable, Identifiable {
        case all
        case info
        case warning
        case error

        var id: String { rawValue }

        var title: String {
            switch self {
            case .all: return L10n.all
            case .info: return L10n.logsInfo
            case .warning: return L10n.logsWarning
            case .error: return L10n.logsError
            }
        }

        var level: AppLogLevel? {
            switch self {
            case .all: return nil
            case .info: return .info
            case .warning: return .warning
            case .error: return .error
            }
        }

        var tint: Color {
            switch self {
            case .all: return .primary
            case .info: return .blue
            case .warning: return .orange
            case .error: return .red
            }
        }
    }

    @Environment(AuthManager.self) private var authManager
    @Environment(MacAppContainer.self) private var appContainer

    @State private var surface: Surface = .permissions
    @State private var permissionVM: TokenPermissionCheckViewModel?
    @State private var logsVM = LogsViewModel()
    @State private var logSearchText = ""
    @State private var selectedLogID: AppLogEntry.ID?
    @State private var logSortOrder: [KeyPathComparator<AppLogEntry>] = [
        KeyPathComparator(\AppLogEntry.timestamp, order: .reverse),
    ]
    @State private var cachedLogs: [AppLogEntry] = []
    @State private var showLogInsightSheet = false
    @State private var exportDocument = MacTextExportDocument()
    @State private var exportContentType: UTType = .plainText
    @State private var exportFilename = "SteveCFDNS-logs.txt"
    @State private var isExporterPresented = false
    @State private var toastMessage: String?
    @State private var toastTask: Task<Void, Never>?

    private var levelFilterBinding: Binding<LogLevelFilter> {
        Binding(
            get: {
                switch logsVM.levelFilter {
                case nil: return .all
                case .info: return .info
                case .warning: return .warning
                case .error: return .error
                }
            },
            set: { newValue in
                logsVM.levelFilter = newValue.level
            }
        )
    }

    private var selectedLogEntry: AppLogEntry? {
        guard let selectedLogID else { return nil }
        return logsVM.entries.first { $0.id == selectedLogID }
    }

    var body: some View {
        Group {
            switch surface {
            case .permissions:
                permissionsContent
            case .logs:
                logsContent
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .top, spacing: 0) {
            diagnosticsCommandHeader
        }
        .frame(minWidth: 760, minHeight: 520)
        .navigationTitle(String(localized: "mac.diagnostics.title", defaultValue: "诊断与日志"))
        .overlay(alignment: .bottom) {
            if let toastMessage {
                MacGlassToastBanner(message: toastMessage)
                    .padding(.bottom, 16)
            }
        }
        .animation(.snappy(duration: 0.2), value: toastMessage)
        .sheet(isPresented: $showLogInsightSheet) {
            MacLogInsightSheet(entries: logsVM.filteredEntries)
        }
        .fileExporter(
            isPresented: $isExporterPresented,
            document: exportDocument,
            contentType: exportContentType,
            defaultFilename: exportFilename
        ) { result in
            switch result {
            case .success(let url):
                showToast(String(localized: "mac.logs.exported", defaultValue: "已导出日志至 \(url.lastPathComponent)"))
            case .failure(let error):
                showToast(error.localizedDescription)
            }
        }
        .task(id: authManager.currentAccountId) {
            if authManager.isAuthenticated {
                permissionVM = TokenPermissionCheckViewModel(apiClient: appContainer.apiClient)
            } else {
                permissionVM = nil
            }
            await logsVM.load()
            recomputeLogs()
        }
        .onChange(of: logsVM.entries) { _, _ in recomputeLogs() }
        .onChange(of: logsVM.levelFilter) { _, _ in recomputeLogs() }
        .onChange(of: logSearchText) { _, _ in recomputeLogs() }
        .onChange(of: logSortOrder) { _, _ in recomputeLogs() }
    }

    private func recomputeLogs() {
        let query = logSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = logsVM.filteredEntries.filter { entry in
            guard !query.isEmpty else { return true }
            return entry.category.localizedCaseInsensitiveContains(query)
                || entry.message.localizedCaseInsensitiveContains(query)
                || (entry.details?.localizedCaseInsensitiveContains(query) ?? false)
        }
        cachedLogs = filtered.sorted(using: logSortOrder)
    }

    // MARK: - Floating Liquid Glass Command Header

    private var diagnosticsCommandHeader: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 12) {
                MacGlassSegmentedControl(
                    items: Surface.allCases,
                    selection: $surface,
                    title: \.title,
                    systemImage: \.systemImage,
                    tint: { item in
                        item == .permissions ? .green : .blue
                    },
                    badgeCount: { item in
                        item == .logs ? logsVM.entries.filter { $0.level == .error }.count : nil
                    }
                )

                Spacer()

                if surface == .permissions {
                    Button {
                        Task { await permissionVM?.runCheck() }
                    } label: {
                        HStack(spacing: 6) {
                            if permissionVM?.isChecking == true {
                                ProgressView().controlSize(.small)
                            } else {
                                Image(systemName: "play.fill")
                            }
                            Text(permissionVM?.isChecking == true ? L10n.permissionCheckRunning : L10n.permissionCheckRun)
                        }
                    }
                    .buttonStyle(.glassProminent)
                    .disabled(!authManager.isAuthenticated || permissionVM?.isChecking == true)
                } else {
                    Button {
                        showLogInsightSheet = true
                    } label: {
                        Label(
                            String(localized: "ai.logs.insight.title", defaultValue: "日志智能摘要"),
                            systemImage: "sparkles"
                        )
                    }
                    .buttonStyle(.glassProminent)
                    .disabled(logsVM.filteredEntries.isEmpty)

                    Button {
                        Task {
                            await logsVM.load()
                            recomputeLogs()
                        }
                    } label: {
                        Label(String(localized: "common.refresh", defaultValue: "刷新"), systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.glass)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 8)
        }
    }

    // MARK: - Permissions Probe

    @ViewBuilder
    private var permissionsContent: some View {
        if !authManager.isAuthenticated {
            ContentUnavailableView(
                String(localized: "mac.diagnostics.signedOut", defaultValue: "当前未登录"),
                systemImage: "key.slash",
                description: Text(String(localized: "mac.diagnostics.signedOut.desc", defaultValue: "登录 Cloudflare Token 后可探测所有模块权限。"))
            )
        } else if let vm = permissionVM {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    MacContentPanel(
                        title: L10n.permissionCheckPageTitle,
                        subtitle: L10n.permissionCheckDescription
                    ) {
                        if let checkedAt = vm.displayCheckedAt {
                            Text(checkedAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    } content: {
                        if let changeSummary = vm.snapshotChangeSummary, !changeSummary.isEmpty {
                            Text(changeSummary)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        if vm.hasRunCheck {
                            HStack(spacing: 10) {
                                let grantedCount = vm.results.filter { $0.status == .granted }.count
                                MacStatusBadge(
                                    text: String(localized: "mac.perm.grantedCount", defaultValue: "已通过 \(grantedCount)"),
                                    tone: .positive
                                )
                                MacStatusBadge(
                                    text: String(localized: "mac.perm.missingCount", defaultValue: "缺失 \(vm.missingResults.count)"),
                                    tone: vm.missingResults.isEmpty ? .positive : .warning
                                )
                                if !vm.unresolvedResults.isEmpty {
                                    MacStatusBadge(
                                        text: String(localized: "mac.perm.unresolvedCount", defaultValue: "待验证 \(vm.unresolvedResults.count)"),
                                        tone: .informational
                                    )
                                }
                                Spacer()
                                Menu {
                                    Button(String(localized: "mac.perm.copyDual", defaultValue: "复制完整建议（文本 + JSON）")) {
                                        MacClipboard.copy(vm.copyTextDualFormat)
                                        showToast(L10n.copiedPermissionAdviceMessage)
                                    }
                                    Button(String(localized: "mac.perm.copyHuman", defaultValue: "复制可读权限清单")) {
                                        MacClipboard.copy(vm.copyTextHumanReadable)
                                        showToast(L10n.copiedPermissionAdviceMessage)
                                    }
                                    Button(String(localized: "mac.perm.copyJSON", defaultValue: "复制 JSON 权限清单")) {
                                        MacClipboard.copy(vm.copyTextMachineReadable)
                                        showToast(L10n.copiedPermissionAdviceMessage)
                                    }
                                } label: {
                                    Label(L10n.permissionCopyAdvice, systemImage: "doc.on.doc")
                                }
                                .menuStyle(.borderedButton)
                                .fixedSize()
                            }
                        } else {
                            Text(String(localized: "mac.perm.notRunHint", defaultValue: "点击右上角「开始检测」对当前 API Token 逐项探测 Cloudflare 能力权限。"))
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    }

                    ForEach(vm.groupedSections) { section in
                        MacContentPanel(
                            title: section.title,
                            subtitle: section.unverifiedCount > 0 ? L10n.permissionSectionUnverifiedHint(section.unverifiedCount) : nil
                        ) {
                            if !section.minimalPermissions.isEmpty {
                                Text(section.minimalPermissions.map(\.humanReadable).joined(separator: " · "))
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        } content: {
                            VStack(spacing: 8) {
                                ForEach(section.items) { item in
                                    HStack(alignment: .top, spacing: 10) {
                                        Image(systemName: MacStatusPalette.capabilitySymbol(item.status))
                                            .foregroundStyle(MacStatusPalette.capabilityStatus(item.status).color)
                                            .padding(.top, 2)

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(item.title)
                                                .font(.callout.weight(.medium))
                                            Text(item.detail)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                            if let suggested = item.suggestedPermission, !suggested.isEmpty {
                                                Text("\(L10n.permissionFixAdvice): \(suggested)")
                                                    .font(.caption.monospaced())
                                                    .foregroundStyle(.orange)
                                            }
                                        }

                                        Spacer()

                                        MacStatusBadge(
                                            text: item.status.rawValue.uppercased(),
                                            tone: MacStatusPalette.capabilityStatus(item.status),
                                            monospaced: true
                                        )
                                    }
                                    if item.id != section.items.last?.id {
                                        Divider()
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
            .scrollEdgeEffectStyle(.soft, for: .top)
        }
    }

    // MARK: - Logs Workspace

    private var logsContent: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                MacPillSelector(
                    items: LogLevelFilter.allCases,
                    selection: levelFilterBinding,
                    title: \.title,
                    tint: \.tint,
                    controlSize: .small
                )

                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField(
                        String(localized: "mac.logs.filterPlaceholder", defaultValue: "筛选分类、消息或详情…"),
                        text: $logSearchText
                    )
                    .textFieldStyle(.plain)
                    if !logSearchText.isEmpty {
                        Button {
                            logSearchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.primary.opacity(0.055), in: Capsule())
                .frame(maxWidth: 260)

                Spacer()

                Button {
                    exportLogs(format: .text)
                } label: {
                    Label(String(localized: "mac.logs.exportShort", defaultValue: "导出 TXT"), systemImage: "doc.plaintext")
                }
                .buttonStyle(.glass)
                .controlSize(.small)

                Button {
                    exportLogs(format: .json)
                } label: {
                    Label("JSON", systemImage: "curlybraces")
                }
                .buttonStyle(.glass)
                .controlSize(.small)

                Button {
                    Task {
                        if let text = await logsVM.loadLatestErrorText() {
                            MacClipboard.copy(text)
                            showToast(L10n.logsLatestCopied)
                        } else {
                            showToast(String(localized: "mac.logs.noErrors", defaultValue: "暂无错误日志"))
                        }
                    }
                } label: {
                    Image(systemName: "doc.on.doc")
                }
                .buttonStyle(.glass)
                .controlSize(.small)
                .help(L10n.logsCopyLatestError)

                Button(role: .destructive) {
                    Task {
                        await logsVM.clear()
                        selectedLogID = nil
                        recomputeLogs()
                        showToast(String(localized: "mac.logs.cleared", defaultValue: "日志已清空"))
                    }
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.glass)
                .controlSize(.small)
                .help(L10n.logsClear)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 7)

            Divider().opacity(0.6)

            if cachedLogs.isEmpty {
                ContentUnavailableView(
                    L10n.logsEmpty,
                    systemImage: "doc.text.magnifyingglass"
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Table(cachedLogs, selection: $selectedLogID, sortOrder: $logSortOrder) {
                    TableColumn(
                        String(localized: "mac.logs.col.time", defaultValue: "时间"),
                        value: \.timestamp
                    ) { entry in
                        Text(entry.timestamp.formatted(date: .numeric, time: .standard))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    .width(min: 132, ideal: 150)

                    TableColumn(L10n.logsLevel, value: \.macSortLevelRank) { entry in
                        MacStatusBadge(
                            text: entry.level.displayTitle,
                            tone: MacStatusPalette.logLevel(entry.level)
                        )
                    }
                    .width(min: 72, ideal: 84, max: 96)

                    TableColumn(
                        String(localized: "mac.logs.col.category", defaultValue: "分类"),
                        value: \.category
                    ) { entry in
                        Text(entry.category)
                            .font(.caption.monospaced().weight(.medium))
                    }
                    .width(min: 80, ideal: 104, max: 130)

                    TableColumn(
                        String(localized: "mac.logs.col.message", defaultValue: "内容"),
                        value: \.message
                    ) { entry in
                        Text(entry.message)
                            .font(.callout)
                            .lineLimit(1)
                    }
                    .width(min: 220, ideal: 360)
                }
                .tableStyle(.inset)
                .alternatingRowBackgrounds(.enabled)
                .scrollEdgeEffectStyle(.hard, for: .top)
                .contextMenu(forSelectionType: AppLogEntry.ID.self) { selection in
                    if let id = selection.first,
                       let entry = logsVM.entries.first(where: { $0.id == id }) {
                        Button {
                            let details = entry.details.map { " | \($0)" } ?? ""
                            MacClipboard.copy("[\(entry.level.rawValue.uppercased())] [\(entry.category)] \(entry.message)\(details)")
                            showToast(L10n.copied)
                        } label: {
                            Label(String(localized: "common.copy", defaultValue: "复制日志行"), systemImage: "doc.on.doc")
                        }
                    }
                }
            }

            if let entry = selectedLogEntry {
                Divider()
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        MacStatusBadge(text: entry.level.displayTitle, tone: MacStatusPalette.logLevel(entry.level))
                        Text(entry.category)
                            .font(.caption.monospaced().weight(.semibold))
                        Text(entry.timestamp.formatted(date: .abbreviated, time: .standard))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button(String(localized: "common.copy", defaultValue: "复制")) {
                            let details = entry.details.map { "\n\($0)" } ?? ""
                            MacClipboard.copy("[\(entry.category)] \(entry.message)\(details)")
                            showToast(L10n.copied)
                        }
                        .buttonStyle(.glass)
                        .controlSize(.small)
                    }
                    Text(entry.message)
                        .font(.callout.weight(.medium))
                        .textSelection(.enabled)
                    if let details = entry.details, !details.isEmpty {
                        Text(details)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                            .lineLimit(4)
                    }
                }
                .padding(12)
                .background(.background.secondary)
            }
        }
    }

    private func exportLogs(format: LogExportFormat) {
        Task {
            await logsVM.prepareExport(format)
            guard let url = logsVM.exportURL, let data = try? Data(contentsOf: url) else {
                showToast(String(localized: "mac.logs.exportFailed", defaultValue: "生成日志文件失败"))
                return
            }
            exportDocument = MacTextExportDocument(data: data)
            exportContentType = format == .json ? .json : .plainText
            exportFilename = format == .json ? "SteveCFDNS-logs.json" : "SteveCFDNS-logs.txt"
            isExporterPresented = true
        }
    }

    private func showToast(_ message: String) {
        toastTask?.cancel()
        toastMessage = message
        toastTask = Task {
            try? await Task.sleep(for: .seconds(2.2))
            guard !Task.isCancelled else { return }
            toastMessage = nil
        }
    }
}
