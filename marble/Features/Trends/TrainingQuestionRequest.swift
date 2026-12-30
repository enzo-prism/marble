import Foundation
import SwiftData

/// Small, read-only English grammar for the Shortcuts question field and Ask Marble.
/// Match the whole request. An unsupported constraint must never become an all-time record.
struct TrainingQuestionRequest {
    enum Kind {
        case record(ClosedRange<Int>), best(LiftStatistic), last, trend
        case ranking(ExerciseRanking, Int), totals, weekly, next, monthly, compare
        case atLoad(Double, WeightUnit), category(ExerciseCategory)
    }
    let kind: Kind
    var name: String?
    var period: TrainingPeriod = .all

    private static let counts = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight",
                                 "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen",
                                 "sixteen", "seventeen", "eighteen", "nineteen", "twenty"]
    private static func count(_ input: Substring) -> Int? {
        Int(input) ?? counts.firstIndex(of: String(input))
    }

    static func parse(_ input: String) throws -> Self {
        let unsupported = WorkoutIntentFailure(message: "Try “One rep best on squat”, “Most repeated exercise last month” or the question menu.")
        guard input.count <= 240, !input.contains(/\d,\d|(?:^|\s)[−-]\d/) else { throw unsupported }
        var text = input.lowercased().replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: "what's", with: "what is")
            .replacing(/(\d)[–-](\d)/, with: { "\($0.1) to \($0.2)" })
            .replacing(/(\w)-rep\b/, with: { "\($0.1) rep" })
            .replacing(/[,?!]|\.(?!\d)/, with: " ")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        text = text.replacing(/^((hey )?siri )?(ask marble )?((what (is|was)|show me|tell me|check) )?(my )?/, with: "")
        text = text.replacing(/[ ](in|on|from) marble$/, with: "")

        var period = TrainingPeriod.all
        let periods = TrainingPeriod.allCases.map { ($0.label.lowercased(), $0) } +
            [("last 7 days", .sevenDays), ("last 4 weeks", .fourWeeks), ("past 30 days", .thirtyDays),
             ("past 90 days", .ninetyDays), ("previous month", .lastMonth)]
        if let (suffix, value) = periods.first(where: { text.hasSuffix(" " + $0.0) }) {
            text.removeLast(suffix.count + 1)
            period = value
        }
        switch text {
        case "most repeated exercise", "most frequent exercise", "most common exercise", "most logged exercise",
             "most performed exercise", "most repeated lift", "most popular exercise", "most sets",
             "which exercise did i do most", "which exercise did i do the most", "what exercise did i do the most",
             "what exercise did i do most", "what exercise did i do most often", "what did i do the most", "what did i do most often", "which exercise did i do most often":
            return Self(kind: .ranking(.sets, 1), period: period)
        case "most training days", "which exercise did i do on the most days", "most exercise days":
            return Self(kind: .ranking(.days, 1), period: period)
        case "most total reps", "which exercise had the most reps", "most reps overall":
            return Self(kind: .ranking(.reps, 1), period: period)
        case "most volume", "most weighted volume", "which exercise had the most volume":
            return Self(kind: .ranking(.volume, 1), period: period)
        case "top exercises", "top five exercises", "top 5 exercises":
            return Self(kind: .ranking(.sets, 5), period: period)
        case "training totals", "how often did i train", "how many days did i train", "how many sets did i do",
             "how many reps did i do", "how much did i lift", "total volume", "training volume":
            return Self(kind: .totals, period: period)
        case "weekly goal", "weekly progress", "how many days are left":
            guard period == .all || period == .week else { throw unsupported }
            return Self(kind: .weekly)
        case "next set", "what is next", "next":
            guard period == .all else { throw unsupported }
            return Self(kind: .next)
        case "training summary", "monthly summary":
            guard [.month, .lastMonth, .all].contains(period) else { throw unsupported }
            return Self(kind: .monthly, period: period)
        case "compare training", "compare volume":
            return Self(kind: .compare, period: period == .all ? .fourWeeks : period)
        default: break
        }
        if let m = text.wholeMatch(of: /(?:how many reps did i|most reps (?:on|for)) (.+?) at (\d+(?:\.\d+)?) ?(lb|lbs|pound|pounds|kg|kgs|kilo|kilos|kilogram|kilograms)/),
           let value = Double(m.2), value.isFinite, value > 0 {
            return Self(kind: .atLoad(value, m.3.hasPrefix("k") ? .kg : .lb), name: String(m.1), period: period)
        }
        if let m = text.wholeMatch(of: /when did i last train (.+)/), period == .all,
           let category = ExerciseCategory.allCases.first(where: { $0.displayName.lowercased() == m.1 }) {
            return Self(kind: .category(category))
        }
        if let m = text.wholeMatch(of: /when did i last (?:do |train )?(.+)/), period == .all {
            return Self(kind: .last, name: String(m.1))
        }
        if let m = text.wholeMatch(of: /(?:compare (?:my )?volume (?:on|for)|compare) (.+)/) {
            return Self(kind: .compare, name: String(m.1), period: period == .all ? .fourWeeks : period)
        }
        if let m = text.wholeMatch(of: /usual (?:rep )?range (?:on|for) (.+)/) {
            return Self(kind: .best(.usual), name: String(m.1), period: period)
        }
        func record(_ name: Substring, _ low: Substring, _ high: Substring? = nil) throws -> Self {
            guard let from = count(low), let to = count(high ?? low), from > 0, to >= from else {
                throw WorkoutIntentFailure(message: "Choose a positive rep count or an increasing rep range.")
            }
            return Self(kind: .record(from...to), name: String(name), period: period)
        }
        if let m = text.wholeMatch(of: /(?:estimated (?:one rep |1 rep )?max|estimated 1rm) (?:on|for|in) (.+)/) {
            return Self(kind: .best(.estimatedMax), name: String(m.1), period: period)
        }
        if let m = text.wholeMatch(of: /estimated (.+?) (?:one rep max|1 rep max|1rm)/) {
            return Self(kind: .best(.estimatedMax), name: String(m.1), period: period)
        }
        if let m = text.wholeMatch(of: /(.+?) (?:1rm|best single)/) {
            return Self(kind: .record(1...1), name: String(m.1), period: period)
        }
        if let m = text.wholeMatch(of: /(\w+)(?: to (\w+))? reps? (?:best|record|pr|max) (?:on|for|in) (.+)/) {
            return try record(m.3, m.1, m.2)
        }
        if let m = text.wholeMatch(of: /(\w+)(?: to (\w+))? reps? (.+) (?:best|record|pr|max)/) {
            return try record(m.3, m.1, m.2)
        }
        if let m = text.wholeMatch(of: /(.+?) (\w+)(?: to (\w+))? reps? (?:best|record|pr|max)/) {
            return try record(m.1, m.2, m.3)
        }
        if let m = text.wholeMatch(of: /(?:best |heaviest )?(.+?) (?:for|at) (\w+)(?: to (\w+))? reps?/) {
            return try record(m.1, m.2, m.3)
        }
        if let m = text.wholeMatch(of: /(?:best (?:logged )?single|(?:logged )?1rm) (?:on|for|in) (.+)/) {
            return Self(kind: .record(1...1), name: String(m.1), period: period)
        }
        if let m = text.wholeMatch(of: /(?:how often did i(?: do)?|how many times did i(?: do)?|how many days did i(?: do)?|how many sets of|how many reps of|training totals for|total volume for) (.+?)(?: did i do)?/) {
            return Self(kind: .totals, name: String(m.1), period: period)
        }
        if let m = text.wholeMatch(of: /(?:what did i (?:do for )?|how much did i )?(.+) last time/), period == .all {
            return Self(kind: .last, name: String(m.1))
        }
        if let m = text.wholeMatch(of: /(?:last time (?:on|for)|last) (.+)/), period == .all {
            return Self(kind: .last, name: String(m.1))
        }
        if let m = text.wholeMatch(of: /(?:strength trend for|am i getting stronger (?:at|on)) (.+)/), period == .all {
            return Self(kind: .trend, name: String(m.1))
        }
        if let m = text.wholeMatch(of: /heaviest (?:set (?:on|for) )?(.+)/) {
            return Self(kind: .best(.heaviest), name: String(m.1), period: period)
        }
        if let m = text.wholeMatch(of: /most reps (?:on|for|of) (.+)/) {
            return Self(kind: .best(.mostReps), name: String(m.1), period: period)
        }
        throw unsupported
    }

    /// Exact library names and normalized aliases take precedence. Only offer
    /// partial matches for clarification, never silently substitute another lift.
    func candidates(in reader: TrainingReader) throws -> [Exercise] {
        guard let name else { return [] }
        let all = try reader.context.fetch(FetchDescriptor<Exercise>(sortBy: [SortDescriptor(\.name)]))
        let exact = all.filter { $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame }
        if !exact.isEmpty { return exact }
        let tokens = ExerciseMatcher.normalizedTokens(name)
        guard !tokens.isEmpty else { throw WorkoutIntentFailure(message: "Which exercise did you mean?") }
        let aliases = all.filter { ExerciseMatcher.normalizedTokens($0.name) == tokens }
        if !aliases.isEmpty { return aliases }
        let matches = all.filter { exercise in
            let words = ExerciseMatcher.normalizedTokens(exercise.name)
            return tokens.allSatisfy { words.contains($0) }
        }
        guard matches.count > 1 else {
            let hint = matches.first.map { " Did you mean \($0.name)?" } ?? " Use its full name."
            throw WorkoutIntentFailure(message: "I couldn’t match that exercise.\(hint)")
        }
        return matches
    }

    func answer(using reader: TrainingReader, exerciseID: UUID?) throws -> TrainingAnswer {
        switch kind {
        case .ranking(let metric, let limit): return try reader.ranking(period: period, by: metric, limit: limit)
        case .weekly: return try reader.weeklyGoal()
        case .next: return try reader.nextSet()
        case .monthly: return try reader.monthly(previous: period == .lastMonth)
        case .category(let category): return try reader.category(category)
        case .compare where name == nil: return try reader.comparison(nil, period: period)
        case .totals where name == nil: return try reader.totals(nil, period: period)
        default: break
        }
        guard let id = exerciseID else { throw WorkoutIntentFailure(message: "Choose the exact exercise.") }
        switch kind {
        case .record(let range): return try reader.record(id, range: range, period: period)
        case .compare: return try reader.comparison(id, period: period)
        case .atLoad(let value, let unit):
            return try reader.statistic(id, kind: .repsAtLoad, period: period, weight: value, unit: unit)
        case .last: return try reader.lastTime(id)
        case .trend: return try reader.trend(id)
        case .totals: return try reader.totals(id, period: period)
        case .best(let kind): return try reader.statistic(id, kind: kind, period: period)
        default: throw WorkoutIntentFailure(message: "Choose a different question.")
        }
    }
}
