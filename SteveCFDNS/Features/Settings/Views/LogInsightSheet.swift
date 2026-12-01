import SwiftUI

// MARK: - View Model

@Observable
@MainActor
final class LogInsightViewModel {
    enum Phase: Equatable {
        case idle
        case loading
        case unavailable(AppleIntelligenceStatus)
        case emptyLogs
        case failed(LogInsightError)
        case succeeded
    }

    private(set) var phase: Phase = .idle
    private(set) var summary = ""
    private(set) var tags: [String] = []
    private(set) var wasTruncated = false

    func generate(entries: [AppLogEntry]) async {
        guard phase != .loading else { return }
        summary = ""
        tags = []
        wasTruncated = false

        let status = AppleIntelligenceStatus.current
        guard status == .available else {
            phase = .unavailable(status)
            return
        }
        guard #available(iOS 26.0, macOS 26.0, *) else {
            phase = .unavailable(.requiresNewerOS)
            return
        }

        let (text, truncated) = LogInsightTextBuilder.buildText(from: entries)
        guard !text.isEmpty else {
            phase = .emptyLogs
            return
        }
        wasTruncated = truncated
        phase = .loading
        do {
            let insight = try await LogInsightService.shared.summarize(logText: text, wasTruncated: truncated)
            summary = insight.summary
            tags = Array(insight.tags.prefix(3))
            phase = .succeeded
        } catch let error as LogInsightError {
            phase = .failed(error)
        } catch {
            phase = .failed(.underlyingFailure(error.localizedDescription))
        }
    }
}

// MARK: - Sheet

struct LogInsightSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var model = LogInsightViewModel()
    let entries: [AppLogEntry]

    var body: some View {
        NavigationStack {
            Group {
                switch model.phase {
                case .idle, .loading:
                    loadingView
                case .emptyLogs:
                    emptyView
                case .unavailable(let status):
                    unavailableView(status)
                case .failed(let error):
                    failedView(error)
                case .succeeded:
                    resultView
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle(String(localized: "ai.logs.insight.title", defaultValue: "日志智能摘要"))
            .platformNavigationTitleDisplayModeInline()
            .toolbar {
                ToolbarItemGroup(placement: .platformTopBarTrailing) {
                    if canRegenerate {
                        regenerateButton
                    }
                    Button(L10n.done) {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .task {
            await model.generate(entries: entries)
        }
    }

    private var canRegenerate: Bool {
        if case .succeeded = model.phase { return true }
        if case .failed = model.phase { return true }
        return false
    }

    // MARK: States

    private var loadingView: some View {
        VStack(spacing: 14) {
            ProgressView()
            Text(String(localized: "ai.logs.insight.loading", defaultValue: "正在通过端侧模型分析日志…"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            privacyFootnote
        }
        .padding(24)
    }

    private var emptyView: some View {
        ContentUnavailableView(
            String(localized: "ai.logs.insight.empty.title", defaultValue: "暂无日志"),
            systemImage: "doc.text.magnifyingglass",
            description: Text(String(localized: "ai.logs.insight.empty.description", defaultValue: "使用应用产生日志后，再生成智能摘要。"))
        )
    }

    private func unavailableView(_ status: AppleIntelligenceStatus) -> some View {
        ContentUnavailableView(
            status.localizedTitle,
            systemImage: status.systemImage,
            description: Text(status.localizedDescription)
        )
    }

    private func failedView(_ error: LogInsightError) -> some View {
        ContentUnavailableView(
            L10n.error,
            systemImage: "exclamationmark.triangle",
            description: Text(error.localizedDescription)
        )
    }

    private var resultView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if !model.tags.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(String(localized: "ai.logs.insight.tags", defaultValue: "核心标签"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(model.tags, id: \.self) { tag in
                                    Text(tag)
                                        .font(.subheadline.weight(.medium))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(Color.accentColor.opacity(0.12), in: Capsule())
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(
                        Color.platformSecondarySystemGroupedBackground,
                        in: RoundedRectangle(cornerRadius: DesignTokens.Radius.card, style: .continuous)
                    )
                }

                Text(model.summary)
                    .font(.body)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(
                        Color.platformSecondarySystemGroupedBackground,
                        in: RoundedRectangle(cornerRadius: DesignTokens.Radius.card, style: .continuous)
                    )

                if model.wasTruncated {
                    Label(
                        String(localized: "ai.logs.insight.truncatedHint", defaultValue: "日志过长，已截取最新部分进行分析。"),
                        systemImage: "scissors"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                privacyFootnote
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .scrollIndicators(.hidden)
    }

    private var privacyFootnote: some View {
        Label(
            String(localized: "ai.logs.insight.privacy", defaultValue: "分析在设备本地完成，日志不会发送到任何服务器。"),
            systemImage: "lock.shield"
        )
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    private var regenerateButton: some View {
        Button {
            Task { await model.generate(entries: entries) }
        } label: {
            Image(systemName: "arrow.clockwise")
        }
        .accessibilityLabel(Text(String(localized: "ai.logs.insight.regenerate", defaultValue: "重新生成")))
    }
}
