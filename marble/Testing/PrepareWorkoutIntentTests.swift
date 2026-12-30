#if DEBUG
import AppIntents
import SwiftData

/// Known app-side data for out-of-process tests, following Apple's test-only
/// intent pattern. Never included in Release or discoverable in system UI.
struct PrepareWorkoutIntentTests: AppIntent {
    static let title: LocalizedStringResource = "Prepare Workout Intent Tests"
    static let isDiscoverable = false
    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        guard Bundle.main.object(forInfoDictionaryKey: "MarbleBundleSuffix") as? String == ".validation" else {
            throw WorkoutIntentFailure(message: "Only available in the isolated validation app.")
        }
        // The UI runner launches the isolated app with the empty fixture.
        // Read those identities once. Reseeding would create ambiguous names.
        guard TestHooks.usesPersistentIntentTestStore else {
            throw WorkoutIntentFailure(message: "Launch the isolated system intent test first.")
        }
        let context = try AppIntentsSupport.resolvedContainer().mainContext
        let exercises = try context.fetch(FetchDescriptor<Exercise>())
        guard let bench = exercises.first(where: { $0.name == "Bench Press" }),
              let squat = exercises.first(where: { $0.name == "Squat" }),
              let sprint = exercises.first(where: { $0.name == "Sprint" }) else {
            throw WorkoutIntentFailure(message: "Missing intent test exercises.")
        }
        let values = ["squat": squat.id.uuidString, "bench": bench.id.uuidString, "sprint": sprint.id.uuidString]
        let data = try JSONEncoder().encode(values)
        return .result(value: String(decoding: data, as: UTF8.self))
    }
}
#endif
