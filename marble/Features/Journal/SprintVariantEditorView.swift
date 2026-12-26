import SwiftUI

/// Edits one sprint plan (`SprintVariantDraft`) inside the exercise editor —
/// the multi-plan successor of the retired `SprintPrescriptionEditorView`.
/// Target times are decimal seconds ("14.8"); tenths are the canon they
/// resolve to on save.
struct SprintVariantEditorView: View {
    @Binding var draft: SprintVariantDraft
    @Binding var distanceUnit: DistanceUnit
    /// Position in the plan list, for stable accessibility identifiers that
    /// survive deletes ("ExerciseEditor.Sprint.0.Distance").
    let index: Int
    let canDelete: Bool
    let onDelete: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private let distancePresets: [Double] = [60, 100, 150, 200, 300, 400]

    var body: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.m) {
            HStack {
                TextField("Plan name (optional)", text: $draft.title)
                    .font(MarbleTypography.rowTitle)
                    .marbleFieldStyle()
                    .accessibilityLabel("Plan name")
                    .accessibilityIdentifier("ExerciseEditor.Sprint.\(index).Title")

                if canDelete {
                    Button(role: .destructive) {
                        onDelete()
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Theme.destructiveActionColor(for: colorScheme))
                    .accessibilityLabel("Delete this sprint plan")
                    .accessibilityIdentifier("ExerciseEditor.Sprint.\(index).Delete")
                }
            }

            sprintDistanceSection
            Divider()
            repeatSection
            Divider()
            targetSection
        }
    }

    private var sprintDistanceSection: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.s) {
            DistanceInput(distance: $draft.distance, unit: $distanceUnit,
                          fieldID: "ExerciseEditor.Sprint.\(index).Distance",
                          unitID: "ExerciseEditor.Sprint.\(index).DistanceUnit", title: "Sprint distance")
            MetricGrid {
                ForEach(distancePresets, id: \.self) { preset in
                    let selected = draft.distance == preset && distanceUnit == .meters
                    Button {
                        guard !selected else { return }
                        draft.distance = preset
                        distanceUnit = .meters
                        MarbleHaptics.selection()
                    } label: {
                        MetricChoice(title: "\(Int(preset))m", selected: selected, expands: true)
                    }
                    .buttonStyle(MarblePressStyle())
                    .accessibilityLabel("\(Int(preset)) meters")
                    .accessibilityIdentifier("ExerciseEditor.Sprint.\(index).DistancePreset.\(Int(preset))")
                }
            }
        }
    }

    private var repeatSection: some View {
        Stepper(value: $draft.repetitionCount, in: 1...50) {
            VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                Text("Sprints")
                    .font(MarbleTypography.rowTitle)
                Text("\(draft.repetitionCount) reps")
                    .font(MarbleTypography.rowSubtitle)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
            }
        }
        .accessibilityIdentifier("ExerciseEditor.Sprint.\(index).RepeatCount")
    }

    private var targetSection: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.s) {
            Text("Target time")
                .font(MarbleTypography.rowTitle)

            Picker("Target style", selection: $draft.targetMode) {
                ForEach(SprintTargetMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("ExerciseEditor.Sprint.\(index).GoalMode")

            switch draft.targetMode {
            case .time:
                SprintSecondsInput(title: "Goal", seconds: $draft.targetSeconds, identifier: "ExerciseEditor.Sprint.\(index).GoalTime")
                Text("This means the goal time or faster. Tenths count — 14.8 beats 15.")
                    .font(MarbleTypography.caption)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
            case .range:
                SprintSecondsInput(title: "Fast end", seconds: $draft.targetLowerSeconds, identifier: "ExerciseEditor.Sprint.\(index).RangeFast")
                SprintSecondsInput(title: "Slow end", seconds: $draft.targetUpperSeconds, identifier: "ExerciseEditor.Sprint.\(index).RangeSlow")
            }
        }
    }
}
