import SwiftData
import XCTest
@testable import marble

@MainActor
final class SetLoggingTests: MarbleTestCase {
    func testUndoRemovesExactlyTheSavedEntryAndPreservesTheReceiptValues() throws {
        let context = makeInMemoryContext()
        let exercise = Exercise(name: "Bench", category: .chest, metrics: .weightAndRepsRequired, defaultRestSeconds: 0)
        let session = WorkoutSession(title: "Today", startedAt: now)
        context.insert(exercise)
        context.insert(session)
        let first = SetEntry(exercise: exercise, performedAt: now, weight: 135, reps: 30, restAfterSeconds: 0)
        let second = SetEntry(exercise: exercise, performedAt: now, weight: 140, reps: 29, restAfterSeconds: 0)
        XCTAssertTrue(WorkoutCommands.commit(first, session: session, in: context))
        XCTAssertTrue(WorkoutCommands.commit(second, session: session, in: context))
        let receipt = LoggedSet(second)
        XCTAssertEqual(session.entries.count, 2)
        try WorkoutCommands.removeLoggedSet(second, from: session, in: context)
        try context.save()
        XCTAssertEqual(session.entries.map(\.id), [first.id])
        XCTAssertEqual(try context.fetch(FetchDescriptor<SetEntry>()).map(\.id), [first.id])
        XCTAssertEqual(receipt.message, "Set logged · 140 lb × 29")
    }

    func testRepeatLatestCopiesWeightAndAttachesSession() {
        let context = makeInMemoryContext()
        let exercise = Exercise(
            name: "Bench",
            category: .chest,
            metrics: .weightAndRepsRequired,
            defaultRestSeconds: 90
        )
        context.insert(exercise)
        let original = SetEntry(
            exercise: exercise,
            performedAt: Date(timeIntervalSince1970: 1_700_000_000),
            weight: 185,
            weightUnit: .lb,
            reps: 5,
            durationSeconds: nil,
            difficulty: 8,
            restAfterSeconds: 90
        )
        context.insert(original)
        let session = WorkoutSession(title: "Today", startedAt: Date(timeIntervalSince1970: 1_700_010_000))
        context.insert(session)
        XCTAssertTrue(context.saveOrRollback())

        let duplicate = SetLogging.repeatLatest(of: original, into: session, in: context)

        XCTAssertNotNil(duplicate)
        XCTAssertNotEqual(duplicate?.id, original.id)
        XCTAssertEqual(duplicate?.weight, 185)
        XCTAssertEqual(duplicate?.reps, 5)
        XCTAssertTrue(session.entries.contains(where: { $0.id == duplicate?.id }))
    }
}
