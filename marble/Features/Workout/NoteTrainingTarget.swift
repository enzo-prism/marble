import Foundation
import SwiftData

/// Reviewed prescriptions belong to a session. Only a confirmation creates a SetEntry.
@Model
final class NoteTrainingTarget {
    @Attribute(.unique) var id: UUID
    var sessionID: UUID
    var exercise: Exercise?
    private var prescription: Data

    @MainActor
    init(id: UUID = UUID(), sessionID: UUID, exercise: Exercise, set: ParsedSetDraft) throws {
        let metrics = WorkoutCommands.LogRequest(exerciseID: exercise.id, exerciseName: exercise.name, reps: set.reps,
                                                 weight: set.weight, distance: set.distance, durationSeconds: set.durationSeconds.map(Double.init),
                                                 effort: set.difficulty)
        guard metrics.isValid, set.restSeconds.map({ $0 >= 0 && $0 <= 86_400 }) ?? true else { throw WorkoutTrainingPlan.PlanError.invalid }
        self.id = id
        self.sessionID = sessionID
        self.exercise = exercise
        self.prescription = try JSONEncoder().encode(set)
    }

    func readSet() throws -> ParsedSetDraft {
        try JSONDecoder().decode(ParsedSetDraft.self, from: prescription)
    }
}

struct TrainingTarget {
    let exercise: Exercise
    let set: ParsedSetDraft
    let previous: SetEntry?

    init(previous: SetEntry) {
        self.previous = previous
        exercise = previous.exercise
        set = ParsedSetDraft(weight: previous.weight, weightUnit: previous.weightUnit, reps: previous.reps,
                             distance: previous.distance, distanceUnit: previous.distanceUnit,
                             durationSeconds: previous.durationSeconds, restSeconds: previous.restAfterSeconds)
    }

    init?(note: NoteTrainingTarget) {
        guard let exercise = note.exercise, let set = try? note.readSet() else { return nil }
        self.exercise = exercise
        self.set = set
        previous = nil
    }

    @MainActor
    static func find(id: UUID, in context: ModelContext) throws -> TrainingTarget? {
        if let note = try context.fetch(FetchDescriptor<NoteTrainingTarget>(predicate: #Predicate { $0.id == id })).first {
            return TrainingTarget(note: note)
        }
        return try context.fetch(FetchDescriptor<SetEntry>(predicate: #Predicate { $0.id == id })).first.map(TrainingTarget.init(previous:))
    }
}

extension WorkoutTrainingPlan {
    @MainActor
    static func start(from draft: ParsedWorkoutDraft, in context: ModelContext, savingMatchesTo saved: SavedWorkout? = nil,
                      originalSavedID: UUID? = nil) throws -> WorkoutSession {
        guard try context.fetch(WorkoutSessionQueries.active).isEmpty else { throw PlanError.active }
        let exercises = draft.importableExercises
        guard let first = exercises.first else { throw PlanError.empty }
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let now = AppEnvironment.now
        let session = WorkoutSession(title: title.isEmpty ? first.trimmedName : title, startedAt: now,
                                     notes: draft.notes, createdAt: now, updatedAt: now)
        do {
            context.insert(session)
            var resolver = WorkoutImportMapper.Resolver(in: context)
            var ids: [UUID] = []
            var resolved = draft
            resolved.exercises = exercises
            resolved.title = session.title
            for (index, item) in exercises.enumerated() {
                let exercise = try WorkoutScanImporter.resolveExercise(item, using: &resolver)
                resolved.exercises[index].libraryExerciseID = exercise.id
                resolved.exercises[index].createsNewLibraryExercise = false
                for (offset, prescription) in item.sets.enumerated() {
                    var set = prescription
                    if saved != nil {
                        set.positionInExercise = "Set \(offset + 1) of \(item.sets.count) for this exercise"
                    }
                    let target = try NoteTrainingTarget(sessionID: session.id, exercise: exercise, set: set)
                    context.insert(target)
                    ids.append(target.id)
                }
            }
            context.insert(WorkoutTrainingPlan(sessionID: session.id, sourceSetIDs: ids))
            // The migration fixture also runs this importer against a V8 container.
            if context.container.schema.entitiesByName["WorkoutPrescription"] != nil {
                context.insert(try WorkoutPrescription(sessionID: session.id, draft: resolved, savedID: saved?.id ?? originalSavedID))
            }
            try saved?.remember(resolved)
            try context.save()
            return session
        } catch {
            context.rollback()
            throw error
        }
    }
}
