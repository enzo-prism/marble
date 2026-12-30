import AppIntents
import SwiftUI

/// A snapshot for the calling shortcut only. It has no searchable index, journal notes,
/// health samples, or implicit "last result" state shared with other conversations.
struct TrainingAnswer: TransientAppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Training Answer" }
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }

    #if SIRI_AI_PREVIEW
    @Property(title: "Question", description: "Question and exercise or reporting window.")
    #else
    @Property(title: "Question")
    #endif
    var title: String
    #if SIRI_AI_PREVIEW
    @Property(title: "Result", description: "Display value with units or the reason a value is unavailable.")
    #else
    @Property(title: "Result")
    #endif
    var metric: String
    #if SIRI_AI_PREVIEW
    @Property(title: "Details", description: "Supporting facts, comparison period and qualifications for this answer.")
    #else
    @Property(title: "Details")
    #endif
    var detail: String
    #if SIRI_AI_PREVIEW
    @Property(title: "Spoken Answer", description: "Complete readout. Preserve the distinction between measured and estimated performance.")
    #else
    @Property(title: "Spoken Answer")
    #endif
    var spoken: String
    #if SIRI_AI_PREVIEW
    @Property(title: "Exercise", description: "Name of the exercise, including its variation.")
    #else
    @Property(title: "Exercise")
    #endif
    var exercise: String?
    #if SIRI_AI_PREVIEW
    @Property(title: "Logged Set ID", description: "Stable identifier of the source set. Only use when the user asks to open that set.")
    #else
    @Property(title: "Logged Set ID")
    #endif
    var setID: String?
    #if SIRI_AI_PREVIEW
    @Property(title: "Performed At", description: "When the source set or most recent training day occurred.")
    #else
    @Property(title: "Performed At")
    #endif
    var date: Date?
    #if SIRI_AI_PREVIEW
    @Property(title: "Logged Reps", description: "Actual repetitions in the supporting set.")
    #else
    @Property(title: "Logged Reps")
    #endif
    var reps: Int?
    #if SIRI_AI_PREVIEW
    @Property(title: "Logged Weight", description: "Recorded load of the supporting set, never the estimated maximum.")
    #else
    @Property(title: "Logged Weight")
    #endif
    var weight: Double?
    #if SIRI_AI_PREVIEW
    @Property(title: "Weight Unit", description: "Unit of the recorded load.")
    #else
    @Property(title: "Weight Unit")
    #endif
    var unit: WeightUnitAppEnum?
    #if SIRI_AI_PREVIEW
    @Property(title: "Weight Per Dumbbell", description: "Whether the load is for each dumbbell in a pair.")
    #else
    @Property(title: "Weight Per Dumbbell")
    #endif
    var perHand: Bool?
    #if SIRI_AI_PREVIEW
    @Property(title: "Training Days", description: "Distinct training days included in the answer.")
    #else
    @Property(title: "Training Days")
    #endif
    var days: Int?
    #if SIRI_AI_PREVIEW
    @Property(title: "Set Count", description: "Logged sets in the selected workout or period.")
    #else
    @Property(title: "Set Count")
    #endif
    var sets: Int?
    #if SIRI_AI_PREVIEW
    @Property(title: "Change in Percent", description: "Signed percentage change in strength or volume as named in the result.")
    #else
    @Property(title: "Change in Percent")
    #endif
    var change: Double?
    #if SIRI_AI_PREVIEW
    @Property(title: "Seconds", description: "Fastest recorded time for the selected sprint distance in seconds.")
    #else
    @Property(title: "Seconds")
    #endif
    var seconds: Double?
    #if SIRI_AI_PREVIEW
    @Property(title: "Days Remaining to Goal", description: "Additional distinct training days needed to reach the weekly goal.")
    #else
    @Property(title: "Days Remaining to Goal")
    #endif
    var remaining: Int?
    #if SIRI_AI_PREVIEW
    @Property(title: "Week Streak", description: "Consecutive weeks meeting the weekly target.")
    #else
    @Property(title: "Week Streak")
    #endif
    var streak: Int?

    #if SIRI_AI_PREVIEW
    @Property(title: "Requested Reps", description: "The requested exact count, minimum or inclusive band. The result may have a different winning count within a band.")
    #else
    @Property(title: "Requested Reps")
    #endif
    var requestedReps: String?
    #if SIRI_AI_PREVIEW
    @Property(title: "Period", description: "The local calendar or rolling period used for the lookup.")
    #else
    @Property(title: "Period")
    #endif
    var period: TrainingPeriod?
    #if SIRI_AI_PREVIEW
    @Property(title: "Estimated Maximum", description: "Estimated one-rep max in the source set’s weight unit and per-hand basis. Never report this as a logged single.")
    #else
    @Property(title: "Estimated Maximum")
    #endif
    var estimatedMaximum: Double?

    #if SIRI_AI_PREVIEW
    @Property(title: "Exercises Tied for First", description: "Number of exercises sharing first place. Never choose a single winner from a tie.")
    #else
    @Property(title: "Exercises Tied for First")
    #endif
    var leaderCount: Int?

    #if SIRI_AI_PREVIEW
    @Property(title: "Weighted Volume in Kilograms", description: "Sum of weight times reps normalized to kilograms. Pair loads count both dumbbells.")
    #else
    @Property(title: "Weighted Volume in Kilograms")
    #endif
    var volumeKilograms: Double?

    #if SIRI_AI_PREVIEW
    @Property(title: "Total Reps", description: "Sum of recorded repetitions in this period, distinct from a single set.")
    #else
    @Property(title: "Total Reps")
    #endif
    var totalReps: Int?

    init() {
        title = ""
        metric = ""
        detail = ""
        spoken = ""
    }

    @MainActor
    init(_ title: String, _ metric: String, _ detail: String, spoken: String? = nil, entry: SetEntry? = nil) {
        self.init()
        self.title = title
        self.metric = metric
        self.detail = detail
        self.spoken = spoken ?? "\(title). \(metric). \(detail)"
        if let entry {
            exercise = entry.exercise.name
            setID = entry.id.uuidString
            date = entry.performedAt
            reps = entry.reps
            weight = entry.exercise.displayedWeightInput(from: entry.weight)
            if weight != nil {
                unit = WeightUnitAppEnum(entry.weightUnit)
                perHand = entry.exercise.resistanceTrackingStyle == .singleDumbbellPair
            }
        }
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(metric)", subtitle: "\(title) · \(detail)")
    }

    func result() -> some IntentResult & ReturnsValue<TrainingAnswer> & ProvidesDialog & ShowsSnippetIntent {
        .result(value: self, dialog: IntentDialog(stringLiteral: spoken), snippetIntent: TrainingSnippet(answer: self))
    }
}

struct TrainingSnippet: SnippetIntent {
    static let title: LocalizedStringResource = "Training Answer"
    static let isDiscoverable = false
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    @Parameter(title: "Answer") var answer: TrainingAnswer

    init() {}
    init(answer: TrainingAnswer) { self.answer = answer }

    @MainActor
    func perform() async throws -> some IntentResult & ShowsSnippetView {
        .result(view: VStack(alignment: .leading, spacing: 10) {
            TrainingAnswerLabel(answer: answer)
            if let raw = answer.setID, let id = UUID(uuidString: raw) {
                Button(intent: ShowTrainingSetIntent(id: id)) {
                    Label("View logged set", systemImage: "arrow.up.right")
                }
                .accessibilityIdentifier("TrainingAnswer.Open")
            }
        }.frame(maxWidth: .infinity, alignment: .leading).padding())
    }
}

struct TrainingAnswerLabel: View {
    let answer: TrainingAnswer

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(answer.title).font(.subheadline.weight(.semibold))
            Text(answer.metric).font(.title2.bold()).monospacedDigit()
            Text(answer.detail).font(.body)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(answer.spoken)
        .accessibilityIdentifier("TrainingAnswer.Result")
    }
}

/// Keep only the pending ID, in memory, until the foreground scene can open it.
/// App Intents can run before the first SwiftUI view has been installed.
@MainActor @Observable
final class TrainingSetRoute {
    static let shared = TrainingSetRoute()
    var requested: UUID?
}

struct ShowTrainingSetIntent: AppIntent {
    static var supportedModes: IntentModes { .foreground(.immediate) }
    static let title: LocalizedStringResource = "View Logged Set"
    static let isDiscoverable = false
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    @Parameter(title: "Set ID") var setID: String

    init() {}
    init(id: UUID) { setID = id.uuidString }

    @MainActor
    func perform() async throws -> some IntentResult {
        guard let id = UUID(uuidString: setID) else {
            throw WorkoutIntentFailure(message: "That logged set is unavailable.")
        }
        TrainingSetRoute.shared.requested = id
        return .result()
    }
}
