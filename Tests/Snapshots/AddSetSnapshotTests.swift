import SwiftData
import XCTest
@testable import marble

@MainActor
final class AddSetSnapshotTests: SnapshotTestCase {
    func testAddSetWeightAndReps() {
        let container = SnapshotFixtures.makeContainer()
        let context = ModelContext(container)
        SnapshotFixtures.seedBase(in: context)

        let bench = SnapshotFixtures.exercise(named: "Bench Press", in: context)
        let view = AddSetView(initialPerformedAt: SnapshotFixtures.now, initialExercise: bench)
            .modelContainer(container)
            .environment(QuickLogCoordinator())
        assertSnapshot(view, named: "AddSet_WeightReps")
    }

    func testAddSetWeightAndRepsWithHistory() {
        let container = SnapshotFixtures.makeContainer()
        let context = ModelContext(container)
        SnapshotFixtures.seedBase(in: context)

        SnapshotFixtures.addSet(in: context, exerciseName: "Bench Press", performedAt: SnapshotFixtures.now, weight: 185, reps: 5, difficulty: 8, restAfterSeconds: 90)
        let bench = SnapshotFixtures.exercise(named: "Bench Press", in: context)

        let view = AddSetView(initialPerformedAt: SnapshotFixtures.now, initialExercise: bench)
            .modelContainer(container)
            .environment(QuickLogCoordinator())
        assertSnapshot(view, named: "AddSet_WeightReps_History")
    }

    func testAddSetRepsOnlyAddedLoadOff() {
        let container = SnapshotFixtures.makeContainer()
        let context = ModelContext(container)
        SnapshotFixtures.seedBase(in: context)

        let pushUps = SnapshotFixtures.exercise(named: "Push Ups", in: context)
        let view = AddSetView(initialPerformedAt: SnapshotFixtures.now, initialExercise: pushUps)
            .modelContainer(container)
            .environment(QuickLogCoordinator())
        assertSnapshot(view, named: "AddSet_RepsOnly_AddedLoadOff")
    }

    func testAddSetRepsOnlyAddedLoadOn() {
        let container = SnapshotFixtures.makeContainer()
        let context = ModelContext(container)
        SnapshotFixtures.seedBase(in: context)

        SnapshotFixtures.addSet(in: context, exerciseName: "Push Ups", performedAt: SnapshotFixtures.now, weight: 35, reps: 12, difficulty: 7, restAfterSeconds: 60)
        let pushUps = SnapshotFixtures.exercise(named: "Push Ups", in: context)

        let view = AddSetView(initialPerformedAt: SnapshotFixtures.now, initialExercise: pushUps)
            .modelContainer(container)
            .environment(QuickLogCoordinator())
        assertSnapshot(view, named: "AddSet_RepsOnly_AddedLoadOn")
    }

    func testAddSetDistanceAndLongDuration() throws {
        let container = SnapshotFixtures.makeContainer()
        let context = ModelContext(container)
        let exercise = Exercise(name: "Workout", category: .run, metrics: .distanceAndDurationRequired,
                                defaultRestSeconds: 0)
        context.insert(exercise)
        context.insert(SetEntry(exercise: exercise, performedAt: SnapshotFixtures.now.addingTimeInterval(-86_400),
                                distance: 100, durationSeconds: 4817, restAfterSeconds: 0))
        try context.save()
        let view = AddSetView(initialPerformedAt: SnapshotFixtures.now, initialExercise: exercise)
            .modelContainer(container)
            .environment(QuickLogCoordinator())
        assertSnapshot(view, named: "AddSet_DistanceAndLongDuration")
    }

    func testAddSetDurationOnly() {
        let container = SnapshotFixtures.makeContainer()
        let context = ModelContext(container)
        SnapshotFixtures.seedBase(in: context)

        let plank = SnapshotFixtures.exercise(named: "Plank", in: context)
        let view = AddSetView(initialPerformedAt: SnapshotFixtures.now, initialExercise: plank)
            .modelContainer(container)
            .environment(QuickLogCoordinator())
        assertSnapshot(view, named: "AddSet_DurationOnly")
    }
}
