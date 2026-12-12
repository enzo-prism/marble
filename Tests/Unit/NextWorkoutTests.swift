import SwiftData
import XCTest
@testable import marble

@MainActor
final class NextWorkoutTests: MarbleTestCase {
    func testLongFirstSetChangeUsesMinutesAndSeconds() {
        let workout = Exercise(name: "Workout", category: .run, metrics: .durationOnlyRequired, defaultRestSeconds: 0)
        let first = SetEntry(exercise: workout, performedAt: now, durationSeconds: 4_659, restAfterSeconds: 0)
        let previous = SetEntry(exercise: workout, performedAt: now.addingTimeInterval(-86_400), durationSeconds: 7_126, restAfterSeconds: 0)
        XCTAssertEqual(FirstSetComparison.change(current: first, previous: previous), "41m 7s shorter on your first set.")
    }

    func testUnratedImportAndExplicitEightSurviveBackup() throws {
        let context = makeInMemoryContext()
        let draft = ParsedWorkoutDraft(exercises: [
            ParsedExerciseDraft(name: "Bench Press", sets: [
                ParsedSetDraft(weight: 135, reps: 8),
                ParsedSetDraft(weight: 135, reps: 8, difficulty: 8)
            ])
        ])
        let saved = try WorkoutScanImporter.import(draft, externalID: "effort", source: .textEntry, in: context)
        let session = try XCTUnwrap(context.fetch(FetchDescriptor<WorkoutSession>()).first)
        XCTAssertEqual(saved.savedSessionID, session.id)
        XCTAssertNil(session.orderedEntries[0].recordedEffort)
        XCTAssertEqual(session.orderedEntries[1].recordedEffort, 8)
        XCTAssertEqual(SetEntry.averageEffort(in: session.entries), 8)
        XCTAssertNil(session.recordedDurationText)
        XCTAssertEqual(session.displayTitle, "Bench Press")
        let active = try WorkoutTrainingPlan.start(from: session, in: context)
        XCTAssertTrue(active.entries.isEmpty)
        XCTAssertThrowsError(try WorkoutTrainingPlan.start(from: session, in: context))
        let plan = try XCTUnwrap(context.fetch(FetchDescriptor<WorkoutTrainingPlan>()).first)
        plan.cursor = 1
        try context.save()
        let backup = try MarbleBackupService.makeDocument(in: context)
        let restored = makeInMemoryContext()
        _ = try MarbleBackupService.restore(data: backup.data, into: restored)
        let restoredEntries = try restored.fetch(FetchDescriptor<SetEntry>())
        XCTAssertEqual(restoredEntries.count, 2)
        XCTAssertEqual(restoredEntries.compactMap(\.recordedEffort), [8])
        XCTAssertEqual(try restored.fetch(FetchDescriptor<WorkoutTrainingPlan>()).first?.cursor, 1)
    }

    func testInterruptedPlanResumesOnDiskAndUndoNeverRemovesItsSource() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("resume.store")
        do {
            let store = try PersistenceController.makeRecoveringContainer(at: url)
            let context = store.mainContext
            let draft = ParsedWorkoutDraft(exercises: [
                ParsedExerciseDraft(name: "Bench Press", sets: (0..<3).map { _ in ParsedSetDraft(weight: 135, reps: 8) })
            ])
            _ = try WorkoutScanImporter.import(draft, externalID: "resume", source: .textEntry, in: context)
            let source = try XCTUnwrap(context.fetch(FetchDescriptor<WorkoutSession>()).first)
            let active = try WorkoutTrainingPlan.start(from: source, in: context)
            let previous = try XCTUnwrap(source.orderedEntries.first)
            let actual = try XCTUnwrap(WorkoutCommands.repeatSet(previous, into: active, in: context))
            actual.reps = 6
            XCTAssertEqual(FirstSetComparison.change(current: actual, previous: previous), "2 fewer reps on your first set.")
            actual.weightUnit = .kg
            XCTAssertNil(FirstSetComparison.change(current: actual, previous: previous))
            try context.save()
        }
        let reopened = try PersistenceController.makeRecoveringContainer(at: url)
        let context = reopened.mainContext
        let active = try XCTUnwrap(context.fetch(WorkoutSessionQueries.active).first)
        let plan = try XCTUnwrap(context.fetch(FetchDescriptor<WorkoutTrainingPlan>()).first)
        XCTAssertEqual(plan.cursor, 1)
        XCTAssertEqual(active.entries.map(\.reps), [6])
        try plan.undoLastAction(in: active, context: context)
        XCTAssertEqual(plan.cursor, 0)
        XCTAssertTrue(active.entries.isEmpty)
        plan.advance(confirmedID: nil)
        try context.save()
        try plan.undoLastAction(in: active, context: context)
        XCTAssertEqual(plan.cursor, 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SetEntry>()), 3)
    }

    func testReviewShowsChangingLoadsAndARepLadderInSourceOrder() {
        let ramp = ParsedExerciseDraft(name: "Squat", sets: [
            ParsedSetDraft(weight: 90, weightUnit: .kg, reps: 8),
            ParsedSetDraft(weight: 100, weightUnit: .kg, reps: 6),
            ParsedSetDraft(weight: 110, weightUnit: .kg, reps: 4)])
        XCTAssertEqual(ramp.reviewSummary, "Squat · 3 sets · 90 kg × 8, 100 kg × 6, 110 kg × 4")
        let ladder = ParsedExerciseDraft(name: "Pull-up", sets: [8, 6, 4, 2].map { ParsedSetDraft(reps: $0) })
        XCTAssertEqual(ladder.reviewSummary, "Pull-up · 4 sets · 8 reps, 6 reps, 4 reps · +1 more")
    }

    func testTrainFromNoteCreatesNoHistoryAndRestoresPendingTargets() async throws {
        let context = makeInMemoryContext()
        let model = WorkoutTextEntryViewModel(parser: HeuristicWorkoutScanParser())
        model.startNewWorkout(with: "Bench press 3x8 @ 135 lb", example: true)
        await model.preview(in: context)
        XCTAssertNil(model.startTraining(in: context))
        model.startNewWorkout(with: "Bench press 3x8 @ 135 lb")
        await model.preview(in: context)
        let session = try XCTUnwrap(model.startTraining(in: context))
        XCTAssertTrue(session.entries.isEmpty)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SetEntry>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<ImportedWorkout>()), 0)
        let restored = makeInMemoryContext()
        let backup = try MarbleBackupService.makeDocument(in: context)
        _ = try MarbleBackupService.restore(data: backup.data, into: restored)
        let active = try XCTUnwrap(restored.fetch(WorkoutSessionQueries.active).first)
        let plan = try XCTUnwrap(restored.fetch(FetchDescriptor<WorkoutTrainingPlan>()).first)
        XCTAssertEqual(plan.sourceSetIDs.count, 3)
        let target = try XCTUnwrap(TrainingTarget.find(id: plan.sourceSetIDs[0], in: restored))
        XCTAssertNil(target.previous)
        XCTAssertEqual(target.set.weight, 135)
        XCTAssertEqual(target.set.reps, 8)
        let actual = SetEntry(exercise: target.exercise, performedAt: AppEnvironment.now, weight: 135, reps: 8, restAfterSeconds: 90)
        try WorkoutTrainingPlan.reconcileRepeat(actual, session: active, context: restored)
        XCTAssertEqual(plan.cursor, 1)
        XCTAssertTrue(WorkoutCommands.commit(actual, session: active, in: restored))
        XCTAssertTrue(WorkoutCommands.finish(active, in: restored))
        XCTAssertEqual(try restored.fetchCount(FetchDescriptor<SetEntry>()), 1)
        XCTAssertEqual(try restored.fetchCount(FetchDescriptor<NoteTrainingTarget>()), 0)
        _ = try MarbleBackupService.restore(data: backup.data, into: restored)
        XCTAssertEqual(try restored.fetchCount(FetchDescriptor<WorkoutTrainingPlan>()), 0)
        XCTAssertEqual(try restored.fetchCount(FetchDescriptor<NoteTrainingTarget>()), 0)
    }

    func testExamplesAndUnacceptedCSVChangesCannotWrite() async throws {
        let context = makeInMemoryContext()
        let model = WorkoutTextEntryViewModel(parser: HeuristicWorkoutScanParser())
        model.startNewWorkout(with: "Bench press 3x8 @ 135 lb", example: true)
        await model.preview(in: context)
        model.commit(into: context)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SetEntry>()), 0)
        model.startNewWorkout(with: """
        title,start_time,exercise_title,set_index,set_type,weight_lbs,reps,rpe
        Lift,2026-06-01,Bench Press,0,warmup,45,5,
        Lift,2026-06-01,Bench Press,1,normal,135,8,8.5
        """)
        await model.preview(in: context)
        XCTAssertNotNil(model.importDisclosure)
        model.commit(into: context)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SetEntry>()), 0)
        model.acceptedImportChanges = true
        model.commit(into: context)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SetEntry>()), 1)
    }
}
