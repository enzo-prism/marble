import Foundation
import SwiftUI
import SwiftData

@Observable
@MainActor
final class ImportViewModel {
    typealias ImportHandler = ([WorkoutImportRecord], ModelContext) async throws -> WorkoutImporter.Summary

    struct SourceState {
        var status: ImportAuthorizationStatus = .notDetermined
        var records: [WorkoutImportRecord] = []
        var alreadyImported: Set<String> = []
        var possibleMatches: Set<String> = []
        var newRecords: [WorkoutImportRecord] {
            records.filter { !alreadyImported.contains($0.externalID) && !possibleMatches.contains($0.externalID) }
        }
        var isFetching = false
        var errorMessage: String?
        /// Whether a fetch has completed at least once, so the UI can tell
        /// "no workouts found" apart from "not loaded yet".
        var hasLoaded = false
    }

    private(set) var states: [ImportSource: SourceState] = [:]
    private(set) var selection: Set<String> = []
    private(set) var isImporting = false
    var lastSummary: WorkoutImporter.Summary?
    var importErrorMessage: String?

    private let providers: [ImportSource: WorkoutImportProvider]
    private let originFilter: String?
    private let importHandler: ImportHandler

    init(
        providers: [WorkoutImportProvider],
        originFilter: String? = nil,
        importHandler: @escaping ImportHandler = { records, context in
            try WorkoutImporter.importRecords(records, in: context)
        }
    ) {
        var map: [ImportSource: WorkoutImportProvider] = [:]
        var initialStates: [ImportSource: SourceState] = [:]
        for provider in providers {
            map[provider.source] = provider
            initialStates[provider.source] = SourceState()
        }
        self.originFilter = originFilter
        self.providers = map
        self.states = initialStates
        self.importHandler = importHandler
    }

    var sources: [ImportSource] { providers.keys.sorted { $0.rawValue < $1.rawValue } }

    func provider(for source: ImportSource) -> WorkoutImportProvider? { providers[source] }

    func refreshStatus() async {
        for source in sources {
            guard let provider = providers[source] else { continue }
            let status = await provider.authorizationStatus()
            states[source]?.status = status
        }
    }

    func connect(_ source: ImportSource) async {
        guard let provider = providers[source] else { return }
        states[source]?.errorMessage = nil
        do {
            try await provider.authorize()
            await refreshStatus()
        } catch {
            states[source]?.errorMessage = error.localizedDescription
        }
    }

    func disconnect(_ source: ImportSource) async {
        if let strava = providers[source] as? StravaProvider {
            strava.disconnect()
        }
        states[source] = SourceState()
        pruneSelection()
        lastSummary = nil
        importErrorMessage = nil
        await refreshStatus()
    }

    func fetch(_ source: ImportSource, into context: ModelContext, lookbackDays: Int = 30) async {
        guard let provider = providers[source] else { return }
        guard states[source]?.isFetching != true else { return }
        states[source]?.isFetching = true
        states[source]?.errorMessage = nil
        defer {
            states[source]?.isFetching = false
            pruneSelection()
        }
        let now = AppEnvironment.now
        let range: ClosedRange<Date>? = lookbackDays > 0
            ? (now.addingTimeInterval(-Double(lookbackDays) * 86_400)...now)
            : nil
        do {
            let fetched: [WorkoutImportRecord]
            if let health = provider as? HealthKitWorkoutProvider {
                fetched = try await health.fetchWorkouts(in: range, origin: originFilter)
            } else {
                fetched = try await provider.fetchWorkouts(in: range)
            }
            let records = originFilter.map { origin in fetched.filter { $0.originName == origin } } ?? fetched
            let sourceRaw = source.rawValue
            var descriptor = FetchDescriptor<ImportedWorkout>(predicate: #Predicate { $0.sourceRaw == sourceRaw })
            descriptor.propertiesToFetch = [\.externalID]
            let imported = Set(try context.fetch(descriptor).map(\.externalID))
            let possible = try Self.possibleMatches(for: records, excluding: imported, in: context)
            states[source]?.possibleMatches = possible
            states[source]?.records = records
            states[source]?.alreadyImported = imported
        } catch {
            states[source]?.errorMessage = error.localizedDescription
        }
        states[source]?.hasLoaded = true
    }

    /// Independent services issue different IDs for the same session. A close
    /// time/duration match warrants explicit selection, never an automatic merge.
    private static func possibleMatches(for records: [WorkoutImportRecord], excluding imported: Set<String>,
                                        in context: ModelContext) throws -> Set<String> {
        let dates = records.map(\.date)
        guard let first = dates.min(), let last = dates.max() else { return [] }
        let start = first.addingTimeInterval(-2)
        let end = last.addingTimeInterval(2)
        var query = FetchDescriptor<ImportedWorkout>(predicate: #Predicate { $0.workoutDate >= start && $0.workoutDate <= end })
        query.propertiesToFetch = [\.workoutDate, \.durationSeconds, \.kindRaw]
        let byMinute = Dictionary(grouping: try context.fetch(query)) { Int($0.workoutDate.timeIntervalSince1970 / 60) }
        return Set(records.compactMap { record in
            guard !imported.contains(record.externalID), let duration = record.durationSeconds else { return nil }
            let minute = Int(record.date.timeIntervalSince1970 / 60)
            for bucket in (minute - 1)...(minute + 1) {
                if byMinute[bucket]?.contains(where: { saved in
                    guard let savedDuration = saved.durationSeconds else { return false }
                    return saved.kind == record.kind && abs(saved.workoutDate.timeIntervalSince(record.date)) <= 2
                        && abs(Double(savedDuration) - Double(duration)) <= 5
                }) == true { return record.externalID }
            }
            return nil
        })
    }

    func toggleAllNew(in source: ImportSource) {
        guard let state = states[source], !isImporting, !state.isFetching else { return }
        let available = Set(state.newRecords.map(\.id))
        if available.isSubset(of: selection) {
            selection.removeAll()
        } else {
            selection.formUnion(available)
        }
    }

    func toggle(_ record: WorkoutImportRecord) {
        guard !isImporting, states[record.source]?.alreadyImported.contains(record.externalID) == false else { return }
        if selection.contains(record.id) {
            selection.remove(record.id)
        } else {
            selection.insert(record.id)
        }
    }

    func selectedRecords() -> [WorkoutImportRecord] {
        var result: [WorkoutImportRecord] = []
        for source in sources {
            for record in states[source]?.records ?? [] where selection.contains(record.id) {
                result.append(record)
            }
        }
        return result
    }

    func importSelected(into context: ModelContext) async {
        guard !isImporting else { return }
        let records = selectedRecords()
        guard !records.isEmpty else { return }
        isImporting = true
        defer { isImporting = false }
        importErrorMessage = nil
        lastSummary = nil
        do {
            let summary = try await importHandler(records, context)
            lastSummary = summary
            if summary.importedSets > 0 {
                MarbleHaptics.success()
                ReviewPrompt.consider(after: .importedWorkout)
            } else {
                MarbleHaptics.lightImpact()
            }
            markImported(records)
            selection.removeAll()
            // An import that invented library rows must reach Spotlight and the
            // parameterised Siri phrases now, not at the next cold launch.
            if summary.createdExercises > 0 {
                await ExerciseSpotlightIndex.refreshAfterLibraryChange()
            }
        } catch {
            importErrorMessage = "Couldn’t save the imported workouts. Please try again."
            MarbleHaptics.error()
        }
    }

    private func markImported(_ records: [WorkoutImportRecord]) {
        for record in records {
            states[record.source]?.alreadyImported.insert(record.externalID)
            states[record.source]?.possibleMatches.remove(record.externalID)
        }
    }

    private func pruneSelection() {
        let valid = Set(states.values.flatMap { state in
            state.records.filter { !state.alreadyImported.contains($0.externalID) }.map(\.id)
        })
        selection = selection.intersection(valid)
    }
}
