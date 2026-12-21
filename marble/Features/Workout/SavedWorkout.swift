import Foundation
import SwiftData

/// A reusable prescription. Sessions get fresh targets, never references into the library.
@Model
final class SavedWorkout {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var title: String
    var exerciseCount: Int
    var setCount: Int
    private var contents: Data

    @MainActor
    init(draft: ParsedWorkoutDraft, id: UUID = UUID(), createdAt: Date) throws {
        guard Self.valid(draft) else { throw WorkoutTrainingPlan.PlanError.invalid }
        self.id = id
        self.createdAt = createdAt
        title = draft.title
        exerciseCount = draft.exercises.count
        setCount = draft.totalSetCount
        contents = try JSONEncoder().encode(draft)
    }

    @MainActor
    static func valid(_ draft: ParsedWorkoutDraft) -> Bool {
        guard !draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              draft.hasContent, draft.importableExercises.count == draft.exercises.count,
              Set(draft.exercises.map(\.id)).count == draft.exercises.count else { return false }
        return draft.exercises.allSatisfy { exercise in
            Set(exercise.sets.map(\.id)).count == exercise.sets.count && exercise.sets.allSatisfy { set in
                WorkoutCommands.LogRequest(exerciseID: exercise.id, exerciseName: exercise.name, reps: set.reps,
                    weight: set.weight, distance: set.distance, durationSeconds: set.durationSeconds.map(Double.init),
                    effort: set.difficulty).isValid && (set.restSeconds.map { (0...86_400).contains($0) } ?? true)
            }
        }
    }

    func read() throws -> ParsedWorkoutDraft {
        var draft = try JSONDecoder().decode(ParsedWorkoutDraft.self, from: contents)
        draft.title = title
        return draft
    }

    @MainActor
    private static func normalized(_ input: ParsedWorkoutDraft) -> ParsedWorkoutDraft {
        var draft = input
        draft.title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if draft.title.isEmpty { draft.title = draft.exercises.first?.trimmedName ?? "" }
        draft.performedAt = nil
        draft.endedAt = nil
        draft.durationSeconds = nil
        draft.interpretedByModel = nil
        for i in draft.exercises.indices {
            for j in draft.exercises[i].sets.indices { draft.exercises[i].sets[j].performedAt = nil }
        }
        return draft
    }

    @MainActor
    func matches(_ input: ParsedWorkoutDraft) -> Bool {
        guard let saved = try? read() else { return false }
        let draft = Self.normalized(input)
        return title == draft.title && Self.sameTargets(saved, draft)
    }

    @MainActor
    static func save(_ input: ParsedWorkoutDraft, in context: ModelContext,
                     linking prescription: WorkoutPrescription? = nil) throws -> SavedWorkout {
        let draft = normalized(input)
        let candidate = try SavedWorkout(draft: draft, createdAt: AppEnvironment.now)
        let name = draft.title
        let matches = try context.fetch(FetchDescriptor<SavedWorkout>(predicate: #Predicate { $0.title == name }))
        let match = matches.first { $0.matches(draft) }
        if let match, prescription == nil { return match }
        let saved = match ?? candidate
        if match == nil { context.insert(candidate) }
        prescription?.savedID = saved.id
        guard context.saveOrRollback() else { throw WorkoutTrainingPlan.PlanError.save }
        return saved
    }

    private static func sameTargets(_ lhs: ParsedWorkoutDraft, _ rhs: ParsedWorkoutDraft) -> Bool {
        guard lhs.notes == rhs.notes, lhs.exercises.count == rhs.exercises.count else { return false }
        return zip(lhs.exercises, rhs.exercises).allSatisfy { a, b in
            guard a.trimmedName == b.trimmedName, a.sets.count == b.sets.count,
                  a.createsNewLibraryExercise == b.createsNewLibraryExercise,
                  a.libraryExerciseID == b.libraryExerciseID || b.libraryExerciseID == nil else { return false }
            return zip(a.sets, b.sets).allSatisfy { left, right in
                var copy = left
                copy.id = right.id
                return copy == right
            }
        }
    }

    @MainActor
    func start(in context: ModelContext) throws -> WorkoutSession {
        try WorkoutTrainingPlan.start(from: read(), in: context, savingMatchesTo: self)
    }

    /// Remember explicit "create new" matches after the first start, within the
    /// session transaction, so repetitions reuse the same exercise history.
    func remember(_ draft: ParsedWorkoutDraft) throws {
        contents = try JSONEncoder().encode(draft)
    }
}
