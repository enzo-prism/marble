import SwiftData
import SwiftUI

/// A plan contains references to earlier sets. Its cursor and the confirmed set
/// are saved in the same transaction. Planning or skipping never adds history.
@Model
final class WorkoutTrainingPlan {
    @Attribute(.unique) var sessionID: UUID
    var sourceSetIDs: [UUID]
    var cursor: Int
    var lastActionIndex: Int?
    var lastConfirmedID: UUID?

    init(sessionID: UUID, sourceSetIDs: [UUID], cursor: Int = 0) {
        self.sessionID = sessionID
        self.sourceSetIDs = sourceSetIDs
        self.cursor = cursor
    }

    @MainActor
    static func start(from source: WorkoutSession, in context: ModelContext) throws -> WorkoutSession {
        guard try context.fetch(WorkoutSessionQueries.active).isEmpty else { throw PlanError.active }
        guard !source.entries.isEmpty, !source.isActive else { throw PlanError.empty }
        let now = AppEnvironment.now
        let session = WorkoutSession(title: source.displayTitle, startedAt: now, createdAt: now, updatedAt: now)
        context.insert(session)
        context.insert(WorkoutTrainingPlan(sessionID: session.id, sourceSetIDs: source.orderedEntries.map(\.id)))
        guard context.saveOrRollback() else { throw PlanError.save }
        return session
    }

    func advance(confirmedID: UUID?) {
        lastActionIndex = cursor
        lastConfirmedID = confirmedID
        cursor += 1
    }

    @MainActor
    func undoLastAction(in session: WorkoutSession, context: ModelContext) throws {
        guard session.isActive, session.id == sessionID,
              let index = lastActionIndex, cursor == index + 1 else { return }
        let removedID = lastConfirmedID
        if let id = removedID, let entry = session.entries.first(where: { $0.id == id }) {
            let details = try context.fetch(FetchDescriptor<SprintRepDetail>(predicate: #Predicate { $0.setEntryID == id }))
            let goals = try context.fetch(FetchDescriptor<SprintGoalSnapshot>(predicate: #Predicate { $0.setEntryID == id }))
            for detail in details { context.delete(detail) }
            for goal in goals { context.delete(goal) }
            session.entries.removeAll { $0.id == id }
            context.delete(entry)
            session.updatedAt = AppEnvironment.now
        }
        cursor = index
        lastConfirmedID = nil
        lastActionIndex = nil
        guard context.saveOrRollback() else { throw PlanError.save }
        if let removedID { RestActivityController.shared.cancelRest(startedBy: removedID) }
        Task { await WorkoutActivityController.refresh() }
    }

    /// A Watch or Lock Screen repeat can complete the next target when its
    /// exercise and actual metrics agree. A different set remains extra work.
    @MainActor
    static func reconcileRepeat(_ duplicate: SetEntry, session: WorkoutSession, context: ModelContext) throws {
        let id = session.id
        guard let plan = try context.fetch(FetchDescriptor<WorkoutTrainingPlan>(predicate: #Predicate { $0.sessionID == id })).first,
              plan.sourceSetIDs.indices.contains(plan.cursor) else { return }
        let sourceID = plan.sourceSetIDs[plan.cursor]
        guard let target = try context.fetch(FetchDescriptor<SetEntry>(predicate: #Predicate { $0.id == sourceID })).first,
              target.exercise.id == duplicate.exercise.id, target.weight == duplicate.weight,
              target.weightUnit == duplicate.weightUnit, target.reps == duplicate.reps,
              target.distance == duplicate.distance, target.distanceUnit == duplicate.distanceUnit,
              target.durationSeconds == nil, duplicate.durationSeconds == nil else { return }
        plan.advance(confirmedID: duplicate.id)
    }

    enum PlanError: LocalizedError {
        case active, empty, save
        var errorDescription: String? {
            switch self {
            case .active: "Finish your active workout before starting another."
            case .empty: "Choose a completed workout with at least one set."
            case .save: "Marble couldn’t save this change. Try again."
            }
        }
    }
}

struct TrainAgainButton: View {
    let source: WorkoutSession
    let onOpen: () -> Void
    @Environment(\.modelContext) private var context
    @State private var message: String?

    var body: some View {
        Button("Train this again", systemImage: "play.fill") {
            do {
                let session = try WorkoutTrainingPlan.start(from: source, in: context)
                onOpen()
                Task {
                    await NativeWorkoutController.shared.start(for: session)
                    await WorkoutActivityController.refresh()
                }
            } catch { message = error.localizedDescription }
        }
        .accessibilityIdentifier("History.TrainAgain")
        .alert("Start workout", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(message ?? "") }
    }
}

struct TrainingPlanSection: View {
    let session: WorkoutSession
    @Query private var plans: [WorkoutTrainingPlan]
    @Environment(\.modelContext) private var context
    @State private var failure: String?
    init(session: WorkoutSession) {
        self.session = session
        let id = session.id
        _plans = Query(filter: #Predicate<WorkoutTrainingPlan> { $0.sessionID == id })
    }

    var body: some View {
        Group {
            if let plan = plans.first {
                if plan.sourceSetIDs.indices.contains(plan.cursor) {
                    let targetID = plan.sourceSetIDs[plan.cursor]
                    Section("Next set · \(plan.cursor + 1) of \(plan.sourceSetIDs.count)") {
                        TrainingTargetRow(plan: plan, session: session, targetID: targetID)
                            .id(plan.cursor)
                        Button("Skip this set") {
                            plan.advance(confirmedID: nil)
                            if !context.saveOrRollback() { failure = "Couldn’t skip this set." }
                        }
                    }
                }
                if plan.lastActionIndex != nil {
                    Button(plan.lastConfirmedID == nil ? "Undo skipped set" : "Undo last confirmation") {
                        do { try plan.undoLastAction(in: session, context: context) }
                        catch { failure = error.localizedDescription }
                    }
                }
            }
        }
        .alert("Workout", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(failure ?? "") }
    }
}

private struct TrainingTargetRow: View {
    let plan: WorkoutTrainingPlan
    let session: WorkoutSession
    let targetID: UUID
    @Query private var matches: [SetEntry]
    @Environment(\.modelContext) private var context
    @State private var isEditing = false
    @State private var weight: Double?
    @State private var reps: Int?
    @State private var distance: Double?
    @State private var seconds: Double?
    @State private var error: String?

    init(plan: WorkoutTrainingPlan, session: WorkoutSession, targetID: UUID) {
        self.plan = plan
        self.session = session
        self.targetID = targetID
        _matches = Query(filter: #Predicate<SetEntry> { $0.id == targetID })
    }

    var body: some View {
        if let source = matches.first {
            Text(source.exercise.name).font(.headline)
            Text("Last time · " + source.performedAt.formatted(date: .abbreviated, time: .omitted))
                .font(.subheadline)
            Text(SetRowView.performanceText(source, sprintDetail: priorPrecision(source)))
                .font(.title2.monospacedDigit().weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            if isEditing {
                if source.weight != nil {
                    TextField("Weight (\(source.weightUnit.symbol))", value: $weight, format: .number)
                        .keyboardType(.decimalPad)
                }
                if source.reps != nil {
                    TextField("Reps", value: $reps, format: .number).keyboardType(.numberPad)
                }
                if source.distance != nil {
                    TextField("Distance (\(source.distanceUnit.symbol))", value: $distance, format: .number)
                        .keyboardType(.decimalPad)
                }
                if source.durationSeconds != nil {
                    TextField("Time in seconds", value: $seconds, format: .number).keyboardType(.decimalPad)
                }
            } else {
                Button("Edit this set") {
                    weight = source.exercise.displayedWeightInput(from: source.weight)
                    reps = source.reps
                    distance = source.distance
                    seconds = nil
                    isEditing = true
                }
            }
            Button("Confirm completed set", systemImage: "checkmark.circle.fill") {
                confirm(source)
            }
            .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .primary))
            .accessibilityIdentifier("Training.Confirm")
            if let error { Text(error).font(.footnote) }
        } else {
            Text("The previous set was removed. Skip it to continue.")
        }
    }

    private func priorPrecision(_ source: SetEntry) -> SprintRepDetail? {
        guard source.durationSeconds != nil else { return nil }
        let id = source.id
        return try? context.fetch(FetchDescriptor<SprintRepDetail>(predicate: #Predicate { $0.setEntryID == id })).first
    }

    private func confirm(_ source: SetEntry) {
        guard session.isActive, plan.sourceSetIDs.indices.contains(plan.cursor),
              plan.sourceSetIDs[plan.cursor] == targetID else { return }
        let actualWeight = isEditing ? source.exercise.storedWeight(from: weight) : source.weight
        let actualReps = isEditing ? reps : source.reps
        let actualDistance = isEditing ? distance : source.distance
        if source.durationSeconds != nil && (seconds == nil || !isEditing) {
            error = "Enter the time you recorded today."
            if !isEditing {
                weight = source.exercise.displayedWeightInput(from: source.weight)
                reps = source.reps
                distance = source.distance
                isEditing = true
            }
            return
        }
        let request = WorkoutCommands.LogRequest(exerciseID: source.exercise.id, exerciseName: source.exercise.name,
                                                reps: actualReps, weight: actualWeight, distance: actualDistance,
                                                durationSeconds: seconds)
        guard request.isValid, source.reps == nil || actualReps != nil,
              source.weight == nil || actualWeight != nil, source.distance == nil || actualDistance != nil else {
            error = "Check the set’s numbers before confirming."
            return
        }
        let now = AppEnvironment.now
        let tenths = seconds.map { SprintTiming.tenths(fromSeconds: $0) }
        let entry = SetEntry(exercise: source.exercise, performedAt: now, weight: actualWeight,
                             weightUnit: source.weightUnit, reps: actualReps, distance: actualDistance,
                             distanceUnit: source.distanceUnit,
                             durationSeconds: tenths.map { max(1, SprintTiming.wholeSeconds(fromTenths: $0)) },
                             restAfterSeconds: source.restAfterSeconds)
        plan.advance(confirmedID: entry.id)
        if let tenths, actualDistance == source.distance {
            SetLogging.copySprintMetadata(from: source, to: entry, measuredTenths: tenths, in: context)
        }
        guard WorkoutCommands.commit(entry, session: session, in: context) else {
            error = "Couldn’t save this set. Your target is still here."
            return
        }
        WorkoutCommands.donateLoggedExercise(entry)
        Task { await WorkoutActivityController.refresh() }
    }
}
