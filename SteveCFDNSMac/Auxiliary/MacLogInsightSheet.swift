import SwiftUI

/// Native macOS sheet for Apple Intelligence on-device log summarization (reuses shared `LogInsightViewModel`).
struct MacLogInsightSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var model = LogInsightViewModel()

    let entries: [AppLogEntry]

    private var canRegenerate: Bool {
        switch model.phase {
        case .succeeded, .failed: return true
        default: return false
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label(
                    String(localized: "ai.logs.insight.title", defaultValue: "日志智能摘要"),
                    systemImage: "sparkles"
                )
                .font(.headline)

                Spacer()

                if canRegenerate {
                    Button {
                        Task { await model.generate(entries: entries) }
                    } label: {
                        Label(
                            String(localized: "mac.logs.insight.regenerate", defaultValue: "重新生成"),
                            systemImage: "arrow.clockwise"
                        )
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                Button(String(localized: "common.done", defaultValue: "完成")) {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            Divider()

            Group {
                switch model.phase {
                case .idle, .loading:
                    VStack(spacing: 14) {
                        ProgressView()
                        Text(String(localized: "ai.logs.insight.loading", defaultValue: "正在通过端侧模型分析日志…"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                case .emptyLogs:
                    ContentUnavailableView(
                        String(localized: "ai.logs.insight.empty.title", defaultValue: "暂无日志"),
                        systemImage: "doc.text.magnifyingglass",
                        description: Text(String(localized: "ai.logs.insight.empty.description", defaultValue: "使用应用产生日志后，再生成智能摘要。"))
                    )

                case .unavailable(let status):
                    ContentUnavailableView(
                        status.localizedTitle,
                        systemImage: status.systemImage,
                        description: Text(status.localizedDescription)
                    )

                case .failed(let error):
                    ContentUnavailableView {
                        Label(L10n.error, systemImage: "exclamationmark.triangle")
                    } description: {
                        Text(error.localizedDescription)
                    } actions: {
                        Button(L10n.retry) {
                            Task { await model.generate(entries: entries) }
                        }
                        .buttonStyle(.bordered)
                    }

                case .succeeded:
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            if !model.tags.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(model.tags, id: \.self) { tag in
                                            MacStatusBadge(text: tag, tone: .accent)
                                        }
                                    }
                                }
                            }

                            Text(model.summary)
                                .font(.body)
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            if model.wasTruncated {
                                Text(String(localized: "ai.logs.insight.truncated", defaultValue: "注：日志条目较多，已优先汇总最新与错误级别日志。"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(20)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 460, idealWidth: 540, minHeight: 340, idealHeight: 440)
        .task {
            await model.generate(entries: entries)
        }
    }
}
