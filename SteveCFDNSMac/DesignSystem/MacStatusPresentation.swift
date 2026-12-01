import AppKit
import SwiftUI

/// Shared semantic colors and symbols for macOS 26 status presentation.
enum MacStatusPalette {
    enum Tone: Equatable {
        case positive
        case warning
        case critical
        case informational
        case neutral
        case accent
        case purple
        case teal
        case custom(Color)

        var color: Color {
            switch self {
            case .positive: return .green
            case .warning: return .orange
            case .critical: return .red
            case .informational: return .blue
            case .neutral: return .secondary
            case .accent: return .accentColor
            case .purple: return .purple
            case .teal: return .teal
            case .custom(let color): return color
            }
        }
    }

    static func zoneStatus(_ status: ZoneStatus) -> Tone {
        switch status {
        case .active: return .positive
        case .pending, .initializing: return .warning
        case .moved: return .informational
        case .deleted, .deactivated: return .critical
        }
    }

    static func certificateStatus(_ statusColor: String) -> Tone {
        switch statusColor {
        case "green": return .positive
        case "red": return .critical
        default: return .warning
        }
    }

    static func sslMode(_ mode: SSLMode) -> Tone {
        switch mode {
        case .strict: return .positive
        case .full: return .informational
        case .flexible: return .warning
        case .off: return .critical
        }
    }

    static func capabilityStatus(_ status: TokenCapabilityStatus) -> Tone {
        switch status {
        case .granted: return .positive
        case .denied: return .warning
        case .skipped: return .neutral
        case .failed: return .critical
        case .unverified: return .informational
        }
    }

    static func capabilitySymbol(_ status: TokenCapabilityStatus) -> String {
        switch status {
        case .granted: return "checkmark.circle.fill"
        case .denied: return "exclamationmark.triangle.fill"
        case .skipped: return "minus.circle.fill"
        case .failed: return "xmark.octagon.fill"
        case .unverified: return "questionmark.circle.fill"
        }
    }

    static func logLevel(_ level: AppLogLevel) -> Tone {
        switch level {
        case .info: return .informational
        case .warning: return .warning
        case .error: return .critical
        }
    }

    static func proxy(supported: Bool, enabled: Bool) -> Tone {
        guard supported else { return .neutral }
        return enabled ? .warning : .neutral
    }

    static func enabled(_ isEnabled: Bool) -> Tone {
        isEnabled ? .positive : .neutral
    }

    static func recordType(_ type: DNSRecordType) -> Tone {
        switch type {
        case .A, .AAAA: return .informational
        case .CNAME: return .teal
        case .MX: return .purple
        case .TXT, .SPF: return .warning
        case .NS: return .positive
        case .CAA, .DS, .DNSKEY, .TLSA: return .accent
        default: return .neutral
        }
    }

    static func ruleAction(_ action: String) -> Tone {
        switch action.lowercased() {
        case "block": return .critical
        case "challenge", "js_challenge", "managed_challenge": return .warning
        case "skip", "log": return .informational
        case "route", "rewrite", "redirect": return .teal
        case "set_config", "set_cache_settings", "compress_response": return .purple
        case "serve_error": return .critical
        default: return .neutral
        }
    }

    /// Apple Mail-inspired semantic colors for top-level domain workspace panels.
    nonisolated static func panelTint(_ panel: MacZonePanel) -> Color {
        switch panel {
        case .overview: return .blue
        case .dns: return .indigo
        case .rules: return .purple
        case .ssl: return .green
        case .analytics: return .orange
        }
    }

    /// Apple Mail-inspired semantic colors for Ruleset phase categories.
    nonisolated static func ruleCategoryTint(_ category: RulesetPhaseCategory) -> Color {
        switch category {
        case .security: return .red
        case .traffic: return .blue
        case .transform: return .purple
        case .settings: return .orange
        case .cache: return .teal
        case .advanced: return .indigo
        }
    }
}

/// Native status pill for tables, headers, and inspectors.
struct MacStatusBadge: View {
    let text: String
    let tone: MacStatusPalette.Tone
    var systemImage: String?
    var monospaced: Bool = false

    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appearsActive) private var appearsActive

    var body: some View {
        let isIncreasedContrast = colorSchemeContrast == .increased
        let effectiveColor = appearsActive ? tone.color : Color.secondary
        let isNeutral = effectiveColor == .secondary

        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption2.weight(.semibold))
            }
            Text(text)
                .font(monospaced ? .caption.monospaced().weight(.semibold) : .caption.weight(.medium))
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(reduceMotion ? nil : .snappy(duration: 0.28), value: text)
                .lineLimit(1)
        }
        .foregroundStyle(effectiveColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 2.5)
        .background(
            isNeutral
                ? Color.primary.opacity(isIncreasedContrast ? 0.1 : 0.06)
                : effectiveColor.opacity(isIncreasedContrast ? 0.18 : 0.12),
            in: Capsule()
        )
        .overlay {
            if isIncreasedContrast {
                Capsule()
                    .strokeBorder(effectiveColor.opacity(0.45), lineWidth: 0.75)
            }
        }
        .accessibilityLabel(Text(text))
    }
}

/// Clipboard helper for macOS pasteboard operations.
enum MacClipboard {
    static func copy(_ value: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(value, forType: .string)
    }

    static func readTrimmedString() -> String? {
        guard let raw = NSPasteboard.general.string(forType: .string) else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

/// Toolbar visibility priority wrappers (macOS 26.1+ API with graceful 26.0 fallback).
@ToolbarContentBuilder
func macLowPriorityToolbarItem<Content: View>(@ViewBuilder content: () -> Content) -> some ToolbarContent {
    if #available(macOS 26.1, *) {
        ToolbarItem(placement: .primaryAction) {
            content()
        }
        .visibilityPriority(.low)
    } else {
        ToolbarItem(placement: .primaryAction) {
            content()
        }
    }
}

@ToolbarContentBuilder
func macHighPriorityToolbarItem<Content: View>(@ViewBuilder content: () -> Content) -> some ToolbarContent {
    if #available(macOS 26.1, *) {
        ToolbarItem(placement: .primaryAction) {
            content()
        }
        .visibilityPriority(.high)
    } else {
        ToolbarItem(placement: .primaryAction) {
            content()
        }
    }
}
