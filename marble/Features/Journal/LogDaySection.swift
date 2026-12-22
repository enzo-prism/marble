import Foundation
import SwiftData

/// One day of the Log: workouts first seen newest, sets folded by exercise.
struct LogDaySection: Identifiable {
    let day: Date
    let blocks: [Block]

    var id: Date { day }

    /// The sets of one workout session, or the day's sets logged outside one.
    struct Block: Identifiable {
        let id: String
        let session: WorkoutSession?
        let exercises: [ExerciseRow]

        var setCount: Int { exercises.reduce(0) { $0 + $1.group.entries.count } }
    }

    struct ExerciseRow: Identifiable {
        /// Stable while sets come and go, so an open row stays open.
        let id: String
        let group: ExerciseSetGroup
    }

    /// `entries` arrive newest first. A workout reads in the order it was
    /// trained, like its summary. Other sets stay newest first.
    static func make(entries: [SetEntry], sessions: [WorkoutSession]) -> [LogDaySection] {
        var owners: [UUID: WorkoutSession] = [:]
        for session in sessions {
            for entry in session.entries { owners[entry.id] = session }
        }
        let days = Dictionary(grouping: entries) { DateHelper.startOfDay(for: $0.performedAt) }
        return days.keys.sorted(by: >).map { day in
            var order: [UUID?] = []
            var members: [UUID?: [SetEntry]] = [:]
            for entry in days[day] ?? [] {
                let key = owners[entry.id]?.id
                if members[key] == nil { order.append(key) }
                members[key, default: []].append(entry)
            }
            let blocks = order.map { key in
                let blockID = "\(day.timeIntervalSinceReferenceDate)-\(key?.uuidString ?? "sets")"
                let sets = members[key] ?? []
                return Block(
                    id: blockID,
                    session: sets.first.flatMap { owners[$0.id] },
                    exercises: ExerciseSetGroup.groups(for: key == nil ? sets : sets.reversed()).map { group in
                        ExerciseRow(id: rowID(block: blockID, exercise: group.exercise.id),
                                    group: key == nil ? ExerciseSetGroup(exercise: group.exercise, entries: group.entries.reversed()) : group)
                    }
                )
            }
            return LogDaySection(day: day, blocks: blocks)
        }
    }

    private static func rowID(block: String, exercise: UUID) -> String { "\(block)-\(exercise.uuidString)" }
}
