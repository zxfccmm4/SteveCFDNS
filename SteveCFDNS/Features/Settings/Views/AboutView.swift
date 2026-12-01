import SwiftUI

struct AboutView: View {

    @ScaledMetric private var iconColumnWidth: CGFloat = 28
    @State private var loveCount = 0

    var body: some View {
        Form {
            Section {
                AboutHeaderView()
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 4, trailing: 16))

            Section(L10n.About.capabilities) {
                ForEach(AboutCapability.all) { capability in
                    NavigationLink {
                        AboutCapabilityDetailView(capability: capability)
                    } label: {
                        capabilityRow(capability)
                    }
                }
            }

            Section(L10n.About.connect) {
                ForEach(AboutLink.social) { link in
                    AboutLinkRow(link: link)
                }
            }

            Section(L10n.About.specialThanks) {
                ForEach(AboutLink.acknowledgements) { link in
                    AboutLinkRow(link: link)
                }
            }

            Section {
                NavigationLink {
                    PrivacyPolicyView()
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "hand.raised.fill")
                            .font(.title3.weight(.medium))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.blue)
                            .frame(width: min(iconColumnWidth, 38), height: min(iconColumnWidth, 38), alignment: .center)
                            .accessibilityHidden(true)

                        Text(L10n.About.privacyPolicy)
                            .font(.body)
                            .foregroundStyle(.primary)
                            .alignmentGuide(.listRowSeparatorLeading) { dimensions in
                                dimensions[.leading]
                            }
                    }
                    .padding(.vertical, 1)
                }
            } header: {
                Text(L10n.About.legal)
            } footer: {
                Text(L10n.About.dataPolicy)
            }

            Section {
                madeByButton
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 8, trailing: 16))
        }
        .navigationTitle(L10n.About.title)
        .platformNavigationTitleDisplayModeInline()
    }

    private func capabilityRow(_ capability: AboutCapability) -> some View {
        HStack(spacing: 12) {
            Image(systemName: capability.systemImage)
                .font(.title3.weight(.medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(capability.tint)
                .frame(width: min(iconColumnWidth, 38), height: min(iconColumnWidth, 38), alignment: .center)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(capability.title)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(capability.subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .alignmentGuide(.listRowSeparatorLeading) { dimensions in
                dimensions[.leading]
            }
        }
        .padding(.vertical, 1)
    }

    private var madeByButton: some View {
        Button {
            loveCount += 1
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "heart.fill")
                    .foregroundStyle(.red)
                    .symbolEffect(.bounce, value: loveCount)
                Text(L10n.About.madeBy)
                    .foregroundStyle(.tertiary)
            }
            .font(.footnote)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityHint(L10n.About.tapToShowLove)
        .sensoryFeedback(.success, trigger: loveCount)
    }
}

#Preview {
    NavigationStack {
        AboutView()
    }
}
