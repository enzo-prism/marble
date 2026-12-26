import SwiftData
import SwiftUI

struct WorkoutView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(QuickLogCoordinator.self) private var quickLog

    @Query(WorkoutSessionQueries.active)
    private var activeSessions: [WorkoutSession]

    @Query(WorkoutSessionQueries.recentCompleted)
    private var recentSessions: [WorkoutSession]

    @Query(filter: #Predicate<SplitPlan> { $0.isActive == true }, sort: \SplitPlan.updatedAt, order: .reverse)
    private var plans: [SplitPlan]

    @Query(sort: \SprintPrescription.createdAt)
    private var sprintPrescriptions: [SprintPrescription]

    @Query(sort: \SprintVariant.createdAt)
    private var sprintVariants: [SprintVariant]

    @Query private var plannedTargets: [PlannedSetTarget]

    @State private var editingEntry: SetEntry?
    @State private var showingPlan = false
    @State private var showingSettings = false
    @State private var showingFinishConfirmation = false
    @State private var justFinished: UUID?
    @State private var errorMessage: String?

    private var activeSession: WorkoutSession? {
        activeSessions.first
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.backgroundColor(for: colorScheme)
                    .ignoresSafeArea()

                List {
                // Default rows turn grey in a dark sheet.
                Group {
                if let activeSession {
                    TrainingPlanSection(session: activeSession) { hasPlan, planFinished in
                        ActiveWorkoutSection(
                            session: activeSession,
                            hasPlan: hasPlan,
                            planFinished: planFinished,
                            // A guided plan is the workout. A second list to
                            // log from would count the same set as extra work.
                            plannedSets: hasPlan ? [] : todayPlannedSets,
                            targets: targetsByPlannedSet,
                            sprintPrescriptions: sprintPrescriptions,
                            sprintVariants: sprintVariants,
                            onAddSet: openAddSet,
                            onCompletePlanned: completePlannedSet,
                            onEditSet: { editingEntry = $0 },
                            onRepeatSet: repeatSet,
                            onFinish: { showingFinishConfirmation = true }
                        )
                    }
                } else if let justFinished, let session = recentSessions.first(where: { $0.id == justFinished }) {
                    WorkoutReceipt(session: session)
                    Button("Start another workout") { _ = startWorkout() }
                        .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .standard))
                        .accessibilityIdentifier("Workout.Start")
                        .listRowSeparator(.hidden)
                } else {
                    StartWorkoutSection(
                        title: suggestedTitle,
                        plannedSets: todayPlannedSets,
                        targets: targetsByPlannedSet,
                        sprintPrescriptions: sprintPrescriptions,
                        sprintVariants: sprintVariants,
                        onStart: { _ = startWorkout() },
                        onCompletePlanned: completePlannedSet,
                        onEditPlan: { showingPlan = true }
                    )
                }

                if !recentSessions.isEmpty {
                    Section {
                        ForEach(recentSessions) { session in
                            NavigationLink {
                                WorkoutSessionDetailView(session: session)
                            } label: {
                                WorkoutSessionRow(session: session)
                            }
                            .accessibilityIdentifier("Workout.Recent.\(session.id.uuidString)")
                        }
                        NavigationLink("All workouts") { WorkoutHistoryView() }
                            .accessibilityIdentifier("Workout.History")
                    } header: {
                        SectionHeaderView(title: "Recent Workouts")
                    }
                }
                }
                .listRowBackground(Theme.backgroundColor(for: colorScheme))
            }
                .listStyle(.plain)
                .listRowSeparatorTint(Theme.subtleDividerColor(for: colorScheme))
                .scrollContentBackground(.hidden)
                .background(Theme.backgroundColor(for: colorScheme))
                .accessibilityIdentifier("Workout.List")
                .onChange(of: activeSession?.id) { previous, current in
                    if current == nil { justFinished = previous }
                    else { justFinished = nil }
                }
                .marbleKeyboardToolbar(doneIdentifier: "Training.Keyboard.Done")
                .navigationDestination(item: $editingEntry) { SetDetailView(entry: $0) }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    // Below the list, so it never covers the title or toolbar.
                    VStack(spacing: 0) {
                        SetLogNotice(feedback: quickLog.notice)
                        restCountdown
                    }
                }
                .navigationTitle("Workout")
                .navigationBarTitleDisplayMode(.inline)
                .navigationBarGlassBackground()
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            showingPlan = true
                        } label: {
                            Image(systemName: "list.bullet.clipboard")
                        }
                        .accessibilityLabel("Weekly plan")
                        .accessibilityIdentifier("Workout.Plan")
                    }

                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showingSettings = true
                        } label: {
                            Image(systemName: "gearshape")
                        }
                        .accessibilityLabel("Settings")
                        // Identifier intentionally unchanged: WorkoutFlowUITests
                        // and AppStoreScreenshotUITests both drive this button by
                        // "Workout.Data". Only the destination moved — Data &
                        // Backups now lives one level in, under Settings.
                        .accessibilityIdentifier("Workout.Data")
                    }

                    LogSetToolbarItems()
                }
            }
        }
        .sheet(isPresented: quickLogPresentation, onDismiss: {
            quickLog.clearPresentationContext()
        }) {
            AddSetView(
                initialPerformedAt: quickLog.prefillDate,
                initialExercise: fetchExercise(id: quickLog.prefillExerciseID),
                context: quickLog.context,
                activeSession: fetchWorkoutSession(id: quickLog.workoutSessionID) ?? activeSession,
                isPresented: quickLogPresentation
            )
            .modelContext(modelContext)
            .environment(quickLog)
            .presentationDetents(dynamicTypeSize.isAccessibilitySize ? [.large] : [.medium, .large], selection: quickLogDetent)
            .presentationContentInteraction(.scrolls)
            .presentationDragIndicator(.visible)
            .sheetGlassBackground()
        }
        .sheet(isPresented: $showingPlan) {
            SplitView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .sheetGlassBackground()
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .sheetGlassBackground()
        }
        .confirmationDialog("Finish this workout?", isPresented: $showingFinishConfirmation) {
            Button("Finish Workout") { finishWorkout() }
                .accessibilityIdentifier("Workout.Finish.Confirm")
            Button("Cancel", role: .cancel) {}
                .accessibilityIdentifier("Workout.Finish.Cancel")
        } message: {
            let count = activeSession?.entries.count ?? 0
            Text(count == 0 ? "No sets logged. Finishing ends this session without adding sets." :
                "\(count) \(count == 1 ? "set stays" : "sets stay") in your log. Any remaining targets will be left out.")
        }
        .onChange(of: errorMessage) { _, message in
            if message != nil { MarbleHaptics.error() }
        }
        .alert("Workout Error", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
                .accessibilityIdentifier("Workout.Error.OK")
        } message: {
            Text(errorMessage ?? "Please try again.")
        }
        .background(Theme.backgroundColor(for: colorScheme).ignoresSafeArea())
    }

    /// The tab bar's rest pill sits behind this sheet, so every live workout
    /// keeps its own, planned or not.
    @ViewBuilder
    private var restCountdown: some View {
        if activeSession != nil, let rest = RestActivityController.shared.activeRest {
            RestTimerPillView(rest: rest, onEnd: { RestActivityController.shared.cancelRest() })
                .padding(.vertical, MarbleSpacing.xxxs)
                .background(Theme.surfaceColor(for: colorScheme), in: .rect(cornerRadius: MarbleCornerRadius.large))
                .overlay {
                    RoundedRectangle(cornerRadius: MarbleCornerRadius.large)
                        .stroke(Theme.dividerColor(for: colorScheme), lineWidth: 1)
                }
                .padding(.horizontal, MarbleSpacing.m)
                .padding(.vertical, MarbleSpacing.xs)
                .background(Theme.backgroundColor(for: colorScheme))
        }
    }

    private var targetsByPlannedSet: [UUID: PlannedSetTarget] {
        Dictionary(plannedTargets.map { ($0.plannedSetID, $0) }, uniquingKeysWith: { first, _ in first })
    }

    private var activePlan: SplitPlan? { plans.first }

    private var quickLogPresentation: Binding<Bool> {
        Binding(
            get: { quickLog.isPresentingAddSet },
            set: { quickLog.isPresentingAddSet = $0 }
        )
    }

    private var quickLogDetent: Binding<PresentationDetent> {
        Binding(
            get: { dynamicTypeSize.isAccessibilitySize ? .large : quickLog.sheetDetent },
            set: { quickLog.sheetDetent = $0 }
        )
    }

    private func fetchExercise(id: UUID?) -> Exercise? {
        guard let id else { return nil }
        var descriptor = FetchDescriptor<Exercise>(
            predicate: #Predicate<Exercise> { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try? modelContext.fetch(descriptor).first
    }

    private func fetchWorkoutSession(id: UUID?) -> WorkoutSession? {
        guard let id else { return nil }
        var descriptor = FetchDescriptor<WorkoutSession>(
            predicate: #Predicate<WorkoutSession> { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try? modelContext.fetch(descriptor).first
    }

    private var todayPlannedSets: [PlannedSet] {
        guard let day = todaySplitDay else { return [] }
        return day.plannedSets.sorted { $0.order < $1.order }
    }

    private var todaySplitDay: SplitDay? {
        guard let plan = activePlan else { return nil }
        let calendarWeekday = Calendar.current.component(.weekday, from: AppEnvironment.now)
        let weekday = Weekday.allCases.first { $0.calendarWeekday == calendarWeekday }
        return plan.days.first { $0.weekday == weekday }
    }

    private var suggestedTitle: String {
        let title = todaySplitDay?.title.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return title.isEmpty ? "Today's Workout" : title
    }

    @discardableResult
    private func startWorkout(feedback: Bool = true) -> WorkoutSession? {
        guard let session = WorkoutCommands.start(in: modelContext, title: suggestedTitle) else {
            errorMessage = "Marble couldn't start the workout."
            return nil
        }
        Task {
            await NativeWorkoutController.shared.start(for: session)
            await WorkoutActivityController.refresh()
        }
        if feedback { MarbleHaptics.workoutStarted() }
        return session
    }

    private func completePlannedSet(_ plannedSet: PlannedSet) {
        let session = activeSession ?? startWorkout(feedback: false)
        guard let session else { return }
        let last = SetEntryQueries.mostRecentEntry(for: plannedSet.exercise.id, in: modelContext)
        if let target = targetsByPlannedSet[plannedSet.id], target.reps != nil || target.weight != nil {
            logTarget(target, for: plannedSet.exercise, last: last, into: session)
            return
        }
        if let last {
            repeatSet(last, into: session)
            return
        }
        openLogger(for: plannedSet.exercise, in: session)
    }

    /// A target may leave out reps or weight. The last set fills the gap; with
    /// nothing to copy, the logger opens instead of saving half a set.
    private func logTarget(_ target: PlannedSetTarget, for exercise: Exercise, last: SetEntry?, into session: WorkoutSession) {
        guard !quickLog.notice.confirming else { return }
        let metrics = exercise.metrics
        let weight = target.weight ?? last?.weight
        let reps = target.reps ?? last?.reps
        guard !metrics.usesDistance, !metrics.usesDuration,
              !metrics.weightIsRequired || weight != nil, !metrics.repsIsRequired || reps != nil else {
            openLogger(for: exercise, in: session)
            return
        }
        let now = AppEnvironment.now
        let entry = SetEntry(exercise: exercise, performedAt: now, weight: metrics.usesWeight ? weight : nil,
            weightUnit: target.weight == nil ? (last?.weightUnit ?? target.weightUnit) : target.weightUnit,
            reps: metrics.usesReps ? reps : nil,
            restAfterSeconds: last?.restAfterSeconds ?? exercise.defaultRestSeconds, createdAt: now, updatedAt: now)
        guard WorkoutCommands.commit(entry, session: session, in: modelContext) else {
            errorMessage = "Marble couldn't log that set."
            return
        }
        WorkoutCommands.donateLoggedExercise(entry)
        Task { await WorkoutActivityController.refresh() }
        announce(entry, in: session)
    }

    private func openLogger(for exercise: Exercise, in session: WorkoutSession) {
        MarbleHaptics.lightImpact()
        quickLog.open(
            prefillExerciseID: exercise.id,
            workoutSessionID: session.id,
            context: QuickLogContext(title: "Workout", source: suggestedTitle)
        )
    }

    private func openAddSet() {
        MarbleHaptics.lightImpact()
        quickLog.open(
            workoutSessionID: activeSession?.id,
            context: QuickLogContext(title: "Workout", source: activeSession?.title ?? suggestedTitle)
        )
    }

    private func repeatSet(_ entry: SetEntry) {
        repeatSet(entry, into: activeSession)
    }

    private func repeatSet(_ entry: SetEntry, into session: WorkoutSession?) {
        guard !quickLog.notice.confirming else { return }
        // A timed set needs its own time. Copying the last one invents a result.
        if entry.durationSeconds != nil, let session {
            openLogger(for: entry.exercise, in: session)
            return
        }
        if let saved = SetLogging.repeatLatest(of: entry, into: session, in: modelContext) {
            announce(saved, in: session)
        } else {
            errorMessage = "Marble couldn't log that set."
        }
    }

    private func announce(_ entry: SetEntry, in session: WorkoutSession?) {
        let id = entry.id
        quickLog.notice.confirm(LoggedSet(entry)) {
            if SetLogging.undo(id, in: session, context: modelContext) {
                MarbleHaptics.lightImpact()
            } else {
                errorMessage = "Marble couldn't undo that set."
            }
        }
    }

    private func finishWorkout() {
        guard let activeSession else { return }
        guard WorkoutCommands.finish(activeSession, in: modelContext) else {
            errorMessage = "Marble couldn't finish the workout."
            return
        }
        justFinished = activeSession.id
        RestActivityController.shared.cancelRest()
        Task {
            await NativeWorkoutController.shared.finish()
            await HealthSessionExporter.shared.exportIfEnabled(from: modelContext)
            await WorkoutActivityController.refresh()
        }
        MarbleHaptics.success()
        if !activeSession.entries.isEmpty {
            ReviewPrompt.consider(after: .finishedWorkout)
        }
    }
}

private struct ActiveWorkoutSection: View {
    let session: WorkoutSession
    let hasPlan: Bool
    let planFinished: Bool
    let plannedSets: [PlannedSet]
    let targets: [UUID: PlannedSetTarget]
    let sprintPrescriptions: [SprintPrescription]
    let sprintVariants: [SprintVariant]
    let onAddSet: () -> Void
    let onCompletePlanned: (PlannedSet) -> Void
    let onEditSet: (SetEntry) -> Void
    let onRepeatSet: (SetEntry) -> Void
    let onFinish: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.logSetZoomNamespace) private var logSetZoomNamespace

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: MarbleSpacing.m) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: MarbleSpacing.xxs) {
                        Text(session.displayTitle)
                            .font(MarbleTypography.rowTitle)
                        if TestHooks.isAppStoreScreenshotting || TestHooks.isUITesting || TestHooks.isXCTestProcess {
                            Text(DateHelper.formattedDuration(seconds: max(0, Int(AppEnvironment.now.timeIntervalSince(session.startedAt)))))
                                .font(MarbleTypography.rowSubtitle.monospacedDigit())
                                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                        } else {
                            Text(session.startedAt, style: .timer)
                                .font(MarbleTypography.rowSubtitle.monospacedDigit())
                                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                        }
                    }
                    Spacer()
                    Text("LIVE")
                        .font(MarbleTypography.smallLabel)
                        .foregroundStyle(Theme.backgroundColor(for: colorScheme))
                        .padding(.horizontal, MarbleSpacing.s)
                        .padding(.vertical, MarbleSpacing.xxs)
                        .background(Capsule().fill(Theme.primaryTextColor(for: colorScheme)))
                }

                if NativeWorkoutController.shared.isRunning {
                    HStack {
                        if let heartRate = NativeWorkoutController.shared.heartRate {
                            Text("\(Int(heartRate.rounded())) bpm")
                                .monospacedDigit()
                                .privacySensitive()
                                .accessibilityLabel("Heart rate, \(Int(heartRate.rounded())) beats per minute")
                        } else {
                            Text("Health tracking")
                        }
                        Spacer()
                        Button(NativeWorkoutController.shared.isPaused ? "Resume" : "Pause") {
                            if NativeWorkoutController.shared.isPaused { NativeWorkoutController.shared.resume() }
                            else { NativeWorkoutController.shared.pause() }
                        }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("Workout.Health.PauseResume")
                    }
                    .font(MarbleTypography.body)
                }
                if let message = NativeWorkoutController.shared.lastError {
                    Text(message).font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                let actions = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(spacing: MarbleSpacing.xs))
                actions {
                    addSetButton
                    Button("Finish", systemImage: "checkmark", action: onFinish)
                        .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true,
                            prominence: planFinished ? .primary : .standard))
                        .accessibilityIdentifier("Workout.Finish")
                }
            }
            .padding(MarbleSpacing.m)
            .marbleCardBackground()
            .listRowSeparator(.hidden)
            .listRowBackground(Theme.backgroundColor(for: colorScheme))
            .marbleRowInsets()

            if !plannedSets.isEmpty {
                let rows = progress
                let finished = rows.values.reduce(0) { $0 + $1.done }
                let total = rows.values.reduce(0) { $0 + $1.total }
                VStack(alignment: .leading, spacing: MarbleSpacing.xs) {
                    Text("Today’s plan · \(finished) of \(total) sets done")
                        .font(MarbleTypography.sectionTitle.monospacedDigit())
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("Workout.PlanProgress")
                    SetProgressTrack(position: finished, total: total)
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Theme.backgroundColor(for: colorScheme))
                .marbleRowInsets()
                ForEach(plannedSets) { plannedSet in
                    WeeklyPlanRow(plannedSet: plannedSet, target: targets[plannedSet.id], progress: rows[plannedSet.id],
                                  sprintPrescriptions: sprintPrescriptions, sprintVariants: sprintVariants,
                                  onLog: { onCompletePlanned(plannedSet) })
                }
            }

            if session.entries.isEmpty {
                if !hasPlan && plannedSets.isEmpty {
                    EmptyStateView(title: "No sets yet", message: "Add a set to begin.", systemImage: "plus.circle")
                        .listRowSeparator(.hidden)
                        .listRowBackground(Theme.backgroundColor(for: colorScheme))
                        .marbleRowInsets()
                }
            } else {
                if !plannedSets.isEmpty || hasPlan {
                    Text("Logged sets")
                        .font(MarbleTypography.sectionTitle)
                        .padding(.top, MarbleSpacing.m)
                        .accessibilityAddTraits(.isHeader)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Theme.backgroundColor(for: colorScheme))
                        .marbleRowInsets()
                }
                ForEach(ExerciseSetGroup.groups(for: session.orderedEntries)) { group in
                    LiveExerciseRow(group: group, onEditSet: onEditSet, onRepeatSet: onRepeatSet)
                }
            }
        } header: {
            SectionHeaderView(title: "Active Workout")
        }
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @ViewBuilder
    private var addSetButton: some View {
        let button = Button(!hasPlan ? "Add Set" : "Extra set", systemImage: "plus", action: onAddSet)
            .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: !hasPlan ? .primary : .standard))
            .accessibilityIdentifier("Workout.AddSet")
        if let namespace = logSetZoomNamespace {
            button.matchedTransitionSource(id: "log-set", in: namespace)
        } else {
            button
        }
    }

    private var progress: [UUID: WeeklyPlanProgress] {
        WeeklyPlanProgress.rows(
            planned: plannedSets.map { ($0.id, $0.exercise.id, targets[$0.id]?.sets ?? 1) },
            loggedExerciseIDs: session.entries.map(\.exercise.id))
    }
}

/// One planned exercise. Only its Log button saves a set, and a finished row
/// has no button left to press by mistake.
private struct WeeklyPlanRow: View {
    let plannedSet: PlannedSet
    let target: PlannedSetTarget?
    let progress: WeeklyPlanProgress?
    let sprintPrescriptions: [SprintPrescription]
    let sprintVariants: [SprintVariant]
    let onLog: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: MarbleSpacing.xs))
            : AnyLayout(HStackLayout(spacing: MarbleSpacing.s))
        layout {
            HStack(spacing: MarbleSpacing.s) {
                ExerciseIconView(exercise: plannedSet.exercise, fontSize: 17, frameSize: 28)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                    Text(plannedSet.exercise.name)
                        .font(MarbleTypography.exerciseName)
                        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                    if !detail.isEmpty {
                        Text(detail)
                            .font(MarbleTypography.rowSubtitle)
                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            if progress?.isComplete == true {
                Label("Done", systemImage: "checkmark.circle.fill")
                    .labelIconToTitleSpacing(MarbleSpacing.xxs)
                    .font(MarbleTypography.rowTitle)
                    .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                    .frame(minHeight: MarbleLayout.minimumTouchTarget)
                    .accessibilityIdentifier("Workout.PlannedSet.Done.\(plannedSet.id.uuidString)")
            } else {
                Button("Log", action: onLog)
                    .buttonStyle(MarbleActionButtonStyle())
                    .accessibilityLabel("Log \(plannedSet.exercise.name)")
                    .accessibilityHint(target == nil ? "Logs the last weight and reps for this exercise" : "Logs the planned set")
                    .accessibilityIdentifier("Workout.PlannedSet.\(plannedSet.id.uuidString)")
            }
        }
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
        .listRowBackground(Theme.backgroundColor(for: colorScheme))
        .marbleRowInsets()
    }

    private var detail: String {
        [prescription, progress.flatMap { $0.total > 1 ? $0.text : nil }].compactMap { $0 }.joined(separator: " · ")
    }

    private var prescription: String? {
        if let primary = SprintVariant.primary(for: plannedSet.exercise.id, in: sprintVariants) {
            return SprintVariantValue(primary).summary(restSeconds: plannedSet.exercise.defaultRestSeconds)
        }
        if let sprint = sprintPrescriptions.first(where: { $0.exerciseID == plannedSet.exercise.id }) {
            return sprint.summary(distanceUnit: plannedSet.exercise.preferredDistanceUnit,
                                  restSeconds: plannedSet.exercise.defaultRestSeconds)
        }
        return target?.summary(for: plannedSet.exercise)
    }
}

/// Tapping a set opens it. Logging another takes the Repeat button.
private struct LiveExerciseRow: View {
    let group: ExerciseSetGroup
    let onEditSet: (SetEntry) -> Void
    let onRepeatSet: (SetEntry) -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
            HStack(spacing: MarbleSpacing.s) {
                ExerciseIconView(exercise: group.exercise, fontSize: 17, frameSize: 28).accessibilityHidden(true)
                Text(group.exercise.name)
                    .font(MarbleTypography.exerciseName)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            ForEach(Array(group.entries.enumerated()), id: \.element.id) { index, entry in
                Button { onEditSet(entry) } label: {
                    HStack(spacing: MarbleSpacing.s) {
                        Text("\(index + 1)")
                            .font(MarbleTypography.rowSubtitle.monospacedDigit())
                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                            .frame(minWidth: 28)
                        Text(SetRowView.performanceText(entry))
                            .font(MarbleTypography.setValue)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: MarbleSpacing.xs)
                        Image(systemName: "chevron.right")
                            .font(MarbleTypography.rowMeta)
                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    }
                    .frame(minHeight: MarbleLayout.minimumTouchTarget)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Set \(index + 1), \(SetRowView.performanceText(entry))")
                .accessibilityHint("Opens this set for editing")
                .accessibilityIdentifier("Workout.Set.\(entry.id.uuidString)")
            }
            if let last = group.entries.last {
                let timed = last.durationSeconds != nil
                let title = timed ? "Add another set" : "Repeat \(SetRowView.performanceText(last))"
                Button { onRepeatSet(last) } label: {
                    Label(title, systemImage: timed ? "plus" : "arrow.clockwise")
                        .fixedSize(horizontal: false, vertical: true)
                }
                .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true))
                .accessibilityLabel("\(title), \(group.exercise.name)")
                .accessibilityIdentifier("Workout.Repeat.\(group.exercise.id.uuidString)")
            }
        }
        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
        .padding(.vertical, MarbleSpacing.xxxs)
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
        .listRowBackground(Theme.backgroundColor(for: colorScheme))
        .marbleRowInsets()
    }
}

private struct StartWorkoutSection: View {
    let title: String
    let plannedSets: [PlannedSet]
    let targets: [UUID: PlannedSetTarget]
    let sprintPrescriptions: [SprintPrescription]
    let sprintVariants: [SprintVariant]
    let onStart: () -> Void
    let onCompletePlanned: (PlannedSet) -> Void
    let onEditPlan: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var plannedCountText: String {
        let count = plannedSets.reduce(0) { $0 + (targets[$1.id]?.sets ?? 1) }
        return count == 1 ? "1 planned set ready." : "\(count) planned sets ready."
    }

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: MarbleSpacing.m) {
                Text(title)
                    .font(MarbleTypography.rowTitle)
                Text(plannedSets.isEmpty ? "Start freely, or add exercises to today’s plan." : plannedCountText)
                    .font(MarbleTypography.rowSubtitle)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .fixedSize(horizontal: false, vertical: true)
                Button(action: onStart) {
                    Label {
                        Text("Start Workout")
                            .fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        Image(systemName: "play.fill")
                    }
                }
                    .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .primary))
                    .accessibilityIdentifier("Workout.Start")
            }
            .padding(MarbleSpacing.m)
            .marbleCardBackground()
            .listRowSeparator(.hidden)
            .listRowBackground(Theme.backgroundColor(for: colorScheme))
            .marbleRowInsets()

            ForEach(plannedSets) { plannedSet in
                WeeklyPlanRow(plannedSet: plannedSet, target: targets[plannedSet.id], progress: nil,
                              sprintPrescriptions: sprintPrescriptions, sprintVariants: sprintVariants,
                              onLog: { onCompletePlanned(plannedSet) })
            }

            Button(action: onEditPlan) {
                Label {
                    Text("Edit Weekly Plan")
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "list.bullet.clipboard")
                }
                .padding(.vertical, MarbleSpacing.xxs)
            }
                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                .accessibilityIdentifier("Workout.EditPlan")
        } header: {
            SectionHeaderView(title: "Today")
        }
    }
}

struct WorkoutSessionRow: View {
    let session: WorkoutSession

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let stacked = dynamicTypeSize >= .xxLarge
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: MarbleSpacing.xs))
            : AnyLayout(HStackLayout(spacing: MarbleSpacing.s))
        return layout {
            VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                Text(session.displayTitle)
                    .font(MarbleTypography.rowTitle)
                Text(session.startedAt, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                    .font(MarbleTypography.rowMeta)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: stacked ? .leading : .trailing, spacing: MarbleSpacing.xxxs) {
                Text(session.entries.count == 1 ? "1 set" : "\(session.entries.count) sets")
                    .font(MarbleTypography.rowSubtitle)
                if let duration = session.recordedDurationText {
                    Text(duration)
                        .font(MarbleTypography.rowMeta)
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
