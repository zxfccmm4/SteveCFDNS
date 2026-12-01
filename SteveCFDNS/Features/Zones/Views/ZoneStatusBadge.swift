import SwiftUI

struct ZoneStatusBadge: View {
    let status: ZoneStatus

    var body: some View {
        StatusBadge(
            title: Self.title(for: status),
            symbol: status.iconName,
            tint: Self.tint(for: status)
        )
    }

    static func title(for status: ZoneStatus) -> String {
        switch status {
        case .active: L10n.zoneStatusActive
        case .pending: L10n.zoneStatusPending
        case .initializing: L10n.zoneStatusInitializing
        case .moved: L10n.zoneStatusMoved
        case .deleted: L10n.zoneStatusDeleted
        case .deactivated: L10n.zoneStatusDeactivated
        }
    }

    static func tint(for status: ZoneStatus) -> Color {
        switch status {
        case .active: .green
        case .pending, .initializing: .orange
        case .moved: .blue
        case .deleted, .deactivated: .red
        }
    }
}
