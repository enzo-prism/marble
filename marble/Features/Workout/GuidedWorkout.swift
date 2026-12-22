import Foundation
import SwiftData

/// Phone, Watch and Live Activity mutations all run on the main actor. No
/// suspension between checking identity, advancing the cursor and saving.
@MainActor
enum GuidedWorkout {
    enum Failure: LocalizedError {
        case changed, invalid, save
        var errorDescription: String? {
            switch self {
            case .changed: "Workout changed. Check the current set."
            case .invalid: "Check the set’s numbers on iPhone."
            case .save: "Couldn’t save. Try again."
            }
        }
    }

    static func plan(for id: UUID, in context: ModelContext) throws -> WorkoutTrainingPlan? {
        try context.fetch(FetchDescriptor<WorkoutTrainingPlan>(predicate: #Predicate { $0.sessionID == id })).first
    }

    static func cue(for session: WorkoutSession, in context: ModelContext) -> WorkoutCue? {
        guard session.isActive, let plan = try? plan(for: session.id, in: context) else { return nil }
        let original = try? WorkoutPrescription.find(session.id, in: context)
        let id = plan.sourceSetIDs.indices.contains(plan.cursor) ? plan.sourceSetIDs[plan.cursor] : nil
        let target = id.flatMap { try? TrainingTarget.find(id: $0, in: context) }
        let last = session.orderedEntries.last
        let metrics = target.map { target in
            let set = target.set
            if set.durationSeconds != nil { return "Time on iPhone" }
            return SetRowView.performanceText(exercise: target.exercise, weight: set.weight,
                weightUnit: set.weightUnit, reps: set.reps, distance: set.distance,
                distanceUnit: set.distanceUnit, durationSeconds: nil, sprintDetail: nil, emptyLabel: "One set")
        }
        let lastText = last.map { entry in
            let name = String(entry.exercise.name.prefix(48))
            return entry.durationSeconds == nil ? name + " · " + SetRowView.performanceText(entry) : name
        }
        let undoID = undoableSetID(for: plan, in: session)
        return WorkoutCue(position: plan.cursor, total: plan.sourceSetIDs.count, skipped: original?.skipped.count ?? 0,
            exercise: target.map { String($0.exercise.name.prefix(64)) }, metrics: metrics,
            reps: target?.set.reps, last: lastText, targetID: id, revision: original?.revision,
            undoID: undoID, allowsQuickLog: target.map { original?.permitsQuickLog($0, at: plan.cursor) == true } ?? false,
            logged: session.entries.count)
    }

    /// Undo always takes back the newest set. Once an extra set follows the
    /// confirmed one, undoing the plan would delete the wrong set.
    private static func undoableSetID(for plan: WorkoutTrainingPlan, in session: WorkoutSession) -> UUID? {
        guard let id = plan.lastConfirmedID,
              let confirmed = session.entries.first(where: { $0.id == id }),
              !session.entries.contains(where: {
                  ($0.performedAt, $0.createdAt) > (confirmed.performedAt, confirmed.createdAt)
              }) else { return nil }
        return id
    }

    /// The phone can also take back a skip, or step back after the confirmed
    /// set was deleted from the list. Neither removes a set.
    static func canUndo(_ plan: WorkoutTrainingPlan, in session: WorkoutSession) -> Bool {
        guard plan.lastActionIndex != nil else { return false }
        guard let id = plan.lastConfirmedID, session.entries.contains(where: { $0.id == id }) else { return true }
        return undoableSetID(for: plan, in: session) == id
    }

    static func skip(_ plan: WorkoutTrainingPlan, session: WorkoutSession, targetID: UUID, in context: ModelContext) throws {
        guard session.isActive, session.id == plan.sessionID, plan.sourceSetIDs.indices.contains(plan.cursor),
              plan.sourceSetIDs[plan.cursor] == targetID else { throw Failure.changed }
        let original = try WorkoutPrescription.ensure(for: plan, session: session, in: context)
        original?.skipped.append(plan.cursor)
        original?.revision = UUID()
        plan.advance(confirmedID: nil)
        guard context.saveOrRollback() else { throw Failure.save }
        Task { await WorkoutActivityController.refresh() }
    }

    static func confirm(_ plan: WorkoutTrainingPlan, session: WorkoutSession, targetID: UUID,
                        weight: Double?, reps: Int?, distance: Double?, seconds: Double?, effort: Int,
                        requestID: UUID = UUID(), in context: ModelContext) throws -> SetEntry {
        guard session.isActive, session.id == plan.sessionID, plan.sourceSetIDs.indices.contains(plan.cursor),
              plan.sourceSetIDs[plan.cursor] == targetID,
              let source = try TrainingTarget.find(id: targetID, in: context) else { throw Failure.changed }
        let request = WorkoutCommands.LogRequest(exerciseID: source.exercise.id, exerciseName: source.exercise.name,
            reps: reps, weight: weight, distance: distance, durationSeconds: seconds, effort: effort == 0 ? nil : effort)
        guard request.isValid, source.set.reps == nil || reps != nil, source.set.weight == nil || weight != nil,
              source.set.distance == nil || distance != nil, source.set.durationSeconds == nil || seconds != nil else {
            throw Failure.invalid
        }
        let tenths = seconds.map { SprintTiming.tenths(fromSeconds: $0) }
        if let tenths, let previous = source.previous {
            let id = previous.id
            if try context.fetchCount(FetchDescriptor<SprintRepDetail>(predicate: #Predicate { $0.setEntryID == id })) > 0,
               !SprintTiming.isPlausible(tenths: tenths) { throw Failure.invalid }
        }
        let entry = SetEntry(id: requestID, exercise: source.exercise, performedAt: AppEnvironment.now, weight: weight,
            weightUnit: source.set.weightUnit, reps: reps, distance: distance, distanceUnit: source.set.distanceUnit,
            durationSeconds: tenths.map { max(1, SprintTiming.wholeSeconds(fromTenths: $0)) },
            difficulty: effort, restAfterSeconds: source.set.restSeconds ?? source.exercise.defaultRestSeconds)
        try WorkoutPrescription.ensure(for: plan, session: session, in: context)?.record(entry.id)
        plan.advance(confirmedID: entry.id)
        if let tenths, let previous = source.previous, distance == source.set.distance {
            SetLogging.copySprintMetadata(from: previous, to: entry, measuredTenths: tenths, in: context)
        }
        guard WorkoutCommands.commit(entry, session: session, in: context) else { throw Failure.save }
        WorkoutCommands.donateLoggedExercise(entry)
        Task { await WorkoutActivityController.refresh() }
        return entry
    }

    /// Reject a replay after Undo even when the cursor returns to the same
    /// exercise. Lost acknowledgements are safe to retry with the same ID.
    static func perform(sessionID: UUID, targetID: UUID, revision: UUID, requestID: UUID,
                        undo: Bool, reps: Int? = nil, in context: ModelContext) throws {
        guard let session = try context.fetch(WorkoutSessionQueries.active).first, session.id == sessionID,
              let plan = try plan(for: sessionID, in: context) else { throw Failure.changed }
        if !undo, session.entries.contains(where: { $0.id == requestID }) { return }
        guard let original = try WorkoutPrescription.find(sessionID, in: context),
              original.revision == revision else { throw Failure.changed }
        if undo {
            guard undoableSetID(for: plan, in: session) == targetID,
                  plan.lastActionIndex == plan.cursor - 1 else { throw Failure.changed }
            try plan.undoLastAction(in: session, context: context)
            return
        }
        guard plan.sourceSetIDs.indices.contains(plan.cursor), plan.sourceSetIDs[plan.cursor] == targetID,
              let target = try TrainingTarget.find(id: targetID, in: context),
              original.permitsQuickLog(target, at: plan.cursor),
              reps == nil || target.set.reps != nil,
              try context.fetchCount(FetchDescriptor<SetEntry>(predicate: #Predicate { $0.id == requestID })) == 0 else {
            throw Failure.changed
        }
        _ = try confirm(plan, session: session, targetID: targetID, weight: target.set.weight,
            reps: reps ?? target.set.reps, distance: target.set.distance, seconds: nil, effort: 0,
            requestID: requestID, in: context)
    }
}
