import Foundation
#if canImport(UIKit)
import UIKit
#endif

#if canImport(UIKit)
typealias HapticImpactStyle = UIImpactFeedbackGenerator.FeedbackStyle
typealias HapticNotificationType = UINotificationFeedbackGenerator.FeedbackType
#else
enum HapticImpactStyle {
    case light
    case medium
    case heavy
}

enum HapticNotificationType {
    case success
    case warning
    case error
}
#endif

// MARK: - Haptic Feedback

enum HapticFeedback {

    // MARK: - Impact

    static func impact(_ style: HapticImpactStyle = .medium) {
#if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
#endif
    }

    // MARK: - Notification

    static func notification(_ type: HapticNotificationType) {
#if canImport(UIKit)
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(type)
#endif
    }

    // MARK: - Selection

    static func selection() {
#if canImport(UIKit)
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
#endif
    }

    // MARK: - Convenience

    static func success() { notification(.success) }
    static func warning() { notification(.warning) }
    static func error()   { notification(.error) }
    static func light()   { impact(.light) }
    static func medium()  { impact(.medium) }
    static func heavy()   { impact(.heavy) }
}
