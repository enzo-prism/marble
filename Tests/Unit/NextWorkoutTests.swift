import SwiftData
import XCTest
@testable import marble

@MainActor
final class NextWorkoutTests: MarbleTestCase {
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
