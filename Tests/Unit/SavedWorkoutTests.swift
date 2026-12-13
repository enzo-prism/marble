import SwiftData
import XCTest
@testable import marble

@MainActor
final class SavedWorkoutTests: MarbleTestCase {
    private let table = """
    Marble: Monday power
    Mid-thigh hang power clean | 1x5 | 45 lb | 60s | Warm-up
    Mid-thigh hang power clean | 5x1 | 155 lb | 3 min | Stay close
    Mid-thigh clean pull | 3x3 | 175–185 lbs | 180s | Reset
    Front squat | 3x3 | 145 lb | 3–4 min | Elbows up
    Romanian deadlift | 3x5 | 95 lbs initially | 120s | Soft knees
    """

    func testTableNeverBulkLogsAndPreservesEveryChange() async throws {
        let context = makeInMemoryContext()
        let model = WorkoutTextEntryViewModel(initialText: table)
        await model.preview(in: context)
        XCTAssertEqual(model.draft.totalSetCount, 15)
        XCTAssertEqual(model.draft.exercises.count, 4)
        let first = try XCTUnwrap(model.draft.exercises.first)
        XCTAssertEqual(first.sets.map(\.restSeconds), [60, 180, 180, 180, 180, 180])
        XCTAssertEqual(WorkoutOutline.runs(first.sets).map(\.label), ["1", "2–6"])
        XCTAssertEqual(model.draft.exercises[1].sets.first?.notes, "Range 175–185 lbs · Reset")
        XCTAssertEqual(model.draft.exercises[2].sets.first?.notes, "Rest 3–4 min · Elbows up")
        model.commit(into: context)
        let id = try XCTUnwrap(model.saveForLater(in: context))
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Exercise>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<WorkoutSession>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SetEntry>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<ImportedWorkout>()), 0)
        let duplicate = try SavedWorkout.save(WorkoutTable.parse(table), in: context)
        XCTAssertEqual(duplicate.id, id)
        let active = try duplicate.start(in: context)
        XCTAssertThrowsError(try duplicate.start(in: context))
        XCTAssertTrue(active.entries.isEmpty)
        let backup = try MarbleBackupService.makeDocument(in: context)
        let restored = makeInMemoryContext()
        XCTAssertEqual(try MarbleBackupService.restore(data: backup.data, into: restored).savedWorkouts, 1)
        XCTAssertEqual(try MarbleBackupService.restore(data: backup.data, into: restored).savedWorkouts, 0)
        let item = try XCTUnwrap(restored.fetch(FetchDescriptor<SavedWorkout>()).first)
        let session = try XCTUnwrap(restored.fetch(WorkoutSessionQueries.active).first)
        let plan = try XCTUnwrap(restored.fetch(FetchDescriptor<WorkoutTrainingPlan>()).first)
        let firstID = try XCTUnwrap(plan.sourceSetIDs.first)
        let target = try XCTUnwrap(TrainingTarget.find(id: firstID, in: restored))
        XCTAssertEqual(target.set.notes, "Warm-up")
        let entry = SetEntry(exercise: target.exercise, performedAt: now, weight: 40, reps: 4, difficulty: 7, restAfterSeconds: 60)
        plan.advance(confirmedID: entry.id)
        XCTAssertTrue(WorkoutCommands.commit(entry, session: session, in: restored))
        XCTAssertEqual(session.entries.map(\.weight), [40])
        XCTAssertEqual(session.entries.map(\.recordedEffort), [7])
        XCTAssertTrue(WorkoutCommands.finish(session, in: restored))
        let again = try item.start(in: restored)
        XCTAssertTrue(again.entries.isEmpty)
        XCTAssertEqual(try restored.fetchCount(FetchDescriptor<Exercise>()), 4)
        XCTAssertEqual(try item.read().exercises.first?.sets.first?.weight, 45)
        restored.delete(item)
        try restored.save()
        XCTAssertEqual(try restored.fetchCount(FetchDescriptor<NoteTrainingTarget>()), 15)
        XCTAssertEqual(try restored.fetchCount(FetchDescriptor<SetEntry>()), 1)
    }

    func testPlanPastedIntoAnotherDraftStaysOutOfHistory() async throws {
        let context = makeInMemoryContext()
        let note = String(repeating: "Bench press 3x8 @ 135 lb\n", count: 7)
        let model = WorkoutTextEntryViewModel(initialText: note)
        model.ingestPastedText(table)
        XCTAssertEqual(model.text, note)
        XCTAssertNotNil(model.errorMessage)
        model.text = note + table
        await model.preview(in: context)
        XCTAssertTrue(model.isWorkoutTable)
        XCTAssertNil(model.saveForLater(in: context))
        model.commit(into: context)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SetEntry>()), 0)
    }

    func testRecoveredReviewReusesLibraryAndKeepsTargetsSeparate() async throws {
        let context = makeInMemoryContext()
        let exercise = Exercise(name: "Front Squat", category: .legs, metrics: .weightAndRepsRequired, defaultRestSeconds: 90)
        context.insert(exercise)
        try context.save()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = WorkoutEntryDraftStore(url: url)
        defer { try? store.clear() }
        do {
            let editor = WorkoutTextEntryViewModel(draftStore: store)
            editor.ingestSources([table])
            await editor.preview(in: context)
            editor.draft.title = "Strength"
            XCTAssertTrue(editor.saveDraftNow())
        }
        let editor = WorkoutTextEntryViewModel(draftStore: store)
        editor.resumeDraft(in: context)
        XCTAssertEqual(editor.draft.title, "Strength")
        XCTAssertTrue(editor.canTrainFromNote)
        let id = try XCTUnwrap(editor.saveForLater(in: context))
        XCTAssertNil(try store.load())
        let item = try XCTUnwrap(context.fetch(FetchDescriptor<SavedWorkout>()).first)
        _ = try item.start(in: context)
        let resolved = try item.read()
        XCTAssertEqual(resolved.exercises[2].libraryExerciseID, exercise.id)
        XCTAssertEqual(exercise.defaultRestSeconds, 90)
        XCTAssertEqual(resolved.exercises[2].sets.first?.restSeconds, 180)
        var duplicate = try WorkoutTable.parse(table)
        duplicate.title = "Strength"
        XCTAssertEqual(try SavedWorkout.save(duplicate, in: context).id, id)
        duplicate.exercises[2].sets[0].weight = 150
        XCTAssertNotEqual(try SavedWorkout.save(duplicate, in: context).id, id)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<WorkoutSession>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SetEntry>()), 0)
    }

    func testMarkdownAndTSV() throws {
        let markdown = """
        ## Strength
        | Exercise | Sets × reps | Starting weight | Rest between sets |
        |---|---|---|---|
        | Front squat | 3 × 3 | **62.5 kg** | 90 sec |
        | Chin-up | 3 × 8 | BW | 2 min |
        """
        XCTAssertTrue(WorkoutTable.recognizes(markdown))
        let plan = try WorkoutTable.parse(markdown)
        XCTAssertEqual(plan.title, "Strength")
        XCTAssertEqual(plan.totalSetCount, 6)
        XCTAssertEqual(plan.exercises.first?.sets.first?.weightUnit, .kg)
        XCTAssertNil(plan.exercises.last?.sets.first?.weight)
        let tsv = "Exercise\tSets x reps\tLoad\tRest\nRow\t3x8\t100 lbs\t60 seconds"
        XCTAssertTrue(WorkoutTable.recognizes(tsv))
        XCTAssertEqual(try WorkoutTable.parse(tsv).totalSetCount, 3)
    }

    func testFailsClosedOnAmbiguousOrExcessiveRows() async throws {
        let context = makeInMemoryContext()
        for invalid in ["3x3 | 80% | 60s", "4x5 | 95 | 2 min", "3x0 | 50 lb | 2m",
                        "99999999999x2 | 50 lb | 0s", "3x1 | 90-60 kg | 0s", "3x2 | 100 lb | 200000m"] {
            let model = WorkoutTextEntryViewModel(initialText: table + "\nPull | " + invalid)
            await model.preview(in: context)
            XCTAssertTrue(model.errorMessage?.contains("Line 7") == true)
            XCTAssertNil(model.saveForLater(in: context))
        }
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SavedWorkout>()), 0)
    }

    func testOrdinaryNoteCanBeSavedAndReused() async throws {
        let context = makeInMemoryContext()
        let model = WorkoutTextEntryViewModel(parser: HeuristicWorkoutScanParser(), initialText: "Bench press 3x8 @ 135 lb")
        await model.preview(in: context)
        XCTAssertFalse(model.isWorkoutTable)
        XCTAssertNotNil(model.saveForLater(in: context))
        XCTAssertEqual(try context.fetch(FetchDescriptor<SavedWorkout>()).first?.setCount, 3)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SetEntry>()), 0)
    }

    func testOpenPopulatedV8AndPersistSavedPlanOnDisk() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("Upgrade.store")
        do {
            let schema = Schema(versionedSchema: MarbleSchemaV8.self)
            let old = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
            let session = try WorkoutTrainingPlan.start(from: WorkoutTable.parse(table), in: old.mainContext)
            XCTAssertEqual(session.title, "Monday power")
        }
        do {
            let store = try PersistenceController.makeRecoveringContainer(at: url)
            let context = ModelContext(store)
            XCTAssertEqual(try context.fetchCount(FetchDescriptor<NoteTrainingTarget>()), 15)
            _ = try SavedWorkout.save(WorkoutTable.parse(table), in: context)
        }
        let store = try PersistenceController.makeRecoveringContainer(at: url)
        let reopened = ModelContext(store)
        XCTAssertEqual(try reopened.fetch(FetchDescriptor<SavedWorkout>()).first?.setCount, 15)
        XCTAssertEqual(try reopened.fetchCount(FetchDescriptor<WorkoutSession>()), 1)
    }
}
