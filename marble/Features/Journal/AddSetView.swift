import AppIntents
import SwiftUI
import SwiftData
import UIKit
import Combine

struct AddSetView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    @Environment(QuickLogCoordinator.self) private var quickLog
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @Query(sort: \SprintPrescription.createdAt)
    private var sprintPrescriptions: [SprintPrescription]

    @Query(sort: \SprintVariant.createdAt)
    private var sprintVariantModels: [SprintVariant]

    @Binding private var isPresented: Bool
    @State private var selectedExerciseID: UUID?
    @State private var selectedExerciseSnapshot: ExerciseSnapshot?
    @State private var performedAt: Date
    @State private var logAtSaveTime: Bool
    @State private var feedback = SetLogFeedback()
    @State private var loggedCount = 0
    @State private var showUndoError = false
    @State private var weight: Double?
    /// Seeded from the user's onboarding/Settings preference. A previous entry
    /// for the selected exercise still overrides this in `applyDefaults` — the
    /// preference only decides where a brand-new exercise starts.
    @State private var weightUnit: WeightUnit = AddSetView.initialWeightUnit(
        preference: AddSetView.preferredWeightUnit,
        lastEntryUnit: nil
    )
    @State private var reps: Int?
    @State private var distance: Double?
    @State private var distanceUnit: DistanceUnit = .meters
    @State private var durationSeconds: Int?
    @State private var difficulty: Int = 0
    @State private var restAfterSeconds: Int = 60
    @State private var notes: String = ""
    @State private var showDetails = false
    @State private var addedLoad = false
    @State private var logReps = false
    @State private var logDistance = false
    @State private var logDuration = false
    @State private var isKeyboardVisible = false
    @State private var didInitialize = false
    @State private var showSaveError = false
    @State private var showMissingExercise = false
    @State private var lastEntry: SetEntry?
    @State private var personalRecords: ExercisePersonalRecords?
    @State private var sprintSequenceCompleted = 0
    /// Which of the exercise's sprint variants this sequence is running.
    /// Value-typed and resolved in `applyDefaults` so a mid-sheet edit or
    /// delete of the backing row can't strand the logger.
    @State private var selectedSprintVariant: SprintVariantValue?
    /// Precise sprint time for the rep being entered (see `SprintTiming`).
    /// The whole-second `durationSeconds` state is not used for sprints; the
    /// rounded value is derived at save so legacy columns stay populated.
    @State private var sprintTimeTenths: Int?
    /// Every rep saved in this sheet's sequence, for the final-rep rollup.
    @State private var sequenceOutcomes: [SprintRepOutcome] = []
    @State private var showSprintSummary = false
    /// Cached progression nudge for the selected variant. Computed on
    /// selection changes only — the card renders per keystroke and must not
    /// refetch history each time.
    @State private var progressionHintText: String?
    private let context: QuickLogContext?
    private let activeSession: WorkoutSession?
    private let repsRange: ClosedRange<Int> = 1...20
    private let defaultRepsValue: Int = 10

    init(
        initialPerformedAt: Date = AppEnvironment.now,
        initialExercise: Exercise? = nil,
        context: QuickLogContext? = nil,
        activeSession: WorkoutSession? = nil,
        isPresented: Binding<Bool> = .constant(true)
    ) {
        _performedAt = State(initialValue: initialPerformedAt)
        _logAtSaveTime = State(initialValue: Calendar.current.isDate(initialPerformedAt, inSameDayAs: AppEnvironment.now))
        _selectedExerciseID = State(initialValue: initialExercise?.id)
        self.context = context
        self.activeSession = activeSession
        _isPresented = isPresented
    }

    /// The default weight unit chosen during onboarding or in Settings.
    /// `nil` when the user has never expressed a preference (everyone who
    /// upgraded from 2.1 without onboarding), which keeps the historical `.lb`
    /// default intact.
    static var preferredWeightUnit: WeightUnit? { WorkoutCommands.preferredWeightUnit }

    /// Which unit a fresh set starts in.
    ///
    /// Precedence is deliberate and has bitten this repo before: the unit the
    /// user *last actually logged for this exercise* is the strongest signal and
    /// always wins. The stored preference is only the starting point when there
    /// is no prior entry, and `.lb` is the last resort so behaviour is unchanged
    /// for anyone who never set a preference.
    nonisolated static func initialWeightUnit(
        preference: WeightUnit?,
        lastEntryUnit: WeightUnit?
    ) -> WeightUnit {
        WorkoutCommands.initialWeightUnit(preference: preference, lastEntryUnit: lastEntryUnit)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if showSprintSummary, let variant = selectedSprintVariant {
                    SprintSequenceSummaryView(variant: variant, outcomes: sequenceOutcomes)
                } else {
                List {
                    Section {
                        NavigationLink {
                            ExercisePickerView(selectedExercise: exerciseSelection)
                                .onAppear(perform: expandSheetIfNeeded)
                        } label: {
                            exercisePickerRow
                        }
                        .accessibilityIdentifier("AddSet.ExercisePicker")
                        .accessibilityValue(selectedExerciseSnapshot?.name ?? "Select")

                        if let context {
                            sessionContextRow(context)
                        }
                    }

                if let exercise = selectedExerciseSnapshot {
                    if let variant = activeSprintVariant(for: exercise) {
                        Section {
                            SprintGoalCardView(
                                variant: variant,
                                allVariants: exercise.sprintVariants,
                                restSeconds: restAfterSeconds,
                                completedRepetitions: completedSprintRepetitions(for: exercise.id),
                                actualTenths: sprintTimeTenths,
                                progressionHint: progressionHintText,
                                onSelectVariant: { switchSprintVariant(to: $0) }
                            )
                            .listRowSeparator(.hidden)
                            .listRowBackground(Theme.backgroundColor(for: colorScheme))
                            .marbleRowInsets()
                        } header: {
                            SectionHeaderView(title: "Sprint Goal")
                        }
                    }

                    Section {
                        if exercise.metrics.usesWeight {
                            if exercise.metrics.weight == .optional {
                                Toggle(ExerciseMetricKind.weight.optionalToggleTitle, isOn: $addedLoad)
                                    .tint(Theme.dividerColor(for: colorScheme))
                                    .padding(.vertical, MarbleSpacing.s)
                                    .accessibilityIdentifier("AddSet.AddedLoad")
                            }

                            if shouldCaptureWeight(for: exercise.metrics) {
                                VStack(alignment: .leading, spacing: MarbleSpacing.xs) {
                                    let layout = dynamicTypeSize.isAccessibilitySize
                                        ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
                                    layout {
                                        Picker("Unit", selection: $weightUnit) {
                                            ForEach(WeightUnit.allCases) { unit in
                                                Text(unit.symbol).tag(unit)
                                            }
                                        }
                                        .pickerStyle(.segmented)
                                        .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : 112)
                                        .tint(Theme.dividerColor(for: colorScheme))
                                        .accessibilityIdentifier("AddSet.WeightUnit")
                                        HStack(spacing: MarbleSpacing.xxs) {
                                            adjustButton(.weight, increase: false, enabled: (weight ?? 0) >= weightStep)
                                            OptionalNumberField(
                                                title: exercise.weightInputTitle,
                                                formatter: Formatters.weight,
                                                value: $weight,
                                                accessibilityIdentifier: "AddSet.Weight"
                                            )
                                            .multilineTextAlignment(.center)
                                            .accessibilityLabel(exercise.weightInputTitle)
                                            adjustButton(.weight, increase: true)
                                        }
                                    }

                                    Text(exercise.weightInputHelperText)
                                        .font(MarbleTypography.caption)
                                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .padding(.vertical, MarbleSpacing.s)
                            }
                        }

                        if exercise.metrics.usesReps {
                            if exercise.metrics.reps == .optional {
                                Toggle(ExerciseMetricKind.reps.optionalToggleTitle, isOn: $logReps)
                                    .tint(Theme.dividerColor(for: colorScheme))
                                    .padding(.vertical, MarbleSpacing.s)
                                    .accessibilityIdentifier("AddSet.LogReps")
                            }

                            if shouldCaptureReps(for: exercise.metrics) {
                                VStack(alignment: .leading, spacing: MarbleSpacing.xs) {
                                    let layout = dynamicTypeSize.isAccessibilitySize
                                        ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                                    layout {
                                        Text("Reps")
                                            .font(MarbleTypography.rowTitle)
                                            .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                                            .frame(width: dynamicTypeSize.isAccessibilitySize ? nil : 112, alignment: .leading)
                                        HStack(spacing: MarbleSpacing.xxs) {
                                            adjustButton(.reps, increase: false, enabled: repsDisplayValue > 1)
                                            Text("\(repsDisplayValue)")
                                                .font(MarbleTypography.sectionTitle.monospacedDigit())
                                                .frame(maxWidth: .infinity)
                                                .contentTransition(.numericText())
                                                .animation(reduceMotion ? nil : .snappy(duration: 0.18), value: repsDisplayValue)
                                            adjustButton(.reps, increase: true, enabled: repsDisplayValue < Int.max)
                                        }
                                    }

                                    Slider(value: repsSliderValue, in: Double(repsRange.lowerBound)...Double(repsRange.upperBound), step: 1)
                                        .tint(Theme.dividerColor(for: colorScheme))
                                        .accessibilityIdentifier("AddSet.Reps")
                                        .accessibilityLabel("Reps")
                                        .accessibilityValue("\(repsDisplayValue) reps")
                                }
                                .padding(.vertical, MarbleSpacing.s)
                            }
                        }

                        if exercise.metrics.usesDistance {
                            if exercise.metrics.distance == .optional {
                                Toggle(ExerciseMetricKind.distance.optionalToggleTitle, isOn: $logDistance)
                                    .tint(Theme.dividerColor(for: colorScheme))
                                    .padding(.vertical, MarbleSpacing.s)
                                    .accessibilityIdentifier("AddSet.LogDistance")
                            }

                            if shouldCaptureDistance(for: exercise.metrics), let variant = activeSprintVariant(for: exercise) {
                                HStack {
                                    Text("Distance")
                                        .font(MarbleTypography.rowTitle)
                                    Spacer()
                                    Text(variant.formattedDistance())
                                        .font(MarbleTypography.rowSubtitle.monospacedDigit())
                                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                                }
                                .padding(.vertical, MarbleSpacing.s)
                                .accessibilityIdentifier("AddSet.Sprint.Distance")
                            } else if shouldCaptureDistance(for: exercise.metrics) {
                                VStack(alignment: .leading, spacing: MarbleSpacing.xs) {
                                    HStack {
                                        OptionalNumberField(
                                            title: "Distance",
                                            formatter: Formatters.distance,
                                            value: $distance,
                                            accessibilityIdentifier: "AddSet.Distance"
                                        )
                                        Picker("Unit", selection: $distanceUnit) {
                                            ForEach(DistanceUnit.allCases) { unit in
                                                Text(unit.symbol.uppercased()).tag(unit)
                                            }
                                        }
                                        .pickerStyle(.menu)
                                        .tint(Theme.dividerColor(for: colorScheme))
                                        .accessibilityIdentifier("AddSet.DistanceUnit")
                                    }

                                    distancePresetChips

                                    Text("Track each effort in \(distanceUnit.title.lowercased()).")
                                        .font(MarbleTypography.caption)
                                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .padding(.vertical, MarbleSpacing.s)
                            }
                        }

                        if exercise.metrics.usesDuration {
                            if exercise.metrics.durationSeconds == .optional {
                                Toggle(ExerciseMetricKind.duration.optionalToggleTitle, isOn: $logDuration)
                                    .tint(Theme.dividerColor(for: colorScheme))
                                    .padding(.vertical, MarbleSpacing.s)
                                    .accessibilityIdentifier("AddSet.LogDuration")
                            }

                            if shouldCaptureDuration(for: exercise.metrics), exercise.isSprint {
                                // Sprint times are tenths-precision decimals
                                // ("14.8"), not h/m/s menus — three pickers to
                                // record a 15-second effort was the single
                                // slowest step of the logging loop.
                                VStack(alignment: .leading, spacing: MarbleSpacing.xs) {
                                    HStack {
                                        Text("Time")
                                            .font(MarbleTypography.rowTitle)
                                        Spacer()
                                        OptionalNumberField(
                                            title: "Seconds",
                                            formatter: Formatters.sprintSeconds,
                                            value: sprintSecondsBinding,
                                            accessibilityIdentifier: "AddSet.Sprint.Time"
                                        )
                                        .frame(width: 96)
                                        Text("sec")
                                            .font(MarbleTypography.rowMeta)
                                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                                    }

                                    if !TestHooks.isUITesting {
                                        SprintStopwatchView(tenths: $sprintTimeTenths)
                                    }
                                }
                                .padding(.vertical, MarbleSpacing.s)
                            } else if shouldCaptureDuration(for: exercise.metrics) {
                                HStack {
                                    Text("Duration")
                                        .font(MarbleTypography.rowTitle)
                                    Spacer()
                                    DurationPicker(durationSeconds: $durationSeconds)
                                }
                                .padding(.vertical, MarbleSpacing.s)
                                .accessibilityElement(children: .contain)
                                .accessibilityIdentifier("AddSet.Duration")
                            }
                        }
                        livePRBannerRow
                    } header: {
                        SectionHeaderView(title: "This set")
                    }

                    Section {
                        LastTimeCardView(content: lastTimeContent)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Theme.backgroundColor(for: colorScheme))
                        .marbleRowInsets()
                        .accessibilityIdentifier("AddSet.LastTime")
                    } header: {
                        SectionHeaderView(title: "Last time")
                            .accessibilityIdentifier("AddSet.LastTimeHeading")
                    }

                    if (exercise.metrics.usesWeight || exercise.metrics.usesReps),
                       let records = personalRecords {
                        Section {
                            PersonalBestCardView(
                                records: records,
                                identifierPrefix: "AddSet.PersonalBest"
                            )
                            .listRowSeparator(.hidden)
                            .listRowBackground(Theme.backgroundColor(for: colorScheme))
                            .marbleRowInsets()
                        } header: {
                            SectionHeaderView(title: "Personal best")
                        }
                    }

                    if exercise.isSprint {
                        Section {
                            VStack(alignment: .leading, spacing: MarbleSpacing.m) {
                                RPEPicker(value: $difficulty)
                                    .accessibilityIdentifier("AddSet.Sprint.RPE")
                                RestPicker(restSeconds: $restAfterSeconds)
                                    .accessibilityIdentifier("AddSet.Sprint.Rest")
                            }
                            .padding(.vertical, MarbleSpacing.s)
                        } header: {
                            SectionHeaderView(title: "Effort & Recovery")
                        }
                    }

                    Section {
                        TextField("Optional note", text: $notes, axis: .vertical)
                            .marbleFieldStyle()
                            .accessibilityIdentifier("AddSet.Notes")
                            .padding(.vertical, MarbleSpacing.s)
                    } header: {
                        SectionHeaderView(title: "Notes (optional)")
                    }

                    Section {
                        DisclosureGroup(isExpanded: $showDetails) {
                            VStack(alignment: .leading, spacing: MarbleSpacing.m) {
                                if !exercise.isSprint {
                                    RPEPicker(value: $difficulty)

                                    RestPicker(restSeconds: $restAfterSeconds)
                                        .accessibilityIdentifier("AddSet.RestPicker")
                                }

                                VStack(alignment: .leading, spacing: MarbleSpacing.xs) {
                                    DatePicker("Performed", selection: Binding(
                                        get: { performedAt },
                                        set: { performedAt = $0; logAtSaveTime = false }
                                    ))
                                        .tint(Theme.dividerColor(for: colorScheme))
                                        .accessibilityIdentifier("AddSet.PerformedAt")
                                    HStack {
                                        Text("Now")
                                            .font(MarbleTypography.rowSubtitle)
                                            .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                                        Spacer()
                                    }
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        performedAt = AppEnvironment.now
                                        logAtSaveTime = true
                                    }
                                    .accessibilityIdentifier("AddSet.Now")
                                    .accessibilityLabel("Now")
                                    .accessibilityAddTraits(.isButton)
                                    .accessibilityAction {
                                        performedAt = AppEnvironment.now
                                        logAtSaveTime = true
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, MarbleSpacing.s)
                        } label: {
                            VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                                Text("Details (optional)")
                                    .font(MarbleTypography.sectionTitle)
                                    .foregroundStyle(Theme.primaryTextColor(for: colorScheme))

                                Text("Set your effort, rest time, and adjust when you performed the set.")
                                    .font(MarbleTypography.rowSubtitle)
                                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .accessibilityIdentifier("AddSet.DetailsDisclosure")
                        .accessibilityHint("Opens extra logging fields like difficulty, rest time, and performed time.")
                        .listRowBackground(Theme.backgroundColor(for: colorScheme))
                        .marbleRowInsets()
                    }

                    if showsInlineSave {
                        Section {
                            saveButtonRow
                                .listRowSeparator(.hidden)
                        }
                    }
                }

                }
                .listStyle(.plain)
                .listRowSeparatorTint(Theme.subtleDividerColor(for: colorScheme))
                .scrollContentBackground(.hidden)
                .contentMargins(.top, MarbleSpacing.xs, for: .scrollContent)
                .background(Theme.backgroundColor(for: colorScheme))
                .accessibilityIdentifier("AddSet.List")
                .safeAreaInset(edge: .bottom) {
                    if !showsInlineSave && !isKeyboardVisible {
                        saveButtons
                    }
                }
                }
            }
            .background(Theme.backgroundColor(for: colorScheme))
            .navigationTitle(showSprintSummary ? "Sprint Complete" : "Log Set")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarGlassBackground()
            .toolbar {
                if showSprintSummary {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") {
                            closeSheet()
                        }
                        .tint(Theme.primaryTextColor(for: colorScheme))
                        .accessibilityIdentifier("AddSet.SprintSummary.Done")
                    }
                } else if loggedCount > 0 {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { closeSheet() }
                            .accessibilityHint("Closes the logger without adding a set.")
                            .accessibilityIdentifier("AddSet.Done")
                    }
                } else {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            closeSheet()
                        }
                        .tint(Theme.primaryTextColor(for: colorScheme))
                        .accessibilityIdentifier("AddSet.Cancel")
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            save()
                        }
                        .disabled(!effectiveCanSave)
                        .tint(Theme.primaryTextColor(for: colorScheme))
                        .accessibilityIdentifier("AddSet.Save")
                        .accessibilityHint("Logs one set and closes the logger.")
                    }
                }
            }
            .marbleKeyboardToolbar(
                primaryAction: KeyboardToolbarAction(
                    title: isFinalSprintRep ? "Save Final Rep" : "Log set",
                    accessibilityIdentifier: "Keyboard.LogSet",
                    isEnabled: effectiveCanSave,
                    handler: { save(shouldContinue: !isFinalSprintRep, concludesSprintSequence: isFinalSprintRep) }
                )
            )
            .userActivity("Prism.marble.loggingExercise", isActive: selectedExerciseID != nil) { activity in
                guard let id = selectedExerciseID, let exercise = fetchExercise(id: id) else { return }
                activity.title = exercise.name
                activity.appEntityIdentifier = EntityIdentifier(for: ExerciseEntity(exercise))
            }
            .onChange(of: selectedExerciseID) { _, newValue in
                feedback.clear()
                loggedCount = 0
                sprintSequenceCompleted = 0
                guard let newValue else {
                    selectedExerciseSnapshot = nil
                    lastEntry = nil
                    personalRecords = nil
                    return
                }
                hydrateSelection(id: newValue, shouldApplyDefaults: true)
            }
            .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: liveBadge)
            .onAppear {
                validateSelection()
                guard !didInitialize else { return }
                if let selectedExerciseID {
                    hydrateSelection(id: selectedExerciseID, shouldApplyDefaults: true)
                } else {
                    loadInitialExercise()
                }
                didInitialize = true
            }
            .onChange(of: addedLoad) { _, newValue in
                if !newValue {
                    weight = nil
                }
            }
            .onChange(of: logReps) { _, newValue in
                if newValue, reps == nil {
                    reps = defaultRepsValue
                }
                if !newValue {
                    reps = nil
                }
            }
            .onChange(of: logDistance) { _, newValue in
                if newValue, distance == nil {
                    distance = 100
                }
                if !newValue {
                    distance = nil
                }
            }
            .onChange(of: logDuration) { _, newValue in
                if newValue, (durationSeconds ?? 0) == 0, !exerciseSnapshotIsSprint {
                    durationSeconds = 60
                }
                if !newValue {
                    durationSeconds = nil
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                isKeyboardVisible = true
                expandSheetIfNeeded()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                isKeyboardVisible = false
            }
            .onChange(of: showDetails) { _, expanded in
                if expanded { expandSheetIfNeeded() }
            }
            .onChange(of: showSprintSummary) { _, showing in
                if showing { expandSheetIfNeeded() }
            }
            .onChange(of: selectedSprintVariant) { _, variant in
                if variant != nil { expandSheetIfNeeded() }
            }
            .onAppear {
                if selectedSprintVariant != nil {
                    expandSheetIfNeeded()
                }
            }
            .alert("Couldn’t undo this set", isPresented: $showUndoError) {
                Button("OK", role: .cancel) {}
            }
            .alert("Unable to Save", isPresented: $showSaveError) {
                Button("OK", role: .cancel) {}
                    .accessibilityIdentifier("AddSet.SaveError.OK")
            } message: {
                Text("Couldn't save this set. Please try again.")
            }
            .alert("Exercise Removed", isPresented: $showMissingExercise) {
                Button("OK", role: .cancel) {}
                    .accessibilityIdentifier("AddSet.MissingExercise.OK")
            } message: {
                Text("That exercise was removed. Choose another one before saving.")
            }
        }
    }

    private var exerciseSelection: Binding<Exercise?> {
        Binding(
            get: {
                guard let selectedExerciseID else { return nil }
                return fetchExercise(id: selectedExerciseID)
            },
            set: { newValue in
                guard let newValue else {
                    selectedExerciseID = nil
                    selectedExerciseSnapshot = nil
                    personalRecords = nil
                    return
                }
                selectExercise(newValue, lastEntry: fetchLastEntry(for: newValue.id))
            }
        )
    }

    private var canSave: Bool {
        guard let exercise = selectedExerciseSnapshot else { return false }
        if shouldCaptureWeight(for: exercise.metrics), weight == nil {
            return false
        }
        if shouldCaptureReps(for: exercise.metrics), reps == nil {
            return false
        }
        if shouldCaptureDistance(for: exercise.metrics), distance == nil {
            return false
        }
        if shouldCaptureDuration(for: exercise.metrics) {
            // Sprints capture time as tenths; everything else stays on the
            // whole-second duration state.
            if exercise.isSprint {
                if (sprintTimeTenths ?? 0) == 0 { return false }
            } else if (durationSeconds ?? 0) == 0 {
                return false
            }
        }
        return true
    }

    private var effectiveCanSave: Bool {
        guard selectedExerciseSnapshot != nil, !feedback.confirming, !quickLog.notice.confirming else { return false }
        return canSave || TestHooks.isUITesting
    }

    // Deliberately unclamped: a prefilled 30-rep set must read (and save) as
    // 30, not silently become 20. Only the slider clamps, to its own track.
    private var repsDisplayValue: Int {
        reps ?? defaultRepsValue
    }

    private var repsSliderValue: Binding<Double> {
        Binding(
            get: { Double(clampReps(repsDisplayValue)) },
            set: { newValue in
                reps = clampReps(Int(newValue.rounded()))
            }
        )
    }

    private var showsInlineSave: Bool {
        isKeyboardVisible || dynamicTypeSize.isAccessibilitySize
    }

    /// Which records the current entry would set right now — drives the live
    /// prospective PR banner while the lifter types. Only fires against an existing
    /// best (a first-ever set is celebrated once saved, not mid-entry).
    private var liveBadge: PersonalRecordBadge {
        guard let snapshot = selectedExerciseSnapshot else { return [] }
        let candidateStoredWeight = shouldCaptureWeight(for: snapshot.metrics)
            ? snapshot.storedWeight(from: weight)
            : nil
        let candidateReps = shouldCaptureReps(for: snapshot.metrics) ? reps : nil
        return PersonalRecords.projectedBadge(
            storedWeight: candidateStoredWeight,
            weightUnit: weightUnit,
            reps: candidateReps,
            beating: personalRecords,
            metrics: snapshot.metrics
        )
    }

    private var liveBannerText: (title: String, detail: String)? {
        let badge = liveBadge
        guard !badge.isEmpty else { return nil }
        if badge.contains(.weight) && badge.contains(.reps) {
            return ("On track for two PRs", "Heavier and more reps than ever")
        }
        if badge.contains(.weight) {
            let detail = liveWeightDelta().map { "\($0) over your best" } ?? "Past your heaviest"
            return ("On track for a weight PR", detail)
        }
        let detail = liveRepsDelta().map { "\($0) reps over your best" } ?? "Most reps yet"
        return ("On track for a reps PR", detail)
    }

    private func liveWeightDelta() -> String? {
        guard let snapshot = selectedExerciseSnapshot,
              let best = personalRecords?.heaviestEntry,
              let bestStored = best.weight,
              best.weightUnit == weightUnit,
              let current = weight else { return nil }
        let displayBest = snapshot.displayedWeightInput(fromStoredWeight: bestStored) ?? bestStored
        let delta = current - displayBest
        guard delta > 0 else { return nil }
        let formatted = Formatters.weight.string(from: NSNumber(value: delta)) ?? "\(delta)"
        return "+\(formatted) \(weightUnit.symbol)"
    }

    private func liveRepsDelta() -> Int? {
        guard let best = personalRecords?.mostRepsEntry?.reps,
              let current = reps, current > best else { return nil }
        return current - best
    }

    @ViewBuilder
    private var livePRBannerRow: some View {
        if let text = liveBannerText {
            HStack(spacing: MarbleSpacing.s) {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 18, weight: .bold))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                    Text(text.title)
                        .font(MarbleTypography.rowTitle)
                    Text(text.detail)
                        .font(MarbleTypography.rowMeta)
                        .opacity(0.85)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(Theme.backgroundColor(for: colorScheme))
            .padding(MarbleSpacing.s)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: MarbleCornerRadius.medium, style: .continuous)
                    .fill(Theme.primaryTextColor(for: colorScheme))
            )
            .listRowBackground(Theme.backgroundColor(for: colorScheme))
            .marbleRowInsets()
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(text.title) \(text.detail)")
            .accessibilityIdentifier("AddSet.LivePR")
            .transition(.opacity)
        }
    }

    private var lastTimeContent: LastTimeContent {
        guard let exercise = selectedExerciseSnapshot, let lastEntry else {
            return LastTimeContent(
                metrics: [],
                loggedAtText: nil,
                emptyText: "No history for this exercise",
                accessibilityLabel: "No history for this exercise",
                hasHistory: false
            )
        }

        let metrics = lastTimeMetrics(for: lastEntry, metrics: exercise.metrics)
        let loggedAtText = "Logged \(Formatters.fullDateTime.string(from: lastEntry.performedAt))"
        let metricLabel = metrics.map { "\($0.label) \($0.value)" }.joined(separator: ", ")
        let accessibilityLabel = metricLabel.isEmpty ? loggedAtText : "\(metricLabel), \(loggedAtText)"

        return LastTimeContent(
            metrics: metrics,
            loggedAtText: loggedAtText,
            emptyText: nil,
            accessibilityLabel: accessibilityLabel,
            hasHistory: true
        )
    }

    private func lastTimeMetrics(for entry: SetEntry, metrics: ExerciseMetricsProfile) -> [LastTimeMetric] {
        var items: [LastTimeMetric] = []

        if metrics.usesWeight {
            if let weight = entry.weight {
                items.append(LastTimeMetric(label: "Weight", value: entry.exercise.formattedWeightSummary(weight, unit: entry.weightUnit)))
            } else if metrics.weight == .optional {
                items.append(LastTimeMetric(label: "Weight", value: "Bodyweight"))
            }
        }

        if metrics.usesReps, let reps = entry.reps {
            items.append(LastTimeMetric(label: "Reps", value: "\(reps)"))
        }

        if metrics.usesDistance, let distance = entry.distance {
            items.append(LastTimeMetric(label: "Distance", value: entry.exercise.formattedDistanceSummary(distance, unit: entry.distanceUnit)))
        }

        if metrics.usesDuration, let duration = entry.durationSeconds {
            items.append(LastTimeMetric(label: "Duration", value: DateHelper.formattedClockDuration(seconds: duration)))
        }

        items.append(LastTimeMetric(label: "Rest target", value: DateHelper.formattedDuration(seconds: entry.restAfterSeconds), identifier: "Rest"))
        return items
    }

    private var weightStep: Double { weightUnit == .lb ? 5 : 2.5 }

    private enum Metric: String { case weight = "Weight", reps = "Reps" }

    private func adjustButton(_ metric: Metric, increase: Bool, enabled: Bool = true) -> some View {
        let action = increase ? "Increase" : "Decrease"
        let amount = metric == .weight ? "\(weightStep.formatted()) \(weightUnit.symbol)" : "1"
        return Button {
            dismissKeyboard()
            if metric == .weight {
                weight = max(0, (weight ?? 0) + (increase ? weightStep : -weightStep))
            } else {
                reps = max(1, repsDisplayValue + (increase ? 1 : -1))
            }
            MarbleHaptics.selection()
        } label: {
            Image(systemName: increase ? "plus" : "minus")
                .font(.body.weight(.semibold))
                .frame(width: 44, height: 44)
                .background(.primary.opacity(0.07), in: Circle())
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel("\(action) \(metric.rawValue.lowercased()) by \(amount)")
        .accessibilityValue(metric == .weight ? (weight?.formatted() ?? "Empty") : "\(repsDisplayValue)")
        .accessibilityIdentifier("AddSet.\(metric.rawValue).\(action)")
    }

    @ViewBuilder private var receipt: some View {
        if let saved = feedback.latest {
            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: MarbleSpacing.s))
            layout {
                HStack(spacing: MarbleSpacing.s) {
                    SetLogMark(record: saved.personalRecord).id(saved.id)
                    VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                        Text(saved.personalRecord ? "Set \(loggedCount) · PR" : "Set \(loggedCount) logged")
                            .font(MarbleTypography.rowTitle.monospacedDigit())
                            .contentTransition(.numericText())
                            .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: loggedCount)
                        Text(saved.performance)
                            .font(MarbleTypography.rowSubtitle)
                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("AddSet.Logged")
                if let rest = RestActivityController.shared.rest(startedBy: saved.id) {
                    HStack(spacing: MarbleSpacing.xxs) {
                        Image(systemName: "timer").accessibilityHidden(true)
                        Text(timerInterval: min(Date.now, rest.endsAt)...rest.endsAt, countsDown: true)
                            .monospacedDigit()
                            .fixedSize()
                            .accessibilityLabel("Rest remaining")
                            .accessibilityIdentifier("AddSet.RestRemaining")
                    }
                    .font(MarbleTypography.rowSubtitle)
                }
                Button {
                    undoLastSet(saved.id)
                } label: {
                    Text("Undo")
                        .font(MarbleTypography.rowTitle)
                        .frame(minWidth: 48, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Undo last set")
                .accessibilityIdentifier("AddSet.Undo")
            }
        }
    }

    private func undoLastSet(_ id: UUID) {
        guard feedback.latest?.id == id, let exerciseID = selectedExerciseID else { return }
        // A save can invalidate live model references synchronously. Drop
        // both caches first and rebuild them after success or rollback.
        lastEntry = nil
        personalRecords = nil
        defer {
            lastEntry = fetchLastEntry(for: exerciseID)
            personalRecords = fetchExercise(id: exerciseID).map(computeRecords)
        }
        do {
            let descriptor = FetchDescriptor<SetEntry>(predicate: #Predicate { $0.id == id })
            if let entry = try modelContext.fetch(descriptor).first {
                try WorkoutCommands.removeLoggedSet(entry, from: activeSession, in: modelContext)
                guard modelContext.saveOrRollback() else { showUndoError = true; return }
            }
        } catch {
            showUndoError = true
            return
        }
        RestActivityController.shared.cancelRest(startedBy: id)
        feedback.clear()
        loggedCount = max(0, loggedCount - 1)
        if exerciseSnapshotIsSprint {
            sprintSequenceCompleted = max(0, sprintSequenceCompleted - 1)
            _ = sequenceOutcomes.popLast()
        }
        MarbleHaptics.lightImpact()
        AccessibilityNotification.Announcement("Set undone").post()
    }

    private var saveButtons: some View {
        VStack(spacing: MarbleSpacing.xs) {
            receipt
            saveAndNextButtonContent
        }
        .padding(.horizontal, MarbleLayout.pagePadding)
        .padding(.top, MarbleSpacing.s)
        .padding(.bottom, MarbleSpacing.m)
        .background(Theme.surfaceColor(for: colorScheme))
        .overlay(alignment: .top) {
            Divider()
                .background(Theme.subtleDividerColor(for: colorScheme))
        }
    }

    private var saveButtonRow: some View {
        VStack(spacing: MarbleSpacing.xs) {
            receipt
            saveAndNextButtonContent
        }
        .listRowBackground(Theme.backgroundColor(for: colorScheme))
        .padding(.vertical, MarbleSpacing.s)
        .marbleRowInsets()
    }

    private var saveAndNextButtonContent: some View {
        Button {
            save(shouldContinue: !isFinalSprintRep, concludesSprintSequence: isFinalSprintRep)
        } label: {
            saveActionLabel(
                title: feedback.confirming ? "Logged" : (isFinalSprintRep ? "Save Final Rep" : sprintActionTitle),
                systemImage: feedback.confirming ? "checkmark.circle.fill" : "checkmark.circle"
            )
        }
        .buttonStyle(MarbleActionButtonStyle(isEnabledOverride: effectiveCanSave || feedback.confirming, expandsHorizontally: true, prominence: .primary))
        .disabled(!effectiveCanSave)
        .accessibilityHint(isFinalSprintRep ? "Shows the sprint summary." : "Keeps the logger open for another set.")
        .accessibilityIdentifier(isFinalSprintRep ? "AddSet.Sprint.SaveFinal" : "AddSet.SaveAndNext")
    }

    @ViewBuilder
    private func saveActionLabel(title: String, systemImage: String) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: MarbleSpacing.xxs) {
                Image(systemName: systemImage)
                    .accessibilityHidden(true)
                Text(title)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
        } else {
            Label(title, systemImage: systemImage)
                .frame(maxWidth: .infinity)
        }
    }

    /// Common race and interval distances per unit so a 200 m sprint or a
    /// 10 K is one tap instead of keyboard entry.
    private static func distancePresets(for unit: DistanceUnit) -> [Double] {
        switch unit {
        case .meters:
            return [100, 200, 400, 800, 1500]
        case .kilometers:
            return [1, 3, 5, 10, 21.1, 42.2]
        case .miles:
            return [1, 2, 3, 6, 13.1, 26.2]
        case .yards:
            return [50, 100, 200, 400]
        case .feet:
            return [50, 100, 150, 300]
        }
    }

    private var distancePresetChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: MarbleSpacing.xs) {
                ForEach(Self.distancePresets(for: distanceUnit), id: \.self) { preset in
                    distancePresetChip(for: preset)
                }
            }
            .padding(.vertical, 1)
        }
        .accessibilityIdentifier("AddSet.DistancePresets")
    }

    private func distancePresetChip(for preset: Double) -> some View {
        let isSelected = distance == preset
        let valueText = Formatters.distance.string(from: NSNumber(value: preset)) ?? "\(preset)"
        let shape = Capsule(style: .continuous)
        return Button {
            distance = preset
            MarbleHaptics.selection()
        } label: {
            Text("\(valueText) \(distanceUnit.symbol)")
                .font(MarbleTypography.chip)
                .monospacedDigit()
                .foregroundStyle(
                    isSelected
                        ? Theme.backgroundColor(for: colorScheme)
                        : Theme.primaryTextColor(for: colorScheme)
                )
                .padding(.horizontal, MarbleSpacing.s)
                .frame(minHeight: MarbleLayout.chipMinHeight)
                .background(
                    shape.fill(
                        isSelected
                            ? Theme.primaryTextColor(for: colorScheme)
                            : Theme.chipFillColor(for: colorScheme)
                    )
                )
                .overlay(
                    shape.stroke(Theme.dividerColor(for: colorScheme), lineWidth: isSelected ? 0 : 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(valueText) \(distanceUnit.title)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("AddSet.DistancePreset.\(valueText)")
    }

    private var exercisePickerRow: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: MarbleSpacing.s) {
                    exercisePickerSummary
                    exercisePickerActionLabel
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(alignment: .center, spacing: MarbleLayout.rowSpacing) {
                    exercisePickerSummary

                    Spacer(minLength: MarbleSpacing.s)

                    exercisePickerActionLabel
                }
            }
        }
        .padding(.vertical, MarbleSpacing.xs)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(exercisePickerAccessibilityLabel)
        .accessibilityValue(selectedExerciseSnapshot == nil ? "Select" : "Change")
    }

    private var exercisePickerSummary: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
            Text("Exercise")
                .font(MarbleTypography.rowSubtitle.weight(.semibold))
                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))

            if let exercise = selectedExerciseSnapshot {
                HStack(alignment: .top, spacing: MarbleSpacing.xs) {
                    ExerciseIconView(icon: exercise.displayIcon, fontSize: 17, frameSize: 24)
                    Text(exercise.name)
                        .font(MarbleTypography.rowTitle)
                        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(minHeight: 28, alignment: .leading)
                        .accessibilityHidden(true)
                }
            } else {
                Text("Select an exercise")
                    .font(MarbleTypography.rowTitle)
                    .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
            }
        }
    }

    private var exercisePickerActionLabel: some View {
        Text(selectedExerciseSnapshot == nil ? "Select" : "Change")
            .font(MarbleTypography.rowSubtitle)
            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
    }

    private var exercisePickerAccessibilityLabel: String {
        if let selectedExerciseSnapshot {
            return "Exercise, \(selectedExerciseSnapshot.name)"
        }
        return "Exercise, select an exercise"
    }

    private func sessionContextRow(_ context: QuickLogContext) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: MarbleSpacing.s) {
            Image(systemName: "list.bullet.clipboard")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                Text(context.title)
                    .font(MarbleTypography.rowMeta.weight(.semibold))
                    .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                    .accessibilityIdentifier("AddSet.SessionContext.Title")
                Text(context.source)
                    .font(MarbleTypography.caption)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("AddSet.SessionContext.Source")
            }
        }
        .padding(.vertical, MarbleSpacing.xs)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("AddSet.SessionContext")
    }

    private func loadInitialExercise() {
        if let recent = fetchMostRecentEntry() {
            selectExercise(recent.exercise, lastEntry: recent)
            return
        }

        if let favorite = fetchFavoriteExercise() {
            selectExercise(favorite, lastEntry: fetchLastEntry(for: favorite.id))
            return
        }

        if let first = fetchFirstExercise() {
            selectExercise(first, lastEntry: fetchLastEntry(for: first.id))
        }
    }

    private func applyDefaults(for exercise: ExerciseSnapshot, lastEntry: SetEntry?) {
        if let variant = exercise.sprintVariants.first {
            weight = nil
            addedLoad = false
            reps = nil
            logReps = false
            selectedSprintVariant = variant
            distance = variant.distance
            distanceUnit = variant.distanceUnit
            logDistance = true
            durationSeconds = nil
            sprintTimeTenths = nil
            sequenceOutcomes = []
            refreshProgressionHint(for: variant)
            logDuration = true
            difficulty = 0
            restAfterSeconds = exercise.defaultRestSeconds
            return
        }
        selectedSprintVariant = nil
        sprintTimeTenths = nil
        sequenceOutcomes = []
        progressionHintText = nil

        if let lastEntry {
            weight = exercise.displayedWeightInput(fromStoredWeight: lastEntry.weight)
            // The previous entry's unit still wins over the stored preference.
            weightUnit = Self.initialWeightUnit(
                preference: Self.preferredWeightUnit,
                lastEntryUnit: lastEntry.weightUnit
            )
            addedLoad = exercise.metrics.weightIsRequired || lastEntry.weight != nil
            if exercise.metrics.usesReps {
                if exercise.metrics.reps == .required {
                    // Never clamp the prefill: reps beyond the slider's 1…20
                    // track are legitimate (SetDetail edits, imports) and
                    // clamping here silently logged a value the user never
                    // chose while capping the reps-PR trail at 20.
                    reps = lastEntry.reps ?? defaultRepsValue
                    logReps = true
                } else {
                    reps = lastEntry.reps
                    logReps = lastEntry.reps != nil
                }
            } else {
                reps = nil
                logReps = false
            }
            if exercise.metrics.distance == .required {
                distance = lastEntry.distance ?? 100
                distanceUnit = lastEntry.distanceUnit
                logDistance = true
            } else if exercise.metrics.distance == .optional {
                distance = lastEntry.distance
                distanceUnit = lastEntry.distanceUnit
                logDistance = lastEntry.distance != nil
            } else {
                distance = nil
                distanceUnit = exercise.preferredDistanceUnit
                logDistance = false
            }
            if exercise.metrics.durationSeconds == .required {
                durationSeconds = lastEntry.durationSeconds ?? 60
                logDuration = true
            } else if exercise.metrics.durationSeconds == .optional {
                durationSeconds = lastEntry.durationSeconds
                logDuration = lastEntry.durationSeconds != nil
            } else {
                durationSeconds = nil
                logDuration = false
            }
            difficulty = 0
            restAfterSeconds = lastEntry.restAfterSeconds
            return
        }
        weight = nil
        addedLoad = exercise.metrics.weightIsRequired
        reps = exercise.metrics.repsIsRequired ? defaultRepsValue : nil
        logReps = exercise.metrics.repsIsRequired
        distance = exercise.metrics.distanceIsRequired ? 100 : nil
        distanceUnit = exercise.preferredDistanceUnit
        logDistance = exercise.metrics.distanceIsRequired
        durationSeconds = exercise.metrics.durationIsRequired ? 60 : nil
        logDuration = exercise.metrics.durationIsRequired
        difficulty = 0
        restAfterSeconds = exercise.defaultRestSeconds
    }

    private func save(shouldContinue: Bool = false, concludesSprintSequence: Bool = false) {
        dismissKeyboard()
        guard let selectedExerciseID else {
            showMissingExercise = selectedExerciseSnapshot != nil
            return
        }
        guard let exercise = fetchExercise(id: selectedExerciseID) else {
            selectedExerciseSnapshot = nil
            showMissingExercise = true
            return
        }
        guard effectiveCanSave else { return }

        let metrics = exercise.metrics
        let resolvedWeight: Double? = {
            if metrics.weight == .optional, !addedLoad {
                return nil
            }
            return weight
        }()
        let resolvedReps: Int? = {
            if metrics.reps == .optional, !logReps {
                return nil
            }
            return metrics.usesReps ? reps : nil
        }()
        let resolvedDistance: Double? = {
            if metrics.distance == .optional, !logDistance {
                return nil
            }
            return metrics.usesDistance ? distance : nil
        }()
        let activeVariant = selectedExerciseSnapshot.flatMap { activeSprintVariant(for: $0) }
        let resolvedDurationSeconds: Int? = {
            if metrics.durationSeconds == .optional, !logDuration {
                return nil
            }
            guard metrics.usesDuration else { return nil }
            // Tenths are canonical for sprints; the whole-second column gets
            // the rounded value so every legacy consumer sees the closest
            // representable time (`SprintTiming.wholeSeconds`).
            if activeVariant != nil, let tenths = sprintTimeTenths {
                return SprintTiming.wholeSeconds(fromTenths: tenths)
            }
            return durationSeconds
        }()

        let now = AppEnvironment.now
        let storedWeight = exercise.storedWeight(from: resolvedWeight)
        var achievedPR = didAchievePR(
            storedWeight: storedWeight,
            reps: resolvedReps,
            metrics: metrics
        )
        if let variant = activeVariant, let tenths = sprintTimeTenths,
           didAchieveSprintPR(exerciseID: exercise.id, variant: variant, tenths: tenths) {
            achievedPR = true
        }
        let entry = SetEntry(
            exercise: exercise,
            performedAt: logAtSaveTime ? now : performedAt,
            weight: storedWeight,
            weightUnit: weightUnit,
            reps: resolvedReps,
            distance: resolvedDistance,
            distanceUnit: distanceUnit,
            durationSeconds: resolvedDurationSeconds,
            difficulty: difficulty,
            restAfterSeconds: restAfterSeconds,
            notes: notes.isEmpty ? nil : notes,
            createdAt: now,
            updatedAt: now
        )

        let sprintGoalSnapshot: SprintGoalSnapshot? = {
            guard let exerciseSnapshot = selectedExerciseSnapshot,
                  let variant = activeVariant else { return nil }
            let repetitionNumber = completedSprintRepetitions(for: exerciseSnapshot.id) + 1
            let legacyPlan = variant.legacyPlan
            return SprintGoalSnapshot(
                setEntryID: entry.id,
                exerciseID: exercise.id,
                distance: variant.distance,
                distanceUnit: variant.distanceUnit,
                repetitionNumber: repetitionNumber <= variant.repetitionCount ? repetitionNumber : nil,
                repetitionCount: variant.repetitionCount,
                targetLowerSeconds: legacyPlan.targetLowerSeconds,
                targetUpperSeconds: legacyPlan.targetUpperSeconds,
                createdAt: now
            )
        }()

        // The tenths companion row: exact recorded time + exact frozen target.
        // Written alongside the legacy snapshot, never instead of it.
        let sprintRepDetail: SprintRepDetail? = {
            guard let variant = activeVariant, let tenths = sprintTimeTenths,
                  SprintTiming.isPlausible(tenths: tenths) else { return nil }
            return SprintRepDetail(
                setEntryID: entry.id,
                durationTenths: tenths,
                targetLowerTenths: variant.target.lowerTenths,
                targetUpperTenths: variant.target.upperTenths,
                variantID: variant.id,
                createdAt: now
            )
        }()

        guard WorkoutCommands.commit(entry, session: activeSession,
            snapshot: sprintGoalSnapshot, detail: sprintRepDetail,
            variantID: activeVariant?.id, in: modelContext) else {
            showSaveError = true
            return
        }

        let saved = LoggedSet(entry, detail: sprintRepDetail, personalRecord: achievedPR)
        if shouldContinue || concludesSprintSequence {
            loggedCount += 1
            feedback.confirm(saved)
        } else {
            quickLog.notice.confirm(saved)
        }
        if exerciseSnapshotIsSprint, activeSession == nil {
            sprintSequenceCompleted += 1
        }
        if let variant = activeVariant, let tenths = sprintTimeTenths {
            sequenceOutcomes.append(SprintRepOutcome(
                tenths: tenths,
                outcome: variant.target.outcome(forTenths: tenths)
            ))
        }
        WorkoutCommands.donateLoggedExercise(entry)
        if shouldContinue {
            continueAfterSaving(entry, exercise: exercise)
            sprintTimeTenths = nil
        } else if concludesSprintSequence, !sequenceOutcomes.isEmpty {
            // The payoff moment: the sequence rollup replaces the form before
            // the sheet closes, instead of the sheet just vanishing.
            showSprintSummary = true
        } else {
            closeSheet()
        }
    }

    private func continueAfterSaving(_ entry: SetEntry, exercise: Exercise) {
        // Keep all the editable measurements and the chosen sprint variant.
        // Re-selecting would also reset the running sequence and its summary.
        lastEntry = entry
        personalRecords = computeRecords(for: exercise)
        if logAtSaveTime { performedAt = entry.performedAt }
        difficulty = 0
        notes = ""
    }

    private func closeSheet() {
        quickLog.isPresentingAddSet = false
        isPresented = false
    }

    private func expandSheetIfNeeded() {
        quickLog.sheetDetent = .large
    }

    private func dismissKeyboard() {
        MarbleKeyboard.dismiss()
    }

    private func clampReps(_ value: Int) -> Int {
        min(max(value, repsRange.lowerBound), repsRange.upperBound)
    }

    private func shouldCaptureWeight(for metrics: ExerciseMetricsProfile) -> Bool {
        metrics.weightIsRequired || (metrics.weight == .optional && addedLoad)
    }

    private func shouldCaptureReps(for metrics: ExerciseMetricsProfile) -> Bool {
        metrics.repsIsRequired || (metrics.reps == .optional && logReps)
    }

    private func shouldCaptureDistance(for metrics: ExerciseMetricsProfile) -> Bool {
        metrics.distanceIsRequired || (metrics.distance == .optional && logDistance)
    }

    private func shouldCaptureDuration(for metrics: ExerciseMetricsProfile) -> Bool {
        metrics.durationIsRequired || (metrics.durationSeconds == .optional && logDuration)
    }

    /// Whether this rep's precise time beats every earlier time at the same
    /// distance — the save-time mirror of `PersonalRecords.sprintTimeBadges`,
    /// including its baseline rule (the first timed rep at a distance counts).
    private func didAchieveSprintPR(exerciseID: UUID, variant: SprintVariantValue, tenths: Int) -> Bool {
        let entries = fetchAllEntries(for: exerciseID)
        guard !entries.isEmpty else { return true }
        let entryIDs = entries.map(\.id)
        let detailDescriptor = FetchDescriptor<SprintRepDetail>(
            predicate: #Predicate { entryIDs.contains($0.setEntryID) }
        )
        let detailByEntry = Dictionary(
            uniqueKeysWithValues: ((try? modelContext.fetch(detailDescriptor)) ?? []).map { ($0.setEntryID, $0) }
        )
        let snapshotDescriptor = FetchDescriptor<SprintGoalSnapshot>(
            predicate: #Predicate { entryIDs.contains($0.setEntryID) }
        )
        let snapshotEntryIDs = Set(((try? modelContext.fetch(snapshotDescriptor)) ?? []).map(\.setEntryID))

        let targetMeters = variant.distanceUnit.meters(from: variant.distance)
        let tolerance = max(0.01, targetMeters * 0.000_001)
        var best: Int?
        for entry in entries {
            guard let distance = entry.distance, distance > 0,
                  abs(entry.distanceUnit.meters(from: distance) - targetMeters) <= tolerance else { continue }
            let time: Int?
            if let detail = detailByEntry[entry.id] {
                time = detail.durationTenths
            } else if snapshotEntryIDs.contains(entry.id), let seconds = entry.durationSeconds, seconds > 0 {
                time = SprintTiming.tenths(fromWholeSeconds: seconds)
            } else {
                time = nil
            }
            if let time { best = min(best ?? time, time) }
        }
        guard let best else { return true }
        return tenths < best
    }

    private func completedSprintRepetitions(for exerciseID: UUID) -> Int {
        if let activeSession {
            return activeSession.entries.filter { $0.exercise.id == exerciseID }.count
        }
        return sprintSequenceCompleted
    }

    private var exerciseSnapshotIsSprint: Bool {
        selectedExerciseSnapshot?.isSprint ?? false
    }

    private var isFinalSprintRep: Bool {
        guard let exercise = selectedExerciseSnapshot,
              let variant = activeSprintVariant(for: exercise) else { return false }
        return completedSprintRepetitions(for: exercise.id) + 1 == variant.repetitionCount
    }

    /// The variant this sequence is logging against: the athlete's explicit
    /// pick, else the exercise's primary. Re-resolved against the snapshot so
    /// a stale selection (exercise switched mid-sheet) can never leak through.
    private func activeSprintVariant(for exercise: ExerciseSnapshot) -> SprintVariantValue? {
        if let selectedSprintVariant,
           exercise.sprintVariants.contains(where: { $0.id == selectedSprintVariant.id }) {
            return selectedSprintVariant
        }
        return exercise.sprintVariants.first
    }

    /// Switching plans mid-sequence restarts the rep count and distance —
    /// the athlete is beginning a different workout, not continuing this one.
    private func switchSprintVariant(to variant: SprintVariantValue) {
        selectedSprintVariant = variant
        distance = variant.distance
        distanceUnit = variant.distanceUnit
        sprintSequenceCompleted = 0
        sequenceOutcomes = []
        refreshProgressionHint(for: variant)
    }

    /// Decimal-seconds seam over the canonical tenths state.
    private var sprintSecondsBinding: Binding<Double?> {
        Binding(
            get: { sprintTimeTenths.map { SprintTiming.seconds(fromTenths: $0) } },
            set: { newValue in
                guard let newValue, newValue > 0 else {
                    sprintTimeTenths = nil
                    return
                }
                let tenths = SprintTiming.tenths(fromSeconds: newValue)
                sprintTimeTenths = SprintTiming.isPlausible(tenths: tenths) ? tenths : nil
            }
        )
    }

    private func refreshProgressionHint(for variant: SprintVariantValue?) {
        guard let variant, let variantID = variant.id else {
            progressionHintText = nil
            return
        }
        progressionHintText = SprintProgression.hint(
            variantID: variantID,
            target: variant.target,
            repetitionCount: variant.repetitionCount,
            in: modelContext
        )
    }

    private var sprintActionTitle: String {
        exerciseSnapshotIsSprint ? "Save Rep + Start Rest" : (loggedCount == 0 ? "Log set" : "Log next set")
    }

    /// Whether a saved set establishes or beats a weight/reps personal record.
    /// Unlike the live banner, this also counts the first-ever set for a metric
    /// (the baseline record) so the celebration matches the journal badge.
    private func didAchievePR(storedWeight: Double?, reps: Int?, metrics: ExerciseMetricsProfile) -> Bool {
        let beats = PersonalRecords.projectedBadge(
            storedWeight: metrics.usesWeight ? storedWeight : nil,
            weightUnit: weightUnit,
            reps: metrics.usesReps ? reps : nil,
            beating: personalRecords,
            metrics: metrics
        )
        if !beats.isEmpty { return true }
        let isBaselineWeight = metrics.usesWeight && (storedWeight ?? 0) > 0 && personalRecords?.heaviestEntry == nil
        let isBaselineReps = metrics.usesReps && (reps ?? 0) > 0 && personalRecords?.mostRepsEntry == nil
        return isBaselineWeight || isBaselineReps
    }
}

private extension AddSetView {
    struct ExerciseSnapshot: Equatable {
        let id: UUID
        let name: String
        let category: ExerciseCategory
        let displayIcon: ExerciseDisplayIcon
        let metrics: ExerciseMetricsProfile
        let resistanceTrackingStyle: ResistanceTrackingStyle
        let preferredDistanceUnit: DistanceUnit
        let defaultRestSeconds: Int
        let sprintPrescription: SprintPrescriptionPlan?
        /// The exercise's sprint plans, primary (most recently used) first.
        /// Synthesized from the legacy prescription when no variant row exists
        /// yet (fixture stores, mid-adoption edge) so sprint logging never
        /// depends on the adoption sweep having run.
        let sprintVariants: [SprintVariantValue]

        init(
            _ exercise: Exercise,
            sprintPrescription: SprintPrescription? = nil,
            sprintVariants: [SprintVariantValue] = []
        ) {
            id = exercise.id
            name = exercise.name
            category = exercise.category
            displayIcon = exercise.displayIcon
            metrics = exercise.metrics
            resistanceTrackingStyle = exercise.resistanceTrackingStyle
            preferredDistanceUnit = exercise.preferredDistanceUnit
            defaultRestSeconds = exercise.defaultRestSeconds
            self.sprintPrescription = sprintPrescription?.plan
            if !sprintVariants.isEmpty {
                self.sprintVariants = sprintVariants
            } else if let plan = sprintPrescription?.plan, plan.isValid {
                self.sprintVariants = [SprintVariantValue(legacyPlan: plan, distanceUnit: exercise.preferredDistanceUnit)]
            } else {
                self.sprintVariants = []
            }
        }

        var isSprint: Bool { !sprintVariants.isEmpty }

        var weightInputTitle: String {
            resistanceTrackingStyle.fieldTitle
        }

        var weightInputHelperText: String {
            resistanceTrackingStyle.loggerHelperText
        }

        func displayedWeightInput(fromStoredWeight storedWeight: Double?) -> Double? {
            resistanceTrackingStyle.inputWeight(from: storedWeight)
        }

        func storedWeight(from inputWeight: Double?) -> Double? {
            resistanceTrackingStyle.storedWeight(from: inputWeight)
        }

        func formattedDistanceSummary(_ distance: Double) -> String {
            let formatted = Formatters.distance.string(from: NSNumber(value: distance)) ?? "\(distance)"
            return "\(formatted) \(preferredDistanceUnit.symbol)"
        }
    }

    func selectExercise(_ exercise: Exercise, lastEntry: SetEntry?) {
        let snapshot = ExerciseSnapshot(
            exercise,
            sprintPrescription: sprintPrescription(for: exercise.id),
            sprintVariants: sprintVariantValues(for: exercise.id)
        )
        selectedExerciseID = snapshot.id
        selectedExerciseSnapshot = snapshot
        self.lastEntry = lastEntry
        personalRecords = computeRecords(for: exercise)
        applyDefaults(for: snapshot, lastEntry: lastEntry)
    }

    /// The exercise's variants as value snapshots, primary first — the order
    /// the picker menu shows and the default the sheet preselects.
    func sprintVariantValues(for exerciseID: UUID) -> [SprintVariantValue] {
        sprintVariantModels
            .filter { $0.exerciseID == exerciseID && $0.isValid }
            .sorted { lhs, rhs in
                if lhs.lastUsedAt == rhs.lastUsedAt { return lhs.createdAt > rhs.createdAt }
                return lhs.lastUsedAt > rhs.lastUsedAt
            }
            .map(SprintVariantValue.init)
    }

    func hydrateSelection(id: UUID, shouldApplyDefaults: Bool) {
        guard let exercise = fetchExercise(id: id) else {
            selectedExerciseID = nil
            selectedExerciseSnapshot = nil
            lastEntry = nil
            personalRecords = nil
            showMissingExercise = true
            return
        }
        let snapshot = ExerciseSnapshot(
            exercise,
            sprintPrescription: sprintPrescription(for: exercise.id),
            sprintVariants: sprintVariantValues(for: exercise.id)
        )
        selectedExerciseSnapshot = snapshot
        let recent = fetchLastEntry(for: id)
        lastEntry = recent
        personalRecords = computeRecords(for: exercise)
        if shouldApplyDefaults {
            applyDefaults(for: snapshot, lastEntry: recent)
        }
    }

    func validateSelection() {
        guard let id = selectedExerciseID else { return }
        guard let exercise = fetchExercise(id: id) else {
            selectedExerciseID = nil
            selectedExerciseSnapshot = nil
            lastEntry = nil
            personalRecords = nil
            showMissingExercise = true
            return
        }
        selectedExerciseSnapshot = ExerciseSnapshot(
            exercise,
            sprintPrescription: sprintPrescription(for: exercise.id),
            sprintVariants: sprintVariantValues(for: exercise.id)
        )
        lastEntry = fetchLastEntry(for: id)
        personalRecords = computeRecords(for: exercise)
    }

    func fetchExercise(id: UUID) -> Exercise? {
        let descriptor = FetchDescriptor<Exercise>(predicate: #Predicate { $0.id == id })
        return (try? modelContext.fetch(descriptor))?.first
    }

    func sprintPrescription(for exerciseID: UUID) -> SprintPrescription? {
        if let cached = sprintPrescriptions.first(where: { $0.exerciseID == exerciseID }) {
            return cached
        }
        var descriptor = FetchDescriptor<SprintPrescription>(
            predicate: #Predicate { $0.exerciseID == exerciseID }
        )
        descriptor.fetchLimit = 1
        return try? modelContext.fetch(descriptor).first
    }

    func fetchAllEntries(for exerciseID: UUID) -> [SetEntry] {
        let descriptor = FetchDescriptor<SetEntry>(predicate: #Predicate { $0.exercise.id == exerciseID })
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func computeRecords(for exercise: Exercise) -> ExercisePersonalRecords {
        PersonalRecords.records(for: exercise, entries: fetchAllEntries(for: exercise.id))
    }

    func fetchMostRecentEntry() -> SetEntry? {
        var descriptor = FetchDescriptor<SetEntry>(sortBy: [SortDescriptor(\.performedAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return (try? modelContext.fetch(descriptor))?.first
    }

    func fetchLastEntry(for exerciseID: UUID) -> SetEntry? {
        SetEntryQueries.mostRecentEntry(for: exerciseID, in: modelContext)
    }

    func fetchFavoriteExercise() -> Exercise? {
        var descriptor = FetchDescriptor<Exercise>(
            predicate: #Predicate { $0.isFavorite },
            sortBy: [SortDescriptor(\.name)]
        )
        descriptor.fetchLimit = 1
        return (try? modelContext.fetch(descriptor))?.first
    }

    func fetchFirstExercise() -> Exercise? {
        var descriptor = FetchDescriptor<Exercise>(sortBy: [SortDescriptor(\.name)])
        descriptor.fetchLimit = 1
        return (try? modelContext.fetch(descriptor))?.first
    }
}

struct LastTimeMetric: Hashable {
    let label: String
    let value: String
    var identifier: String? = nil
}

struct LastTimeContent {
    let metrics: [LastTimeMetric]
    let loggedAtText: String?
    let emptyText: String?
    let accessibilityLabel: String
    let hasHistory: Bool
}

struct LastTimeCardView: View {
    let content: LastTimeContent
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.s) {
            if content.hasHistory {
                ViewThatFits(in: .horizontal) {
                    metricColumns
                    metricStack
                }

                if let loggedAtText = content.loggedAtText {
                    Text(loggedAtText)
                        .font(MarbleTypography.rowMeta)
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("AddSet.LastTime.LoggedAt")
                }
            } else if let emptyText = content.emptyText {
                Text(emptyText)
                    .font(MarbleTypography.rowSubtitle)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(MarbleSpacing.s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .marbleCardBackground(cornerRadius: MarbleCornerRadius.medium)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(content.accessibilityLabel)
    }

    private var metricColumns: some View {
        HStack(alignment: .top, spacing: MarbleSpacing.m) {
            ForEach(content.metrics, id: \.label) { metric in
                metricCell(metric)
            }
        }
    }

    private var metricStack: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.s) {
            ForEach(content.metrics, id: \.label) { metric in
                metricCell(metric)
            }
        }
    }

    private func metricCell(_ metric: LastTimeMetric) -> some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
            Text(metric.label)
                .font(MarbleTypography.smallLabel)
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .textCase(.uppercase)
                .fixedSize(horizontal: false, vertical: true)
            Text(metric.value)
                .font(MarbleTypography.rowTitle)
                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                .monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("AddSet.LastTime.Value.\(metric.identifier ?? metric.label)")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
