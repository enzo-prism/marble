import Foundation
import SwiftData

nonisolated enum ImportOutcome: Sendable, Equatable {
    case imported(setCount: Int)
    case alreadyImported
}

nonisolated enum WorkoutImporterError: LocalizedError, Equatable {
    case saveFailed

    var errorDescription: String? {
        switch self {
        case .saveFailed:
            return "Imported workouts could not be saved."
        }
    }
}

enum WorkoutImporter {
    struct Summary: Sendable, Equatable {
        var importedWorkouts: Int = 0
        var savedSessionID: UUID?
        var importedSets: Int = 0
        var skipped: Int = 0
        /// Exercises the import had to create because no library row matched.
        ///
        /// Reported so the caller can refresh Spotlight and the parameterised
        /// Siri phrases *now* rather than at the next cold launch — the defect
        /// where "Log a set of <imported exercise>" wouldn't resolve until the
        /// app was relaunched. Counted, not named: the caller only needs to know
        /// whether the library changed shape.
        var createdExercises: Int = 0
    }

    /// How many rows the exercise library holds right now. Cheap (`fetchCount`
    /// never materialises the objects) and the honest way to detect creations
    /// without threading a mutable counter through every resolver call site.
    static func exerciseCount(in context: ModelContext) -> Int {
        (try? context.fetchCount(FetchDescriptor<Exercise>())) ?? 0
    }

    static func alreadyImported(_ record: WorkoutImportRecord, in context: ModelContext) throws -> Bool {
        let key = ImportedWorkout.deduplicationKey(source: record.source, externalID: record.externalID)
        var descriptor = FetchDescriptor<ImportedWorkout>(
            predicate: #Predicate<ImportedWorkout> { $0.deduplicationKey == key }
        )
        descriptor.fetchLimit = 1
        return !(try context.fetch(descriptor)).isEmpty
    }

    static func importWorkout(_ record: WorkoutImportRecord, in context: ModelContext) throws -> ImportOutcome {
        if try alreadyImported(record, in: context) {
            return .alreadyImported
        }
        let entries = try WorkoutImportMapper.makeSetEntries(for: record, in: context)
        let log = ImportedWorkout(
            source: record.source,
            externalID: record.externalID,
            title: record.title,
            workoutDate: record.date,
            setsImported: entries.count,
            kind: record.kind,
            originName: record.originName,
            sourceAppName: record.sourceAppName,
            deviceName: record.deviceName,
            distanceMeters: record.distanceMeters,
            durationSeconds: record.durationSeconds,
            calories: record.calories,
            averageHeartRate: record.averageHeartRate,
            maxHeartRate: record.maxHeartRate,
            elevationAscendedMeters: record.elevationAscendedMeters,
            isIndoor: record.isIndoor
        )
        context.insert(log)
        // Link the journal entries back to their ledger row so the journal can
        // badge imported sets and expand the full workout detail.
        for entry in entries {
            entry.importedWorkout = log
        }
        return .imported(setCount: entries.count)
    }

    /// Checkpoint unrelated edits, then own the entire import mutation scope.
    /// Disabling autosave prevents partial batches from reaching disk before a
    /// later lookup fails. Restore the caller's autosave setting on every exit.
    static func transaction<T>(in context: ModelContext, operation: () throws -> T) throws -> T {
        if context.hasChanges { try context.save() }
        let previousAutosave = context.autosaveEnabled
        context.autosaveEnabled = false
        var completed = false
        defer {
            if !completed { context.rollback() }
            context.autosaveEnabled = previousAutosave
        }
        let result = try operation()
        completed = true
        return result
    }

    static func importRecords(
        _ records: [WorkoutImportRecord],
        in context: ModelContext,
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) throws -> Summary {
        try importRecords(records, in: context, afterRecord: nil, save: save)
    }

    /// Explicit fault-injection overload keeps the production trailing save
    /// closure unambiguous under Swift's forward closure matching rules.
    static func importRecords(
        _ records: [WorkoutImportRecord],
        in context: ModelContext,
        afterRecord: (() throws -> Void)?,
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) throws -> Summary {
        try transaction(in: context) {
            try stageRecords(records, in: context, save: save, afterRecord: afterRecord)
        }
    }

    private static func stageRecords(
        _ records: [WorkoutImportRecord], in context: ModelContext,
        save: (ModelContext) throws -> Void, afterRecord: (() throws -> Void)?
    ) throws -> Summary {
        var summary = Summary()
        let exercisesBefore = exerciseCount(in: context)
        var seenKeys = Set<String>(minimumCapacity: records.count)
        for record in records {
            let key = ImportedWorkout.deduplicationKey(source: record.source, externalID: record.externalID)
            guard seenKeys.insert(key).inserted else {
                summary.skipped += 1
                continue
            }
            switch try importWorkout(record, in: context) {
            case .imported(let count):
                summary.importedWorkouts += 1
                summary.importedSets += count
            case .alreadyImported:
                summary.skipped += 1
            }
            try afterRecord?()
        }
        do {
            try save(context)
        } catch {
            context.rollback()
            throw WorkoutImporterError.saveFailed
        }
        // After the save, so a rolled-back import can never claim it grew the
        // library.
        summary.createdExercises = max(0, exerciseCount(in: context) - exercisesBefore)
        return summary
    }
}
