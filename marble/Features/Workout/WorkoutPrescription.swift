import Foundation
import SwiftData

/// A value copy of the intended session. No relationship to mutable templates or
/// completed entries. Only SetEntry contributes to records, volume and Health.
@Model
final class WorkoutPrescription {
    @Attribute(.unique) var sessionID: UUID
    private var original: Data
    var revision: UUID
    var skipped: [Int]
    var savedID: UUID?
    // Nil means a session upgraded mid-workout. Avoid inferring which older
    // entries came from planned targets rather than additional work.
    var confirmations: [UUID]?

    init(sessionID: UUID, draft: ParsedWorkoutDraft, skipped: [Int] = [], savedID: UUID? = nil) throws {
        self.sessionID = sessionID
        self.original = try JSONEncoder().encode(draft)
        self.revision = UUID()
        self.skipped = skipped
        self.savedID = savedID
        self.confirmations = []
    }

    func read() throws -> ParsedWorkoutDraft {
        try JSONDecoder().decode(ParsedWorkoutDraft.self, from: original)
    }

    @MainActor
    static func find(_ id: UUID, in context: ModelContext) throws -> WorkoutPrescription? {
        try context.fetch(FetchDescriptor<WorkoutPrescription>(predicate: #Predicate { $0.sessionID == id })).first
    }

    func record(_ entryID: UUID) {
        confirmations?.append(entryID)
        revision = UUID()
    }

    @MainActor
    func summary(for session: WorkoutSession) -> String {
        let count = session.entries.count
        guard let draft = try? read(), let confirmations else {
            return "\(count) logged · \(skipped.count) skipped"
        }
        let actualIDs = Set(session.entries.map(\.id))
        let done = actualIDs.intersection(confirmations).count
        let extra = count - done
        var parts = ["\(done) of \(draft.totalSetCount) sets logged"]
        if !skipped.isEmpty { parts.append("\(skipped.count) skipped") }
        if extra > 0 { parts.append("\(extra) extra") }
        return parts.joined(separator: " · ")
    }

    @MainActor
    func differs(from session: WorkoutSession) -> Bool {
        guard let draft = try? read() else { return false }
        let actual = session.orderedEntries
        guard actual.count == draft.totalSetCount, skipped.isEmpty else { return true }
        var index = 0
        for item in draft.exercises {
            for set in item.sets {
                let entry = actual[index]
                if item.libraryExerciseID != entry.exercise.id || set.reps != entry.reps ||
                    set.weight != entry.weight || (set.weight != nil && set.weightUnit != entry.weightUnit) ||
                    set.distance != entry.distance || (set.distance != nil && set.distanceUnit != entry.distanceUnit) ||
                    set.durationSeconds != entry.durationSeconds { return true }
                index += 1
            }
        }
        return false
    }

    /// History targets refer to editable journal entries. If the source
    /// changes under a rendered control, require review on the phone.
    @MainActor
    func permitsQuickLog(_ target: TrainingTarget, at position: Int) -> Bool {
        guard target.set.durationSeconds == nil else { return false }
        if target.previous == nil { return true }
        guard let draft = try? read(), position >= 0 else { return false }
        var offset = position
        for exercise in draft.exercises {
            if offset < exercise.sets.count {
                let set = exercise.sets[offset]
                return exercise.libraryExerciseID == target.exercise.id && set.weight == target.set.weight &&
                    set.weightUnit == target.set.weightUnit && set.reps == target.set.reps &&
                    set.distance == target.set.distance && set.distanceUnit == target.set.distanceUnit &&
                    set.restSeconds == target.set.restSeconds && set.durationSeconds == nil
            }
            offset -= exercise.sets.count
        }
        return false
    }

    @MainActor
    static func recoverActivePlan(in context: ModelContext) throws {
        guard let session = try context.fetch(WorkoutSessionQueries.active).first,
              try find(session.id, in: context) == nil,
              let plan = try GuidedWorkout.plan(for: session.id, in: context),
              try ensure(for: plan, session: session, in: context) != nil else { return }
        guard context.saveOrRollback() else { throw WorkoutTrainingPlan.PlanError.save }
    }

    /// Old in-flight plans predate prescription snapshots. Reconstruct only
    /// from the original targets, never from the sets someone actually logged.
    @MainActor
    static func ensure(for plan: WorkoutTrainingPlan, session: WorkoutSession, in context: ModelContext) throws -> WorkoutPrescription? {
        if let existing = try find(session.id, in: context) { return existing }
        var items: [ParsedExerciseDraft] = []
        for id in plan.sourceSetIDs {
            guard let target = try TrainingTarget.find(id: id, in: context) else { return nil }
            if items.last?.libraryExerciseID == target.exercise.id {
                items[items.count - 1].sets.append(target.set)
            } else {
                items.append(ParsedExerciseDraft(name: target.exercise.name, sets: [target.set], libraryExerciseID: target.exercise.id))
            }
        }
        let draft = ParsedWorkoutDraft(notes: session.notes, title: session.displayTitle, exercises: items)
        guard SavedWorkout.valid(draft) else { return nil }
        let result = try WorkoutPrescription(sessionID: session.id, draft: draft)
        result.confirmations = nil
        context.insert(result)
        return result
    }
}
