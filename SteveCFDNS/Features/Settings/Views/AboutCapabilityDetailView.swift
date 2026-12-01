import SwiftUI

struct AboutCapabilityDetailView: View {
    let capability: AboutCapability

    @ScaledMetric private var emblemSize: CGFloat = 56

    var body: some View {
        let clampedEmblem = min(emblemSize, 72)

        Form {
            Section {
                VStack(spacing: 8) {
                    NativeFeatureIconBadge(
                        systemName: capability.systemImage,
                        tint: capability.tint,
                        size: clampedEmblem
                    )
                    .padding(.bottom, 4)
                    .accessibilityHidden(true)

                    Text(capability.title)
                        .font(.title2.bold())
                        .foregroundStyle(.primary)

                    Text(capability.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 4, trailing: 16))

            Section(L10n.About.detailOverview) {
                Text(capability.detail)
                    .font(.body)
                    .lineSpacing(3)
            }

            Section(L10n.About.detailHighlights) {
                ForEach(capability.highlights, id: \.self) { highlight in
                    Label {
                        Text(highlight)
                            .font(.body)
                    } icon: {
                        Image(systemName: "checkmark.circle.fill")
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(capability.tint)
                    }
                }
            }

            Section(L10n.About.detailActions) {
                ForEach(capability.links) { link in
                    AboutLinkRow(link: link)
                }
            }
        }
        .navigationTitle(capability.title)
        .platformNavigationTitleDisplayModeInline()
    }
}

#Preview {
    NavigationStack {
        AboutCapabilityDetailView(capability: AboutCapability.all[0])
    }
}
