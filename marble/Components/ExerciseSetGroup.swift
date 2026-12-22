import Foundation
import SwiftData

/// Sets of one exercise, in the order the exercise first appeared.
struct ExerciseSetGroup: Identifiable {
    let exercise: Exercise
    let entries: [SetEntry]

    var id: UUID { exercise.id }

    static func groups(for entries: [SetEntry]) -> [ExerciseSetGroup] {
        var order: [UUID] = []
        var grouped: [UUID: [SetEntry]] = [:]
        for entry in entries where entry.modelContext != nil && !entry.isDeleted {
            if grouped[entry.exercise.id] == nil { order.append(entry.exercise.id) }
            grouped[entry.exercise.id, default: []].append(entry)
        }
        return order.compactMap { id in
            grouped[id].flatMap { sets in sets.first.map { ExerciseSetGroup(exercise: $0.exercise, entries: sets) } }
        }
    }

    static func names(in entries: [SetEntry]) -> String? {
        names(groups(for: entries).map(\.exercise.name))
    }

    /// "Bench Press, Squat + 2 more"
    static func names(_ names: [String]) -> String? {
        guard !names.isEmpty else { return nil }
        let shown = names.prefix(3).joined(separator: ", ")
        return names.count > 3 ? shown + " + \(names.count - 3) more" : shown
    }

    /// "185 lb × 8, 8, 7 · 195 lb × 5". Work measured another way lists each
    /// result and counts consecutive repeats: "3 × 60 m · 8.1s".
    func summary(sprintDetails: [UUID: SprintRepDetail] = [:]) -> String {
        var runs: [(prefix: String, values: [String])] = []
        for entry in entries {
            let plain = entry.distance == nil && entry.durationSeconds == nil
            if plain, let reps = entry.reps {
                let load = entry.weight.map { exercise.formattedWeightSummary($0, unit: entry.weightUnit) + " × " } ?? "Reps "
                if runs.last?.prefix == load { runs[runs.count - 1].values.append("\(reps)") }
                else { runs.append((load, ["\(reps)"])) }
            } else {
                let text = SetRowView.performanceText(entry, sprintDetail: sprintDetails[entry.id])
                if runs.last?.prefix == "", runs.last?.values.first == text { runs[runs.count - 1].values.append(text) }
                else { runs.append(("", [text])) }
            }
        }
        return runs.map { run in
            guard run.prefix.isEmpty else { return run.prefix + run.values.joined(separator: ", ") }
            return run.values.count == 1 ? run.values[0] : "\(run.values.count) × \(run.values[0])"
        }.joined(separator: " · ")
    }
}
