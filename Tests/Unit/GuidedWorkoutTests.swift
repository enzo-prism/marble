import AppIntents
import SwiftData
import XCTest
@testable import marble

@MainActor
final class GuidedWorkoutTests: MarbleTestCase {
    override func tearDown() {
        AppIntentsSupport.container = nil
        RestActivityController.shared.cancelRest()
        super.tearDown()
    }

    private var draft: ParsedWorkoutDraft {
        ParsedWorkoutDraft(title: "Upper", exercises: [
            ParsedExerciseDraft(name: "Bench press", sets: (0..<2).map { _ in ParsedSetDraft(weight: 135, reps: 8, restSeconds: 120) }),
            ParsedExerciseDraft(name: "Barbell row", sets: (0..<2).map { _ in ParsedSetDraft(weight: 95, reps: 10, restSeconds: 90) })
        ])
    }

    private func setupSession() throws -> (ModelContext, WorkoutSession) {
        let container = makeInMemoryContainer()
        AppIntentsSupport.register(container: container)
        return (container.mainContext, try WorkoutTrainingPlan.start(from: draft, in: container.mainContext))
    }

    private func watchRequest(_ cue: WorkoutCue, session: WorkoutSession, reps: Int? = nil) -> WatchWorkoutRequest {
        WatchWorkoutRequest(id: UUID(), action: .confirmTarget, sessionID: session.id, setID: cue.targetID,
                            createdAt: now, revision: cue.revision, reps: reps)
    }

    func testWatchFirstSetThenEditedRepsAndExerciseSwitch() async throws {
        let (context, session) = try setupSession()
        let first = try XCTUnwrap(GuidedWorkout.cue(for: session, in: context))
        XCTAssertEqual(first.progress, "Set 1 of 4")
        XCTAssertTrue(first.next.contains("135 lb × 8"))
        XCTAssertTrue(session.entries.isEmpty)
        let request = watchRequest(first, session: session)
        let sent = try JSONDecoder().decode(WatchWorkoutRequest.self, from: JSONEncoder().encode(request))
        let result = await WatchWorkoutCoordinator.shared.handle(sent)
        XCTAssertTrue(result.succeeded, result.message)
        let retry = await WatchWorkoutCoordinator.shared.handle(sent)
        XCTAssertTrue(retry.succeeded)
        XCTAssertEqual(session.entries.count, 1)
        let second = try XCTUnwrap(result.snapshot?.cue)
        let changed = await WatchWorkoutCoordinator.shared.handle(watchRequest(second, session: session, reps: 7))
        let third = try XCTUnwrap(changed.snapshot?.cue)
        XCTAssertEqual(third.progress, "Set 3 of 4")
        XCTAssertTrue(third.next.localizedCaseInsensitiveContains("barbell row · 95 lb × 10"))
        XCTAssertTrue(third.last?.contains("135 lb × 7") == true)
        let repeatLast = WatchWorkoutRequest(id: UUID(), action: .repeatSet, sessionID: session.id,
                                             setID: session.orderedEntries.last?.id, createdAt: now)
        let blocked = await WatchWorkoutCoordinator.shared.handle(repeatLast)
        XCTAssertFalse(blocked.succeeded)
        XCTAssertEqual(session.orderedEntries.map(\.reps), [8, 7])
        let undo = WatchWorkoutRequest(id: UUID(), action: .undoTarget, sessionID: session.id, setID: third.undoID,
                                       createdAt: now, revision: third.revision)
        let undone = await WatchWorkoutCoordinator.shared.handle(undo)
        XCTAssertTrue(undone.succeeded)
        XCTAssertEqual(undone.snapshot?.cue?.position, 1)
        XCTAssertEqual(session.entries.map(\.reps), [8])
    }

    func testWatchCanRepeatOnceThePlanIsComplete() async throws {
        let (context, session) = try setupSession()
        for _ in 0..<4 {
            let cue = try XCTUnwrap(GuidedWorkout.cue(for: session, in: context))
            let result = await WatchWorkoutCoordinator.shared.handle(watchRequest(cue, session: session))
            XCTAssertTrue(result.succeeded, result.message)
        }
        XCTAssertEqual(GuidedWorkout.cue(for: session, in: context)?.finished, true)
        let finished = try XCTUnwrap(GuidedWorkout.cue(for: session, in: context))
        let undoID = try XCTUnwrap(finished.undoID)
        let plan = try XCTUnwrap(GuidedWorkout.plan(for: session.id, in: context))
        XCTAssertTrue(GuidedWorkout.canUndo(plan, in: session))
        TestHooks.overrideNow = now.addingTimeInterval(60)
        let extra = WatchWorkoutRequest(id: UUID(), action: .repeatSet, sessionID: session.id,
                                        setID: session.orderedEntries.last?.id, createdAt: now)
        let result = await WatchWorkoutCoordinator.shared.handle(extra)
        XCTAssertTrue(result.succeeded, result.message)
        XCTAssertEqual(session.entries.count, 5)
        // Undo would delete the planned set and keep the extra one.
        XCTAssertNil(result.snapshot?.cue?.undoID)
        XCTAssertFalse(GuidedWorkout.canUndo(plan, in: session))
        let staleUndo = WatchWorkoutRequest(id: UUID(), action: .undoTarget, sessionID: session.id, setID: undoID,
                                            createdAt: now, revision: finished.revision)
        let refused = await WatchWorkoutCoordinator.shared.handle(staleUndo)
        XCTAssertFalse(refused.succeeded)
        XCTAssertEqual(session.entries.count, 5)
    }

    func testWatchAndLiveActivityRaceCommitsOnceAndUndoInvalidatesPriorButtons() async throws {
        let (context, session) = try setupSession()
        let cue = try XCTUnwrap(GuidedWorkout.cue(for: session, in: context))
        let watch = watchRequest(cue, session: session)
        let intent = try PlannedSetActivityIntent(session: session.id, target: XCTUnwrap(cue.targetID),
                                                   revision: XCTUnwrap(cue.revision), undo: false)
        // An intent may suspend to publish its result before the Watch replies.
        let other = Task { await WatchWorkoutCoordinator.shared.handle(watch) }
        _ = try? await intent.perform()
        let result = await other.value
        XCTAssertEqual(session.entries.count, 1)
        if !result.succeeded {
            _ = try await intent.perform()
            XCTAssertEqual(session.entries.count, 1)
        }
        let next = try XCTUnwrap(GuidedWorkout.cue(for: session, in: context))
        XCTAssertEqual(next.position, 1)
        let undo = try PlannedSetActivityIntent(session: session.id, target: XCTUnwrap(next.undoID),
                                                revision: XCTUnwrap(next.revision), undo: true)
        _ = try await undo.perform()
        XCTAssertTrue(session.entries.isEmpty)
        XCTAssertEqual(GuidedWorkout.cue(for: session, in: context)?.targetID, cue.targetID)
        do { _ = try await intent.perform(); XCTFail("Stale card accepted after Undo") } catch {}
        let stale = await WatchWorkoutCoordinator.shared.handle(watch)
        XCTAssertFalse(stale.succeeded)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SetEntry>()), 0)
    }

    func testOriginalPlanAndPerformanceSurviveFinishRestoreAndIndependentRepeats() throws {
        let (context, session) = try setupSession()
        let plan = try XCTUnwrap(GuidedWorkout.plan(for: session.id, in: context))
        for (index, reps) in [8, 7, 10].enumerated() {
            _ = try GuidedWorkout.confirm(plan, session: session, targetID: plan.sourceSetIDs[index],
                weight: index < 2 ? 135 : 95, reps: reps, distance: nil, seconds: nil, effort: 0, in: context)
        }
        try GuidedWorkout.skip(plan, session: session, targetID: plan.sourceSetIDs[3], in: context)
        XCTAssertEqual(GuidedWorkout.cue(for: session, in: context)?.progress, "Plan complete · 3 logged · 1 skipped")
        try plan.undoLastAction(in: session, context: context)
        XCTAssertEqual(GuidedWorkout.cue(for: session, in: context)?.skipped, 0)
        try GuidedWorkout.skip(plan, session: session, targetID: plan.sourceSetIDs[3], in: context)
        XCTAssertTrue(WorkoutCommands.finish(session, in: context))
        let file = try MarbleBackupService.makeDocument(in: context)
        let restored = makeInMemoryContext()
        for _ in 0..<2 { _ = try MarbleBackupService.restore(data: file.data, into: restored) }
        let completed = try XCTUnwrap(restored.fetch(WorkoutSessionQueries.recentCompleted).first)
        let original = try XCTUnwrap(WorkoutPrescription.find(completed.id, in: restored))
        XCTAssertEqual(original.summary(for: completed), "3 of 4 sets logged · 1 skipped")
        XCTAssertTrue(original.differs(from: completed))
        XCTAssertEqual(try original.read().exercises.first?.sets.map(\.reps), [8, 8])
        let saved = try SavedWorkout.save(original.read(), in: restored)
        XCTAssertEqual(saved.setCount, 4)
        let fromPlan = try saved.start(in: restored)
        XCTAssertEqual(GuidedWorkout.cue(for: fromPlan, in: restored)?.total, 4)
        XCTAssertTrue(WorkoutCommands.finish(fromPlan, in: restored))
        let fromHistory = try WorkoutTrainingPlan.start(from: completed, in: restored)
        XCTAssertEqual(GuidedWorkout.cue(for: fromHistory, in: restored)?.total, 3)
        XCTAssertEqual(try restored.fetchCount(FetchDescriptor<SetEntry>()), 3)
        XCTAssertEqual(try restored.fetchCount(FetchDescriptor<NoteTrainingTarget>()), 0)
    }

    func testPreservedPlanDoesNotChangeWhenTemplateIsEditedOrRemoved() throws {
        let context = makeInMemoryContext()
        let saved = try SavedWorkout.save(draft, in: context)
        let session = try saved.start(in: context)
        var changed = try saved.read()
        changed.exercises[0].sets[0].weight = 100
        try saved.remember(changed)
        context.delete(saved)
        try context.save()
        XCTAssertTrue(WorkoutCommands.finish(session, in: context))
        let original = try XCTUnwrap(WorkoutPrescription.find(session.id, in: context))
        XCTAssertEqual(try original.read().exercises.first?.sets.first?.weight, 135)
        XCTAssertEqual(try original.read().totalSetCount, 4)
        XCTAssertTrue(session.entries.isEmpty)
    }

    func testTimedTargetCannotBeLoggedFromACachedPrescription() throws {
        let context = makeInMemoryContext()
        let timed = ParsedWorkoutDraft(title: "Run", exercises: [ParsedExerciseDraft(name: "Run", sets: [ParsedSetDraft(durationSeconds: 90)])])
        let session = try WorkoutTrainingPlan.start(from: timed, in: context)
        let cue = try XCTUnwrap(GuidedWorkout.cue(for: session, in: context))
        XCTAssertFalse(cue.allowsQuickLog)
        XCTAssertThrowsError(try GuidedWorkout.perform(sessionID: session.id, targetID: XCTUnwrap(cue.targetID),
            revision: XCTUnwrap(cue.revision), requestID: UUID(), undo: false, in: context))
        XCTAssertTrue(session.entries.isEmpty)
    }

    func testInvalidExpiredAndCrossSessionControlsCannotWrite() async throws {
        let (context, session) = try setupSession()
        let cue = try XCTUnwrap(GuidedWorkout.cue(for: session, in: context))
        let expired = WatchWorkoutRequest(id: UUID(), action: .confirmTarget, sessionID: session.id, setID: cue.targetID,
                                          createdAt: now.addingTimeInterval(-150), revision: cue.revision)
        for request in [expired, watchRequest(cue, session: session, reps: -1), watchRequest(cue, session: session, reps: 100_001)] {
            let result = await WatchWorkoutCoordinator.shared.handle(request)
            XCTAssertFalse(result.succeeded)
        }
        XCTAssertTrue(WorkoutCommands.finish(session, in: context))
        let next = try WorkoutTrainingPlan.start(from: draft, in: context)
        let old = await WatchWorkoutCoordinator.shared.handle(watchRequest(cue, session: session))
        XCTAssertFalse(old.succeeded)
        XCTAssertTrue(next.entries.isEmpty)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SetEntry>()), 0)
    }

    func testChangingHistoryUnderACachedControlRequiresPhoneReview() throws {
        let (context, session) = try setupSession()
        let first = try XCTUnwrap(GuidedWorkout.cue(for: session, in: context))
        try GuidedWorkout.perform(sessionID: session.id, targetID: XCTUnwrap(first.targetID),
            revision: XCTUnwrap(first.revision), requestID: UUID(), undo: false, in: context)
        XCTAssertTrue(WorkoutCommands.finish(session, in: context))
        let repeatSession = try WorkoutTrainingPlan.start(from: session, in: context)
        let cached = try XCTUnwrap(GuidedWorkout.cue(for: repeatSession, in: context))
        XCTAssertTrue(cached.allowsQuickLog)
        let entry = try XCTUnwrap(session.entries.first)
        entry.reps = 6
        try context.save()
        XCTAssertThrowsError(try GuidedWorkout.perform(sessionID: repeatSession.id, targetID: XCTUnwrap(cached.targetID),
            revision: XCTUnwrap(cached.revision), requestID: UUID(), undo: false, in: context))
        XCTAssertTrue(repeatSession.entries.isEmpty)
        XCTAssertFalse(try XCTUnwrap(GuidedWorkout.cue(for: repeatSession, in: context)).allowsQuickLog)
    }

    func testLiveRestDeadlineRevealsNextSetButNeverRecordsOne() throws {
        let (context, session) = try setupSession()
        let end = now.addingTimeInterval(90)
        let state = WorkoutActivityAttributes.ContentState(title: session.title, setCount: 0, restEndsAt: end,
            updatedAt: now, cue: GuidedWorkout.cue(for: session, in: context))
        let wire = try JSONEncoder().encode(state)
        XCTAssertLessThan(wire.count, 4096)
        let restored = try JSONDecoder().decode(WorkoutActivityAttributes.ContentState.self, from: wire)
        XCTAssertEqual(restored.staleDate, end)
        XCTAssertFalse(restored.expired(isStale: true, now: end))
        XCTAssertTrue(restored.expired(isStale: true, now: now.addingTimeInterval(29_000)))
        XCTAssertEqual(restored.cue?.progress, "Set 1 of 4")
        XCTAssertTrue(session.entries.isEmpty)
    }

    func testWatchAndLiveRestButtonsRejectLateCommandsAndKeepUndoIdentity() async throws {
        let (context, session) = try setupSession()
        let end = Date.now.addingTimeInterval(120)
        let id = UUID()
        let rest = RestActivityController.shared
        rest.restoreWorkoutRest(exerciseName: "Bench", endsAt: end, source: id)
        XCTAssertEqual(rest.rest(startedBy: id)?.endsAt, end)
        let late = WorkoutRestActivityIntent(session: session.id, deadline: end, extend: false)
        let plus = WatchWorkoutRequest(id: UUID(), action: .extendRest, sessionID: session.id, setID: nil,
                                       createdAt: now, restEndsAt: end)
        let reply = await WatchWorkoutCoordinator.shared.handle(plus)
        XCTAssertTrue(reply.succeeded)
        let retry = await WatchWorkoutCoordinator.shared.handle(plus)
        XCTAssertFalse(retry.succeeded)
        _ = try await late.perform()
        let extended = end.addingTimeInterval(30)
        XCTAssertEqual(rest.rest(startedBy: id)?.endsAt, extended)
        XCTAssertFalse(WorkoutActivityController.adjustRest(sessionID: UUID(), deadline: extended, extend: false, in: context))
        _ = try await WorkoutRestActivityIntent(session: session.id, deadline: extended, extend: false).perform()
        XCTAssertNil(rest.activeRest)
        XCTAssertTrue(session.entries.isEmpty)
    }

    func testOriginalIsLinkedAtomicallyAndEditingTheTemplateDoesNotReplaceIt() throws {
        let (context, session) = try setupSession()
        let original = try XCTUnwrap(WorkoutPrescription.find(session.id, in: context))
        let saved = try SavedWorkout.save(original.read(), in: context, linking: original)
        XCTAssertEqual(original.savedID, saved.id)
        XCTAssertTrue(try saved.matches(original.read()))
        let same = try SavedWorkout.save(original.read(), in: context, linking: original)
        XCTAssertEqual(same.id, saved.id)
        var edited = try saved.read()
        edited.exercises[0].sets[0].reps = 6
        try saved.remember(edited)
        try context.save()
        XCTAssertFalse(try saved.matches(original.read()))
        let copy = try SavedWorkout.save(original.read(), in: context, linking: original)
        XCTAssertNotEqual(copy.id, saved.id)
        XCTAssertEqual(try saved.read().exercises[0].sets[0].reps, 6)
        XCTAssertEqual(try copy.read().exercises[0].sets[0].reps, 8)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SavedWorkout>()), 2)
    }

    func testUpgradeFromV9WithAnActiveNotePreservesItsOriginalPrescription() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("upgrade.store")
        do {
            let schema = Schema(versionedSchema: MarbleSchemaV9.self)
            let store = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
            let saved = try SavedWorkout.save(draft, in: store.mainContext)
            _ = try saved.start(in: store.mainContext)
        }
        let store = try PersistenceController.makeRecoveringContainer(at: url)
        let context = store.mainContext
        let session = try XCTUnwrap(context.fetch(WorkoutSessionQueries.active).first)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SavedWorkout>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<NoteTrainingTarget>()), 4)
        try WorkoutPrescription.recoverActivePlan(in: context)
        try WorkoutPrescription.recoverActivePlan(in: context)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<WorkoutPrescription>()), 1)
        XCTAssertTrue(try XCTUnwrap(GuidedWorkout.cue(for: session, in: context)).allowsQuickLog)
        XCTAssertTrue(WorkoutCommands.finish(session, in: context))
        XCTAssertEqual(try WorkoutPrescription.find(session.id, in: context)?.read().totalSetCount, 4)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SetEntry>()), 0)
    }
}
