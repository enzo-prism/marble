import CoreHaptics
import UIKit

/// Keep the generator alive across sheet dismissals. Only prepare another
/// tick for controls people tend to use several times in a row.
@MainActor
enum MarbleHaptics {
    static let enabledKey = "marble.hapticsEnabled"
    private static let supported = CHHapticEngine.capabilitiesForHardware().supportsHaptics
    private static let tick = UISelectionFeedbackGenerator()
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let rest = UIImpactFeedbackGenerator(style: .medium)
    private static let soft = UIImpactFeedbackGenerator(style: .soft)
    private static let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private static let notification = UINotificationFeedbackGenerator()

    private static var enabled: Bool {
        !TestHooks.isUITesting && !TestHooks.isXCTestProcess && supported
            && (UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true)
            && UIApplication.shared.applicationState == .active
    }

    static func selection() {
        guard enabled else { return }
        tick.selectionChanged()
        tick.prepare()
    }

    static func lightImpact() {
        guard enabled else { return }
        light.impactOccurred()
    }

    static func workoutStarted() {
        guard enabled else { return }
        soft.impactOccurred(intensity: 0.85)
    }

    static func loggedSet() {
        guard enabled else { return }
        rigid.impactOccurred(intensity: 0.78)
    }

    /// An elapsed rest should be noticeable, but never buzz on a late wake
    /// after suspension. Background delivery belongs to the system alert.
    static func restEnded(at deadline: Date) {
        guard abs(deadline.timeIntervalSinceNow) < 1, UIApplication.shared.applicationState == .active,
              !TestHooks.isUITesting, !TestHooks.isXCTestProcess else { return }
        if enabled { rest.impactOccurred() }
        AccessibilityNotification.Announcement("Rest complete").post()
    }

    static func success() {
        guard enabled else { return }
        notification.notificationOccurred(.success)
    }

    static func warning() {
        guard enabled else { return }
        notification.notificationOccurred(.warning)
    }

    static func error() {
        guard enabled else { return }
        notification.notificationOccurred(.error)
    }
}
