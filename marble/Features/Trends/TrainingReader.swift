import Foundation
import SwiftData

/// One read path for Progress and App Intents. Never persist an answer or substitute
/// cached Spotlight values when the store is unavailable.
@MainActor
struct TrainingReader {
    let context: ModelContext
    var now = AppEnvironment.now
    var calendar = Calendar.current

    static func current() throws -> Self {
        Self(context: try AppIntentsSupport.resolvedContainer().mainContext)
    }

    func exercise(_ id: UUID) throws -> Exercise {
        guard let exercise = try context.fetch(FetchDescriptor<Exercise>(predicate: #Predicate { $0.id == id })).first
        else { throw WorkoutIntentFailure(message: "That exercise is no longer in your library. Choose another exercise.") }
        return exercise
    }

    func history(_ id: UUID? = nil, period: TrainingPeriod = .all) throws -> [SetEntry] {
        try history(id, window: period.window(now: now, calendar: calendar))
    }

    func history(_ id: UUID?, window range: Range<Date>) throws -> [SetEntry] {
        let start = range.lowerBound, end = range.upperBound
        let predicate: Predicate<SetEntry>
        if let id {
            predicate = #Predicate { $0.exercise.id == id && $0.performedAt >= start && $0.performedAt < end }
        } else {
            predicate = #Predicate { $0.performedAt >= start && $0.performedAt < end }
        }
        return try context.fetch(FetchDescriptor(predicate: predicate))
    }

    func date(_ value: Date) -> String {
        var format = Date.FormatStyle.dateTime.month(.wide).day().year()
        format.timeZone = calendar.timeZone
        format.calendar = calendar
        return value.formatted(format)
    }

    func number(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...2)))
    }

    func count(_ value: Int, _ unit: String) -> String {
        "\(value) \(unit)" + (value == 1 ? "" : "s")
    }

    func load(_ stored: Double, _ unit: WeightUnit, _ lift: Exercise) -> String {
        let input = lift.displayedWeightInput(from: stored) ?? stored
        let each = lift.resistanceTrackingStyle == .singleDumbbellPair ? " each" : ""
        let added = !lift.metrics.weightIsRequired && lift.metrics.usesReps ? " added" : ""
        return "\(number(input)) \(unit == .kg ? "kilograms" : "pounds")\(each)\(added)"
    }

    func performance(_ row: SetEntry) -> String {
        var parts: [String] = []
        if let weight = row.weight, weight > 0 { parts.append(load(weight, row.weightUnit, row.exercise)) }
        if let reps = row.reps { parts.append((parts.isEmpty ? "" : "for ") + count(reps, "rep")) }
        return parts.isEmpty ? SetRowView.performanceText(row) : parts.joined(separator: " ")
    }

    func record(_ id: UUID, range: ClosedRange<Int>, period: TrainingPeriod = .all,
                each: Bool = false, first: Bool = false) throws -> TrainingAnswer {
        let lift = try exercise(id)
        let title = "\(lift.name) · \(RepChoice.label(range))"
        func scoped(_ answer: TrainingAnswer) -> TrainingAnswer {
            answer.exercise = lift.name
            answer.period = period
            answer.requestedReps = RepChoice.label(range)
            return answer
        }
        guard lift.metrics.usesWeight && lift.metrics.usesReps else {
            if lift.metrics.usesReps {
                return scoped(TrainingAnswer(lift.name, "Reps only", "Choose Most reps to check this exercise without a weight."))
            }
            return scoped(TrainingAnswer(lift.name, "No rep records", "Choose an exercise that tracks reps and weight."))
        }
        let entries = try history(id, period: period)
        let winners = LifterCoaching.repWinners(history: entries, exercise: lift, range: range)
        if each {
            guard range.lowerBound > 0, range.upperBound - range.lowerBound < 12 else {
                throw WorkoutIntentFailure(message: "List up to 12 rep counts at a time.")
            }
            let rows = range.map { n in
                let value = winners[n].flatMap { row in row.weight.map { load($0, row.weightUnit, lift) } }
                return "\(count(n, "rep")) — \(value ?? "no set")"
            }
            return scoped(TrainingAnswer(title, period.label, rows.joined(separator: "\n")))
        }
        guard var winner = winners.values.max(by: PersonalRecords.heaviestIsLessThan),
              let reps = winner.reps, let weight = winner.weight else {
            return scoped(TrainingAnswer(title, "No matching set", "\(period.label) · No weighted set in this rep range.",
                                  spoken: "No weighted \(lift.name) set for \(RepChoice.label(range).lowercased()) was logged in this period."))
        }
        let kg = PersonalRecords.kilograms(weight, unit: winner.weightUnit)
        let matches = entries.filter { entry in
            guard entry.reps == reps, let load = entry.weight else { return false }
            return abs(PersonalRecords.kilograms(load, unit: entry.weightUnit) - kg) <= PersonalRecords.weightEpsilon
        }
        if first, let earliest = matches.min(by: PersonalRecords.isChronologicallyBefore) { winner = earliest }
        let when = first ? "First hit" : (matches.count > 1 ? "Last matched" : "Logged")
        let detail = "\(when) \(date(winner.performedAt)) · \(period.label)"
        let suffix = period == .all ? "" : " \(period.label.lowercased())"
        let value = range.lowerBound == range.upperBound
            ? load(winner.weight ?? weight, winner.weightUnit, lift) : performance(winner)
        let words = "Your best \(lift.name) for \(RepChoice.label(range).lowercased())\(suffix) was \(value). \(when) on \(date(winner.performedAt))."
        return scoped(TrainingAnswer(title, SetRowView.performanceText(winner), detail, spoken: words, entry: winner))
    }

    func statistic(_ id: UUID, kind: LiftStatistic, period: TrainingPeriod = .all,
                   weight: Double? = nil, unit: WeightUnit? = nil) throws -> TrainingAnswer {
        let lift = try exercise(id)
        var rows = try history(id, period: period)
        var question = "Heaviest set"
        if kind == .repsAtLoad {
            guard let weight, weight.isFinite, weight > 0, let unit, let stored = lift.storedWeight(from: weight),
                  lift.metrics.usesWeight else { throw WorkoutIntentFailure(message: "Specify a positive weight and its unit for a weighted exercise.") }
            let kg = PersonalRecords.kilograms(stored, unit: unit)
            rows = rows.filter {
                guard let value = $0.weight, value > 0 else { return false }
                return abs(PersonalRecords.kilograms(value, unit: $0.weightUnit) - kg) <= PersonalRecords.loadTolerance
            }
            question = "Most reps at \(load(stored, unit, lift))"
        }
        let records = PersonalRecords.records(for: lift, entries: rows)
        let best: SetEntry?
        switch kind {
        case .heaviest: best = records.heaviestEntry
        case .mostReps, .repsAtLoad:
            if kind == .mostReps { question = "Most reps" }
            best = records.mostRepsEntry
        case .usual:
            let summary = ExerciseEntity(lift, history: rows).usualRange
            return TrainingAnswer("\(lift.name) · Usual range", summary ?? "More sets needed",
                summary == nil ? "Log at least two comparable sets." : "\(period.label) · Based on the latest \(count(min(rows.count, PersonalRecords.usualWindow), "set")).")
        case .estimatedMax:
            let candidates = rows.compactMap { row -> (SetEntry, Double)? in
                guard let value = row.weight, let reps = row.reps, lift.metrics.usesReps, lift.metrics.usesWeight,
                      let kg = LifterAnalytics.estimatedOneRepMaxKilograms(weight: value, unit: row.weightUnit, reps: reps)
                else { return nil }
                return (row, kg)
            }
            guard let (source, kg) = candidates.max(by: {
                $0.1 == $1.1 ? PersonalRecords.isChronologicallyBefore($0.0, $1.0) : $0.1 < $1.1
            }) else {
                return TrainingAnswer(lift.name, "No estimate", "Estimates need a weighted set of 1–12 reps.")
            }
            let unit = source.weightUnit
            let total = LifterAnalytics.displayWeight(fromKilograms: kg, in: unit)
            let step = unit == .kg ? 0.5 : 1.0
            let display = ((lift.displayedWeightInput(from: total) ?? total) / step).rounded() * step
            let value = load(lift.storedWeight(from: display) ?? display, unit, lift)
            let answer = TrainingAnswer("\(lift.name) · Estimated one-rep max", value,
                                  "\(period.label) · Estimated from \(performance(source)) on \(date(source.performedAt)).", entry: source)
            answer.estimatedMaximum = display
            answer.period = period
            return answer
        }
        guard let best else { return TrainingAnswer("\(lift.name) · \(question)", "No matching set", period.label) }
        let answer = TrainingAnswer("\(lift.name) · \(question)", SetRowView.performanceText(best),
                              "\(period.label) · \(date(best.performedAt))",
                              spoken: "\(lift.name). \(question), \(period.label.lowercased()). \(performance(best)) on \(date(best.performedAt)).", entry: best)
        answer.period = period
        return answer
    }

    func lastTime(_ id: UUID) throws -> TrainingAnswer {
        let lift = try exercise(id)
        let all = try history(id)
        let sessions = try context.fetch(FetchDescriptor<WorkoutSession>(
            predicate: #Predicate { $0.entries.contains { $0.exercise.id == id } }))
        let active = Set(sessions.filter(\.isActive).flatMap { $0.entries.map(\.id) })
        let previous = all.filter { !active.contains($0.id) }
        guard let last = previous.max(by: PersonalRecords.isChronologicallyBefore) else {
            return TrainingAnswer(lift.name, "No previous sets", "The current workout is excluded.")
        }
        let session = sessions.first { $0.entries.contains { $0.id == last.id } }
        let rows: [SetEntry]
        if let session {
            let members = Set(session.entries.map(\.id))
            rows = previous.filter { members.contains($0.id) }
        } else {
            let grouped = Set(sessions.flatMap { $0.entries.map(\.id) })
            rows = previous.filter { calendar.isDate($0.performedAt, inSameDayAs: last.performedAt) && !grouped.contains($0.id) }
        }
        let records = PersonalRecords.records(for: lift, entries: rows)
        let best = records.heaviestEntry ?? records.mostRepsEntry ?? last
        let detailID = best.id
        let precision = try context.fetch(FetchDescriptor<SprintRepDetail>(predicate: #Predicate { $0.setEntryID == detailID })).first
        let value = SetRowView.performanceText(best, sprintDetail: precision)
        let text = best.reps == nil ? value : performance(best)
        let same = rows.allSatisfy { $0.weight == best.weight && $0.weightUnit == best.weightUnit && $0.reps == best.reps }
        let heading = session == nil ? "Last logged day" : "Previous workout"
        var detail = "\(date(last.performedAt)) · \(count(rows.count, "set"))"
        if !same && rows.count > 1 {
            detail += best.weight != nil ? " · Heaviest set" : (best.reps == nil ? " · Last set" : " · Most reps")
        }
        let prefix = same && rows.count > 1 && best.reps != nil ? "\(rows.count) sets of " :
            (rows.count > 1 ? "\(rows.count) sets. \(best.weight == nil ? (best.reps == nil ? "Last" : "Most reps") : "Heaviest") set, " : "")
        var speech = "\(lift.name), \(heading.lowercased()), \(date(last.performedAt)). \(prefix)\(text)."
        if let reps = best.reps, reps > 0,
           let top = LifterCoaching.repWinners(history: all, exercise: lift, range: reps...reps)[reps],
           let weight = top.weight {
            let comparison = "Your best for \(count(reps, "rep")) is \(load(weight, top.weightUnit, lift))."
            speech += " " + comparison
            detail += "\n" + comparison
        }
        let result = TrainingAnswer("\(lift.name) · \(heading)", value, detail, spoken: speech, entry: best)
        result.sets = rows.count
        return result
    }
}
