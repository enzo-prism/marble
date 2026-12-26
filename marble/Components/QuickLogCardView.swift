import SwiftData
import SwiftUI

struct QuickLogCardView: View {
    let entry: SetEntry
    var prBadge: PersonalRecordBadge = []
    var sprintGoal: SprintGoalSnapshot? = nil
    var sprintDetail: SprintRepDetail? = nil
    var bestCue: QuickLogBestCue? = nil
    var feedback: SetLogFeedback?
    private var confirming: Bool { feedback?.confirming == true }
    private var justLogged: Bool { feedback?.latest?.id == entry.id }
    private var canUndo: Bool { justLogged && feedback?.canUndo == true }
    let onLogAgain: () -> Void
    let onEdit: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.m) {
            // The card can briefly outlive an undone set.
            if entry.modelContext != nil, !entry.isDeleted {
                populatedContent(for: entry)
            }
        }
        .padding(MarbleSpacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .marbleCardBackground()
        .accessibilityElement(children: .contain)
    }

    private func populatedContent(for entry: SetEntry) -> some View {
        let summary = summaryLine(for: entry)
        let lastLogged = lastLoggedLine(for: entry)

        return VStack(alignment: .leading, spacing: MarbleSpacing.s) {
            // At accessibility sizes, give the entire width to the exercise
            // name and keep Undo within reach above even a very long name.
            if dynamicTypeSize.isAccessibilitySize {
                undoButton
            }
            HStack(alignment: .top, spacing: MarbleSpacing.s) {
                VStack(alignment: .leading, spacing: MarbleSpacing.xxs) {
                    if justLogged {
                        Label("Set logged", systemImage: "checkmark.circle.fill")
                            .font(MarbleTypography.smallLabel.weight(.semibold))
                            .textCase(.uppercase)
                            .labelIconToTitleSpacing(MarbleSpacing.xxxs)
                    } else if !dynamicTypeSize.isAccessibilitySize {
                        Text(sprintGoal == nil ? "Ready to log" : "Ready to log again")
                            .font(MarbleTypography.smallLabel)
                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                            .textCase(.uppercase)
                            .lineLimit(nil)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Text(entry.exercise.name)
                        .font(MarbleTypography.exerciseName)
                        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                        .fixedSize(horizontal: false, vertical: true)

                    if !prBadge.isEmpty {
                        PRBadgeLabel(badge: prBadge)
                    }

                    MetricSummaryText(sprintGoal == nil ? summary : "Last rep · \(summary)")
                        .font(MarbleTypography.setValue)
                        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                        .fixedSize(horizontal: false, vertical: true)

                    if let bestCue {
                        bestCueLine(bestCue)
                    }

                    if let sprintGoal {
                        SprintGoalStatusLine(
                            evaluation: SprintGoalEvaluation.evaluate(snapshot: sprintGoal, entry: entry, detail: sprintDetail),
                            snapshot: sprintGoal
                        )
                    }

                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel((justLogged ? "Set logged. " : "") + accessibilityLabel(for: entry, summary: summary, lastLogged: lastLogged))
                .accessibilityIdentifier(justLogged ? "SetLog.Notice" : "Journal.QuickLog.Summary")

                if !dynamicTypeSize.isAccessibilitySize {
                    Spacer(minLength: MarbleSpacing.xs)
                    if canUndo {
                        undoButton
                    } else {
                        ExerciseIconView(exercise: entry.exercise, fontSize: 17, frameSize: 28)
                    }
                }
            }

            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: MarbleSpacing.xs) {
                    logAgainButton
                    editButton
                }
            } else {
                HStack(spacing: MarbleSpacing.xs) {
                    logAgainButton
                    editButton
                }
            }
        }
    }

    @ViewBuilder private var undoButton: some View {
        if canUndo, let feedback {
            Button {
                feedback.undo()
            } label: {
                Text("Undo")
                    .font(MarbleTypography.button)
                    .padding(.horizontal, MarbleSpacing.s)
                    .frame(minHeight: 34)
                    .background(.primary.opacity(0.08), in: Capsule())
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(MarblePressStyle())
            .accessibilityLabel("Undo last set")
            .accessibilityIdentifier("SetLog.Undo")
        }
    }

    private func actionLabel(_ title: String, systemImage: String) -> some View {
        HStack(spacing: MarbleSpacing.xs) {
            Image(systemName: systemImage)
                .accessibilityHidden(true)
            Text(title)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity)
    }

    private func bestCueLine(_ cue: QuickLogBestCue) -> some View {
        ViewThatFits(in: .horizontal) {
            Text(cue.text)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)

            VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                Text(cue.title)
                Text(cue.value)
                    .fontWeight(.semibold)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .font(MarbleTypography.rowMeta.weight(.medium))
        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
        .monospacedDigit()
    }

    private var logAgainButton: some View {
        Button {
            onLogAgain()
        } label: {
            actionLabel(confirming ? "Logged" : "Log Again", systemImage: confirming ? "checkmark.circle.fill" : "plus")
        }
        .buttonStyle(MarbleActionButtonStyle(isEnabledOverride: true, expandsHorizontally: true, prominence: .primary))
        .disabled(confirming)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Log Again")
        .accessibilityIdentifier("Journal.QuickLog.LogAgain")
    }

    private var editButton: some View {
        Button {
            onEdit()
        } label: {
            actionLabel("Edit", systemImage: "pencil")
        }
        .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Edit")
        .accessibilityIdentifier("Journal.QuickLog.Edit")
    }

    private func summaryLine(for entry: SetEntry) -> String {
        var parts: [String] = []
        if let weight = entry.weight {
            let formattedWeight = entry.exercise.formattedWeightSummary(weight, unit: entry.weightUnit)
            if let reps = entry.reps {
                parts.append("\(formattedWeight) × \(reps)")
            } else {
                parts.append(formattedWeight)
            }
        }

        if entry.weight == nil, let reps = entry.reps {
            parts.append("\(reps) reps")
        }

        if let distance = entry.distance {
            parts.append(entry.exercise.formattedDistanceSummary(distance, unit: entry.distanceUnit))
        }

        if let duration = entry.durationSeconds {
            parts.append(DateHelper.formattedDuration(seconds: duration))
        }

        if parts.isEmpty {
            return "No metrics"
        }

        return parts.joined(separator: " · ")
    }

    private func lastLoggedLine(for entry: SetEntry) -> String {
        let day = DateHelper.dayLabel(for: entry.performedAt)
        let time = Formatters.time.string(from: entry.performedAt)
        return "Last logged \(day) at \(time)"
    }

    private func accessibilityLabel(for entry: SetEntry, summary: String, lastLogged: String) -> String {
        let prefix = prBadge.isEmpty ? "" : "\(prBadge.accessibilityDescription). "
        let best = bestCue.map { "\($0.accessibilityLabel), " } ?? ""
        if let sprintGoal {
            let evaluation = SprintGoalEvaluation.evaluate(snapshot: sprintGoal, entry: entry, detail: sprintDetail)
            return "\(prefix)\(entry.exercise.name), \(summary), \(best)\(evaluation.status.title), target \(evaluation.targetText), \(evaluation.reason), \(lastLogged)"
        }
        return "\(prefix)\(entry.exercise.name), \(summary), \(best)\(lastLogged)"
    }
}
