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
        let original = try WorkoutPrescription(sessionID: session.id, draft: WorkoutRepeatDraft.make(from: source))
        context.insert(original)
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
        let original = try WorkoutPrescription.ensure(for: self, session: session, in: context)
        let removedID = lastConfirmedID
        if let id = removedID, let entry = session.entries.first(where: { $0.id == id }) {
            try WorkoutCommands.removeLoggedSet(entry, from: session, in: context)
        }
        original?.revision = UUID()
        if let removedID { original?.confirmations?.removeAll { $0 == removedID } }
        original?.skipped.removeAll { $0 == index }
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
        try WorkoutPrescription.ensure(for: plan, session: session, in: context)?.record(duplicate.id)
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
    var prominent = true
    let onOpen: () -> Void
    @Environment(\.modelContext) private var context
    @State private var message: String?

    var body: some View {
        let prescription = try? WorkoutPrescription.find(source.id, in: context)
        let original = prescription?.differs(from: source) == true ? try? prescription?.read() : nil
        if let original {
            startButton("Train original plan · " + countLabel(original.totalSetCount),
                        id: "History.TrainOriginal", primary: true) {
                try WorkoutTrainingPlan.start(from: original, in: context, originalSavedID: prescription?.savedID)
            }
        }
        if !source.entries.isEmpty || original == nil {
            startButton(original == nil ? "Train this again" : "Repeat last session · " + countLabel(source.entries.count),
                        id: "History.TrainAgain", primary: original == nil) {
                try WorkoutTrainingPlan.start(from: source, in: context)
            }
            .disabled(source.entries.isEmpty)
        }
    }

    private func countLabel(_ count: Int) -> String { count == 1 ? "1 set" : "\(count) sets" }

    private func startButton(_ title: String, id: String, primary: Bool,
                             start: @escaping () throws -> WorkoutSession) -> some View {
        Button {
            do {
                let session = try start()
                MarbleHaptics.workoutStarted()
                onOpen()
                Task {
                    await NativeWorkoutController.shared.start(for: session)
                    await WorkoutActivityController.refresh()
                }
            } catch {
                MarbleHaptics.error()
                message = error.localizedDescription
            }
        } label: {
            Text(title)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
        }
        .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: primary && prominent ? .primary : .standard))
        .accessibilityIdentifier(id)
        .alert("Start workout", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK", role: .cancel) {}.accessibilityIdentifier("History.StartError.OK")
        } message: { Text(message ?? "") }
    }
}

struct TrainingPlanSection<Actions: View>: View {
    let session: WorkoutSession
    private let actions: (Bool, Bool) -> Actions
    @State private var feedback = SetLogFeedback()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var plans: [WorkoutTrainingPlan]
    @Query private var prescriptions: [WorkoutPrescription]
    @Environment(\.modelContext) private var context
    @State private var failure: String?

    init(session: WorkoutSession, @ViewBuilder actions: @escaping (Bool, Bool) -> Actions) {
        self.session = session
        self.actions = actions
        let id = session.id
        _plans = Query(filter: #Predicate<WorkoutTrainingPlan> { $0.sessionID == id })
        _prescriptions = Query(filter: #Predicate<WorkoutPrescription> { $0.sessionID == id })
    }

    var body: some View {
        // Finishing deletes the plan. Outgoing list rows can still draw during
        // the transition, so give the session controls values, never the model.
        let plan = plans.first { $0.modelContext != nil && !$0.isDeleted }
        if let plan {
            targets(for: plan)
        }
        actions(plan != nil, plan.map { $0.cursor >= $0.sourceSetIDs.count } ?? false)
    }

    private func targets(for plan: WorkoutTrainingPlan) -> some View {
        Section {
            VStack(alignment: .leading, spacing: MarbleSpacing.s) {
                let ids = plan.sourceSetIDs
                let count = session.entries.count
                let pending = ids.indices.contains(plan.cursor)
                let status = pending ? "Set \(plan.cursor + 1) of \(ids.count)" : "End of plan"
                let skipped = Set(prescriptions.first?.skipped ?? [])
                let logged = "\(count) \(count == 1 ? "set" : "sets") logged"
                    + (skipped.isEmpty ? "" : " · \(skipped.count) skipped")
                ViewThatFits(in: .horizontal) {
                    HStack {
                        Text(status).font(MarbleTypography.sectionTitle)
                        Spacer()
                        Text(logged).font(MarbleTypography.rowSubtitle)
                    }
                    VStack(alignment: .leading) {
                        Text(status).font(MarbleTypography.sectionTitle)
                        Text(logged).font(MarbleTypography.rowSubtitle)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(status), \(logged)")
                .accessibilityIdentifier("Training.Progress")
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: plan.cursor)
                SetProgressTrack(position: plan.cursor, total: ids.count, skipped: skipped)
                if pending {
                    TrainingTargetRow(plan: plan, session: session, targetID: ids[plan.cursor], feedback: feedback)
                        .id(ids[plan.cursor])
                } else {
                    Text(count == 0 ? "No sets recorded. Add a set or finish this workout." :
                         "Finish your workout or add another set.")
                        .font(MarbleTypography.body)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("Training.End")
                }
                if let saved = feedback.latest, plan.lastConfirmedID == saved.id {
                    HStack(spacing: MarbleSpacing.s) {
                        SetLogMark(record: saved.personalRecord).id(saved.id)
                        Text(saved.message)
                            .font(MarbleTypography.rowSubtitle.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("Training.Logged")
                    }
                }
                if pending, ids.indices.contains(plan.cursor + 1) {
                    UpcomingTarget(id: ids[plan.cursor + 1])
                }
                if GuidedWorkout.canUndo(plan, in: session) {
                    Button {
                        do {
                            try plan.undoLastAction(in: session, context: context)
                            feedback.clear()
                            MarbleHaptics.lightImpact()
                        } catch {
                            MarbleHaptics.error()
                            failure = error.localizedDescription
                        }
                    } label: {
                        Label(plan.lastConfirmedID == nil ? "Undo skipped set" : "Undo last confirmation",
                              systemImage: "arrow.uturn.backward")
                            .foregroundStyle(.primary)
                            .font(MarbleTypography.rowTitle)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(plan.lastConfirmedID == nil ? "Undo skipped set" : "Undo last confirmation")
                    .accessibilityIdentifier("Training.Undo")
                }
            }
            .padding(.vertical, MarbleSpacing.xs)
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
        .tint(.primary)
        .alert("Workout", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(failure ?? "") }
    }
}

/// Read just one target ahead. A missing or removed target is never counted as a completed set.
private struct UpcomingTarget: View {
    @Query private var entries: [SetEntry]
    @Query private var notes: [NoteTrainingTarget]

    init(id: UUID) {
        _entries = Query(filter: #Predicate<SetEntry> { $0.id == id })
        _notes = Query(filter: #Predicate<NoteTrainingTarget> { $0.id == id })
    }

    var body: some View {
        if let target = notes.first.flatMap(TrainingTarget.init(note:)) ?? entries.first.map(TrainingTarget.init(previous:)) {
            let set = target.set
            // A past sprint may have tenths in a separate record. Keep the preview
            // to the exercise name for timed work and show precision on its turn.
            let metrics = set.durationSeconds == nil ? SetRowView.performanceText(
                exercise: target.exercise, weight: set.weight, weightUnit: set.weightUnit, reps: set.reps,
                distance: set.distance, distanceUnit: set.distanceUnit, durationSeconds: nil,
                sprintDetail: nil, emptyLabel: "") : ""
            let suffix = metrics.isEmpty ? "" : " · " + metrics
            let summary = "Up next · \(target.exercise.name)\(suffix)"
            HStack(alignment: .firstTextBaseline) {
                Image(systemName: "arrow.right").accessibilityHidden(true)
                Text(summary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("Training.Next")
            }
            .font(MarbleTypography.rowSubtitle)
            .foregroundStyle(.primary)
        }
    }
}

extension EnvironmentValues {
    @Entry var requestedTrainingEdit: Binding<UUID?> = .constant(nil)
}

private struct TrainingTargetRow: View {
    @Environment(\.requestedTrainingEdit) private var requestedEdit
    let plan: WorkoutTrainingPlan
    let session: WorkoutSession
    let targetID: UUID
    let feedback: SetLogFeedback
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

    init(plan: WorkoutTrainingPlan, session: WorkoutSession, targetID: UUID, feedback: SetLogFeedback) {
        self.feedback = feedback
        self.plan = plan
        self.session = session
        self.targetID = targetID
        _noteTargets = Query(filter: #Predicate<NoteTrainingTarget> { $0.id == targetID })
        _matches = Query(filter: #Predicate<SetEntry> { $0.id == targetID })
    }

    var body: some View {
        if let source = noteTargets.first.flatMap(TrainingTarget.init(note:)) ?? matches.first.map(TrainingTarget.init(previous:)) {
            VStack(alignment: .leading, spacing: MarbleSpacing.xs) {
                Text(source.exercise.name)
                    .font(MarbleTypography.screenTitle)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("Training.Exercise")
                    .onChange(of: requestedEdit.wrappedValue, initial: true) { _, value in
                        guard value == targetID else { return }
                        requestedEdit.wrappedValue = nil
                        guard !isEditing else { return }
                        weight = source.exercise.displayedWeightInput(from: source.set.weight)
                        reps = reps ?? source.set.reps
                        distance = source.set.distance
                        isEditing = true
                    }
                let target = SetRowView.performanceText(exercise: source.exercise, weight: source.set.weight,
                    weightUnit: source.set.weightUnit, reps: source.set.reps, distance: source.set.distance,
                    distanceUnit: source.set.distanceUnit, durationSeconds: source.set.durationSeconds,
                    sprintDetail: priorPrecision(source), emptyLabel: "One set")
                if let previous = source.previous {
                    Text("Last time · \(previous.performedAt.formatted(date: .abbreviated, time: .omitted))")
                        .font(MarbleTypography.rowSubtitle)
                } else {
                    Text(source.set.positionInExercise ?? "Planned set")
                        .font(MarbleTypography.rowSubtitle)
                        .accessibilityIdentifier("Training.Position")
                }
                Text(target)
                    .font(MarbleTypography.hero.monospacedDigit())
                    .accessibilityIdentifier("Training.Target")
                let rest = source.set.restSeconds ?? source.exercise.defaultRestSeconds
                HStack(spacing: 6) {
                    Image(systemName: "timer").accessibilityHidden(true)
                    Text(rest == 0 ? "No rest" : "Rest after set · \(DateHelper.formattedDuration(seconds: rest))")
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel(rest == 0 ? "No rest" : "Rest after set, \(rest) seconds")
                        .accessibilityIdentifier("Training.Rest")
                }
                .font(MarbleTypography.rowTitle.monospacedDigit())
                .foregroundStyle(.primary)
                if let notes = source.set.notes, !notes.isEmpty { Text(notes).font(MarbleTypography.body) }
                if let effort = source.set.difficulty { Text("Planned effort · RPE \(effort)").font(MarbleTypography.rowSubtitle) }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, MarbleSpacing.xs)
            Divider()
            if let previousReps = source.set.reps, !isEditing {
                Stepper(value: Binding(get: { reps ?? previousReps }, set: { value in
                    guard value != (reps ?? previousReps) else { return }
                    reps = value
                    MarbleHaptics.selection()
                }), in: 0...100_000) {
                    Text("Reps today · \(reps ?? previousReps)")
                        .font(MarbleTypography.sectionTitle.monospacedDigit())
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(minHeight: 44)
                .accessibilityIdentifier("Training.Reps")
            }
            if isEditing {
                if source.set.weight != nil {
                    metric("Weight (\(source.set.weightUnit.symbol))", id: "Training.Weight") {
                        TextField("Weight (\(source.set.weightUnit.symbol))", value: $weight, format: .number)
                            .keyboardType(.decimalPad)
                            .accessibilityLabel("Weight in \(source.set.weightUnit.symbol)")
                    }
                }
                if source.set.reps != nil {
                    metric("Reps", id: "Training.RepsInput") {
                        TextField("Reps", value: $reps, format: .number)
                            .keyboardType(.numberPad)
                            .accessibilityLabel("Reps")
                    }
                }
                if source.set.distance != nil {
                    metric("Distance (\(source.set.distanceUnit.symbol))", id: "Training.Distance") {
                        TextField("Distance (\(source.set.distanceUnit.symbol))", value: $distance, format: .number)
                            .keyboardType(.decimalPad)
                            .accessibilityLabel("Distance in \(source.set.distanceUnit.symbol)")
                    }
                }
            }
            Menu {
                ForEach(0...10, id: \.self) { value in
                    Button {
                        guard effort != value else { return }
                        effort = value
                        MarbleHaptics.selection()
                    } label: {
                        let label = value == 0 ? "Unrated" : "RPE \(value)"
                        if effort == value { Label(label, systemImage: "checkmark") }
                        else { Text(label) }
                    }
                    .accessibilityIdentifier("Training.Effort.\(value)")
                }
            } label: {
                HStack {
                    Text("Effort today")
                    Spacer()
                    Text(effort == 0 ? "Unrated" : "RPE \(effort)").fontWeight(.medium)
                    Image(systemName: "chevron.up.chevron.down").font(.caption).accessibilityHidden(true)
                }
                .font(MarbleTypography.body)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Effort today")
            .accessibilityValue(effort == 0 ? "Unrated" : "RPE \(effort)")
            .accessibilityIdentifier("Training.Effort")
            if source.set.durationSeconds != nil {
                metric("Time today (sec)", id: "Training.Time") {
                    TextField("Seconds", value: $seconds, format: .number)
                        .keyboardType(.decimalPad)
                        .accessibilityLabel("Time today in seconds")
                        .disabled(stopwatchRunning)
                }
                SprintStopwatchView(tenths: Binding(
                    get: { seconds.flatMap { $0.isFinite && $0 >= 0 && $0 <= 86_400 ? SprintTiming.tenths(fromSeconds: $0) : nil } },
                    set: { seconds = $0.map { Double($0) / 10 } }
                ), maximumTenths: priorPrecision(source) == nil ? 864_000 : SprintTiming.maxTenths,
                   onRunningChanged: { stopwatchRunning = $0 })
            }
            if let error { Text(error).font(MarbleTypography.body).accessibilityIdentifier("Training.Error") }
            Button {
                confirm(source)
            } label: {
                HStack(spacing: MarbleSpacing.s) {
                    Image(systemName: "checkmark.circle.fill").accessibilityHidden(true)
                    Text(confirmationLabel(source))
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .primary))
            .disabled(stopwatchRunning || (source.set.durationSeconds != nil && (seconds ?? 0) <= 0))
            .accessibilityLabel(confirmationLabel(source))
            .accessibilityIdentifier("Training.Confirm")
            let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
            layout {
                Button {
                    weight = source.exercise.displayedWeightInput(from: source.set.weight)
                    reps = isEditing ? nil : (reps ?? source.set.reps)
                    distance = source.set.distance
                    if isEditing { effort = 0 }
                    error = nil
                    isEditing.toggle()
                    MarbleHaptics.selection()
                } label: {
                    Text(isEditing ? "Reset edits" : "Edit this set").lineLimit(nil)
                }
                .accessibilityIdentifier("Training.Edit")
                skipButton
            }
            .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true))
        } else {
            Text("The previous set was removed. Skip it to continue.")
            skipButton.buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true))
            if let error { Text(error) }
        }
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorScheme) private var colorScheme

    private var skipButton: some View {
        Button {
            guard session.isActive, plan.sourceSetIDs.indices.contains(plan.cursor),
                  plan.sourceSetIDs[plan.cursor] == targetID else { return }
            do {
                try GuidedWorkout.skip(plan, session: session, targetID: targetID, in: context)
                feedback.clear()
                MarbleHaptics.lightImpact()
            } catch {
                MarbleHaptics.error()
                self.error = error.localizedDescription
            }
        } label: {
            Text("Skip this set").lineLimit(nil)
        }
        .accessibilityIdentifier("Training.Skip")
        .disabled(stopwatchRunning)
    }

    private func metric<V: View>(_ label: String, id: String, @ViewBuilder field: () -> V) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
        return layout {
            Text(label).fixedSize(horizontal: false, vertical: true).accessibilityHidden(true)
            if !dynamicTypeSize.isAccessibilitySize { Spacer() }
            field()
                .multilineTextAlignment(.trailing)
                .padding(.horizontal, 12)
                .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : 150, minHeight: 48)
                .background(Theme.controlFillColor(for: colorScheme), in: .rect(cornerRadius: 10))
                .accessibilityIdentifier(id)
        }
    }

    private func priorPrecision(_ source: TrainingTarget) -> SprintRepDetail? {
        guard source.set.durationSeconds != nil else { return nil }
        guard let id = source.previous?.id else { return nil }
        return try? context.fetch(FetchDescriptor<SprintRepDetail>(predicate: #Predicate { $0.setEntryID == id })).first
    }

    private func valuesToday(_ source: TrainingTarget) -> (weight: Double?, reps: Int?, distance: Double?) {
        (isEditing ? source.exercise.storedWeight(from: weight) : source.set.weight,
         isEditing ? reps : (reps ?? source.set.reps),
         isEditing ? distance : source.set.distance)
    }

    private func confirmationLabel(_ source: TrainingTarget) -> String {
        let actual = valuesToday(source)
        guard source.set.durationSeconds == nil else {
            return (seconds ?? 0) > 0 ? "Log timed set" : "Enter or time this set"
        }
        guard source.set.reps == nil || actual.reps != nil,
              source.set.weight == nil || actual.weight != nil,
              source.set.distance == nil || actual.distance != nil else { return "Confirm completed set" }
        let metrics = SetRowView.performanceText(exercise: source.exercise, weight: actual.weight,
            weightUnit: source.set.weightUnit, reps: actual.reps, distance: actual.distance,
            distanceUnit: source.set.distanceUnit, durationSeconds: nil, sprintDetail: nil, emptyLabel: "completed set")
        return "Log " + metrics
    }

    private func confirm(_ source: TrainingTarget) {
        guard !feedback.confirming, session.isActive, plan.sourceSetIDs.indices.contains(plan.cursor),
              plan.sourceSetIDs[plan.cursor] == targetID else { return }
        let (actualWeight, actualReps, actualDistance) = valuesToday(source)
        guard source.set.durationSeconds == nil || seconds != nil else { return }
        do {
            let entry = try GuidedWorkout.confirm(plan, session: session, targetID: targetID, weight: actualWeight,
                reps: actualReps, distance: actualDistance, seconds: seconds, effort: effort, in: context)
            feedback.confirm(LoggedSet(entry), finalTarget: plan.cursor == plan.sourceSetIDs.count)
        } catch {
            MarbleHaptics.error()
            self.error = error.localizedDescription
        }
    }
}
