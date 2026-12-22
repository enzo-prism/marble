import SwiftData
import SwiftUI

/// Asked once, on the receipt of the first finished workout that has a set.
struct WeeklyGoalPrompt: View {
    @Environment(\.modelContext) private var context
    @State private var target = TrainingConsistency.defaultWeeklyTarget
    @State private var isDue = false
    @State private var isSaved = false

    static func isDue(finishedWorkouts: Int, defaults: UserDefaults = SharedDefaults.suite) -> Bool {
        finishedWorkouts == 1 && defaults.object(forKey: SharedDefaults.Key.weeklySessionTarget) == nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.s) {
            if isSaved {
                Label("Weekly goal set: \(target) days", systemImage: "checkmark")
                    .font(MarbleTypography.rowTitle)
                    .accessibilityIdentifier("Workout.WeeklyGoal.Saved")
            } else if isDue {
                Divider()
                Text("How many days a week do you want to train?")
                    .font(MarbleTypography.sectionTitle)
                Stepper(value: $target, in: 1...7) {
                    Text("\(target) \(target == 1 ? "day" : "days") a week")
                        .font(MarbleTypography.body.monospacedDigit())
                }
                .frame(minHeight: 44)
                .accessibilityLabel("Weekly training goal")
                .accessibilityValue("\(target) \(target == 1 ? "day" : "days") a week")
                .accessibilityIdentifier("Workout.WeeklyGoal.Days")
                Button("Set weekly goal") {
                    SharedDefaults.suite.set(target, forKey: SharedDefaults.Key.weeklySessionTarget)
                    isSaved = true
                    MarbleHaptics.success()
                }
                .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true))
                .accessibilityIdentifier("Workout.WeeklyGoal.Save")
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            // An empty workout shows no question, so it must not use up the turn.
            let finished = (try? context.fetchCount(FetchDescriptor<WorkoutSession>(
                predicate: #Predicate { $0.endedAt != nil && !$0.entries.isEmpty }))) ?? 0
            isDue = Self.isDue(finishedWorkouts: finished)
        }
    }
}
