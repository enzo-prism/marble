import SwiftData
import SwiftUI

/// Sets, reps and weight for one weekly plan row.
struct PlannedSetTargetEditor: View {
    let plannedSet: PlannedSet

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var sets = 3
    @State private var reps: Int?
    @State private var weight: Double?
    @State private var unit: WeightUnit = .lb
    @State private var existing: PlannedSetTarget?
    @State private var loaded = false
    @State private var failure: String?

    private var exercise: Exercise { plannedSet.exercise }
    private var metrics: ExerciseMetricsProfile { exercise.metrics }
    private var storedWeight: Double? { metrics.usesWeight ? exercise.storedWeight(from: weight) : nil }
    private var isValid: Bool {
        PlannedSetTarget.isValid(sets: sets, reps: metrics.usesReps ? reps : nil, weight: storedWeight)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Stepper(value: $sets, in: PlannedSetTarget.setRange) {
                        Text(sets == 1 ? "1 set" : "\(sets) sets").monospacedDigit()
                    }
                    .accessibilityIdentifier("PlannedTarget.Sets")
                    if metrics.usesReps {
                        LabeledContent("Reps") {
                            TextField("Optional", value: $reps, format: .number)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .frame(minHeight: MarbleLayout.minimumTouchTarget)
                                .accessibilityLabel("Reps")
                                .accessibilityIdentifier("PlannedTarget.Reps")
                        }
                    }
                    if metrics.usesWeight {
                        LabeledContent(exercise.weightInputTitle) {
                            HStack(spacing: MarbleSpacing.xs) {
                                TextField("Optional", value: $weight, format: .number)
                                    .keyboardType(.decimalPad)
                                    .multilineTextAlignment(.trailing)
                                    .frame(minHeight: MarbleLayout.minimumTouchTarget)
                                    .accessibilityLabel(exercise.weightInputTitle)
                                    .accessibilityIdentifier("PlannedTarget.Weight")
                                Picker("Unit", selection: $unit) {
                                    ForEach(WeightUnit.allCases, id: \.self) { Text($0.symbol).tag($0) }
                                }
                                .labelsHidden()
                                .accessibilityLabel("Weight unit")
                                .accessibilityIdentifier("PlannedTarget.Unit")
                            }
                        }
                    }
                } footer: {
                    Text(failure ?? "Leave reps or weight empty to use your last set.")
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                }
                if existing != nil {
                    Button("Remove target", role: .destructive, action: remove)
                        .accessibilityIdentifier("PlannedTarget.Remove")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.backgroundColor(for: colorScheme))
            .navigationTitle(exercise.name)
            .navigationBarTitleDisplayMode(.inline)
            .marbleKeyboardToolbar(doneIdentifier: "PlannedTarget.Keyboard.Done")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.accessibilityIdentifier("PlannedTarget.Cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(!isValid)
                        .accessibilityIdentifier("PlannedTarget.Save")
                }
            }
        }
        .font(MarbleTypography.body)
        .tint(Theme.primaryTextColor(for: colorScheme))
        .onAppear(perform: load)
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        let id = plannedSet.id
        existing = try? modelContext.fetch(FetchDescriptor<PlannedSetTarget>(
            predicate: #Predicate { $0.plannedSetID == id })).first
        if let existing {
            sets = existing.sets
            reps = existing.reps
            weight = exercise.displayedWeightInput(from: existing.weight)
            unit = existing.weightUnit
        } else {
            let last = SetEntryQueries.mostRecentEntry(for: exercise.id, in: modelContext)
            reps = last?.reps
            weight = exercise.displayedWeightInput(from: last?.weight)
            unit = WorkoutCommands.initialWeightUnit(preference: WorkoutCommands.preferredWeightUnit,
                                                     lastEntryUnit: last?.weightUnit)
        }
    }

    private func save() {
        let now = AppEnvironment.now
        let target = existing ?? PlannedSetTarget(plannedSetID: plannedSet.id, sets: sets)
        if existing == nil { modelContext.insert(target) }
        target.sets = sets
        target.reps = metrics.usesReps ? reps : nil
        target.weight = storedWeight
        target.weightUnit = unit
        target.updatedAt = now
        commit(at: now)
    }

    private func remove() {
        if let existing { modelContext.delete(existing) }
        commit(at: AppEnvironment.now)
    }

    private func commit(at now: Date) {
        plannedSet.day?.updatedAt = now
        plannedSet.day?.plan?.updatedAt = now
        if modelContext.saveOrRollback() { dismiss() } else { failure = "Couldn't save this target. Try again." }
    }
}
