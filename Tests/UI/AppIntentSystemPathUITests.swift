#if canImport(AppIntentsTesting)
import AppIntentsTesting
import XCTest
#if canImport(SiriEvaluations) && !targetEnvironment(simulator)
import SiriEvaluations
#endif

/// Runs in the UI-test process and invokes the installed app through Apple's
/// App Intents stack. No @testable import or shared model container.
@available(iOS 27.0, *)
@MainActor
final class AppIntentSystemPathUITests: MarbleUITestCase {
    override func setUpWithError() throws {
        try super.setUpWithError()
        try XCTSkipUnless(Self.targetBundleIdentifier == "Prism.marble.validation", "System tests require Marble Validation.")
        try XCTSkipUnless(ProcessInfo.processInfo.environment["MARBLE_SYSTEM_INTENTS"] == "1",
            "Set MARBLE_SYSTEM_INTENTS=1 on a runtime with Apple’s App Intents testing service.")
    }
    private var definitions: IntentDefinitions {
        // The UI launcher and system invocation share one explicit identifier.
        // A physical run can never fall back to the public app's bundle.
        IntentDefinitions(bundleIdentifier: Self.targetBundleIdentifier)
    }

    private func prepare() async throws -> [String: String] {
        #if !targetEnvironment(simulator)
        guard Self.targetBundleIdentifier == "Prism.marble.validation" else {
            XCTFail("Physical mutation tests must target Marble Validation.")
            throw NSError(domain: "MarbleTestTarget", code: 1)
        }
        #endif
        let result = try await definitions.intents["PrepareWorkoutIntentTests"].makeIntent().run()
        let value: String = try result.value
        return try JSONDecoder().decode([String: String].self, from: Data(value.utf8))
    }

    func testSystemLogRepeatFinishAndTypedQuery() async throws {
        launchApp(fixtureMode: "empty", extraEnvironment: ["MARBLE_SYSTEM_INTENTS": "1"])
        let fixture = try await prepare()
        let started = try await definitions.intents["StartWorkoutIntent"].makeIntent().run()
        let session: AnyAppEntity = try started.value
        let originalCount: Int = try session.setCount

        let id = try XCTUnwrap(fixture["bench"].flatMap(UUID.init(uuidString:)))
        let exercises = try await definitions.entities["ExerciseEntity"].entities(identifiers: [id])
        let bench = try XCTUnwrap(exercises.first)
        let result = try await definitions.intents["LogSetIntent"].makeIntent(
            exercise: bench, reps: 5, weight: 185.0, unit: "lb"
        ).run()
        let set: AnyAppEntity = try result.value
        let summary: String = try set.summary
        XCTAssertTrue(summary.contains("185"))
        XCTAssertTrue(summary.contains("5"))

        let repeated = try await definitions.intents["LogLastSetAgainIntent"].makeIntent().run()
        let repeatedSet: AnyAppEntity = try repeated.value
        XCTAssertNotEqual(repeatedSet.identifier, set.identifier)

        let finished = try await definitions.intents["FinishWorkoutIntent"].makeIntent().run()
        let workout: AnyAppEntity = try finished.value
        let count: Int = try workout.setCount
        XCTAssertEqual(count, originalCount + 2)
        XCTAssertEqual(workout.identifier, session.identifier)

        let queried = try await definitions.entities["WorkoutSessionEntity"].suggestedEntities()
        XCTAssertTrue(queried.contains { $0.identifier.instanceIdentifier == workout.identifier.instanceIdentifier },
            "Expected \(workout.identifier); received \(queried.map(\.identifier))")
    }

    func testSystemAskMarbleSingleAndPreviousCalendarMonth() async throws {
        launchApp(fixtureMode: "empty", extraEnvironment: ["MARBLE_SYSTEM_INTENTS": "1"])
        let fixture = try await prepare()
        let squatID = try XCTUnwrap(fixture["squat"].flatMap(UUID.init(uuidString:)))
        let benchID = try XCTUnwrap(fixture["bench"].flatMap(UUID.init(uuidString:)))
        let lifts = try await definitions.entities["ExerciseEntity"].entities(identifiers: [squatID, benchID])
        let squat = try XCTUnwrap(lifts.first { String(describing: $0.identifier.instanceIdentifier).lowercased() == squatID.uuidString.lowercased() })
        let bench = try XCTUnwrap(lifts.first { String(describing: $0.identifier.instanceIdentifier).lowercased() == benchID.uuidString.lowercased() })
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let prior = try XCTUnwrap(formatter.date(from: Self.fixtureNowISO8601(hour: 12, year: 2024, month: 12, day: 3)))
        _ = try await definitions.intents["LogSetIntent"].makeIntent(exercise: squat, reps: 1, weight: 225.0, unit: "lb").run()
        _ = try await definitions.intents["LogSetIntent"].makeIntent(exercise: squat, reps: 5, weight: 245.0, unit: "lb").run()
        _ = try await definitions.intents["LogSetIntent"].makeIntent(exercise: bench, reps: 8, weight: 135.0, unit: "lb", performedAt: prior).run()
        let single = try await definitions.intents["AskMarbleIntent"].makeIntent(single: squat).run()
        let record: AnyTransientAppEntity = try single.value
        let words: String = try record.spoken
        XCTAssertTrue(words.contains("225"), words)
        let priorMonth = try await definitions.intents["AskMarbleIntent"].makeIntent(frequencyPeriod: "lastMonth").run()
        let ranking: AnyTransientAppEntity = try priorMonth.value
        let leader: String = try ranking.spoken
        XCTAssertTrue(leader.contains("Bench Press"), leader)
        let freeText = try await definitions.intents["AskMarbleIntent"].makeIntent(
            question: "What's my one rep best on squat?"
        ).run()
        let reply: AnyTransientAppEntity = try freeText.value
        let text: String = try reply.spoken
        XCTAssertEqual(text, words)
    }

    func testSystemReadOnlyRecordReturnsSourceAndLeavesSessionUnchanged() async throws {
        launchApp(fixtureMode: "empty", extraEnvironment: ["MARBLE_SYSTEM_INTENTS": "1"])
        let fixture = try await prepare()
        let id = try XCTUnwrap(fixture["bench"].flatMap(UUID.init(uuidString:)))
        let exercises = try await definitions.entities["ExerciseEntity"].entities(identifiers: [id])
        let lift = try XCTUnwrap(exercises.first)
        _ = try await definitions.intents["StartWorkoutIntent"].makeIntent().run()
        let logged = try await definitions.intents["LogSetIntent"].makeIntent(
            exercise: lift, reps: 5, weight: 185.0, unit: "lb"
        ).run()
        let row: AnyAppEntity = try logged.value
        let found = try await definitions.intents["CheckRepRecordIntent"].makeIntent(
            exercise: lift, choice: "five", period: "all", first: false
        ).run()
        let answer: AnyTransientAppEntity = try found.value
        let words: String = try answer.spoken
        let source: String = try answer.setID
        XCTAssertTrue(words.contains("185"))
        XCTAssertEqual(source.lowercased(), String(describing: row.identifier.instanceIdentifier).lowercased())
        _ = try await definitions.intents["ShowTrainingSetIntent"].makeIntent(setID: source).run()
        waitForIdentifier("TrainingSet.Row", timeout: 8)
        waitForIdentifier("TrainingSet.Done").tap()
        _ = try await definitions.intents["ReviewWorkoutAnalysisIntent"].makeIntent(
            setID: source, period: "thirtyDays"
        ).run()
        waitForIdentifier("Analysis.Review", timeout: 8)
        let selected = waitForIdentifier("Analysis.Exercise")
        XCTAssertTrue(selected.label.contains("Bench Press") || String(describing: selected.value).contains("Bench Press"), selected.debugDescription)
        waitForIdentifier("Analysis.Done").tap()
        let finished = try await definitions.intents["FinishWorkoutIntent"].makeIntent().run()
        let session: AnyAppEntity = try finished.value
        let count: Int = try session.setCount
        XCTAssertEqual(count, 1)
        let lookup = try await definitions.intents["AskMarbleIntent"].makeIntent(workoutPeriod: "today").run()
        let summary: AnyTransientAppEntity = try lookup.value
        let workouts: Int = try summary.workouts
        XCTAssertEqual(workouts, 1)
    }

    #if canImport(SiriEvaluations) && !targetEnvironment(simulator)
    @available(iOS 27.3, *)
    func testSiriRepRecordFollowUp() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["MARBLE_SIRI_EVALUATIONS"] == "1")
        try XCTSkipUnless(Self.targetBundleIdentifier == "Prism.marble.validation")
        launchApp(fixtureMode: "empty", extraEnvironment: ["MARBLE_SYSTEM_INTENTS": "1"])
        let fixture = try await prepare()
        let id = try XCTUnwrap(fixture["bench"].flatMap(UUID.init(uuidString:)))
        let exercises = try await definitions.entities["ExerciseEntity"].entities(identifiers: [id])
        let lift = try XCTUnwrap(exercises.first)
        _ = try await definitions.intents["StartWorkoutIntent"].makeIntent().run()
        for (reps, pounds) in [(2, 245.0), (5, 225.0), (8, 205.0), (12, 195.0)] {
            _ = try await definitions.intents["LogSetIntent"].makeIntent(
                exercise: lift, reps: reps, weight: pounds, unit: "lb"
            ).run()
        }

        // Keep the isolated app in the foreground for contextual invocation.
        app.activate()
        let scenario = SiriScenario {
            UserTurn("What is my five rep bench press record in this app?")
            UserTurn("What about eight to twelve reps?")
        }
        let turns = try await SiriService.run(scenario: scenario).siriTranscript.turns
        XCTAssertEqual(turns.count, 2)
        for (turn, weight) in zip(turns, ["225", "205"]) {
            let calls = turn.intentInvocations.map(\.value).filter { $0.outcome == .succeeded }
            XCTAssertEqual(calls.map(\.intent.bundleIdentifier), [Self.targetBundleIdentifier])
            XCTAssertEqual(calls.map(\.intent.identifier), ["CheckRepRecordIntent"])
            XCTAssertTrue(turn.response.value.contains(weight), "Expected the actual record in the reply.")
        }
        let finished = try await definitions.intents["FinishWorkoutIntent"].makeIntent().run()
        let session: AnyAppEntity = try finished.value
        let count: Int = try session.setCount
        XCTAssertEqual(count, 4)
    }
    #endif

    func testSystemTimedSetKeepsTenths() async throws {
        launchApp(fixtureMode: "empty", extraEnvironment: ["MARBLE_SYSTEM_INTENTS": "1"])
        let fixture = try await prepare()
        let id = try XCTUnwrap(fixture["sprint"].flatMap(UUID.init(uuidString:)))
        let exercises = try await definitions.entities["ExerciseEntity"].entities(identifiers: [id])
        let sprint = try XCTUnwrap(exercises.first)
        let result = try await definitions.intents["LogSetIntent"].makeIntent(
            exercise: sprint, distance: 50.0, distanceUnit: "meters", durationSeconds: 7.4
        ).run()
        let logged: AnyAppEntity = try result.value
        let summary: String = try logged.summary
        XCTAssertTrue(summary.contains("7.4s"), summary)
    }
}
#endif
