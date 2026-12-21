import SwiftUI
import SwiftData

struct PlannedSetRowView: View {
    let plannedSet: PlannedSet

    @Environment(\.colorScheme) private var colorScheme
    @Query(sort: \SprintPrescription.createdAt) private var sprintPrescriptions: [SprintPrescription]
    @Query(sort: \SprintVariant.createdAt) private var sprintVariants: [SprintVariant]
    @Query private var targets: [PlannedSetTarget]

    init(plannedSet: PlannedSet) {
        self.plannedSet = plannedSet
        let id = plannedSet.id
        _targets = Query(filter: #Predicate<PlannedSetTarget> { $0.plannedSetID == id })
    }

    var body: some View {
        HStack(alignment: .top, spacing: MarbleLayout.rowSpacing) {
            ExerciseIconView(exercise: plannedSet.exercise, fontSize: 18, frameSize: MarbleLayout.rowIconSize)

            VStack(alignment: .leading, spacing: MarbleLayout.rowInnerSpacing) {
                Text(plannedSet.exercise.name)
                    .font(MarbleTypography.rowTitle)
                    .foregroundStyle(Theme.primaryTextColor(for: colorScheme))

                Text(subtitle)
                    .font(MarbleTypography.rowSubtitle)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
            }

            Spacer()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(plannedSet.exercise.name), \(subtitle)")
    }

    private var subtitle: String {
        // The primary variant carries the tenths-precision target; the mirror
        // prescription is the rounded fallback for mid-adoption stores.
        if let primary = SprintVariant.primary(for: plannedSet.exercise.id, in: sprintVariants) {
            return SprintVariantValue(primary).summary(restSeconds: plannedSet.exercise.defaultRestSeconds)
        }
        if let prescription = sprintPrescriptions.first(where: { $0.exerciseID == plannedSet.exercise.id }) {
            return prescription.summary(
                distanceUnit: plannedSet.exercise.preferredDistanceUnit,
                restSeconds: plannedSet.exercise.defaultRestSeconds
            )
        }
        if let target = targets.first { return target.summary(for: plannedSet.exercise) }
        let trimmed = plannedSet.notes?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "Planned set" : trimmed
    }
}
