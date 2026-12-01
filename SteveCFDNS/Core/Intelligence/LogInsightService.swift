import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// MARK: - Availability Facade

/// Platform-neutral Apple Intelligence availability.
/// Safe to reference from iOS 17 / macOS 15 code paths that only render degraded UI.
nonisolated enum AppleIntelligenceStatus: Sendable, Equatable {
    case available
    case requiresNewerOS
    case deviceNotEligible
    case appleIntelligenceNotEnabled
    case modelNotReady
    case unknownReason

    static var current: AppleIntelligenceStatus {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available:
                return .available
            case .unavailable(let reason):
                switch reason {
                case .deviceNotEligible: return .deviceNotEligible
                case .appleIntelligenceNotEnabled: return .appleIntelligenceNotEnabled
                case .modelNotReady: return .modelNotReady
                @unknown default: return .unknownReason
                }
            }
        }
        #endif
        return .requiresNewerOS
    }

    var localizedTitle: String {
        String(localized: "ai.status.unavailable.title", defaultValue: "Apple 智能不可用")
    }

    var localizedDescription: String {
        switch self {
        case .requiresNewerOS:
            return String(localized: "ai.status.requiresNewerOS", defaultValue: "此功能需要 iOS 26 或更高版本。")
        case .deviceNotEligible:
            return String(localized: "ai.status.deviceNotEligible", defaultValue: "当前设备不支持 Apple 智能。")
        case .appleIntelligenceNotEnabled:
            return String(localized: "ai.status.appleIntelligenceNotEnabled", defaultValue: "请在“设置 › Apple 智能与 Siri”中开启 Apple 智能。")
        case .modelNotReady:
            return String(localized: "ai.status.modelNotReady", defaultValue: "端侧模型尚未就绪（可能正在下载），请稍后再试。")
        case .unknownReason:
            return String(localized: "ai.status.unknownReason", defaultValue: "Apple 智能暂不可用，请稍后再试。")
        case .available:
            return String(localized: "ai.status.available", defaultValue: "Apple 智能已就绪。")
        }
    }

    var systemImage: String {
        switch self {
        case .available: return "sparkles"
        case .requiresNewerOS: return "softwareupdate"
        case .deviceNotEligible: return "cpu"
        case .appleIntelligenceNotEnabled: return "gearshape"
        case .modelNotReady: return "arrow.down.circle"
        case .unknownReason: return "questionmark.circle"
        }
    }
}

// MARK: - Error Facade

/// User-facing errors for the log insight feature, already translated from
/// FoundationModels' `LanguageModelError` / `GenerationError` shapes.
nonisolated enum LogInsightError: Error, LocalizedError, Equatable, Sendable {
    case intelligenceUnavailable(AppleIntelligenceStatus)
    case emptyInput
    case contextWindowExceeded
    case guardrailViolation
    case modelRefusal
    case timedOut
    case rateLimited
    case assetsUnavailable
    case underlyingFailure(String)

    var errorDescription: String? {
        switch self {
        case .intelligenceUnavailable(let status):
            return status.localizedDescription
        case .emptyInput:
            return String(localized: "ai.logs.insight.empty.description", defaultValue: "使用应用产生日志后，再生成智能摘要。")
        case .contextWindowExceeded:
            return String(localized: "ai.error.contextWindowExceeded", defaultValue: "日志内容超出模型上下文窗口，请先筛选或清理日志后重试。")
        case .guardrailViolation:
            return String(localized: "ai.error.guardrailViolation", defaultValue: "请求被安全护栏拦截，请调整日志内容后重试。")
        case .modelRefusal:
            return String(localized: "ai.error.modelRefusal", defaultValue: "模型拒绝了本次请求，请重试。")
        case .timedOut:
            return String(localized: "ai.error.timeout", defaultValue: "生成超时，请重试。")
        case .rateLimited:
            return String(localized: "ai.error.rateLimited", defaultValue: "请求过于频繁，请稍后再试。")
        case .assetsUnavailable:
            return String(localized: "ai.error.assetsUnavailable", defaultValue: "模型资源暂不可用，请稍后再试。")
        case .underlyingFailure(let message):
            return message.isEmpty
                ? String(localized: "ai.error.underlying", defaultValue: "生成失败，请重试。")
                : message
        }
    }
}

// MARK: - Input Builder

nonisolated enum LogInsightTextBuilder {
    /// The on-device model's context window is 4096 tokens total (prompt +
    /// schema + response). Mixed zh/en log text averages ~3-4 characters per
    /// token, so 10k characters keeps roughly 1k tokens of headroom.
    static let maxInputCharacters = 10_000

    /// Formats log entries exactly like `AppLogger.exportPlainTextFile`.
    /// Entries arrive newest-first; when over budget the oldest lines are
    /// dropped so the analysis always covers the most recent activity.
    static func buildText(from entries: [AppLogEntry]) -> (text: String, wasTruncated: Bool) {
        guard !entries.isEmpty else { return ("", false) }
        let formatter = ISO8601DateFormatter()
        var lines: [String] = []
        var totalLength = 0
        for entry in entries {
            let detailSuffix = entry.details.flatMap { $0.isEmpty ? nil : " | \($0)" } ?? ""
            let line = "[\(formatter.string(from: entry.timestamp))] [\(entry.level.rawValue.uppercased())] [\(entry.category)] \(entry.message)\(detailSuffix)"
            if !lines.isEmpty, totalLength + line.count + 1 > maxInputCharacters {
                return (lines.joined(separator: "\n"), true)
            }
            lines.append(line)
            totalLength += line.count + 1
        }
        return (lines.joined(separator: "\n"), false)
    }
}

// MARK: - Guided Generation Output

#if canImport(FoundationModels)
@available(iOS 26.0, macOS 26.0, *)
@Generable
struct LogInsight: Sendable {
    @Guide(description: "日志摘要：2-3 句话说明近期整体运行状态、出现的主要问题与最可能的根因。只依据日志内容，不编造事实，使用简体中文。")
    var summary: String

    @Guide(description: "恰好 3 个核心标签，每个不超过 6 个字符，概括日志中最突出的主题或问题（例如：令牌过期、DNS 同步失败、网络超时）。使用简体中文。")
    var tags: [String]
}

// MARK: - Service

/// Wraps a single `LanguageModelSession` backed by the on-device
/// `SystemLanguageModel.default`. All Apple Intelligence access in the app
/// goes through this type; no API keys, no network layer.
@available(iOS 26.0, macOS 26.0, *)
final class LogInsightService: Sendable {
    static let shared = LogInsightService()

    private let session: LanguageModelSession

    init() {
        session = LanguageModelSession(
            model: SystemLanguageModel.default,
            instructions: """
            你是 Cloudflare 管理应用 SteveCFDNS 的日志分析助手。用户会提供应用运行日志（按时间倒序排列）。
            请仅依据日志内容分析，不要编造日志之外的事实，输出使用简体中文。
            摘要聚焦：整体运行状态、高频或严重错误、最可能的根因与影响范围。
            """
        )
    }

    /// Generates a structured insight via guided generation.
    /// `logText` is expected to be pre-truncated by ``LogInsightTextBuilder``.
    func summarize(logText: String, wasTruncated: Bool) async throws -> LogInsight {
        let truncationNote = wasTruncated
            ? "注意：日志过长，已截断为最新部分，摘要请以该部分为准。\n"
            : ""
        let prompt = """
        请分析以下应用日志并生成结构化摘要。
        \(truncationNote)
        --- 日志开始 ---
        \(logText)
        --- 日志结束 ---
        """
        do {
            let response = try await session.respond(to: prompt, generating: LogInsight.self)
            return response.content
        } catch {
            throw Self.mapError(error)
        }
    }

    /// Maps FoundationModels errors to ``LogInsightError`` with friendly messages.
    /// iOS 27 throws `LanguageModelError`; iOS 26 throws `GenerationError`.
    static func mapError(_ error: Error) -> LogInsightError {
        if #available(iOS 27.0, macOS 27.0, *) {
            if let modelError = error as? LanguageModelError {
                switch modelError {
                case .contextSizeExceeded: return .contextWindowExceeded
                case .guardrailViolation: return .guardrailViolation
                case .refusal: return .modelRefusal
                case .timeout: return .timedOut
                case .rateLimited: return .rateLimited
                default: break
                }
            }
        }
        if let generationError = error as? LanguageModelSession.GenerationError {
            switch generationError {
            case .exceededContextWindowSize: return .contextWindowExceeded
            case .guardrailViolation: return .guardrailViolation
            case .assetsUnavailable: return .assetsUnavailable
            default: break
            }
        }
        return .underlyingFailure(error.localizedDescription)
    }
}
#endif
