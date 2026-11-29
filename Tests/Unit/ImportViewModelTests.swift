import SwiftData
import XCTest
@testable import marble

private enum MockImportError: Error { case fetchFailed }

private actor FetchCounter {
    private(set) var count = 0

    func increment() {
        count += 1
    }

    func value() -> Int {
        count
    }
}

private actor ImportCounter {
    private(set) var count = 0

    func increment() {
        count += 1
    }

    func value() -> Int {
        count
    }
}

private struct MockWorkoutImportProvider: WorkoutImportProvider {
    let source: ImportSource
    var status: ImportAuthorizationStatus = .authorized
    var records: [WorkoutImportRecord] = []
    var shouldThrowOnFetch = false
    var fetchDelayNanoseconds: UInt64 = 0
    var fetchCounter: FetchCounter?

    func authorizationStatus() async -> ImportAuthorizationStatus { status }
    func authorize() async throws {}
    func fetchWorkouts(in range: ClosedRange<Date>?) async throws -> [WorkoutImportRecord] {
        await fetchCounter?.increment()
        if fetchDelayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: fetchDelayNanoseconds)
        }
        if shouldThrowOnFetch { throw MockImportError.fetchFailed }
        return records
    }
}

@MainActor
final class ImportViewModelTests: MarbleTestCase {
    private func record(externalID: String, source: ImportSource = .appleHealth, origin: String? = nil, date: Date? = nil) -> WorkoutImportRecord {
        WorkoutImportRecord(
            source: source,
            externalID: externalID,
            date: date ?? now,
            title: "Run",
            kind: .running,
            distanceMeters: 5000,
            durationSeconds: 1800, originName: origin
        )
    }

    func testGarminReviewAndBulkSelectionExcludeOtherSourcesAndSavedWorkouts() async throws {
        let context = makeInMemoryContext()
        let fresh = record(externalID: "a", origin: "Garmin")
        let saved = record(externalID: "b", origin: "Garmin", date: now.addingTimeInterval(-3600))
        let strava = record(externalID: "c", origin: "Strava")
        _ = try WorkoutImporter.importRecords([saved], in: context)
        let provider = MockWorkoutImportProvider(source: .appleHealth, records: [fresh, saved, strava])
        let vm = ImportViewModel(providers: [provider], originFilter: "Garmin")
        await vm.fetch(.appleHealth, into: context)
        XCTAssertEqual(vm.states[.appleHealth]?.records.map(\.externalID), ["a", "b"])
        vm.toggleAllNew(in: .appleHealth)
        XCTAssertEqual(vm.selectedRecords().map(\.externalID), ["a"])
        await vm.fetch(.appleHealth, into: context)
        XCTAssertEqual(vm.selection, [record(externalID: "a", origin: "Garmin").id])
        vm.toggleAllNew(in: .appleHealth)
        XCTAssertTrue(vm.selection.isEmpty)
    }

    func testRefreshStatusReflectsProviderStatus() async {
        let provider = MockWorkoutImportProvider(source: .appleHealth, status: .denied)
        let viewModel = ImportViewModel(providers: [provider])
        await viewModel.refreshStatus()
        XCTAssertEqual(viewModel.states[.appleHealth]?.status, .denied)
    }

    func testFetchPopulatesRecordsAndClearsFetchingFlag() async {
        let context = makeInMemoryContext()
        let provider = MockWorkoutImportProvider(
            source: .appleHealth,
            records: [record(externalID: "a"), record(externalID: "b")]
        )
        let viewModel = ImportViewModel(providers: [provider])

        await viewModel.fetch(.appleHealth, into: context)

        XCTAssertEqual(viewModel.states[.appleHealth]?.records.count, 2)
        XCTAssertEqual(viewModel.states[.appleHealth]?.isFetching, false)
        XCTAssertNil(viewModel.states[.appleHealth]?.errorMessage)
    }

    func testFetchIgnoresReentryWhileFetchIsActive() async {
        let context = makeInMemoryContext()
        let counter = FetchCounter()
        let provider = MockWorkoutImportProvider(
            source: .appleHealth,
            records: [record(externalID: "a")],
            fetchDelayNanoseconds: 80_000_000,
            fetchCounter: counter
        )
        let viewModel = ImportViewModel(providers: [provider])

        let first = Task { await viewModel.fetch(.appleHealth, into: context) }
        await Task.yield()
        let second = Task { await viewModel.fetch(.appleHealth, into: context) }
        await first.value
        await second.value

        let fetchCount = await counter.value()
        XCTAssertEqual(fetchCount, 1)
        XCTAssertEqual(viewModel.states[.appleHealth]?.records.count, 1)
        XCTAssertEqual(viewModel.states[.appleHealth]?.isFetching, false)
    }

    func testFetchFlagsAlreadyImportedRecords() async throws {
        let context = makeInMemoryContext()
        context.insert(
            ImportedWorkout(source: .appleHealth, externalID: "a", title: "Run", workoutDate: now, setsImported: 1)
        )
        try context.save()

        let provider = MockWorkoutImportProvider(
            source: .appleHealth,
            records: [record(externalID: "a"), record(externalID: "b")]
        )
        let viewModel = ImportViewModel(providers: [provider])

        await viewModel.fetch(.appleHealth, into: context)

        let alreadyImported = viewModel.states[.appleHealth]?.alreadyImported ?? []
        XCTAssertTrue(alreadyImported.contains("a"))
        XCTAssertFalse(alreadyImported.contains("b"))
    }

    func testFetchSurfacesErrorAndEmptiesRecords() async {
        let context = makeInMemoryContext()
        let provider = MockWorkoutImportProvider(source: .appleHealth, shouldThrowOnFetch: true)
        let viewModel = ImportViewModel(providers: [provider])

        await viewModel.fetch(.appleHealth, into: context)

        XCTAssertNotNil(viewModel.states[.appleHealth]?.errorMessage)
        XCTAssertEqual(viewModel.states[.appleHealth]?.records.count, 0)
        XCTAssertEqual(viewModel.states[.appleHealth]?.isFetching, false)
    }

    func testImportSelectedPersistsAndClearsSelection() async throws {
        let context = makeInMemoryContext()
        let first = record(externalID: "a")
        let second = record(externalID: "b")
        let provider = MockWorkoutImportProvider(source: .appleHealth, records: [first, second])
        let viewModel = ImportViewModel(providers: [provider])

        await viewModel.fetch(.appleHealth, into: context)
        viewModel.toggle(first)
        viewModel.toggle(second)
        XCTAssertEqual(viewModel.selectedRecords().count, 2)

        await viewModel.importSelected(into: context)

        XCTAssertEqual(viewModel.lastSummary?.importedWorkouts, 2)
        XCTAssertTrue(viewModel.selection.isEmpty)
        XCTAssertNil(viewModel.importErrorMessage)

        let logs = try context.fetch(FetchDescriptor<ImportedWorkout>())
        XCTAssertEqual(logs.count, 2)
        XCTAssertEqual(viewModel.states[.appleHealth]?.alreadyImported, Set(["a", "b"]))
    }

    func testImportSelectedIgnoresReentryWhileImportIsActive() async throws {
        let context = makeInMemoryContext()
        let counter = ImportCounter()
        let only = record(externalID: "a")
        let provider = MockWorkoutImportProvider(source: .appleHealth, records: [only])
        let viewModel = ImportViewModel(providers: [provider]) { records, context in
            await counter.increment()
            try? await Task.sleep(nanoseconds: 80_000_000)
            return try WorkoutImporter.importRecords(records, in: context)
        }

        await viewModel.fetch(.appleHealth, into: context)
        viewModel.toggle(only)

        let first = Task { await viewModel.importSelected(into: context) }
        await Task.yield()
        let second = Task { await viewModel.importSelected(into: context) }
        await first.value
        await second.value

        let importCount = await counter.value()
        XCTAssertEqual(importCount, 1)
        let logs = try context.fetch(FetchDescriptor<ImportedWorkout>())
        XCTAssertEqual(logs.count, 1)
        XCTAssertEqual(viewModel.isImporting, false)
    }

    func testImportSelectedDoesNotMarkRecordsImportedWhenImportFails() async {
        let context = makeInMemoryContext()
        let only = record(externalID: "a")
        let provider = MockWorkoutImportProvider(source: .appleHealth, records: [only])
        let viewModel = ImportViewModel(providers: [provider]) { _, _ in
            throw MockImportError.fetchFailed
        }

        await viewModel.fetch(.appleHealth, into: context)
        viewModel.toggle(only)
        await viewModel.importSelected(into: context)

        XCTAssertEqual(viewModel.states[.appleHealth]?.alreadyImported, Set<String>())
        XCTAssertNotNil(viewModel.importErrorMessage)
        XCTAssertEqual(viewModel.isImporting, false)
    }

    func testAlreadyImportedRecordsAreSkippedOnImport() async throws {
        let context = makeInMemoryContext()
        let only = record(externalID: "a")
        let provider = MockWorkoutImportProvider(source: .appleHealth, records: [only])
        let viewModel = ImportViewModel(providers: [provider])

        await viewModel.fetch(.appleHealth, into: context)
        viewModel.toggle(only)
        await viewModel.importSelected(into: context)
        // Re-fetch + re-select + re-import the same record: it must dedupe, not duplicate.
        await viewModel.fetch(.appleHealth, into: context)
        viewModel.toggle(only)
        await viewModel.importSelected(into: context)

        let logs = try context.fetch(FetchDescriptor<ImportedWorkout>())
        XCTAssertEqual(logs.count, 1)
        XCTAssertTrue(viewModel.selection.isEmpty)
        XCTAssertEqual(viewModel.lastSummary?.importedWorkouts, 1)
    }
}
