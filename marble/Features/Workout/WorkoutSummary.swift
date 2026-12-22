import Foundation
import SwiftData

/// Facts for the finish screen, read once after a workout ends.
struct WorkoutSummary {
    struct Record: Identifiable {
        let id: UUID
        let text: String
    }

    let setCount: Int
    let duration: String?
    let volume: String?
    let records: [Record]
    let comparison: String?

    static let maximumRecords = 3

    @MainActor
    static func make(for session: WorkoutSession, in context: ModelContext) -> WorkoutSummary {
        let entries = session.orderedEntries
        let kilograms = volume(of: entries)
        let unit = entries.last { $0.weight != nil }?.weightUnit ?? WorkoutCommands.preferredWeightUnit ?? .lb
        return WorkoutSummary(
            setCount: entries.count,
            duration: session.recordedDurationText,
            volume: kilograms > 0 ? MonthlyReportPhrasing.volumeText(kilograms: kilograms, unit: unit) : nil,
            records: records(in: entries, context: context),
            comparison: previousSession(before: session, in: context).flatMap {
                comparison(currentKilograms: kilograms, currentSets: entries.count,
                           previousKilograms: volume(of: $0.entries), previousSets: $0.entries.count,
                           previousDate: $0.startedAt, unit: unit)
            }
        )
    }

    /// Same name and at least half the exercises. Generic titles such as
    /// "Today's Workout" would otherwise compare legs with chest.
    @MainActor
    static func previousSession(before session: WorkoutSession, in context: ModelContext) -> WorkoutSession? {
        let title = session.title
        let start = session.startedAt
        let id = session.id
        let sessions = try? context.fetch(FetchDescriptor<WorkoutSession>(
            predicate: #Predicate { $0.title == title && $0.startedAt < start && $0.endedAt != nil && $0.id != id },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]))
        let exercises = Set(session.entries.map(\.exercise.id))
        return sessions?.first { previous in
            let shared = exercises.intersection(previous.entries.map(\.exercise.id)).count
            return shared > 0 && shared * 2 >= exercises.count
        }
    }

    static func comparison(currentKilograms: Double, currentSets: Int, previousKilograms: Double,
                           previousSets: Int, previousDate: Date, unit: WeightUnit) -> String {
        let day = previousDate.formatted(.dateTime.month(.abbreviated).day())
        if currentKilograms > 0, previousKilograms > 0 {
            let difference = currentKilograms - previousKilograms
            let text = MonthlyReportPhrasing.volumeText(kilograms: abs(difference), unit: unit)
            if text.hasPrefix("0 ") { return "Same volume as \(day)" }
            return "\(text) \(difference > 0 ? "more" : "less") than \(day)"
        }
        let difference = currentSets - previousSets
        guard difference != 0 else { return "Same number of sets as \(day)" }
        let count = abs(difference)
        return "\(count) \(count == 1 ? "set" : "sets") \(difference > 0 ? "more" : "fewer") than \(day)"
    }

    private static func volume(of entries: [SetEntry]) -> Double {
        entries.reduce(0) { $0 + TrendsPeriodComparison.weightedVolumeKilograms($1) }
    }

    /// One line per exercise: its last record in this workout is its best.
    @MainActor
    private static func records(in entries: [SetEntry], context: ModelContext) -> [Record] {
        // Fastest-time records need the sprint tables, as in the Log. Workouts
        // without a timed distance skip them.
        let hasSprints = entries.contains { $0.durationSeconds != nil && ($0.distance ?? 0) > 0 }
        let goals = hasSprints ? (try? context.fetch(FetchDescriptor<SprintGoalSnapshot>())) ?? [] : []
        let details = hasSprints ? (try? context.fetch(FetchDescriptor<SprintRepDetail>())) ?? [] : []
        let goalsByEntry = Dictionary(goals.map { ($0.setEntryID, $0) }, uniquingKeysWith: { first, _ in first })
        let detailsByEntry = Dictionary(details.map { ($0.setEntryID, $0) }, uniquingKeysWith: { first, _ in first })
        return ExerciseSetGroup.groups(for: entries).compactMap { group in
            let history = WorkoutCommands.history(for: group.exercise.id, in: context)
            let badges = PersonalRecords.badges(for: history, sprintTimes: PersonalRecords.sprintTimes(
                entries: history, sprintGoals: goalsByEntry, sprintDetails: detailsByEntry))
            guard let best = group.entries.last(where: { badges[$0.id] != nil }), let badge = badges[best.id] else { return nil }
            let performance = SetRowView.performanceText(best, sprintDetail: detailsByEntry[best.id])
            return Record(id: best.id, text: "\(group.exercise.name) · \(performance) · \(badge.shortTitle)")
        }
    }
}
