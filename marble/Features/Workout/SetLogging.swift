import Foundation
import SwiftData

/// Shared "log the same set again" path used by the Journal duplicate action
/// and the active workout's one-thumb complete-set rows.
enum SetLogging {
    @discardableResult
    static func repeatLatest(
        of entry: SetEntry,
        into session: WorkoutSession?,
        in context: ModelContext
    ) -> SetEntry? {
        guard let duplicate = WorkoutCommands.repeatSet(entry, into: session, in: context) else { return nil }
        WorkoutCommands.donateLoggedExercise(duplicate)
        return duplicate
    }

    /// Takes back one set logged moments ago. A guided plan steps back with it.
    @MainActor
    static func undo(_ id: UUID, in session: WorkoutSession?, context: ModelContext) -> Bool {
        do {
            if let session, session.isActive, let plan = try GuidedWorkout.plan(for: session.id, in: context),
               plan.lastConfirmedID == id, plan.lastActionIndex == plan.cursor - 1 {
                try plan.undoLastAction(in: session, context: context)
                return true
            }
            guard let entry = try context.fetch(FetchDescriptor<SetEntry>(predicate: #Predicate { $0.id == id })).first else {
                return true
            }
            try WorkoutCommands.removeLoggedSet(entry, from: session, in: context)
        } catch {
            context.rollback()
            return false
        }
        guard context.saveOrRollback() else { return false }
        RestActivityController.shared.cancelRest(startedBy: id)
        Task { await WorkoutActivityController.refresh() }
        return true
    }

    static func copySprintMetadata(
        from source: SetEntry,
        to destination: SetEntry,
        measuredTenths: Int? = nil,
        in context: ModelContext
    ) {
        let sourceID = source.id
        var goalDescriptor = FetchDescriptor<SprintGoalSnapshot>(
            predicate: #Predicate { $0.setEntryID == sourceID }
        )
        goalDescriptor.fetchLimit = 1
        if let sourceGoal = (try? context.fetch(goalDescriptor))?.first {
            context.insert(SprintGoalSnapshot(
                setEntryID: destination.id,
                exerciseID: destination.exercise.id,
                distance: sourceGoal.distance,
                distanceUnit: sourceGoal.distanceUnit,
                repetitionNumber: nil,
                repetitionCount: sourceGoal.repetitionCount,
                targetLowerSeconds: sourceGoal.targetLowerSeconds,
                targetUpperSeconds: sourceGoal.targetUpperSeconds,
                isInferred: sourceGoal.isInferred,
                createdAt: destination.createdAt
            ))
        }

        var detailDescriptor = FetchDescriptor<SprintRepDetail>(
            predicate: #Predicate { $0.setEntryID == sourceID }
        )
        detailDescriptor.fetchLimit = 1
        if let sourceDetail = (try? context.fetch(detailDescriptor))?.first {
            context.insert(SprintRepDetail(
                setEntryID: destination.id,
                durationTenths: measuredTenths ?? sourceDetail.durationTenths,
                targetLowerTenths: sourceDetail.targetLowerTenths,
                targetUpperTenths: sourceDetail.targetUpperTenths,
                variantID: sourceDetail.variantID,
                createdAt: destination.createdAt
            ))
        }
    }
}
