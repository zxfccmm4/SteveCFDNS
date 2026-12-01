import Foundation

enum ZoneListSortOption: String, CaseIterable, Identifiable, Sendable {
    case nameAscending
    case nameDescending
    case expirationSoonest
    case expirationLatest

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .nameAscending: L10n.zoneSortNameAscending
        case .nameDescending: L10n.zoneSortNameDescending
        case .expirationSoonest: L10n.zoneSortExpirationSoonest
        case .expirationLatest: L10n.zoneSortExpirationLatest
        }
    }
}
