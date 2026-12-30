import Foundation
import SwiftData

extension TrainingReader {
    func trend(_ id: UUID) throws -> TrainingAnswer {
        let lift = try exercise(id)
        let title = "\(lift.name) · Strength trend"
        guard lift.metrics.usesWeight && lift.metrics.usesReps else {
            return TrainingAnswer(title, "No strength estimate", "Choose a lift that tracks weight and reps.")
        }
        let assessment = LifterCoaching.progressionAssessment(history: try history(id), exercise: lift, calendar: calendar)
        let days = assessment?.exposures.count ?? 0
        guard let assessment, assessment.verdict != .building else {
            let needed = LifterCoaching.minimumExposuresForVerdict - days
            return TrainingAnswer(title, "Building baseline", "Log \(needed) more training \(needed == 1 ? "day" : "days") with a weighted set of 1–12 reps.")
        }
        let trend = assessment.percentChange
        let direction = abs(trend) < 0.05 ? "Steady" : "\(trend > 0 ? "Up" : "Down") \(number(abs(trend)))%"
        let result = TrainingAnswer(title, direction, "Estimated one-rep max trend over your last \(days) qualifying days.")
        result.days = days
        result.change = trend
        result.exercise = lift.name
        return result
    }

    func weeklyGoal() throws -> TrainingAnswer {
        let target = SharedDefaults.suite.object(forKey: SharedDefaults.Key.weeklySessionTarget) as? Int
            ?? TrainingConsistency.defaultWeeklyTarget
        let snapshot = TrainingConsistency.snapshot(history: try history(), target: target, now: now, calendar: calendar)
        let remaining = max(0, snapshot.target - snapshot.thisWeekSessions)
        let pace = remaining == 0 ? "Goal reached." : "\(remaining) more \(remaining == 1 ? "day" : "days") to reach your goal."
        let streak = snapshot.streakWeeks > 0 ? " Your streak is \(count(snapshot.streakWeeks, "week"))." : ""
        let result = TrainingAnswer("Weekly goal", "\(snapshot.thisWeekSessions) of \(count(snapshot.target, "day"))", pace + streak)
        result.days = snapshot.thisWeekSessions
        result.streak = snapshot.streakWeeks
        result.remaining = remaining
        return result
    }

    func category(_ category: ExerciseCategory) throws -> TrainingAnswer {
        let entries = try history().filter { $0.exercise.category == category }
        guard let last = entries.max(by: PersonalRecords.isChronologicallyBefore) else {
            return TrainingAnswer(category.displayName, "No sets yet", "This uses the category assigned to each exercise.")
        }
        let day = entries.filter { calendar.isDate($0.performedAt, inSameDayAs: last.performedAt) }
        let exercises = Set(day.map(\.exercise.id)).count
        let result = TrainingAnswer("Last trained · \(category.displayName)", date(last.performedAt),
                                    "\(count(day.count, "set")) across \(count(exercises, "exercise")).")
        result.date = last.performedAt
        result.sets = day.count
        return result
    }

    func comparison(_ id: UUID?, period: TrainingPeriod) throws -> TrainingAnswer {
        let lift = try id.map { try exercise($0) }
        let title = "\(lift?.name ?? "Training") · \(period.label)"
        guard period != .all else { throw WorkoutIntentFailure(message: "Choose a period with a previous window to compare.") }
        let range = try period.window(now: now, calendar: calendar)
        let days = calendar.dateComponents([.day], from: range.lowerBound, to: range.upperBound).day ?? 0
        guard days > 0, let prior = calendar.date(byAdding: .day, value: -days, to: range.lowerBound) else {
            throw WorkoutIntentFailure(message: "Choose another comparison period.")
        }
        let history = try history(id, window: prior..<range.upperBound)
        let rows = history.filter { range.contains($0.performedAt) }
        guard let end = calendar.date(byAdding: .day, value: -1, to: range.upperBound),
              let stats = TrendsPeriodComparison.make(history: history, currentEntries: rows, selectedExerciseID: id,
                                                       rangeStart: range.lowerBound, now: end, calendar: calendar)
        else { throw WorkoutIntentFailure(message: "Choose another comparison period.") }
        let unit = WeightUnit(rawValue: SharedDefaults.suite.string(forKey: SharedDefaults.Key.preferredWeightUnit) ?? "") ?? .lb
        let comparator = "the previous \(count(days, "day"))"
        var detail = "\(count(stats.currentSets, "set")) over \(count(stats.currentActiveDays, "day")), compared with \(count(stats.previousSets, "set")) over \(count(stats.previousActiveDays, "day")) in \(comparator)."
        var metric = count(stats.currentSets, "set")
        if let change = stats.volumeChangePercent {
            metric = abs(change) < 0.05 ? "Volume steady" : "Volume \(change > 0 ? "up" : "down") \(number(abs(change)))%"
            detail += " Weighted volume \(number(LifterAnalytics.displayWeight(fromKilograms: stats.currentVolumeKilograms, in: unit))) \(unit.symbol)."
        } else if stats.currentVolumeKilograms > 0 {
            metric = MonthlyReportPhrasing.volumeText(kilograms: stats.currentVolumeKilograms, unit: unit) + " moved"
            detail += " No prior weighted volume to compare."
        }
        let answer = TrainingAnswer(title, metric, detail)
        answer.sets = stats.currentSets
        answer.days = stats.currentActiveDays
        answer.period = period
        answer.change = stats.volumeChangePercent
        answer.exercise = lift?.name
        return answer
    }

    func monthly(previous: Bool) throws -> TrainingAnswer {
        let history = try history()
        let report: MonthlyReport?
        if previous {
            let start = try TrainingPeriod.lastMonth.window(now: now, calendar: calendar).lowerBound
            let events = LifterCoaching.prEvents(history: history, rangeStart: nil, selectedExerciseID: nil, calendar: calendar)
            report = MonthlyReportBuilder.completedMonthReport(history: history, monthStart: start, prEvents: events, calendar: calendar)
        } else {
            report = MonthlyReportBuilder.build(history: history, now: now, calendar: calendar, preferCompletedMonth: false)
        }
        guard let report else {
            return TrainingAnswer(previous ? "Last month" : "This month", "No sets logged", "Choose a different month.")
        }
        var details = "\(count(report.prCount, "record")) in your Progress feed."
        if let delta = report.volumeDeltaPercent, let label = report.comparisonLabel {
            let phrase = abs(delta) < 0.05 ? "steady" : "\(delta > 0 ? "up" : "down") \(number(abs(delta)))%"
            details += " Weighted volume \(phrase) \(label)."
        }
        if let delta = report.sessionsDelta, let comparison = MonthlyReportPhrasing.sessionComparisonPhrase(for: report), delta != 0 {
            details += " \(abs(delta)) \(delta > 0 ? "more" : "fewer") training \(abs(delta) == 1 ? "day" : "days") \(comparison)."
        }
        if let top = report.topMuscleGroups.first { details += " \(top.category.displayName) led with \(count(top.sets, "set"))." }
        let result = TrainingAnswer(report.monthLabel, "\(count(report.sessions, "day")) · \(count(report.sets, "set"))", details)
        result.days = report.sessions
        result.sets = report.sets
        result.change = report.volumeDeltaPercent
        return result
    }

    func nextSet() throws -> TrainingAnswer {
        guard let session = try context.fetch(WorkoutSessionQueries.active).first else {
            return TrainingAnswer("Next set", "No active workout", "Start a planned workout in Marble to follow along.")
        }
        guard let plan = try GuidedWorkout.plan(for: session.id, in: context) else {
            return TrainingAnswer("Free workout", count(session.entries.count, "set") + " logged", "There’s no planned next set.")
        }
        guard plan.sourceSetIDs.indices.contains(plan.cursor) else {
            return TrainingAnswer("Plan complete", count(session.entries.count, "set") + " logged", "Your workout is still active.")
        }
        guard let target = try TrainingTarget.find(id: plan.sourceSetIDs[plan.cursor], in: context) else {
            throw WorkoutIntentFailure(message: "The next set has changed. Review the workout in Marble.")
        }
        let set = target.set
        var parts: [String] = []
        if let weight = set.weight { parts.append(load(weight, set.weightUnit, target.exercise)) }
        if let reps = set.reps { parts.append(count(reps, "rep")) }
        if let distance = set.distance { parts.append(target.exercise.formattedDistanceSummary(distance, unit: set.distanceUnit)) }
        if set.durationSeconds != nil { parts.append("Record the time on your phone.") }
        return TrainingAnswer("Next · Set \(plan.cursor + 1) of \(plan.sourceSetIDs.count)", target.exercise.name,
                              parts.isEmpty ? "One set" : parts.joined(separator: ", "))
    }

    func sprint(_ id: UUID, distance: Double, unit: DistanceUnit, period: TrainingPeriod = .all) throws -> TrainingAnswer {
        let lift = try exercise(id)
        let target = (unit.meters(from: distance) * 10).rounded()
        guard distance > 0, target.isFinite, target > 0 else { throw WorkoutIntentFailure(message: "Enter a positive distance.") }
        let entries = try history(id, period: period).filter {
            guard let value = $0.distance, value > 0 else { return false }
            return ($0.distanceUnit.meters(from: value) * 10).rounded() == target
        }
        let ids = entries.map(\.id)
        let details = try context.fetch(FetchDescriptor<SprintRepDetail>(predicate: #Predicate { ids.contains($0.setEntryID) }))
        let goals = try context.fetch(FetchDescriptor<SprintGoalSnapshot>(predicate: #Predicate { ids.contains($0.setEntryID) }))
        let times = PersonalRecords.sprintTimes(entries: entries,
            sprintGoals: Dictionary(goals.map { ($0.setEntryID, $0) }, uniquingKeysWith: { a, _ in a }),
            sprintDetails: Dictionary(details.map { ($0.setEntryID, $0) }, uniquingKeysWith: { a, _ in a }))
        let title = "\(lift.name) · \(lift.formattedDistanceSummary(distance, unit: unit))"
        let candidates = entries.compactMap { row -> (SetEntry, Int)? in
            guard let tenths = times[row.id], SprintTiming.isPlausible(tenths: tenths) else { return nil }
            return (row, tenths)
        }
        guard let (entry, time) = candidates.min(by: {
            $0.1 == $1.1 ? PersonalRecords.isChronologicallyBefore($1.0, $0.0) : $0.1 < $1.1
        }) else { return TrainingAnswer(title, "No matching sprint", "\(period.label) · Only timed sprint reps count.") }
        let seconds = SprintTiming.seconds(fromTenths: time)
        let answer = TrainingAnswer(title, SprintTiming.text(tenths: time), "\(period.label) · \(date(entry.performedAt))",
                                    spoken: "Fastest \(title), \(number(seconds)) seconds on \(date(entry.performedAt)).", entry: entry)
        answer.period = period
        answer.seconds = seconds
        return answer
    }
}
