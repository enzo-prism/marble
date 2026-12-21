import Foundation

nonisolated struct WatchWorkoutSnapshot: Codable, Sendable, Equatable {
    var sessionID: UUID?
    var title: String
    var startedAt: Date?
    var lastSetID: UUID?
    var exerciseName: String?
    var setCount: Int
    var restEndsAt: Date?
    var updatedAt: Date
    var cue: WorkoutCue?
}

nonisolated struct WatchWorkoutRequest: Codable, Sendable {
    enum Action: String, Codable, Sendable { case refresh, start, repeatSet, startRest, skipRest, finish, confirmTarget, undoTarget, extendRest }
    let id: UUID
    let action: Action
    let sessionID: UUID?
    let setID: UUID?
    let createdAt: Date
    var revision: UUID?
    var reps: Int?
    var restEndsAt: Date?
}

nonisolated struct WatchWorkoutResponse: Codable, Sendable {
    let succeeded: Bool
    let message: String
    let snapshot: WatchWorkoutSnapshot?
}

/// A bounded, display-only projection. Carry identifiers back to the phone,
/// never use a cached display string as an instruction to write a set.
nonisolated struct WorkoutCue: Codable, Hashable, Sendable {
    let position: Int
    let total: Int
    let skipped: Int
    let exercise: String?
    let metrics: String?
    let reps: Int?
    let last: String?
    let targetID: UUID?
    let revision: UUID?
    let undoID: UUID?
    let allowsQuickLog: Bool
    var logged: Int?

    var finished: Bool { position >= total }
    var progress: String {
        if finished {
            var parts = ["Plan complete"]
            if let logged { parts.append("\(logged) logged") }
            if skipped > 0 { parts.append("\(skipped) skipped") }
            return parts.joined(separator: " · ")
        }
        return "Set \(position + 1) of \(total)"
    }
    var next: String {
        guard !finished else { return progress }
        guard let exercise else { return "Review target on iPhone" }
        return [exercise, metrics].compactMap { $0 }.joined(separator: " · ")
    }
}
