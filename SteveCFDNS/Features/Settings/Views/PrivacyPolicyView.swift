import SwiftUI

struct PrivacyPolicyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(L10n.privacyTitle)
                    .font(.title2.bold())

                Text(L10n.privacyP1)

                Text(L10n.privacyP2)

                Text(L10n.privacyP3)

                Text(L10n.privacyP4)
            }
            .font(.body)
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(L10n.privacyTitle)
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
    }
}
