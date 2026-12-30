import AppIntents
import SwiftData
import XCTest
@testable import marble

@MainActor
final class TrainingReaderTests: MarbleTestCase {
    private lazy var store: ModelContainer = {
        let container = makeInMemoryContainer()
        AppIntentsSupport.register(container: container)
        return container
    }()
    private lazy var reader = TrainingReader(context: store.mainContext, now: now, calendar: Self.stableCalendar)
    private lazy var lift: Exercise = {
        let exercise = Exercise(name: "Bench Press", category: .chest, metrics: .weightAndRepsRequired, defaultRestSeconds: 90, isFavorite: true)
        reader.context.insert(exercise)
        return exercise
    }()

    override func tearDown() {
        MainActor.assumeIsolated { AppIntentsSupport.container = nil }
        super.tearDown()
    }

    @discardableResult
    private func add(_ weight: Double?, _ reps: Int?, ago: Int = 0, unit: WeightUnit = .lb, exercise: Exercise? = nil) -> SetEntry {
        let row = SetEntry(exercise: exercise ?? lift, performedAt: now.addingTimeInterval(Double(-ago) * 86400),
                           weight: weight, weightUnit: unit, reps: reps, restAfterSeconds: 90, notes: "Private note")
        reader.context.insert(row)
        return row
    }

    func testFictionalRecordMatrixAndEstimates() throws {
        add(245, 2)
        let five = add(225, 5)
        add(230, 6)
        add(205, 8)
        add(195, 12)
        add(100, 20)
        try reader.context.save()
        XCTAssertEqual(try reader.record(lift.id, range: 5...5).setID, five.id.uuidString)
        XCTAssertEqual(try reader.record(lift.id, range: 5...Int.max).weight, 230)
        XCTAssertEqual(try reader.record(lift.id, range: 8...12).reps, 8)
        XCTAssertEqual(try reader.record(lift.id, range: 20...20).weight, 100)
        XCTAssertNil(try reader.record(lift.id, range: 1...1).weight)
        XCTAssertTrue(try reader.record(lift.id, range: 8...12, each: true).detail.contains("10 reps — no set"))
        XCTAssertEqual(try reader.statistic(lift.id, kind: .heaviest).weight, 245)
        XCTAssertEqual(try reader.statistic(lift.id, kind: .repsAtLoad, weight: 225, unit: .lb).reps, 5)
        XCTAssertEqual(try reader.statistic(lift.id, kind: .estimatedMax).reps, 6)
        XCTAssertFalse(reader.context.hasChanges)
    }

    func testRecordTieOrderAndDateScope() throws {
        let december = add(120, 5, ago: 18, unit: .kg)
        let first = add(225, 5, ago: 3)
        let recent = add(225, 5, ago: 2)
        let more = add(225, 6, ago: 4)
        try reader.context.save()
        for history in [[first, recent], [recent, first]] {
            XCTAssertEqual(LifterCoaching.repRecords(history: history, exercise: lift).first?.entryID, recent.id)
        }
        XCTAssertEqual(try reader.record(lift.id, range: 5...5, period: .month).setID, recent.id.uuidString)
        XCTAssertEqual(try reader.record(lift.id, range: 5...5, period: .month, first: true).setID, first.id.uuidString)
        XCTAssertEqual(try reader.record(lift.id, range: 5...6, period: .month).setID, more.id.uuidString)
        XCTAssertEqual(try reader.record(lift.id, range: 5...5, period: .lastMonth).setID, december.id.uuidString)
        XCTAssertEqual(try reader.record(lift.id, range: 5...5).weight, 120)
    }

    func testPairedLoadsAndAliases() async throws {
        lift.name = "Dumbbell Press"
        lift.setResistanceTrackingStyle(.singleDumbbellPair)
        add(130, 9)
        add(100, 8, ago: 1)
        try reader.context.save()
        let matches = try await ExerciseQuery().entities(matching: "db press")
        XCTAssertEqual(matches.first?.id, lift.id)
        let result = try reader.record(lift.id, range: 8...12)
        XCTAssertEqual(result.weight, 65)
        XCTAssertTrue(result.spoken.contains("65 pounds each"))
        XCTAssertEqual(try reader.statistic(lift.id, kind: .repsAtLoad, weight: 65, unit: .lb).reps, 9)
        XCTAssertTrue(try reader.statistic(lift.id, kind: .usual).metric.contains("each"))
    }

    func testIntentRequeriesAfterEditDeletionAndRename() async throws {
        let five = add(225, 5)
        try reader.context.save()
        let query = CheckRepRecordIntent()
        query.exercise = ExerciseEntity(lift)
        query.choice = .five
        five.weight = 200
        lift.name = "Flat Bench"
        try reader.context.save()
        let response = try await query.perform()
        XCTAssertEqual(response.value?.weight, 200)
        XCTAssertEqual(response.value?.exercise, "Flat Bench")
        XCTAssertFalse(response.value?.spoken.contains("Private note") ?? true)
        XCTAssertFalse(reader.context.hasChanges)
        reader.context.delete(five)
        try reader.context.save()
        let empty = try await query.perform()
        XCTAssertNil(empty.value?.setID)
        reader.context.delete(lift)
        try reader.context.save()
        do { _ = try await query.perform(); XCTFail("Stale exercise must fail") }
        catch { XCTAssertTrue(error is WorkoutIntentFailure) }
    }

    func testFavoriteCombinesLiftAndRepsWithoutSavingAValue() async throws {
        add(185, 5)
        try reader.context.save()
        let presets = try await RecordPresetQuery().suggestedEntities()
        let item = try XCTUnwrap(presets.first { $0.name == "Five rep Bench Press" })
        XCTAssertFalse(item.name.contains("185"))
        let query = CheckRepRecordIntent()
        query.preset = item
        add(195, 5)
        try reader.context.save()
        let answer = try await query.perform()
        XCTAssertEqual(answer.value?.weight, 195)
        XCTAssertEqual(answer.value?.reps, 5)
    }

    func testLastWorkoutExcludesActiveAndGroupsOnlySelectedSession() throws {
        let older = add(180, 5, ago: 2)
        let previous = [add(190, 5, ago: 1), add(195, 5, ago: 1)]
        let latest = add(200, 5)
        reader.context.insert(WorkoutSession(title: "Yesterday", startedAt: previous[0].performedAt,
                                               endedAt: now, entries: previous))
        let active = WorkoutSession(title: "Now", startedAt: now, entries: [latest])
        reader.context.insert(active)
        reader.context.insert(WorkoutTrainingPlan(sessionID: active.id, sourceSetIDs: [older.id]))
        try reader.context.save()
        let answer = try reader.lastTime(lift.id)
        XCTAssertEqual(answer.weight, 195)
        XCTAssertEqual(answer.sets, 2)
        XCTAssertTrue(answer.spoken.contains("200 pounds"))
        XCTAssertTrue(try reader.nextSet().detail.contains("180 pounds"))
        XCTAssertEqual(try GuidedWorkout.plan(for: active.id, in: reader.context)?.cursor, 0)
        XCTAssertEqual(active.entries.count, 1)
        XCTAssertFalse(reader.context.hasChanges)
    }

    func testStandaloneLogsAndDayCounting() throws {
        add(185, 5)
        add(185, 5)
        try reader.context.save()
        XCTAssertEqual(try reader.weeklyGoal().days, 1)
        XCTAssertEqual(try reader.monthly(previous: false).days, 1)
        XCTAssertEqual(try reader.category(.chest).sets, 2)
        XCTAssertEqual(try reader.category(.back).sets, nil)
        XCTAssertTrue(try reader.lastTime(lift.id).title.contains("Last logged day"))
        XCTAssertNil(try reader.comparison(nil, period: .fourWeeks).change)
        XCTAssertTrue(try reader.trend(lift.id).metric.contains("baseline"))
    }

    func testMonthAtBoundaryDoesNotSubstituteLastMonth() throws {
        reader.now = now.addingTimeInterval(-13 * 86400)
        add(185, 5, ago: 17)
        try reader.context.save()
        XCTAssertNil(try reader.monthly(previous: false).sets)
        XCTAssertEqual(try reader.monthly(previous: true).sets, 1)
        add(195, 5, ago: 13)
        try reader.context.save()
        XCTAssertTrue(try reader.monthly(previous: false).title.contains("January"))
    }

    func testSprintConvertsDistanceExcludesCasualRunsAndKeepsTenths() throws {
        lift.metrics = .distanceAndDurationRequired
        for (distance, tenths) in [(0.06, 74), (0.05, 65), (0.06, 0)] {
            let entry = add(nil, nil)
            entry.distance = distance
            entry.distanceUnit = .kilometers
            entry.durationSeconds = 6
            if tenths > 0 {
                reader.context.insert(SprintRepDetail(setEntryID: entry.id, durationTenths: tenths, targetLowerTenths: 68, targetUpperTenths: 80))
            }
        }
        try reader.context.save()
        XCTAssertEqual(try reader.sprint(lift.id, distance: 60, unit: .meters).seconds, 7.4)
        XCTAssertNil(try reader.sprint(lift.id, distance: 100, unit: .meters).seconds)
    }

    func testFeedUsesLoadSpecificRepBadges() throws {
        let rows = [add(135, 12, ago: 4), add(155, 10, ago: 3), add(185, 5, ago: 2), add(185, 6, ago: 1), add(95, 20)]
        let events = LifterCoaching.prEvents(history: rows, rangeStart: nil, selectedExerciseID: nil, calendar: Self.stableCalendar)
        XCTAssertEqual(events.map(\.entryID), [rows[3].id])
        XCTAssertEqual(events.first?.badge, .reps)
    }

    func testAllReadActionsShareTheJournalWithoutEditingIt() async throws {
        for ago in 0..<4 { add(Double(220 - 10 * ago), 5, ago: ago) }
        add(100, 5, ago: 29)
        try reader.context.save()
        let entity = ExerciseEntity(lift)
        let previous = LastExerciseIntent()
        previous.exercise = entity
        let trend = StrengthTrendIntent()
        trend.exercise = entity
        let category = LastCategoryIntent()
        category.category = .chest
        let compare = TrainingComparisonIntent()
        compare.exercise = entity
        compare.period = .fourWeeks
        let best = ExerciseBestIntent()
        best.exercise = entity
        best.statistic = .estimatedMax
        let sprint = SprintRecordIntent()
        sprint.exercise = entity
        sprint.distance = 60
        sprint.unit = .meters
        let last = try await previous.perform()
        let strength = try await trend.perform()
        let recent = try await category.perform()
        let volume = try await compare.perform()
        let estimate = try await best.perform()
        let time = try await sprint.perform()
        let month = try await MonthlyTrainingIntent().perform()
        let goal = try await WeeklyProgressIntent().perform()
        let next = try await NextSetIntent().perform()
        XCTAssertEqual(last.value?.weight, 220)
        // The older comparison baseline still qualifies for the last eight lifting days.
        XCTAssertEqual(strength.value?.days, 5)
        XCTAssertGreaterThan(try XCTUnwrap(strength.value?.change), 0)
        XCTAssertEqual(recent.value?.sets, 1)
        XCTAssertEqual(try XCTUnwrap(volume.value?.change), 720, accuracy: 0.001)
        XCTAssertEqual(estimate.value?.estimatedMaximum, 257)
        XCTAssertEqual(estimate.value?.weight, 220)
        XCTAssertNil(time.value?.seconds)
        XCTAssertEqual(month.value?.sets, 4)
        XCTAssertNotNil(goal.value?.remaining)
        XCTAssertEqual(next.value?.metric, "No active workout")
        XCTAssertFalse(reader.context.hasChanges)
        XCTAssertEqual(try reader.history().count, 5)
    }

    func testCustomIntentAndConflictingInput() async throws {
        add(180, 15)
        try reader.context.save()
        let lookup = CheckRepRecordIntent()
        lookup.exercise = ExerciseEntity(lift)
        lookup.choice = .custom
        lookup.minimum = 14
        lookup.maximum = 17
        lookup.period = .week
        let answer = try await lookup.perform()
        XCTAssertEqual(answer.value?.period, .week)
        XCTAssertEqual(answer.value?.requestedReps, "14–17 reps")
        XCTAssertEqual(answer.value?.reps, 15)
        lookup.choice = .five
        do { _ = try await lookup.perform(); XCTFail("Fixed counts must not ignore conflicting limits") }
        catch { XCTAssertTrue(error is WorkoutIntentFailure) }
    }

    func testOptionalLoadNeverCallsUnweightedRepsAnAddedLoadRecord() throws {
        lift.metrics = ExerciseMetricsProfile(weight: .optional, reps: .required, durationSeconds: .none)
        add(nil, 20)
        add(25, 8)
        try reader.context.save()
        XCTAssertNil(try reader.record(lift.id, range: 20...20).setID)
        XCTAssertTrue(try reader.record(lift.id, range: 8...8).spoken.contains("25 pounds added"))
        XCTAssertEqual(try reader.statistic(lift.id, kind: .mostReps).reps, 20)
    }

    func testInvalidRequestsAndCustomRanges() throws {
        XCTAssertThrowsError(try RepChoice.custom.bounds(minimum: 0, maximum: 3))
        XCTAssertThrowsError(try RepChoice.custom.bounds(minimum: 7, maximum: 3))
        XCTAssertThrowsError(try RepChoice.each.bounds(minimum: 1, maximum: 500))
        XCTAssertEqual(try RepChoice.atLeast.bounds(minimum: 5, maximum: nil), 5...Int.max)
        XCTAssertThrowsError(try reader.comparison(nil, period: .all))
        XCTAssertThrowsError(try reader.sprint(lift.id, distance: -10, unit: .yards))
    }
}
