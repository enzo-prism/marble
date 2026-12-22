import SwiftData
import XCTest
@testable import marble

@MainActor
final class LogDaySectionTests: MarbleTestCase {
    func testDaysSplitIntoWorkoutsAndFoldSetsByExercise() {
        let context = makeInMemoryContext()
        let bench = Exercise(name: "Bench", category: .chest, metrics: .weightAndRepsRequired, defaultRestSeconds: 60)
        let row = Exercise(name: "Row", category: .back, metrics: .weightAndRepsRequired, defaultRestSeconds: 60)
        context.insert(bench)
        context.insert(row)
        func set(_ exercise: Exercise, _ offset: TimeInterval, reps: Int) -> SetEntry {
            let entry = SetEntry(exercise: exercise, performedAt: now.addingTimeInterval(offset), weight: 100, reps: reps, restAfterSeconds: 60)
            context.insert(entry)
            return entry
        }
        let first = set(bench, 0, reps: 8), second = set(bench, 60, reps: 7), third = set(row, 120, reps: 10)
        let loose = set(bench, 180, reps: 5), yesterday = set(row, -86_400, reps: 9)
        let session = WorkoutSession(title: "Push", startedAt: now, entries: [first, second, third])
        context.insert(session)

        let days = LogDaySection.make(entries: [loose, third, second, first, yesterday], sessions: [session])
        XCTAssertEqual(days.count, 2)
        XCTAssertEqual(days[0].blocks.map(\.session?.title), [nil, "Push"])
        XCTAssertEqual(days[0].blocks[0].setCount, 1)
        XCTAssertEqual(days[0].blocks[1].exercises.map(\.group.exercise.name), ["Bench", "Row"], "A workout reads in the order it was trained")
        XCTAssertEqual(days[0].blocks[1].exercises[0].group.entries.map(\.reps), [8, 7], "Sets read in the order they were done")
        XCTAssertEqual(days[1].blocks.map(\.setCount), [1])

        let rowIDs = days[0].blocks[1].exercises.map(\.id)
        let fourth = set(bench, 200, reps: 6)
        session.entries.append(fourth)
        let updated = LogDaySection.make(entries: [fourth, loose, third, second, first], sessions: [session])
        XCTAssertEqual(Set(updated[0].blocks[0].exercises.map(\.id)), Set(rowIDs), "An open exercise stays open as sets are added")
    }
}
