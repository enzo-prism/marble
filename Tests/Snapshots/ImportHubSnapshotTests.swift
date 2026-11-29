import SwiftUI
import XCTest
@testable import marble

@MainActor
final class ImportHubSnapshotTests: SnapshotTestCase {
    func testSourceChooser() {
        let view = ImportView(providers: [ImportReviewFixture()])
            .modelContainer(SnapshotFixtures.makeContainer())
        assertSnapshot(view, named: "WorkoutSources")
    }

    func testFileReview() async {
        await snapshotReview(records: [
            WorkoutImportRecord(source: .strava, externalID: "tcx-sample", date: SnapshotFixtures.now,
                                title: "Cycling", kind: .cycling, distanceMeters: 25000, durationSeconds: 3600)
        ], name: "FileReview")
    }

    func testEmptyHealthReview() async {
        await snapshotReview(records: [], name: "EmptyHealth")
    }

    func testFailedHealthReview() async {
        await snapshotReview(records: [], name: "FailedHealth", fails: true)
    }

    private func snapshotReview(records: [WorkoutImportRecord], name: String, fails: Bool = false) async {
        let container = SnapshotFixtures.makeContainer()
        let provider: WorkoutImportProvider
        let route: WorkoutImportRoute
        if records.isEmpty {
            provider = SnapshotHealthProvider(fails: fails)
            route = .health
        } else {
            provider = TCXWorkoutFile(source: .strava, filename: "Sunday ride.tcx", records: records)
            route = .strava
        }
        let model = ImportViewModel(providers: [provider])
        await model.refreshStatus()
        await model.fetch(provider.source, into: container.mainContext)
        if let first = records.first { model.toggle(first) }
        let view = NavigationStack { WorkoutSourceReview(route: route, provider: provider, viewModel: model) }
            .modelContainer(container)
        assertSnapshot(view, named: name)
    }
}

private struct SnapshotHealthProvider: WorkoutImportProvider {
    let source: ImportSource = .appleHealth
    let fails: Bool
    func authorizationStatus() async -> ImportAuthorizationStatus { .authorized }
    func authorize() async throws {}
    func fetchWorkouts(in range: ClosedRange<Date>?) async throws -> [WorkoutImportRecord] {
        if fails { throw HealthKitImportError.unavailable }
        return []
    }
}
