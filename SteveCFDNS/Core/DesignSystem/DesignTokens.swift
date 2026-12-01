import Foundation

/// Shared layout tokens. Use these instead of one-off literal radii/spacing so
/// the iOS and macOS surfaces stay visually consistent.
nonisolated enum DesignTokens {
    enum Radius {
        static let small: CGFloat = 4
        static let control: CGFloat = 8
        static let medium: CGFloat = 12
        static let card: CGFloat = 16
        static let sheet: CGFloat = 20
    }

    enum Spacing {
        static let xxSmall: CGFloat = 4
        static let xSmall: CGFloat = 8
        static let small: CGFloat = 12
        static let medium: CGFloat = 16
        static let large: CGFloat = 24
        static let xLarge: CGFloat = 32
    }

    enum Size {
        static let minimumTapTarget: CGFloat = 44
        static let compactIcon: CGFloat = 16
        static let featureIcon: CGFloat = 56
    }
}
