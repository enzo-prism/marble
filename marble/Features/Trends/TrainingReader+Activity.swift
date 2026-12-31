import Foundation
import SwiftData

/// One row per exercise ID. A day counts once even with multiple sessions.
/// Standalone, imported and saved active sets count just as they do in Progress.
struct TrainingActivity {
    var sets = 0
    var days = Set<Date>()
    var reps = 0
    var kilograms = 0.0

    mutating func include(_ row: SetEntry, calendar: Calendar) {
        sets += 1
        days.insert(calendar.startOfDay(for: row.performedAt))
        if let count = row.reps, count > 0 {
            reps += count
            let volume = TrendsPeriodComparison.weightedVolumeKilograms(row)
            if volume.isFinite && volume > 0 { kilograms += volume }
        }
    }

    func score(_ metric: ExerciseRanking) -> Double {
        switch metric {
        case .sets: Double(sets)
        case .days: Double(days.count)
        case .reps: Double(reps)
        case .volume: (kilograms * 1000).rounded() / 1000
        }
    }

    func populate(_ answer: TrainingAnswer) {
        answer.sets = sets
        answer.days = days.count
        answer.totalReps = reps > 0 ? reps : nil
        answer.volumeKilograms = kilograms > 0 ? kilograms : nil
    }
}

extension TrainingReader {
    /// Same membership and start-date rule as WorkoutHistoryQuery, without pagination.
    func completedSessions(period: TrainingPeriod) throws -> TrainingAnswer {
        let window = try period.window(now: now, calendar: calendar)
        let start = window.lowerBound, end = window.upperBound
        let sessions = try context.fetch(FetchDescriptor<WorkoutSession>(predicate: #Predicate {
            $0.endedAt != nil && $0.startedAt >= start && $0.startedAt < end
        }))
        let days = Set(sessions.map { calendar.startOfDay(for: $0.startedAt) }).count
        let answer = TrainingAnswer("Workout history · \(period.label)", count(sessions.count, "completed workout"),
            "\(count(days, "day")) with completed workouts. Standalone sets and active workouts are excluded.")
        answer.workouts = sessions.count
        answer.days = days
        answer.period = period
        return answer
    }

    private func volumeLabel(_ kilograms: Double) -> String {
        let unit = WeightUnit(rawValue: SharedDefaults.suite.string(forKey: SharedDefaults.Key.preferredWeightUnit) ?? "") ?? .lb
        let value = LifterAnalytics.displayWeight(fromKilograms: kilograms, in: unit)
        return "\(number(value)) \(unit == .kg ? "kilograms" : "pounds") of weighted volume"
    }

    func totals(_ id: UUID?, period: TrainingPeriod, category: ExerciseCategory? = nil) throws -> TrainingAnswer {
        guard id == nil || category == nil else {
            throw WorkoutIntentFailure(message: "Choose either an exercise or a category.")
        }
        let lift = try id.map { try exercise($0) }
        let subject = lift?.name ?? category?.displayName ?? "All exercises"
        var totals = TrainingActivity()
        for row in try history(id, period: period) where category == nil || row.exercise.category == category {
            totals.include(row, calendar: calendar)
        }
        var details = [String]()
        if totals.reps > 0 { details.append(count(totals.reps, "rep")) }
        if totals.kilograms > 0 { details.append(volumeLabel(totals.kilograms)) }
        if details.isEmpty { details.append(totals.sets == 0 ? "No sets logged in this period." : "No reps or weighted volume recorded.") }
        let answer = TrainingAnswer("\(subject) · \(period.label)",
            "\(count(totals.sets, "set")) across \(count(totals.days.count, "day"))",
            details.joined(separator: " · "))
        answer.period = period
        answer.exercise = lift?.name
        totals.populate(answer)
        return answer
    }

    func ranking(period: TrainingPeriod, by metric: ExerciseRanking = .sets, limit: Int = 1,
                 category: ExerciseCategory? = nil) throws -> TrainingAnswer {
        guard (1...5).contains(limit) else { throw WorkoutIntentFailure(message: "Choose one to five exercises.") }
        var groups = [UUID: TrainingActivity]()
        var names = [UUID: String]()
        for row in try history(period: period) {
            let lift = row.exercise
            guard category == nil || lift.category == category else { continue }
            names[lift.id] = lift.name
            groups[lift.id, default: TrainingActivity()].include(row, calendar: calendar)
        }
        let title = [category?.displayName, metric.label, period.label].compactMap { $0 }.joined(separator: " · ")
        let ranked = groups.filter { $0.value.score(metric) > 0 }.sorted { a, b in
            let lhs = a.value.score(metric), rhs = b.value.score(metric)
            if lhs != rhs { return lhs > rhs }
            let order = (names[a.key] ?? "").localizedCaseInsensitiveCompare(names[b.key] ?? "")
            return order == .orderedSame ? a.key.uuidString < b.key.uuidString : order == .orderedAscending
        }
        guard let winner = ranked.first else {
            let reason = groups.isEmpty ? "No sets logged" : metric == .reps ? "No reps logged" : "No weighted volume logged"
            let empty = TrainingAnswer(title, reason, "Try a different period or ranking.")
            empty.period = period
            return empty
        }
        func scoreText(_ value: TrainingActivity) -> String {
            switch metric {
            case .sets: count(value.sets, "set")
            case .days: count(value.days.count, "day")
            case .reps: count(value.reps, "rep")
            case .volume: volumeLabel(value.kilograms)
            }
        }
        func label(_ id: UUID) -> String { names[id] ?? "Exercise" }
        let leaders = ranked.prefix { $0.value.score(metric) == winner.value.score(metric) }
        let scope = [category?.displayName, period.label.lowercased()].compactMap { $0 }.joined(separator: ", ")
        let spoken: String
        let headline: String
        if leaders.count > 1 {
            let names = leaders.prefix(3).map { label($0.key) }.formatted(.list(type: .and))
            let others = leaders.count > 3 ? " and \(leaders.count - 3) others" : ""
            headline = "\(leaders.count) exercises tied"
            spoken = "\(scope). \(names)\(others) tied at \(scoreText(winner.value)) each."
        } else {
            headline = label(winner.key)
            let extra = metric == .days ? count(winner.value.sets, "set") : count(winner.value.days.count, "training day")
            let joining = metric == .days ? "and" : "across"
            spoken = "\(scope.capitalized). \(headline) led with \(scoreText(winner.value)) \(joining) \(extra)."
        }
        let visible = ranked.prefix(min(5, max(limit, leaders.count)))
        var lines = visible.map { item in
            let value = item.value
            let extra = metric == .days ? count(value.sets, "set") : count(value.days.count, "day")
            let prefix = visible.count == 1 ? "" : "\(label(item.key)) · "
            return "\(prefix)\(scoreText(value)) · \(extra)"
        }
        if let last = visible.last {
            let tied = ranked.dropFirst(visible.count).prefix { $0.value.score(metric) == last.value.score(metric) }.count
            if tied > 0 { lines.append("\(tied) more tied at \(scoreText(last.value)).") }
        }
        let answer = TrainingAnswer(title, headline, lines.joined(separator: "\n"),
            spoken: limit > 1 ? "\(title). \(lines.joined(separator: ". "))" : spoken)
        answer.period = period
        answer.leaderCount = leaders.count
        answer.rankingCategory = category
        answer.rankingMetric = metric
        if leaders.count == 1 {
            answer.exercise = headline
            winner.value.populate(answer)
        }
        return answer
    }
}
