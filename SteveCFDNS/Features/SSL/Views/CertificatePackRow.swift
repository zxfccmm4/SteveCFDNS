import SwiftUI

struct CertificatePackRow: View {
    let pack: CertificatePack

    private var statusSymbol: String {
        switch pack.status {
        case "active": "checkmark.seal.fill"
        case "pending_validation": "hourglass"
        case "pending_issuance": "arrow.clockwise"
        case "pending_deployment": "shippingbox.fill"
        case "expired": "exclamationmark.triangle.fill"
        default: "questionmark.circle.fill"
        }
    }

    private var statusTint: Color {
        switch pack.status {
        case "active": .green
        case "pending_validation": .orange
        case "pending_issuance", "pending_deployment": .blue
        case "expired": .red
        default: .secondary
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 8) {
                NativeFeatureIconBadge(systemName: statusSymbol, tint: statusTint, size: 26)

                Text(pack.type.uppercased())
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)

                Spacer(minLength: 8)

                CertificatePackStatusBadge(status: pack.status)
            }

            Text(pack.hosts.joined(separator: ", "))
                .font(.subheadline.monospaced())
                .foregroundStyle(.secondary)
                .textSelection(.enabled)

            HStack(spacing: 12) {
                if let certificateAuthority = pack.certificateAuthority {
                    Text(L10n.sslCA(certificateAuthority))
                }
                if let validityDays = pack.validityDays {
                    Text(L10n.sslValidityDays(validityDays))
                }
            }
            .font(.caption)
            .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}
