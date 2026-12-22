import SwiftData
import XCTest
@testable import marble

@MainActor
final class WeeklyPlanProgressTests: MarbleTestCase {
    private func exercise(_ name: String, in context: ModelContext) -> Exercise {
        let exercise = Exercise(name: name, category: .chest, metrics: .weightAndRepsRequired, defaultRestSeconds: 60)
        context.insert(exercise)
        return exercise
    }

    func testRowsFillInOrderAndNeverCountPastTheirTarget() {
        let bench = UUID(), row = UUID()
        let first = UUID(), second = UUID(), third = UUID()
        let planned = [(id: first, exerciseID: bench, sets: 3), (id: second, exerciseID: row, sets: 2), (id: third, exerciseID: bench, sets: 1)]
        let partial = WeeklyPlanProgress.rows(planned: planned, loggedExerciseIDs: [bench, bench])
        XCTAssertEqual(partial[first]?.text, "2 of 3 done")
        XCTAssertEqual(partial[second]?.done, 0)
        XCTAssertEqual(partial[third]?.done, 0)
        let extra = WeeklyPlanProgress.rows(planned: planned, loggedExerciseIDs: Array(repeating: bench, count: 9))
        XCTAssertEqual(extra[first], WeeklyPlanProgress(done: 3, total: 3))
        XCTAssertEqual(extra[third]?.isComplete, true)
        XCTAssertEqual(extra[second]?.done, 0)
    }

    func testSetGroupsKeepFirstAppearanceAndSummarizeEachLoad() {
        let context = makeInMemoryContext()
        let bench = exercise("Bench", in: context), row = exercise("Row", in: context)
        let values: [(Exercise, Double, Int)] = [(bench, 185, 8), (row, 95, 10), (bench, 185, 8), (bench, 195, 5)]
        let entries = values.enumerated().map { index, value in
            let entry = SetEntry(exercise: value.0, performedAt: now.addingTimeInterval(Double(index)), weight: value.1,
                                 reps: value.2, restAfterSeconds: 60)
            context.insert(entry)
            return entry
        }
        let groups = ExerciseSetGroup.groups(for: entries)
        XCTAssertEqual(groups.map(\.exercise.name), ["Bench", "Row"])
        XCTAssertEqual(groups[0].summary(), "185 lb × 8, 8 · 195 lb × 5")
    }

    func testUndoRemovesOnlyTheNewSet() throws {
        let context = makeInMemoryContext()
        let bench = exercise("Bench", in: context)
        let session = try XCTUnwrap(WorkoutCommands.start(in: context, title: "Push"))
        let entry = SetEntry(exercise: bench, performedAt: now, weight: 185, reps: 8, restAfterSeconds: 60)
        XCTAssertTrue(WorkoutCommands.commit(entry, session: session, in: context))
        let copy = try XCTUnwrap(WorkoutCommands.repeatSet(entry, into: session, in: context))
        XCTAssertEqual(session.entries.count, 2)
        XCTAssertTrue(SetLogging.undo(copy.id, in: session, context: context))
        XCTAssertEqual(session.entries.map(\.id), [entry.id])
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SetEntry>()), 1)
        RestActivityController.shared.cancelRest()
    }

    func testTargetsSurviveBackupAndRestore() throws {
        let source = makeInMemoryContext()
        let bench = exercise("Bench", in: source)
        let planned = PlannedSet(order: 0, exercise: bench)
        let day = SplitDay(weekday: .monday, title: "Push", order: 0, plannedSets: [planned])
        source.insert(SplitPlan(name: "Plan", days: [day]))
        source.insert(PlannedSetTarget(plannedSetID: planned.id, sets: 3, reps: 8, weight: 185))
        try source.save()
        let data = try MarbleBackupService.makeDocument(in: source, now: now).data
        let restored = makeInMemoryContext()
        _ = try MarbleBackupService.restore(data: data, into: restored)
        let target = try XCTUnwrap(restored.fetch(FetchDescriptor<PlannedSetTarget>()).first)
        XCTAssertEqual(target.plannedSetID, planned.id)
        XCTAssertEqual(target.summary(for: bench), "3 × 8 at 185 lb")
    }

    func testUpgradeFromV10KeepsPlansAndAcceptsTargets() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("upgrade.store")
        let id = UUID()
        do {
            let schema = Schema(versionedSchema: MarbleSchemaV10.self)
            let store = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
            let bench = exercise("Bench", in: store.mainContext)
            store.mainContext.insert(PlannedSet(id: id, exercise: bench))
            try store.mainContext.save()
        }
        // The context does not keep its container alive.
        let container = try PersistenceController.makeRecoveringContainer(at: url)
        let context = container.mainContext
        XCTAssertEqual(try context.fetch(FetchDescriptor<PlannedSet>()).map(\.id), [id])
        context.insert(PlannedSetTarget(plannedSetID: id, sets: 2))
        try context.save()
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<PlannedSetTarget>()), 1)
    }

    func testFinishComparisonIsPlainAboutDirection() {
        func text(_ current: Double, _ previous: Double) -> String {
            WorkoutSummary.comparison(currentKilograms: current, currentSets: 3, previousKilograms: previous,
                                      previousSets: 3, previousDate: now, unit: .kg)
        }
        XCTAssertTrue(text(600, 500).hasPrefix("100 kg more than "))
        XCTAssertTrue(text(500, 600).hasPrefix("100 kg less than "))
        XCTAssertTrue(text(500, 500).hasPrefix("Same volume as "))
    }

    func testFinishSummaryListsAFastestSprint() throws {
        let context = makeInMemoryContext()
        let sprint = Exercise(name: "Sprint", category: .power, metrics: .distanceAndDurationRequired, defaultRestSeconds: 120)
        context.insert(sprint)
        func rep(_ offset: TimeInterval, tenths: Int) -> SetEntry {
            let entry = SetEntry(exercise: sprint, performedAt: now.addingTimeInterval(offset), distance: 60,
                                 durationSeconds: SprintTiming.wholeSeconds(fromTenths: tenths), restAfterSeconds: 120)
            context.insert(entry)
            context.insert(SprintRepDetail(setEntryID: entry.id, durationTenths: tenths, targetLowerTenths: 70, targetUpperTenths: 90))
            return entry
        }
        _ = rep(-86_400, tenths: 84)
        let fastest = rep(0, tenths: 81)
        let session = WorkoutSession(title: "Speed", startedAt: now, entries: [fastest])
        context.insert(session)
        try context.save()

        let records = WorkoutSummary.make(for: session, in: context).records
        XCTAssertEqual(records.map(\.id), [fastest.id])
        XCTAssertTrue(records.first?.text.contains("8.1") == true, "The record shows the exact time")
        XCTAssertTrue(records.first?.text.hasSuffix("Fastest") == true)
    }
}
