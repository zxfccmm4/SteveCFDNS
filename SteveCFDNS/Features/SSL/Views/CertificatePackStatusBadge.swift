import SwiftUI

struct CertificatePackStatusBadge: View {
    let status: String

    private var title: String {
        switch status {
        case "active": L10n.sslCertificateStatusActive
        case "pending_validation": L10n.sslCertificateStatusPendingValidation
        case "pending_issuance": L10n.sslCertificateStatusPendingIssuance
        case "pending_deployment": L10n.sslCertificateStatusPendingDeployment
        case "expired": L10n.sslCertificateStatusExpired
        default: L10n.sslCertificateStatusUnknown
        }
    }

    private var symbol: String {
        switch status {
        case "active": "checkmark.seal.fill"
        case "pending_validation": "hourglass"
        case "pending_issuance": "arrow.clockwise"
        case "pending_deployment": "shippingbox"
        case "expired": "exclamationmark.triangle.fill"
        default: "questionmark.circle"
        }
    }

    private var tint: Color {
        switch status {
        case "active": .green
        case "pending_validation": .orange
        case "pending_issuance", "pending_deployment": .blue
        case "expired": .red
        default: .secondary
        }
    }

    var body: some View {
        StatusBadge(title: title, symbol: symbol, tint: tint)
    }
}
