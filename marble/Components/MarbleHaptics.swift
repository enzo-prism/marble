import UIKit

/// Centralized haptic confirmations for the core logging loop.
/// Generators fire outside the SwiftUI view lifecycle so feedback still
/// plays when the triggering view dismisses in the same frame.
enum MarbleHaptics {
    static func success() {
        guard !TestHooks.isUITesting else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    /// A short, single impact for repetitions. Reserve the system success
    /// pattern for a personal record or the finish of a workout.
    static func loggedSet(personalRecord: Bool = false) {
        guard !TestHooks.isUITesting else { return }
        if personalRecord {
            success()
        } else {
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.78)
        }
    }

    /// A richer confirmation for personal-record sets: the success chime
    /// paired with a heavy impact so beating a PR feels distinct from a
    /// routine save.
    static func celebrate() {
        guard !TestHooks.isUITesting else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred(intensity: 1.0)
    }

    static func warning() {
        guard !TestHooks.isUITesting else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    /// The system failure buzz for operations that did not complete (a save
    /// or import that errored) — distinct from `warning`, which flags
    /// destructive-but-successful actions and validation stops.
    static func error() {
        guard !TestHooks.isUITesting else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    static func lightImpact() {
        guard !TestHooks.isUITesting else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    /// The system selection tick for changing a value among options
    /// (preset chips, range pickers, day selection) — deliberately quieter
    /// than `lightImpact`, matching the HIG's selection-feedback semantics.
    static func selection() {
        guard !TestHooks.isUITesting else { return }
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
