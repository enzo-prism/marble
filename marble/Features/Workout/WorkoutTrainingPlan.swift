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
        guard let target = try TrainingTarget.find(id: sourceID, in: context),
              target.exercise.id == duplicate.exercise.id, target.set.weight == duplicate.weight,
              target.set.weightUnit == duplicate.weightUnit, target.set.reps == duplicate.reps,
              target.set.distance == duplicate.distance, target.set.distanceUnit == duplicate.distanceUnit,
              target.set.durationSeconds == nil, duplicate.durationSeconds == nil else { return }
        plan.advance(confirmedID: duplicate.id)
    }

    enum PlanError: LocalizedError {
        case active, empty, save, invalid
        var errorDescription: String? {
            switch self {
            case .invalid: "Check the planned weights, reps, time, effort and rest before training."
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
        Button {
            do {
                let session = try WorkoutTrainingPlan.start(from: source, in: context)
                onOpen()
                Task {
                    await NativeWorkoutController.shared.start(for: session)
                    await WorkoutActivityController.refresh()
                }
            } catch { message = error.localizedDescription }
        } label: {
            Text("Train this again")
                .font(.headline)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .primary))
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
    @Query private var noteTargets: [NoteTrainingTarget]
    @Environment(\.modelContext) private var context
    @State private var isEditing = false
    @State private var weight: Double?
    @State private var reps: Int?
    @State private var distance: Double?
    @State private var effort = 0
    @State private var stopwatchRunning = false
    @State private var seconds: Double?
    @State private var error: String?

    init(plan: WorkoutTrainingPlan, session: WorkoutSession, targetID: UUID) {
        self.plan = plan
        self.session = session
        self.targetID = targetID
        _noteTargets = Query(filter: #Predicate<NoteTrainingTarget> { $0.id == targetID })
        _matches = Query(filter: #Predicate<SetEntry> { $0.id == targetID })
    }

    var body: some View {
        if let source = noteTargets.first.flatMap(TrainingTarget.init(note:)) ?? matches.first.map(TrainingTarget.init(previous:)) {
            Text(source.exercise.name).font(.headline)
            if let previous = source.previous {
                Text("Last time · " + previous.performedAt.formatted(date: .abbreviated, time: .omitted)).font(.subheadline)
            } else {
                Text("From your note").font(.subheadline)
                if let notes = source.set.notes, !notes.isEmpty { Text(notes).font(.body) }
                if let effort = source.set.difficulty { Text("Planned effort · RPE \(effort)").font(.subheadline) }
            }
            Text(SetRowView.performanceText(exercise: source.exercise, weight: source.set.weight, weightUnit: source.set.weightUnit,
                                            reps: source.set.reps, distance: source.set.distance, distanceUnit: source.set.distanceUnit,
                                            durationSeconds: source.set.durationSeconds, sprintDetail: priorPrecision(source), emptyLabel: "One set"))
                .font(.title2.monospacedDigit().weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            if let previousReps = source.set.reps, !isEditing {
                Stepper(value: Binding(get: { reps ?? previousReps }, set: { reps = $0 }), in: 0...100_000) {
                    Text("Reps today · \(reps ?? previousReps)")
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityIdentifier("Training.Reps")
            }
            if isEditing {
                if source.set.weight != nil {
                    TextField("Weight (\(source.set.weightUnit.symbol))", value: $weight, format: .number)
                        .keyboardType(.decimalPad)
                        .accessibilityLabel("Weight in \(source.set.weightUnit.symbol)")
                }
                if source.set.reps != nil {
                    TextField("Reps", value: $reps, format: .number).keyboardType(.numberPad)
                        .accessibilityLabel("Reps")
                }
                if source.set.distance != nil {
                    TextField("Distance (\(source.set.distanceUnit.symbol))", value: $distance, format: .number)
                        .keyboardType(.decimalPad)
                        .accessibilityLabel("Distance in \(source.set.distanceUnit.symbol)")
                }
                Picker("Effort today", selection: $effort) {
                    Text("Unrated").tag(0)
                    ForEach(1...10, id: \.self) { value in Text("RPE \(value)").tag(value) }
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("Training.Effort")
            } else {
                Button("Edit this set") {
                    weight = source.exercise.displayedWeightInput(from: source.set.weight)
                    reps = reps ?? source.set.reps
                    distance = source.set.distance
                    isEditing = true
                }
            }
            if source.set.durationSeconds != nil {
                TextField("Time today in seconds", value: $seconds, format: .number)
                    .keyboardType(.decimalPad)
                    .accessibilityLabel("Time today in seconds")
                    .disabled(stopwatchRunning)
                SprintStopwatchView(tenths: Binding(
                    get: { seconds.flatMap { $0.isFinite && $0 >= 0 && $0 <= 86_400 ? SprintTiming.tenths(fromSeconds: $0) : nil } },
                    set: { seconds = $0.map { Double($0) / 10 } }
                ), maximumTenths: priorPrecision(source) == nil ? 864_000 : SprintTiming.maxTenths,
                   onRunningChanged: { stopwatchRunning = $0 })
            }
            Button("Confirm completed set", systemImage: "checkmark.circle.fill") {
                confirm(source)
            }
            .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .primary))
            .disabled(stopwatchRunning || (source.set.durationSeconds != nil && (seconds ?? 0) <= 0))
            .accessibilityIdentifier("Training.Confirm")
            if let error { Text(error).font(.footnote) }
        } else {
            Text("The previous set was removed. Skip it to continue.")
        }
    }

    private func priorPrecision(_ source: TrainingTarget) -> SprintRepDetail? {
        guard source.set.durationSeconds != nil else { return nil }
        guard let id = source.previous?.id else { return nil }
        return try? context.fetch(FetchDescriptor<SprintRepDetail>(predicate: #Predicate { $0.setEntryID == id })).first
    }

    private func confirm(_ source: TrainingTarget) {
        guard session.isActive, plan.sourceSetIDs.indices.contains(plan.cursor),
              plan.sourceSetIDs[plan.cursor] == targetID else { return }
        let actualWeight = isEditing ? source.exercise.storedWeight(from: weight) : source.set.weight
        let actualReps = isEditing ? reps : (reps ?? source.set.reps)
        let actualDistance = isEditing ? distance : source.set.distance
        guard source.set.durationSeconds == nil || seconds != nil else { return }
        let request = WorkoutCommands.LogRequest(exerciseID: source.exercise.id, exerciseName: source.exercise.name,
                                                reps: actualReps, weight: actualWeight, distance: actualDistance,
                                                durationSeconds: seconds)
        guard request.isValid, source.set.reps == nil || actualReps != nil,
              source.set.weight == nil || actualWeight != nil, source.set.distance == nil || actualDistance != nil else {
            error = "Check the set’s numbers before confirming."
            return
        }
        let tenths = seconds.map { SprintTiming.tenths(fromSeconds: $0) }
        if let tenths, priorPrecision(source) != nil, !SprintTiming.isPlausible(tenths: tenths) {
            error = "Enter a sprint time between 0.1 seconds and 30 minutes."
            return
        }
        let now = AppEnvironment.now
        let entry = SetEntry(exercise: source.exercise, performedAt: now, weight: actualWeight,
                             weightUnit: source.set.weightUnit, reps: actualReps, distance: actualDistance,
                             distanceUnit: source.set.distanceUnit,
                             durationSeconds: tenths.map { max(1, SprintTiming.wholeSeconds(fromTenths: $0)) },
                             difficulty: effort, restAfterSeconds: source.set.restSeconds ?? source.exercise.defaultRestSeconds)
        plan.advance(confirmedID: entry.id)
        if let tenths, let previous = source.previous, actualDistance == source.set.distance {
            SetLogging.copySprintMetadata(from: previous, to: entry, measuredTenths: tenths, in: context)
        }
        guard WorkoutCommands.commit(entry, session: session, in: context) else {
            error = "Couldn’t save this set. Your target is still here."
            return
        }
        WorkoutCommands.donateLoggedExercise(entry)
        Task { await WorkoutActivityController.refresh() }
    }
}
