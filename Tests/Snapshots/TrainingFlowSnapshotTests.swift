import SwiftData
import SwiftUI
import XCTest
@testable import marble

/// The screens used while training: the live workout, the grouped Log, Add
/// with history, and the goal question on the first receipt.
@MainActor
final class TrainingFlowSnapshotTests: SnapshotTestCase {
    func testLiveWorkoutWithWeeklyPlan() throws {
        let container = SnapshotFixtures.makeContainer()
        let context = container.mainContext
        try seedPlan(in: context)
        let bench = SnapshotFixtures.exercise(named: "Bench Press", in: context)
        let session = WorkoutSession(title: "Push", startedAt: SnapshotFixtures.now)
        context.insert(session)
        for index in 0..<2 {
            let entry = SetEntry(exercise: bench, performedAt: SnapshotFixtures.now.addingTimeInterval(Double(index)),
                                 weight: 185, reps: 8, difficulty: 8, restAfterSeconds: 90)
            context.insert(entry)
            session.entries.append(entry)
        }
        try context.save()
        assertFlow(named: "LiveWorkout_WeeklyPlan", expectedText: ["Workout"]) {
            WorkoutView().modelContainer(container).environment(QuickLogCoordinator())
        }
    }

    func testLogGroupsAWorkoutByExercise() throws {
        let container = SnapshotFixtures.makeContainer()
        try seedFinishedWorkout(in: container.mainContext)
        assertFlow(named: "Log_GroupedWorkout", expectedText: ["Log"]) {
            JournalView().modelContainer(container).environment(QuickLogCoordinator())
                .environment(makeTabSelection(.journal))
        }
    }

    func testAddWithTodaysPlan() throws {
        let container = SnapshotFixtures.makeContainer()
        try seedPlan(in: container.mainContext)
        assertFlow(named: "Add_TodaysPlan", expectedText: ["Add Workout"]) { addView(container) }
    }

    func testAddAfterAWorkout() throws {
        let container = SnapshotFixtures.makeContainer()
        try seedFinishedWorkout(in: container.mainContext)
        assertFlow(named: "Add_LastWorkout", expectedText: ["Add Workout"]) { addView(container) }
    }

    func testFirstReceiptAsksForAGoal() throws {
        let defaults = SharedDefaults.suite
        let key = SharedDefaults.Key.weeklySessionTarget
        let previous = defaults.object(forKey: key)
        defaults.removeObject(forKey: key)
        defer { defaults.set(previous, forKey: key) }
        let container = SnapshotFixtures.makeContainer()
        let session = try seedFinishedWorkout(in: container.mainContext)
        assertFlow(named: "Receipt_FirstWorkout") {
            NavigationStack {
                List { WorkoutReceipt(session: session) }.listStyle(.plain)
            }.modelContainer(container)
        }
    }

    private func assertFlow<V: View>(
        named name: String, expectedText: [String] = [],
        file: StaticString = #filePath, testName: String = #function, line: UInt = #line,
        @ViewBuilder content: () -> V
    ) {
        assertMountedSnapshot(named: name, variants: SnapshotMatrix.variants, expectedText: expectedText,
                              settlingTimeout: 10, file: file, testName: testName, line: line, content: content)
    }

    private func addView(_ container: ModelContainer) -> some View {
        WorkoutTextEntryView(
            viewModel: WorkoutTextEntryViewModel(parser: HeuristicWorkoutScanParser()),
            presentation: .primaryTab, onShowJournal: {}, onShowWorkout: {}, prewarmsModel: false
        )
        .modelContainer(container)
        .environment(QuickLogCoordinator())
    }

    private func seedPlan(in context: ModelContext) throws {
        SnapshotFixtures.seedBase(in: context)
        let weekday = Calendar.current.component(.weekday, from: AppEnvironment.now)
        let today = try XCTUnwrap(Weekday.allCases.first { $0.calendarWeekday == weekday })
        let bench = PlannedSet(order: 0, exercise: SnapshotFixtures.exercise(named: "Bench Press", in: context))
        let push = PlannedSet(order: 1, exercise: SnapshotFixtures.exercise(named: "Push Ups", in: context))
        for plan in try context.fetch(FetchDescriptor<SplitPlan>()) { context.delete(plan) }
        context.insert(SplitPlan(name: "Plan", days: [SplitDay(weekday: today, title: "Push", order: 0, plannedSets: [bench, push])]))
        context.insert(PlannedSetTarget(plannedSetID: bench.id, sets: 3, reps: 8, weight: 185))
        context.insert(PlannedSetTarget(plannedSetID: push.id, sets: 2, reps: 20))
        try context.save()
    }

    @discardableResult
    private func seedFinishedWorkout(in context: ModelContext) throws -> WorkoutSession {
        SnapshotFixtures.seedBase(in: context)
        let bench = SnapshotFixtures.exercise(named: "Bench Press", in: context)
        let squat = SnapshotFixtures.exercise(named: "Squat", in: context)
        let start = SnapshotFixtures.now.addingTimeInterval(-3600)
        let values: [(Exercise, Double, Int)] = [(bench, 185, 8), (bench, 185, 8), (bench, 185, 7), (squat, 225, 5), (squat, 245, 3)]
        let entries = values.enumerated().map { index, value in
            SetEntry(exercise: value.0, performedAt: start.addingTimeInterval(Double(index) * 180), weight: value.1,
                     reps: value.2, difficulty: 8, restAfterSeconds: 90)
        }
        entries.forEach { context.insert($0) }
        let session = WorkoutSession(title: "Full Body", startedAt: start, endedAt: start.addingTimeInterval(2700), entries: entries)
        context.insert(session)
        try context.save()
        return session
    }
}
