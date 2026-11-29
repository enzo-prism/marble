#if DEBUG
import Foundation

/// Exercises the provider review without using the simulator's private Health store.
struct ImportReviewFixture: WorkoutImportProvider {
    let source = ImportSource.appleHealth
    func authorizationStatus() async -> ImportAuthorizationStatus { .authorized }
    func authorize() async throws {}
    func fetchWorkouts(in range: ClosedRange<Date>?) async throws -> [WorkoutImportRecord] {
        let origins = ["Garmin", "Strava", "Apple Watch"]
        return origins.enumerated().compactMap { index, origin in
            let date = AppEnvironment.now.addingTimeInterval(-Double(index + 1) * 86_400)
            guard range?.contains(date) != false else { return nil }
            return WorkoutImportRecord(source: source, externalID: "fixture-\(index)", date: date,
                                       title: "Running", kind: .running, distanceMeters: 5000,
                                       durationSeconds: 1800, originName: origin)
        }
    }
}
#endif
