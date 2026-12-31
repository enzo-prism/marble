import AppIntents
import Foundation

/// The standard Siri shortcut can bind one parameter per phrase. Keep preview
/// tools focused on typed inputs instead of asking Siri AI to compose a query.
struct AskMarbleIntent: AppIntent {
    static let title: LocalizedStringResource = "Ask Marble"
    static let description = IntentDescription("Ask a read-only question about your logged workouts. Try “One rep best on squat” or “Most repeated exercise last month”.")
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    static var supportedModes: IntentModes { .background }

    @Parameter(title: "Question", description: "A training question in English.") var question: String?
    @Parameter(title: "One-rep best", requestDisambiguationDialog: "Which exercise did you mean?") var single: ExerciseEntity?
    @Parameter(title: "Most repeated exercise during") var frequencyPeriod: TrainingPeriod?
    @Parameter(title: "Favorite record") var preset: RecordPreset?
    @Parameter(title: "Exercise for rep record", requestDisambiguationDialog: "Which exercise did you mean?") var exercise: ExerciseEntity?
    @Parameter(title: "Rep count or range") var choice: RepChoice?

    @Parameter(title: "Last workout with") var lastLift: ExerciseEntity?
    @Parameter(title: "Estimated max for") var estimate: ExerciseEntity?
    @Parameter(title: "Completed workouts during") var workoutPeriod: TrainingPeriod?
    @Parameter(title: "Training totals during") var totalsPeriod: TrainingPeriod?
    @Parameter(title: "Most volume during") var volumePeriod: TrainingPeriod?

    static var parameterSummary: some ParameterSummary { Summary("Ask Marble \(\.$question)") }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TrainingAnswer> & ProvidesDialog & ShowsSnippetIntent {
        let reader = try TrainingReader.current()
        let supplied = [question != nil, single != nil, frequencyPeriod != nil, preset != nil, exercise != nil || choice != nil,
                        lastLift != nil, estimate != nil, workoutPeriod != nil, totalsPeriod != nil, volumePeriod != nil]
        guard supplied.filter({ $0 }).count <= 1 else {
            throw WorkoutIntentFailure(message: "Ask one training question at a time.")
        }
        if let lastLift { return try reader.lastTime(lastLift.id).result() }
        if let estimate { return try reader.statistic(estimate.id, kind: .estimatedMax, period: .all).result() }
        if let workoutPeriod { return try reader.completedSessions(period: workoutPeriod).result() }
        if let totalsPeriod { return try reader.totals(nil, period: totalsPeriod).result() }
        if let volumePeriod { return try reader.ranking(period: volumePeriod, by: .volume).result() }
        if let single { return try reader.record(single.id, range: 1...1).result() }
        if let frequencyPeriod { return try reader.ranking(period: frequencyPeriod).result() }
        if let preset {
            guard let (id, filter) = RecordPreset.parse(preset.id), let range = filter.fixed else {
                throw WorkoutIntentFailure(message: "Choose a new favorite record.")
            }
            return try reader.record(id, range: range).result()
        }
        if exercise != nil || choice != nil {
            let lift: ExerciseEntity
            if let exercise { lift = exercise } else { lift = try await $exercise.requestValue("Which exercise?") }
            let filter: RepChoice
            if let choice { filter = choice } else { filter = try await $choice.requestValue("Which rep count or range?") }
            guard let range = filter.fixed else {
                throw WorkoutIntentFailure(message: "Use Check Rep Record for custom limits, or ask for a specific count.")
            }
            return try reader.record(lift.id, range: range).result()
        }
        let words: String
        if let question { words = question }
        else { words = try await $question.requestValue("What would you like to know? Try “One rep best on squat” or “Most repeated exercise last month”.") }
        let request = try TrainingQuestionRequest.parse(words)
        let lifts = try request.candidates(in: reader)
        var id = lifts.first?.id
        if lifts.count > 1 {
            let options = lifts.map { ExerciseEntity($0, history: []) }
            id = try await $exercise.requestDisambiguation(among: options, dialog: "Which exercise did you mean?").id
        }
        return try request.answer(using: reader, exerciseID: id).result()
    }
}
