import AppIntents
import SwiftData
import XCTest
@testable import marble

@MainActor
final class TrainingQuestionTests: MarbleTestCase {
    private lazy var store: ModelContainer = {
        let store = makeInMemoryContainer()
        AppIntentsSupport.register(container: store)
        return store
    }()
    private lazy var reader = TrainingReader(context: store.mainContext, now: now, calendar: Self.stableCalendar)
    private lazy var squat = lift("Squat")
    private lazy var pull = lift("Pull-Up", category: .back, metrics: .repsOnlyRequired)

    override func tearDown() {
        MainActor.assumeIsolated { AppIntentsSupport.container = nil }
        super.tearDown()
    }

    private func lift(_ name: String, category: ExerciseCategory = .legs,
                      metrics: ExerciseMetricsProfile = .weightAndRepsRequired) -> Exercise {
        let item = Exercise(name: name, category: category, metrics: metrics, defaultRestSeconds: 60)
        reader.context.insert(item)
        return item
    }

    @discardableResult
    private func add(_ lift: Exercise, days: Int, reps: Int? = 5, weight: Double? = nil,
                     unit: WeightUnit = .lb) -> SetEntry {
        let entry = SetEntry(exercise: lift, performedAt: now.addingTimeInterval(-Double(days) * 86400),
                             weight: weight, weightUnit: unit, reps: reps, restAfterSeconds: 60, notes: "Secret note")
        reader.context.insert(entry)
        return entry
    }

    private func ask(_ words: String) async throws -> TrainingAnswer {
        let intent = AskMarbleIntent()
        intent.question = words
        let result = try await intent.perform()
        return try XCTUnwrap(result.value)
    }

    func testSquatSingleIsNeverAnEstimateOrHeavierMultiRepSet() async throws {
        add(squat, days: 3, reps: 5, weight: 315)
        add(lift("Single Leg Squat"), days: 1, reps: 1, weight: 405)
        try reader.context.save()
        let missing = try await ask("Hey Siri, what’s my 1 rep best on squat?")
        XCTAssertNil(missing.setID)
        XCTAssertNil(missing.estimatedMaximum)
        let row = add(squat, days: 1, reps: 1, weight: 120, unit: .kg)
        add(squat, days: 2, reps: 1, weight: 245)
        try reader.context.save()
        for phrase in ["Hey Siri, what's my 1 rep best on squat?", "One-rep best on squat in Marble",
                       "Best single on Squat", "my one rep squat PR", "Squat 1 rep record", "best squat for one rep",
                       "my squat 1RM", "one rep max on squat", "squat one-rep max"] {
            let answer = try await ask(phrase)
            XCTAssertEqual(answer.setID, row.id.uuidString, phrase)
            XCTAssertEqual(answer.reps, 1)
            XCTAssertEqual(answer.weight, 120)
            XCTAssertTrue(answer.spoken.contains("kilograms"))
            XCTAssertFalse(answer.spoken.contains("Secret note"))
        }
        let direct = AskMarbleIntent()
        direct.single = ExerciseEntity(squat)
        let single = try await direct.perform()
        XCTAssertEqual(single.value?.setID, row.id.uuidString)
        let estimate = try await ask("estimated max for squat")
        XCTAssertNotNil(estimate.estimatedMaximum)
        let alsoEstimate = try await ask("estimated squat one rep max")
        XCTAssertEqual(alsoEstimate.estimatedMaximum, estimate.estimatedMaximum)
        XCTAssertFalse(reader.context.hasChanges)
    }

    func testMostRepeatedLastCalendarMonthIncludesUnweightedAndCountsSets() async throws {
        for _ in 0..<4 { add(pull, days: 38, reps: 2) }
        for day in [16, 17, 18] { add(squat, days: day, reps: 5, weight: 185) }
        for _ in 0..<6 { add(squat, days: 0, weight: 155) }
        try reader.context.save()
        let answer = try await ask("Hey Siri, what was my most repeated exercise last month?")
        XCTAssertEqual(answer.exercise, "Pull-Up")
        XCTAssertEqual(answer.period, .lastMonth)
        XCTAssertEqual(answer.sets, 4)
        XCTAssertEqual(answer.days, 1)
        XCTAssertEqual(answer.totalReps, 8)
        XCTAssertTrue(answer.spoken.contains("4 sets"))
        let direct = AskMarbleIntent()
        direct.frequencyPeriod = .lastMonth
        let result = try await direct.perform()
        XCTAssertEqual(result.value?.exercise, "Pull-Up")
        let rolling = try await ask("Which exercise did I do most last 30 days in Marble")
        XCTAssertEqual(rolling.exercise, "Squat")
        XCTAssertEqual(rolling.sets, 9)
        for metric in [ExerciseRanking.reps, .days, .volume] {
            XCTAssertEqual(try reader.ranking(period: .lastMonth, by: metric).exercise, "Squat")
        }
        let totals = try await ask("How often did I squat last month?")
        XCTAssertEqual(totals.days, 3)
        XCTAssertEqual(totals.sets, 3)
        XCTAssertEqual(totals.totalReps, 15)
        XCTAssertEqual(try XCTUnwrap(totals.volumeKilograms), 185 * 15 * 0.45359237, accuracy: 0.001)
        XCTAssertEqual(try reader.history().count, 13)
        XCTAssertFalse(reader.context.hasChanges)
    }

    func testExerciseContextAndExplicitLoads() async throws {
        let row = add(squat, days: 1, reps: 4, weight: 92.5, unit: .kg)
        add(squat, days: 2, reps: 9, weight: 92.5, unit: .lb)
        try reader.context.save()
        let same = try await ask("How many reps did I squat at 92.5 kilograms?")
        XCTAssertEqual(same.setID, row.id.uuidString)
        let prior = try await ask("When did I last squat?")
        XCTAssertEqual(prior.setID, row.id.uuidString)
        let group = try await ask("When did I last train legs?")
        XCTAssertEqual(group.date, row.performedAt)
        let totals = try await ask("How often did I do squats last 7 days?")
        XCTAssertEqual(totals.totalReps, 13)
        let comparison = try await ask("Compare my volume for squats last seven days")
        XCTAssertEqual(comparison.exercise, "Squat")
        XCTAssertEqual(comparison.sets, 2)
        XCTAssertThrowsError(try TrainingQuestionRequest.parse("How many reps did I squat at 92.5?"))
        XCTAssertFalse(reader.context.hasChanges)
    }

    func testNaturalRankingsRetainMetricCategoryAndDates() async throws {
        add(squat, days: 20, reps: 5, weight: 225)
        add(lift("Leg press"), days: 20, reps: 8, weight: 75)
        let bench = lift("Bench Press", category: .chest)
        add(bench, days: 20, reps: 3, weight: 480)
        add(bench, days: 18, reps: 2, weight: 200)
        add(bench, days: 0, reps: 2, weight: 205)
        try reader.context.save()
        let top = try await ask("Show me my top three leg exercises by volume last month")
        XCTAssertEqual(top.exercise, "Squat")
        XCTAssertTrue(top.detail.contains("Leg press"))
        XCTAssertFalse(top.spoken.contains("Bench Press"))
        let reps = try await ask("Top 2 lifts by total reps in the last 30 days")
        XCTAssertEqual(reps.exercise, "Leg press")
        let days = try await ask("Top three lifts by days over the last 4 weeks")
        XCTAssertEqual(days.exercise, "Bench Press")
        let legs = try await ask("How many leg sets did I do last month?")
        XCTAssertEqual(legs.sets, 2)
        let single = try await ask("What's my squat 5RM last month?")
        XCTAssertEqual(single.weight, 225)
        let earlyDate = try await ask("Last month, which lift did I do the most?")
        XCTAssertEqual(earlyDate.sets, 2)
        let direct = AskMarbleIntent()
        direct.volumePeriod = .lastMonth
        let result = try await direct.perform()
        XCTAssertEqual(result.value?.exercise, "Bench Press")
        for words in ["Top 0 lifts", "Top 6 exercises", "Top three leg exercises by speed",
                      "Top 3 unknown lifts", "Top three lifts since Tuesday", "Top seven lifts"] {
            XCTAssertThrowsError(try TrainingQuestionRequest.parse(words), words)
        }
    }

    func testFollowUpsKeepLiftRankingAndDateAndRejectUnsupportedChanges() throws {
        let single = try TrainingQuestionRequest.parse("Squat 1RM this month")
        let five = try single.followUp("and for five?").followUp("first achieved").followUp("What about last month?")
        guard case .record(5...5) = five.kind else { return XCTFail("Missing five rep record") }
        XCTAssertTrue(five.first)
        XCTAssertEqual(five.period, .lastMonth)
        XCTAssertEqual(five.name, "squat")
        let combined = try single.followUp("and for five last month?")
        XCTAssertEqual(combined.period, .lastMonth)
        guard case .record(5...5) = combined.kind else { return XCTFail("Combined follow-up") }
        XCTAssertThrowsError(try single.followUp("five last week last month"))
        XCTAssertEqual(five.analysisFocus, .strength)
        XCTAssertEqual(try five.followUp("8-12 reps").first, false)
        let top = try TrainingQuestionRequest.parse("Top three leg lifts by reps")
            .followUp("By days").followUp("Last 30 days")
        guard case .ranking(.days, 3) = top.kind else { return XCTFail("Missing ranking") }
        XCTAssertEqual(top.analysisCategory, .legs)
        XCTAssertEqual(try TrainingQuestionRequest.parse("Top pull-up bar exercises").analysisCategory, .bar)
        XCTAssertEqual(top.period, .thirtyDays)
        XCTAssertEqual(try top.followUp("by volume").analysisFocus, .volume)
        for period in TrainingPeriod.allCases {
            XCTAssertEqual(try top.followUp(period.label).period, period)
        }
        for bad in ["delete it", "for bench press", "last quarter", "5 to 2", "five in 2020"] {
            XCTAssertThrowsError(try five.followUp(bad))
        }
        XCTAssertThrowsError(try top.followUp("estimated max"))
        XCTAssertThrowsError(try TrainingQuestionRequest.parse("compare volume").followUp("All time"))
        XCTAssertThrowsError(try TrainingQuestionRequest.parse("weekly goal").followUp("yesterday"))
    }

    func testReviewAnalysisRoutesStayScopedAndRejectDeletedSets() async throws {
        defer { TrainingRoute.shared.requested = nil }
        let row = add(squat, days: 0, reps: 1, weight: 235)
        let ranked = try reader.ranking(period: .week, by: .volume, category: .legs)
        _ = try await ReviewWorkoutAnalysisIntent(answer: ranked).perform()
        XCTAssertEqual(TrainingRoute.shared.requested, .analysis(.init(exerciseID: nil, period: .week, category: .legs, focus: .volume)))
        let answer = try reader.statistic(squat.id, kind: .heaviest, period: .sevenDays)
        let intent = ReviewWorkoutAnalysisIntent(answer: answer)
        _ = try await intent.perform()
        XCTAssertEqual(TrainingRoute.shared.requested, .analysis(.init(exerciseID: squat.id, period: .sevenDays, category: nil, focus: .strength)))
        TrainingRoute.shared.requested = nil
        reader.context.delete(row)
        try reader.context.save()
        do {
            _ = try await intent.perform()
            XCTFail("Deleted rows must never route to all exercises")
        } catch is WorkoutIntentFailure {}
        XCTAssertNil(TrainingRoute.shared.requested)
    }

    func testCompletedWorkoutsAreNotSetsOrDaysAndIncludeAllHistoryPages() async throws {
        let day = now.addingTimeInterval(-86400)
        for index in 0..<44 {
            reader.context.insert(WorkoutSession(title: "Private title", startedAt: day,
                endedAt: index < 43 ? day.addingTimeInterval(60) : nil))
        }
        reader.context.insert(WorkoutSession(title: "Old", startedAt: day.addingTimeInterval(-86400), endedAt: day))
        add(squat, days: 1, weight: 220)
        try reader.context.save()
        let answer = try await ask("How many times did I work out yesterday?")
        XCTAssertEqual(answer.workouts, 43)
        XCTAssertEqual(answer.days, 1)
        XCTAssertFalse(answer.spoken.contains("Private title"))
        let query = CompletedWorkoutsIntent()
        query.period = .yesterday
        let output = try await query.perform()
        XCTAssertEqual(output.value?.workouts, 43)
        let shortcut = AskMarbleIntent()
        shortcut.workoutPeriod = .yesterday
        let direct = try await shortcut.perform()
        XCTAssertEqual(direct.value?.workouts, 43)
        let sets = try await ask("How many sets did I do yesterday?")
        XCTAssertEqual(sets.sets, 1)
        XCTAssertNil(sets.workouts)
        XCTAssertFalse(reader.context.hasChanges)
    }

    func testRankingTiesCategoryAndTimedEntries() async throws {
        let timer = lift("Plank", category: .core, metrics: .durationOnlyRequired)
        add(timer, days: 1, reps: nil).durationSeconds = 60
        add(pull, days: 1, reps: 8)
        try reader.context.save()
        let rank = RankExercisesIntent()
        rank.period = .yesterday
        let tied = try await rank.perform()
        XCTAssertEqual(tied.value?.leaderCount, 2)
        XCTAssertNil(tied.value?.exercise)
        XCTAssertTrue(tied.value?.spoken.contains("Plank") == true)
        XCTAssertTrue(tied.value?.spoken.contains("Pull-Up") == true)
        rank.category = .core
        let filtered = try await rank.perform()
        XCTAssertEqual(filtered.value?.exercise, "Plank")
        let totals = TrainingTotalsIntent()
        totals.period = .yesterday
        let result = try await totals.perform()
        XCTAssertEqual(result.value?.days, 1)
        XCTAssertEqual(result.value?.sets, 2)
        XCTAssertEqual(result.value?.totalReps, 8)
        XCTAssertNil(try reader.ranking(period: .lastMonth).exercise)
        XCTAssertNil(try reader.ranking(period: .yesterday, by: .volume).exercise)
        XCTAssertThrowsError(try reader.ranking(period: .all, limit: 0))
        XCTAssertThrowsError(try reader.ranking(period: .all, limit: 6))
        XCTAssertThrowsError(try reader.totals(pull.id, period: .all, category: .back))
    }

    func testReadOnlyParsingRefusesUnknownDatesEditsAndAmbiguousExercises() async throws {
        add(lift("Incline Bench Press"), days: 20, weight: 90)
        add(lift("Bench Press"), days: 5, weight: 180)
        add(squat, days: 18, reps: 9, weight: 215)
        try reader.context.save()
        XCTAssertEqual(try TrainingQuestionRequest.parse("one rep best on bench").candidates(in: reader).count, 2)
        let range = try await ask("What's my 8–12 rep best on squat last month?")
        XCTAssertEqual(range.reps, 9)
        XCTAssertEqual(range.period, .lastMonth)
        for input in ["Log 200 pounds for 5", "Delete all my sets", "most repeated exercise last July",
                      "1 rep best on squat in 2019", "0 rep record on squat", "-1 rep best on squat",
                      "1.5 rep best on squat", "12 to 4 rep best on squat"] {
            do { _ = try await ask(input); XCTFail("Should reject \(input)") }
            catch { XCTAssertTrue(error is WorkoutIntentFailure) }
        }
        XCTAssertEqual(try reader.history().count, 3)
        XCTAssertFalse(reader.context.hasChanges)
    }

    func testExportScopesAndProtectsNamesAndPreservesPerHandUnits() throws {
        let pair = lift("=Press, \"A\"\nB", category: .chest)
        pair.setResistanceTrackingStyle(.singleDumbbellPair)
        let item = add(pair, days: 16, reps: 8, weight: 100)
        add(pair, days: 0, reps: 1, weight: 270)
        for source in [ImportSource.appleHealth, .strava, .garminConnect] {
            let record = add(squat, days: 21, weight: 517)
            record.importedWorkout = ImportedWorkout(source: source, externalID: "private-id", title: "private-title",
                                                    workoutDate: record.performedAt, setsImported: 1)
        }
        try reader.context.save()
        let export = try WorkoutAnalysis.make(reader: reader, period: .lastMonth)
        XCTAssertEqual(export.sets, 1)
        XCTAssertEqual(export.excluded, 3)
        XCTAssertEqual(export.days, 1)
        XCTAssertTrue(export.csv.contains("\"'=Press, \"\"A\"\" B\""), export.csv)
        XCTAssertTrue(export.csv.contains(",8,50,lb,per hand,45.359237,362.873896,"), export.csv)
        for excluded in [item.id.uuidString, pair.id.uuidString, "private-", "Secret note", "517", "270"] {
            XCTAssertFalse(export.text.contains(excluded))
        }
        XCTAssertThrowsError(try WorkoutAnalysis.make(reader: reader, period: .lastMonth, exerciseID: squat.id))
        XCTAssertThrowsError(try WorkoutAnalysis.make(reader: reader, period: .today, exerciseID: UUID()))
        XCTAssertFalse(reader.context.hasChanges)
    }

    func testLastMonthUsesLocalMidnightsAcrossDaylightSaving() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/Los_Angeles"))
        let formatter = ISO8601DateFormatter()
        let anchor = try XCTUnwrap(formatter.date(from: "2026-04-01T07:00:00Z"))
        let period = try TrainingPeriod.lastMonth.window(now: anchor, calendar: calendar)
        XCTAssertEqual(formatter.string(from: period.lowerBound), "2026-03-01T08:00:00Z")
        XCTAssertEqual(period.upperBound, anchor)
        add(squat, days: 0, weight: 175).performedAt = period.lowerBound
        add(squat, days: 0, weight: 180).performedAt = anchor.addingTimeInterval(-1)
        add(squat, days: 0, weight: 195).performedAt = anchor
        try reader.context.save()
        let local = TrainingReader(context: reader.context, now: anchor, calendar: calendar)
        let export = try WorkoutAnalysis.make(reader: local, period: .lastMonth)
        XCTAssertEqual(export.sets, 2)
        XCTAssertEqual(export.dates, "2026-03-01 through 2026-03-31")
        XCTAssertEqual(try local.ranking(period: .lastMonth).sets, export.sets)
    }

    func testLargeSnapshotRetainsTheFullCSVWithoutOfferingClipboard() throws {
        let exercise = lift(String(repeating: "🏋️", count: 64))
        for _ in 0..<120 { add(exercise, days: 0, weight: 155) }
        try reader.context.save()
        let export = try WorkoutAnalysis.make(reader: reader, period: .today)
        XCTAssertFalse(export.canCopy)
        XCTAssertEqual(export.csv.components(separatedBy: "\r\n").count, 122)
    }

    func testWeeklyCopyIsScopedAndDoesNotRevealDatesOrPrivateNames() throws {
        let custom = lift("Private Press", category: .chest)
        let item = add(custom, days: 27, reps: 2, weight: 10, unit: .kg)
        add(custom, days: 27, reps: 3, weight: 10, unit: .kg)
        add(custom, days: 20, reps: 1, weight: 20, unit: .kg)
        add(custom, days: 0, reps: 6, weight: 20, unit: .kg)
        add(squat, days: 0, reps: 10, weight: 500)
        try reader.context.save()
        let copy = try WorkoutAnalysis.make(reader: reader, period: .fourWeeks, category: .chest,
                                            detail: .weekly, focus: .volume, hideNames: true)
        XCTAssertEqual(copy.sets, 4)
        XCTAssertEqual(copy.days, 3)
        XCTAssertEqual(copy.weekCount, 4)
        XCTAssertEqual(copy.lastWeekDays, 7)
        XCTAssertTrue(copy.csv.contains("1,E1,,chest,2,1,5,2,50,,\r\n"), copy.csv)
        XCTAssertTrue(copy.csv.contains("2,E1,,chest,1,1,1,1,20,,\r\n"))
        XCTAssertTrue(copy.csv.contains("4,E1,,chest,1,1,6,1,120,,\r\n"))
        XCTAssertFalse(copy.csv.contains("3,E1"))
        XCTAssertTrue(copy.prompt.contains("contributions"))
        XCTAssertEqual(copy.localExerciseNames, ["Private Press"])
        XCTAssertEqual(try WorkoutAnalysis.make(reader: reader, period: .fourWeeks).localExerciseNames, [])
        for value in [item.id.uuidString, "Private Press", "Squat", "Secret note", "local_date", copy.dates, "2025-"] {
            XCTAssertFalse(copy.text.contains(value), value)
        }
        let masked = try WorkoutAnalysis.make(reader: reader, period: .thirtyDays, exerciseID: custom.id,
                                              focus: .strength, hideNames: true)
        XCTAssertTrue(masked.prompt.contains("reps = 1"))
        XCTAssertTrue(masked.csv.contains("local_date"))
        XCTAssertFalse(masked.text.contains("Private Press"))
        XCTAssertEqual(masked.lastWeekDays, 2)
        XCTAssertFalse(reader.context.hasChanges)
    }

    func testWeeklyFileKeepsSeparateKeysAndMeasuredSprintTimes() throws {
        let timed = lift("Sprint", category: .run, metrics: .distanceAndDurationRequired)
        let row = add(timed, days: 0, reps: nil)
        row.distance = 60
        row.distanceUnit = .meters
        row.durationSeconds = 7
        reader.context.insert(SprintRepDetail(setEntryID: row.id, durationTenths: 74, targetLowerTenths: 65, targetUpperTenths: 85))
        add(lift("Sprint"), days: 0, weight: 140)
        try reader.context.save()
        let file = try WorkoutAnalysis.make(reader: reader, period: .today, detail: .weekly, focus: .endurance)
        XCTAssertTrue(file.csv.contains(",run,1,1,,0,,60,7.4\r\n"), file.csv)
        XCTAssertTrue(file.csv.contains("E2,"))
        XCTAssertTrue(file.prompt.contains("Never infer a fastest"))
    }

    func testSprintExportKeepsTenthsAndNamesNeverMergeBySpelling() throws {
        let timed = lift("Sprint", category: .run, metrics: .distanceAndDurationRequired)
        let row = add(timed, days: 0, reps: nil)
        row.distance = 0.06
        row.distanceUnit = .kilometers
        row.durationSeconds = 7
        reader.context.insert(SprintRepDetail(setEntryID: row.id, durationTenths: 74, targetLowerTenths: 65, targetUpperTenths: 85))
        add(lift("Sprint"), days: 0, weight: 200)
        try reader.context.save()
        let export = try WorkoutAnalysis.make(reader: reader, period: .today)
        XCTAssertTrue(export.csv.contains(",60,7.4\r\n"))
        XCTAssertTrue(export.csv.contains("E1,"))
        XCTAssertTrue(export.csv.contains("E2,"))
        XCTAssertEqual(try reader.ranking(period: .today).leaderCount, 2)
        XCTAssertEqual(try TrainingQuestionRequest.parse("1 rep best on sprint").candidates(in: reader).count, 2)
    }
}
