import SwiftUI

struct PrivacyPolicyView: View {
    private struct CommitmentItem: Identifiable {
        let id: Int
        let icon: String
        let tint: Color
        let text: String
    }

    private var commitments: [CommitmentItem] {
        [
            .init(id: 1, icon: "key.fill", tint: .orange, text: L10n.privacyP1),
            .init(id: 2, icon: "network", tint: .blue, text: L10n.privacyP2),
            .init(id: 3, icon: "internaldrive.fill", tint: .indigo, text: L10n.privacyP3),
            .init(id: 4, icon: "trash.fill", tint: .red, text: L10n.privacyP4),
            .init(id: 5, icon: "globe", tint: .teal, text: L10n.privacyP5),
        ]
    }

    var body: some View {
        Form {
            Section {
                VStack(spacing: 10) {
                    NativeFeatureIconBadge(
                        systemName: "hand.raised.fill",
                        tint: .blue,
                        size: 56
                    )
                    .accessibilityHidden(true)

                    Text(L10n.privacyTitle)
                        .font(.title2.bold())
                        .foregroundStyle(.primary)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 4, trailing: 16))

            Section {
                ForEach(commitments) { item in
                    HStack(alignment: .top, spacing: 12) {
                        NativeFeatureIconBadge(
                            systemName: item.icon,
                            tint: item.tint,
                            size: 28
                        )
                        .padding(.top, 2)
                        .accessibilityHidden(true)

                        Text(item.text)
                            .font(.body)
                            .foregroundStyle(.primary)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle(L10n.privacyTitle)
        .platformNavigationTitleDisplayModeInline()
    }
}

#Preview {
    NavigationStack {
        PrivacyPolicyView()
    }
}
