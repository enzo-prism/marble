import SwiftData
import SwiftUI
import XCTest
@testable import marble

@MainActor
final class WorkoutComposerSnapshotTests: SnapshotTestCase {
    // TextEditor, native navigation chrome and safe-area actions need a real
    // window hierarchy; layer-only capture can omit that chrome entirely.
    private func assertComposerSnapshot<V: View>(
        _ view: V,
        named name: String,
        variants: [SnapshotVariant] = SnapshotMatrix.variants,
        expectedText: [String] = [],
        file: StaticString = #filePath,
        testName: String = #function,
        line: UInt = #line
    ) {
        assertMountedSnapshot(named: name, variants: variants, expectedText: expectedText,
                              settlingTimeout: 10,
                              file: file, testName: testName, line: line) { view }
    }

    private final class DraftStore: WorkoutEntryDraftStoring {
        var value: WorkoutEntryDraft?
        func load() throws -> WorkoutEntryDraft? { value }
        func save(_ draft: WorkoutEntryDraft) throws { value = draft }
        func clear() throws { value = nil }
    }

    func testSavedWorkoutsEmpty() {
        let container = SnapshotFixtures.makeContainer()
        assertComposerSnapshot(SavedWorkoutsView(route: SavedWorkoutRoute(), openSession: {})
            .modelContainer(container), named: "SavedEmpty", expectedText: ["Plans"])
    }

    func testSavedPlanPreview() async {
        let container = SnapshotFixtures.makeContainer()
        let model = WorkoutTextEntryViewModel(initialText: """
        Marble: Strength
        Front squat | 1x5 | 20 kg | 60s | Warm-up
        Front squat | 3x5 | 60 kg | 3 min | Elbows up
        Romanian deadlift | 2x6 | 55 kg | 90s | Soft knees
        """)
        await model.preview(in: container.mainContext)
        assertComposerSnapshot(composer(viewModel: model, container: container),
                               named: "SavedPlanPreview", expectedText: ["Save workout"])
    }

    func testSavedPlanError() {
        let container = SnapshotFixtures.makeContainer()
        let model = WorkoutTextEntryViewModel(initialText: "Marble: Strength\nRow | 3x8 | 80% | 60s")
        model.updateLivePreview()
        assertComposerSnapshot(composer(viewModel: model, container: container), named: "SavedPlanError")
    }

    func testWorkoutComposerEmpty() {
        let container = SnapshotFixtures.makeContainer()
        let context = ModelContext(container)
        SnapshotFixtures.seedBase(in: context)
        let viewModel = WorkoutTextEntryViewModel(parser: HeuristicWorkoutScanParser())

        assertComposerSnapshot(
            composer(viewModel: viewModel, container: container),
            named: "WorkoutComposer_Empty",
            expectedText: ["Add Workout", "Log a set"]
        )
        assertComposerSnapshot(
            composer(viewModel: viewModel, container: container),
            named: "WorkoutComposer_Empty",
            variants: SnapshotMatrix.regularWidthVariants,
            expectedText: ["Add Workout", "Log a set"]
        )
    }

    func testWorkoutComposerLivePreview() {
        let container = SnapshotFixtures.makeContainer()
        let context = ModelContext(container)
        SnapshotFixtures.seedBase(in: context)
        let viewModel = WorkoutTextEntryViewModel(parser: HeuristicWorkoutScanParser())
        viewModel.text = "Bench Press 3x8 @ 185 lb\nFelt strong today"
        viewModel.updateLivePreview()

        assertComposerSnapshot(
            composer(viewModel: viewModel, container: container),
            named: "WorkoutComposer_LivePreview",
            expectedText: ["Add Workout", "Review Workout"]
        )
    }

    func testWorkoutComposerReview() async {
        let container = SnapshotFixtures.makeContainer()
        let context = ModelContext(container)
        SnapshotFixtures.seedBase(in: context)
        let viewModel = WorkoutTextEntryViewModel(parser: HeuristicWorkoutScanParser())
        viewModel.text = "Push day\nBench Press 3x8 @ 185 lb rest 90s\nPlank 3x45s"
        await viewModel.preview(in: context)

        assertComposerSnapshot(
            composer(viewModel: viewModel, container: container),
            named: "WorkoutComposer_Review"
        )
    }

    func testWorkoutComposerNotesNeedReview() async {
        let container = SnapshotFixtures.makeContainer()
        let context = ModelContext(container)
        SnapshotFixtures.seedBase(in: context)
        let viewModel = WorkoutTextEntryViewModel(parser: HeuristicWorkoutScanParser())
        viewModel.text = "Bench Press 3x8 @ 185 lb\nround 2 of 3 felt easy"
        await viewModel.preview(in: context)
        assertComposerSnapshot(composer(viewModel: viewModel, container: container), named: "WorkoutComposer_NotesNeedReview")
    }

    func testWorkoutComposerCountOnlyAndDistanceReview() {
        let container = SnapshotFixtures.makeContainer()
        let viewModel = WorkoutTextEntryViewModel(parser: HeuristicWorkoutScanParser())
        viewModel.startReview(with: ParsedWorkoutDraft(
            performedAt: SnapshotFixtures.now,
            title: "Workout",
            exercises: [
                ParsedExerciseDraft(name: "Straight Leg Speed Bounds", sets: [ParsedSetDraft(), ParsedSetDraft()]),
                ParsedExerciseDraft(name: "Sprints", sets: [ParsedSetDraft(distance: 50), ParsedSetDraft(distance: 50)])
            ]
        ))
        assertComposerSnapshot(composer(viewModel: viewModel, container: container), named: "WorkoutComposer_CountOnlyAndDistanceReview")
    }

    func testWorkoutComposerRecoveredReview() throws {
        let container = SnapshotFixtures.makeContainer()
        let context = ModelContext(container)
        SnapshotFixtures.seedBase(in: context)
        let store = DraftStore()
        let original = WorkoutTextEntryViewModel(parser: HeuristicWorkoutScanParser(), draftStore: store)
        original.startReview(with: ParsedWorkoutDraft(
            performedAt: SnapshotFixtures.now.addingTimeInterval(-86_400),
            title: "Push day",
            exercises: [ParsedExerciseDraft(name: "Bench Press", sets: [ParsedSetDraft(weight: 195, reps: 8)])]
        ))
        // The recovery screen is driven by the same encoded draft as relaunch.
        store.value = try JSONDecoder().decode(WorkoutEntryDraft.self, from: JSONEncoder().encode(XCTUnwrap(store.value)))
        let recovered = WorkoutTextEntryViewModel(parser: HeuristicWorkoutScanParser(), draftStore: store)
        XCTAssertTrue(recovered.hasRestoredDraft)
        XCTAssertEqual(recovered.phase, .review)
        assertComposerSnapshot(
            composer(viewModel: recovered, container: container),
            named: "WorkoutComposer_RecoveredReview"
        )
    }

    func testWorkoutComposerCorrectedWeightAfterRecovery() throws {
        let container = SnapshotFixtures.makeContainer()
        let context = ModelContext(container)
        SnapshotFixtures.seedBase(in: context)
        let store = DraftStore()
        let original = WorkoutTextEntryViewModel(parser: HeuristicWorkoutScanParser(), draftStore: store)
        original.startReview(with: ParsedWorkoutDraft(
            performedAt: SnapshotFixtures.now,
            title: "Push day",
            exercises: [ParsedExerciseDraft(name: "Bench Press", sets: [ParsedSetDraft(weight: 185, reps: 8)])]
        ))
        // A cleared optional number must keep its editor alive long enough to
        // enter the replacement, including across draft persistence.
        original.draft.exercises[0].sets[0].weight = nil
        XCTAssertTrue(original.draft.exercises[0].metricsProfile.usesWeight)
        XCTAssertTrue(original.saveDraftNow())
        store.value = try JSONDecoder().decode(WorkoutEntryDraft.self, from: JSONEncoder().encode(XCTUnwrap(store.value)))
        let recovered = WorkoutTextEntryViewModel(parser: HeuristicWorkoutScanParser(), draftStore: store)
        recovered.resumeDraft(in: context)
        XCTAssertTrue(recovered.draft.exercises[0].metricsProfile.usesWeight)
        recovered.draft.exercises[0].sets[0].weight = 195
        XCTAssertEqual(recovered.draft.exercises[0].sets[0].id, original.draft.exercises[0].sets[0].id)
        assertComposerSnapshot(
            composer(viewModel: recovered, container: container),
            named: "WorkoutComposer_CorrectedWeightAfterRecovery"
        )
    }

    private func composer(
        viewModel: WorkoutTextEntryViewModel,
        container: ModelContainer
    ) -> some View {
        WorkoutTextEntryView(
            viewModel: viewModel,
            presentation: .primaryTab,
            onShowJournal: {},
            onShowWorkout: {},
            prewarmsModel: false
        )
        .modelContainer(container)
        .environment(QuickLogCoordinator())
        // Native date pickers otherwise inherit the runner's regional settings.
        .environment(\.locale, Locale(identifier: "en_US"))
    }
}
