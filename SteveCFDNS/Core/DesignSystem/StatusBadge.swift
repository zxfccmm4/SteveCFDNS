import SwiftUI

/// Clean, quiet Apple-native semantic status pill for list rows, forms, and headers.
/// Avoids specular Liquid Glass on inline content so lists remain calm and legible.
struct StatusBadge: View {
    let title: String
    let symbol: String?
    let tint: Color
    let showsDot: Bool

    init(title: String, symbol: String, tint: Color) {
        self.title = title
        self.symbol = symbol
        self.tint = tint
        self.showsDot = false
    }

    init(text: String, tint: Color, showsDot: Bool = false) {
        self.title = text
        self.symbol = nil
        self.tint = tint
        self.showsDot = showsDot
    }

    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @ScaledMetric(relativeTo: .caption) private var dotSize: CGFloat = 6

    var body: some View {
        let isIncreasedContrast = colorSchemeContrast == .increased

        HStack(spacing: 4) {
            if let symbol, !symbol.isEmpty {
                Image(systemName: symbol)
                    .font(.caption2.weight(.semibold))
                    .imageScale(.small)
            } else if showsDot {
                Circle()
                    .fill(tint)
                    .frame(width: min(dotSize, 10), height: min(dotSize, 10))
            }

            Text(title)
                .font(.caption.weight(.medium))
                .monospacedDigit()
                .lineLimit(1)
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(tint.opacity(isIncreasedContrast ? 0.18 : 0.12), in: Capsule())
        .overlay {
            if isIncreasedContrast {
                Capsule()
                    .strokeBorder(tint.opacity(0.45), lineWidth: 0.75)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
