import ActivityKit
import Foundation

/// Shared value snapshot; no model or private notes enter the widget process.
nonisolated struct WorkoutActivityAttributes: ActivityAttributes {
    let sessionID: UUID
    let startedAt: Date
    nonisolated struct ContentState: Codable, Hashable {
        var title: String
        var exerciseName: String?
        var setCount: Int
        var restEndsAt: Date?
        var updatedAt: Date
        var cue: WorkoutCue?
        var restSourceID: UUID?

        // Ask ActivityKit to render the next set at the deadline even if
        // the app is suspended and its auto-end task cannot run.
        var staleDate: Date {
            if let restEndsAt, restEndsAt > updatedAt { return restEndsAt }
            return updatedAt.addingTimeInterval(8 * 3600)
        }

        func expired(isStale: Bool, now: Date) -> Bool {
            isStale && (restEndsAt == nil || now >= updatedAt.addingTimeInterval(8 * 3600))
        }
    }
}
