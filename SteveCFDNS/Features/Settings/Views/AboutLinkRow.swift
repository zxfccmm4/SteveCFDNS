import SwiftUI

/// External destination row for About screens with optically normalized icons
/// and text-aligned separators.
struct AboutLinkRow: View {
    let link: AboutLink

    @ScaledMetric private var iconColumnWidth: CGFloat = 28

    var body: some View {
        if let url = link.url {
            Link(destination: url) {
                HStack(spacing: 12) {
                    icon
                        .frame(width: iconColumnWidth, height: iconColumnWidth, alignment: .center)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(link.title)
                            .font(.body)
                            .foregroundStyle(.primary)

                        if let subtitle = link.subtitle {
                            Text(subtitle)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .alignmentGuide(.listRowSeparatorLeading) { dimensions in
                        dimensions[.leading]
                    }

                    Spacer(minLength: 8)

                    Image(systemName: "arrow.up.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                .padding(.vertical, 1)
                .contentShape(.rect)
            }
            .accessibilityAddTraits(.isLink)
        }
    }

    @ViewBuilder
    private var icon: some View {
        switch link.icon {
        case .asset(let name):
            normalizedAssetIcon(name)
        case .symbol(let name, let tint):
            Image(systemName: name)
                .font(.title3.weight(.medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(tint)
        }
    }

    @ViewBuilder
    private func normalizedAssetIcon(_ name: String) -> some View {
        if name == "symbol.twitter.icon" {
            let badgeSize: CGFloat = 26
            let cornerRadius = badgeSize * 0.2237
            ZStack {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color(white: 0.12))
                Image(name)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 14, height: 14)
                    .foregroundStyle(.white)
            }
            .frame(width: badgeSize, height: badgeSize)
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(.primary.opacity(0.12), lineWidth: 0.5)
            }
        } else if name == "Mail" {
            // Mail.png includes ~5% outer transparent padding; scale slightly so
            // its visible squircle matches the 26pt optical size of siblings.
            Image(name)
                .resizable()
                .scaledToFit()
                .frame(width: 28.5, height: 28.5)
        } else {
            Image(name)
                .resizable()
                .scaledToFit()
                .frame(width: 26, height: 26)
        }
    }
}

#Preview {
    Form {
        Section(L10n.About.connect) {
            ForEach(AboutLink.social) { AboutLinkRow(link: $0) }
        }
        Section(L10n.About.specialThanks) {
            ForEach(AboutLink.acknowledgements) { AboutLinkRow(link: $0) }
        }
    }
}
