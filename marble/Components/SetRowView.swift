import SwiftData
import SwiftUI

struct SetRowView: View {
    let entry: SetEntry
    /// Off inside an exercise that already shows the name and icon.
    let showsExercise: Bool
    let prBadge: PersonalRecordBadge
    let sprintGoal: SprintGoalSnapshot?
    /// Tenths-precision companion (V6+ reps); rows without one render the
    /// whole-second duration exactly as before.
    let sprintDetail: SprintRepDetail?
    let accessibilityIdentifier: String?

    @Environment(\.colorScheme) private var colorScheme

    static func accessibilitySummary(
        for entry: SetEntry,
        prBadge: PersonalRecordBadge = [],
        sprintGoal: SprintGoalSnapshot? = nil,
        sprintDetail: SprintRepDetail? = nil
    ) -> String {
        let summary = performanceText(entry, sprintDetail: sprintDetail)
        var prefix = prBadge.isEmpty ? "" : "\(prBadge.accessibilityDescription). "
        if let imported = entry.importedWorkout {
            prefix += "Imported from \(imported.displayOrigin). "
        }
        if let sprintGoal {
            let evaluation = SprintGoalEvaluation.evaluate(snapshot: sprintGoal, entry: entry, detail: sprintDetail)
            prefix += "\(evaluation.status.title). Target \(evaluation.targetText). \(evaluation.reason). "
        }
        let effort = entry.recordedEffort.map { ", RPE \($0)" } ?? ""
        return "\(prefix)\(entry.exercise.name), \(summary)\(effort), Rest target \(entry.restAfterSeconds) seconds"
    }

    init(
        entry: SetEntry,
        showsExercise: Bool = true,
        prBadge: PersonalRecordBadge = [],
        sprintGoal: SprintGoalSnapshot? = nil,
        sprintDetail: SprintRepDetail? = nil,
        accessibilityIdentifier: String? = nil
    ) {
        self.entry = entry
        self.showsExercise = showsExercise
        self.prBadge = prBadge
        self.sprintGoal = sprintGoal
        self.sprintDetail = sprintDetail
        self.accessibilityIdentifier = accessibilityIdentifier
    }

    var body: some View {
        // List transitions can briefly outlive an undone set.
        if entry.modelContext != nil, !entry.isDeleted {
            content
        }
    }

    @ViewBuilder private var content: some View {
        let resolvedScheme = TestHooks.forcedColorScheme ?? colorScheme
        let row = HStack(alignment: .top, spacing: MarbleLayout.rowSpacing) {
            ExerciseIconView(exercise: entry.exercise, fontSize: 20, frameSize: MarbleLayout.rowIconSize)
                .environment(\.colorScheme, resolvedScheme)
                .opacity(showsExercise ? 1 : 0)
                .frame(maxHeight: showsExercise ? nil : 0)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: MarbleLayout.rowInnerSpacing) {
                if showsExercise {
                    Text(entry.exercise.name)
                        .font(MarbleTypography.exerciseName)
                        .foregroundStyle(Theme.primaryTextColor(for: resolvedScheme))
                }

                if !prBadge.isEmpty {
                    PRBadgeLabel(badge: prBadge)
                        .environment(\.colorScheme, resolvedScheme)
                }

                if showsExercise, let imported = entry.importedWorkout {
                    ImportedOriginBadge(origin: imported.displayOrigin)
                        .environment(\.colorScheme, resolvedScheme)
                }

                MetricSummaryText(summaryLine)
                    .font(MarbleTypography.setValue)
                    .foregroundStyle(Theme.primaryTextColor(for: resolvedScheme))

                if let sprintGoal {
                    SprintGoalStatusLine(
                        evaluation: SprintGoalEvaluation.evaluate(snapshot: sprintGoal, entry: entry, detail: sprintDetail),
                        snapshot: sprintGoal,
                        showsRepetition: false
                    )
                    .environment(\.colorScheme, resolvedScheme)
                }

                MetricSummaryText(secondaryLine)
                    .font(MarbleTypography.rowMeta)
                    .monospacedDigit()
                    .foregroundStyle(Theme.secondaryTextColor(for: resolvedScheme))
            }

            Spacer(minLength: 8)

            Text(Formatters.time.string(from: entry.performedAt))
                .font(MarbleTypography.rowMeta)
                .monospacedDigit()
                .foregroundStyle(Theme.secondaryTextColor(for: resolvedScheme))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, MarbleSpacing.xxxs)
        .contentShape(Rectangle())
        .background(Theme.backgroundColor(for: resolvedScheme))
        // This row supplies its own spoken summary and has no child actions.
        // Expose that single text element rather than retaining decorative
        // emoji nodes in the combined accessibility subtree.
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isStaticText)
        .accessibilityLabel(accessibilitySummary)

        if let accessibilityIdentifier {
            row.accessibilityIdentifier(accessibilityIdentifier)
        } else {
            row
        }
    }

    private var summaryLine: String { Self.performanceText(entry, sprintDetail: sprintDetail) }

    static func performanceText(_ entry: SetEntry, sprintDetail: SprintRepDetail? = nil) -> String {
        performanceText(exercise: entry.exercise, weight: entry.weight, weightUnit: entry.weightUnit, reps: entry.reps,
                        distance: entry.distance, distanceUnit: entry.distanceUnit, durationSeconds: entry.durationSeconds,
                        sprintDetail: sprintDetail, emptyLabel: "Set recorded")
    }

    static func performanceText(exercise: Exercise, weight: Double?, weightUnit: WeightUnit, reps: Int?,
                                distance: Double?, distanceUnit: DistanceUnit, durationSeconds: Int?,
                                sprintDetail: SprintRepDetail?, emptyLabel: String) -> String {
        var parts: [String] = []
        if let weight {
            let formattedWeight = exercise.formattedWeightSummary(weight, unit: weightUnit)
            if let reps {
                parts.append("\(formattedWeight) × \(reps)")
            } else {
                parts.append(formattedWeight)
            }
        }

        if weight == nil, let reps {
            parts.append("\(reps) reps")
        }

        if let distance {
            parts.append(exercise.formattedDistanceSummary(distance, unit: distanceUnit))
        }

        if let sprintDetail {
            parts.append(SprintTiming.text(tenths: sprintDetail.durationTenths))
        } else if let duration = durationSeconds {
            parts.append(DateHelper.formattedDuration(seconds: duration))
        }

        if parts.isEmpty {
            return emptyLabel
        }

        return parts.joined(separator: " · ")
    }

    private var secondaryLine: String {
        let rest = DateHelper.formattedDuration(seconds: entry.restAfterSeconds)
        var parts: [String] = []
        if let sprintGoal, let repetitionNumber = sprintGoal.repetitionNumber {
            parts.append("Rep \(repetitionNumber)/\(sprintGoal.repetitionCount)")
        }
        if let effort = entry.recordedEffort { parts.append("RPE \(effort)") }
        parts.append("Rest target \(rest)")
        return parts.joined(separator: " · ")
    }

    private var accessibilitySummary: String {
        Self.accessibilitySummary(for: entry, prBadge: prBadge, sprintGoal: sprintGoal, sprintDetail: sprintDetail)
    }
}
