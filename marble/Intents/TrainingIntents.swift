import AppIntents
import Foundation

#if SIRI_AI_PREVIEW
@AppIntent(.tool)
#endif
struct CheckRepRecordIntent: AppIntent {
    static let title: LocalizedStringResource = "Check Rep Record"
    static let description = IntentDescription("Find the heaviest actual logged set for exact reps, an inclusive range, or a minimum. Read only. Never estimates strength.")
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    static var supportedModes: IntentModes { .background }
    @Parameter(title: "Exercise", description: "Choose the exact exercise and equipment.", requestDisambiguationDialog: "Which exercise did you mean?")
    var exercise: ExerciseEntity?
    @Parameter(title: "Rep count or range", description: "Exact means exactly this many reps. Use Custom for other counts and bands.")
    var choice: RepChoice?
    @Parameter(title: "Period", description: "Filter sets before finding the record.", default: .all)
    var period: TrainingPeriod
    @Parameter(title: "Minimum reps", description: "For custom, at least, or each. Use the same limits for one exact count.")
    var minimum: Int?
    @Parameter(title: "Maximum reps", description: "Inclusive upper limit for custom or each.")
    var maximum: Int?
    @Parameter(title: "First achieved", description: "Use the earliest matching performance instead of the latest tie.", default: false)
    var first: Bool
    // The preview tool always takes a resolved exercise and count. Keep the
    // combined preset on the shipping action for existing saved shortcuts.
    #if !SIRI_AI_PREVIEW
    @Parameter(title: "Favorite record", description: "A preselected lift and rep count. Leave empty when using Exercise.")
    var preset: RecordPreset?
    #endif

    static var parameterSummary: some ParameterSummary {
        Summary("Check \(\.$exercise) for \(\.$choice) reps") {
            \.$period
            \.$minimum
            \.$maximum
            \.$first
            #if !SIRI_AI_PREVIEW
            \.$preset
            #endif
        }
    }

    @MainActor
    private func selection() async throws -> (UUID, RepChoice) {
        #if !SIRI_AI_PREVIEW
        if let preset {
            guard let (key, selected) = RecordPreset.parse(preset.id), exercise == nil, choice == nil, minimum == nil, maximum == nil else {
                throw WorkoutIntentFailure(message: "Choose a favorite record or specify the exercise and reps separately.")
            }
            return (key, selected)
        }
        #endif
        let id: UUID
        if let exercise { id = exercise.id }
        else { id = try await $exercise.requestValue("Which exercise?").id }
        if let choice { return (id, choice) }
        if minimum != nil { return (id, .custom) }
        return (id, try await $choice.requestValue("Which rep count or range? Try five or eight to twelve."))
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TrainingAnswer> & ProvidesDialog & ShowsSnippetIntent {
        let (id, filter) = try await selection()
        guard filter.fixed == nil || (minimum == nil && maximum == nil),
              filter != .atLeast || maximum == nil else {
            throw WorkoutIntentFailure(message: "Choose Custom to supply your own limits, or clear the extra limits.")
        }
        var low = minimum
        var high = maximum
        if filter.fixed == nil {
            if low == nil { low = try await $minimum.requestValue("Starting at how many reps?") }
            if high == nil && filter != .atLeast && (minimum == nil || filter == .each) {
                high = try await $maximum.requestValue("Up to how many reps? Say the same number for an exact record.")
            }
        }
        let bounds = try filter.bounds(minimum: low, maximum: high)
        return try TrainingReader.current().record(id, range: bounds, period: period, each: filter == .each, first: first).result()
    }
}

#if SIRI_AI_PREVIEW
@AppIntent(.tool)
#endif
struct LastExerciseIntent: AppIntent {
    static let title: LocalizedStringResource = "Check Last Exercise"
    static let description = IntentDescription("Find the last previous workout or standalone day for one exercise and compare its top set with the record at those reps. Never repeats or logs a set.")
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    static var supportedModes: IntentModes { .background }
    @Parameter(title: "Exercise", description: "The exact exercise to look up.", requestDisambiguationDialog: "Which exercise did you mean?") var exercise: ExerciseEntity

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TrainingAnswer> & ProvidesDialog & ShowsSnippetIntent {
        try TrainingReader.current().lastTime(exercise.id).result()
    }
}

#if SIRI_AI_PREVIEW
@AppIntent(.tool)
#endif
struct StrengthTrendIntent: AppIntent {
    static let title: LocalizedStringResource = "Check Strength Trend"
    static let description = IntentDescription("Assess estimated strength across the last four to eight qualifying days for one lift.")
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    static var supportedModes: IntentModes { .background }
    @Parameter(title: "Exercise", description: "The exact exercise to look up.", requestDisambiguationDialog: "Which exercise did you mean?") var exercise: ExerciseEntity

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TrainingAnswer> & ProvidesDialog & ShowsSnippetIntent {
        try TrainingReader.current().trend(exercise.id).result()
    }
}

#if SIRI_AI_PREVIEW
@AppIntent(.tool)
#endif
struct WeeklyProgressIntent: AppIntent {
    static let title: LocalizedStringResource = "Check Weekly Goal"
    static let description = IntentDescription("Count distinct training days this week, remaining days to goal and the current streak.")
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    static var supportedModes: IntentModes { .background }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TrainingAnswer> & ProvidesDialog & ShowsSnippetIntent {
        try TrainingReader.current().weeklyGoal().result()
    }
}

#if SIRI_AI_PREVIEW
@AppIntent(.tool)
#endif
struct NextSetIntent: AppIntent {
    static let title: LocalizedStringResource = "Check Next Set"
    static let description = IntentDescription("Read the next planned set in the active workout without logging or skipping it.")
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    static var supportedModes: IntentModes { .background }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TrainingAnswer> & ProvidesDialog & ShowsSnippetIntent {
        try TrainingReader.current().nextSet().result()
    }
}

#if SIRI_AI_PREVIEW
@AppIntent(.tool)
#endif
struct LastCategoryIntent: AppIntent {
    static let title: LocalizedStringResource = "Check Last Training Day"
    static let description = IntentDescription("Find the last day with sets in a muscle group or exercise category.")
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    static var supportedModes: IntentModes { .background }
    @Parameter(title: "Category", description: "The category assigned to the exercise in Marble.") var category: ExerciseCategory

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TrainingAnswer> & ProvidesDialog & ShowsSnippetIntent {
        try TrainingReader.current().category(category).result()
    }
}

#if SIRI_AI_PREVIEW
@AppIntent(.tool)
#endif
struct MonthlyTrainingIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Monthly Training Summary"
    static let description = IntentDescription("Read training days, set count, Progress feed records and changes relative to the previous month.")
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    static var supportedModes: IntentModes { .background }
    @Parameter(title: "Previous month", description: "Off for the current month to date. On for the last completed month.", default: false) var previous: Bool

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TrainingAnswer> & ProvidesDialog & ShowsSnippetIntent {
        try TrainingReader.current().monthly(previous: previous).result()
    }
}

#if SIRI_AI_PREVIEW
@AppIntent(.tool)
#endif
struct TrainingComparisonIntent: AppIntent {
    static let title: LocalizedStringResource = "Compare Training"
    static let description = IntentDescription("Compare sets, training days and weighted volume with the preceding window of the same length, for one lift or all training.")
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    static var supportedModes: IntentModes { .background }
    @Parameter(title: "Exercise", description: "Leave empty for all exercises.") var exercise: ExerciseEntity?
    @Parameter(title: "Period", description: "A bounded calendar period or rolling window.", default: .fourWeeks) var period: TrainingPeriod

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TrainingAnswer> & ProvidesDialog & ShowsSnippetIntent {
        try TrainingReader.current().comparison(exercise?.id, period: period).result()
    }
}

#if SIRI_AI_PREVIEW
@AppIntent(.tool)
#endif
struct SprintRecordIntent: AppIntent {
    static let title: LocalizedStringResource = "Check Sprint Record"
    static let description = IntentDescription("Find the fastest recorded sprint at one distance. Preserves tenths and excludes unrelated runs.")
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    static var supportedModes: IntentModes { .background }
    @Parameter(title: "Exercise", description: "The timed sprint exercise.") var exercise: ExerciseEntity
    @Parameter(title: "Distance", description: "The exact sprint distance.") var distance: Double
    @Parameter(title: "Unit", description: "Distance unit for the sprint.", default: .meters) var unit: DistanceUnitAppEnum
    @Parameter(title: "Period", description: "When the sprint was logged.", default: .all) var period: TrainingPeriod

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TrainingAnswer> & ProvidesDialog & ShowsSnippetIntent {
        try TrainingReader.current().sprint(exercise.id, distance: distance, unit: unit.unit, period: period).result()
    }
}

#if SIRI_AI_PREVIEW
@AppIntent(.tool)
#endif
struct ExerciseBestIntent: AppIntent {
    static let title: LocalizedStringResource = "Check Exercise Best"
    static let description = IntentDescription("Look up heaviest set, most reps, most reps at one load, usual range, or best estimated one-rep max. For an actual single use Check Rep Record.")
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    static var supportedModes: IntentModes { .background }
    @Parameter(title: "Exercise", description: "The specific lift or bodyweight movement.") var exercise: ExerciseEntity
    @Parameter(title: "Statistic", description: "Choose estimated max only when explicitly requested.", default: .heaviest) var statistic: LiftStatistic
    @Parameter(title: "Weight", description: "The load for a most-reps-at-weight query. Per hand for paired dumbbells.") var weight: Double?
    @Parameter(title: "Weight unit", description: "The unit for the requested load.") var unit: WeightUnitAppEnum?
    @Parameter(title: "Period", description: "When the sets were logged.", default: .all) var period: TrainingPeriod

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TrainingAnswer> & ProvidesDialog & ShowsSnippetIntent {
        var value = weight
        var basis = unit
        if statistic == .repsAtLoad {
            if value == nil { value = try await $weight.requestValue("At what weight?") }
            if basis == nil { basis = try await $unit.requestValue("Pounds or kilograms?") }
        }
        return try TrainingReader.current().statistic(exercise.id, kind: statistic, period: period, weight: value, unit: basis?.weightUnit).result()
    }
}

nonisolated enum ExerciseRanking: String, AppEnum, CaseIterable {
    case sets, days, reps, volume
    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Rank Exercises By" }
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] {
        [.sets: "Logged sets", .days: "Training days", .reps: "Total reps", .volume: "Weighted volume"]
    }

    var label: String {
        switch self {
        case .sets: "Most sets"
        case .days: "Most training days"
        case .reps: "Most total reps"
        case .volume: "Most weighted volume"
        }
    }
}

#if SIRI_AI_PREVIEW
@AppIntent(.tool)
#endif
struct RankExercisesIntent: AppIntent {
    static let title: LocalizedStringResource = "Rank Exercises"
    static let description = IntentDescription("Which exercise did I repeat most? Rank by logged sets by default, or distinct days, total reps or weighted volume. Includes ties and unweighted exercises when applicable.")
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    static var supportedModes: IntentModes { .background }
    @Parameter(title: "Period", description: "Last month means the previous calendar month.", default: .all) var period: TrainingPeriod
    @Parameter(title: "Rank by", description: "Most repeated means sets. Use days for frequency across days, reps for summed repetitions.", default: .sets) var metric: ExerciseRanking
    @Parameter(title: "Number of exercises", description: "One for the leader, up to five for a list.", default: 1, inclusiveRange: (1, 5)) var limit: Int
    @Parameter(title: "Category", description: "Leave empty to compare all exercises.") var category: ExerciseCategory?

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TrainingAnswer> & ProvidesDialog & ShowsSnippetIntent {
        try TrainingReader.current().ranking(period: period, by: metric, limit: limit, category: category).result()
    }
}

#if SIRI_AI_PREVIEW
@AppIntent(.tool)
#endif
struct TrainingTotalsIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Training Totals"
    static let description = IntentDescription("How often did I train or do a particular exercise? Count logged sets, distinct training days, total reps and weighted volume. Does not count separate workouts.")
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    static var supportedModes: IntentModes { .background }
    @Parameter(title: "Period", description: "Calendar period or rolling window to count.", default: .all) var period: TrainingPeriod
    @Parameter(title: "Exercise", description: "One exercise. Leave both filters empty for all training.") var exercise: ExerciseEntity?
    @Parameter(title: "Category", description: "One category instead of a specific exercise.") var category: ExerciseCategory?

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TrainingAnswer> & ProvidesDialog & ShowsSnippetIntent {
        try TrainingReader.current().totals(exercise?.id, period: period, category: category).result()
    }
}

#if SIRI_AI_PREVIEW
@AppIntent(.tool)
#endif
struct CompletedWorkoutsIntent: AppIntent {
    static let title: LocalizedStringResource = "Count Completed Workouts"
    static let description = IntentDescription("Count finished workouts by start date and the distinct days they started. Excludes standalone sets and active workouts.")
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    static var supportedModes: IntentModes { .background }
    @Parameter(title: "Period", description: "When the completed sessions started.", default: .month)
    var period: TrainingPeriod

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TrainingAnswer> & ProvidesDialog & ShowsSnippetIntent {
        try TrainingReader.current().completedSessions(period: period).result()
    }
}
