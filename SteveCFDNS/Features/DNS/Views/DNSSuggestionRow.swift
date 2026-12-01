import SwiftUI

struct DNSSuggestionRow: View {
    let suggestion: DNSSuggestion
    let isApplied: Bool
    let onApply: () -> Void

    private var usagePercent: Int {
        Int((suggestion.usagePercentage * 100).rounded())
    }

    var body: some View {
        Button(action: onApply) {
            HStack(spacing: 12) {
                NativeFeatureIconBadge(systemName: suggestion.type.iconName, tint: .purple)

                VStack(alignment: .leading, spacing: 2) {
                    Text(suggestion.content)
                        .font(.subheadline.monospaced().weight(.medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    Text("\(suggestionNamesText) · \(L10n.dnsSuggestionRecordCount(suggestion.usageCount))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                if isApplied {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.tint)
                        .accessibilityLabel(L10n.done)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    StatusBadge(text: "\(usagePercent)%", tint: .secondary)
                }
            }
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.snappy(duration: 0.25), value: isApplied)
        .accessibilityHint(L10n.dnsSuggestionApplyHint)
    }

    private var suggestionNamesText: String {
        let names = suggestion.names
        if names.isEmpty { return "-" }
        if names.count == 1 { return names[0] }
        if names.count == 2 { return "\(names[0]), \(names[1])" }
        return "\(names[0]), \(names[1]) +\(names.count - 2)"
    }
}
