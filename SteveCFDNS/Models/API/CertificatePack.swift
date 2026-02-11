import Foundation

nonisolated struct CertificatePack: Decodable, Identifiable, Sendable {
    let id: String
    let type: String
    let status: String
    let hosts: [String]
    let validityDays: Int?
    let certificateAuthority: String?

    enum CodingKeys: String, CodingKey {
        case id, type, status, hosts
        case validityDays = "validity_days"
        case certificateAuthority = "certificate_authority"
    }

    var statusDisplayName: String {
        switch status {
        case "active": "Active"
        case "pending_validation": "Pending"
        case "pending_issuance": "Issuing"
        case "pending_deployment": "Deploying"
        case "expired": "Expired"
        default: status.capitalized
        }
    }

    var statusColor: String {
        switch status {
        case "active": "green"
        case "expired": "red"
        default: "orange"
        }
    }
}
