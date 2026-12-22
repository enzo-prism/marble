import Foundation

/// How much of today's weekly plan the current workout has covered.
struct WeeklyPlanProgress: Equatable {
    let done: Int
    let total: Int

    var isComplete: Bool { done >= total }
    var text: String { "\(done) of \(total) done" }

    /// Two rows may plan the same exercise. Earlier rows fill first, and sets
    /// past the plan are extra work, so no row counts above its target.
    static func rows(planned: [(id: UUID, exerciseID: UUID, sets: Int)],
                     loggedExerciseIDs: [UUID]) -> [UUID: WeeklyPlanProgress] {
        var remaining = loggedExerciseIDs.reduce(into: [UUID: Int]()) { $0[$1, default: 0] += 1 }
        var result: [UUID: WeeklyPlanProgress] = [:]
        for row in planned {
            let total = max(1, row.sets)
            let done = min(total, remaining[row.exerciseID] ?? 0)
            remaining[row.exerciseID, default: 0] -= done
            result[row.id] = WeeklyPlanProgress(done: done, total: total)
        }
        return result
    }
}
