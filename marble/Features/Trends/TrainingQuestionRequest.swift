import Foundation
import SwiftData

/// Small, read-only English grammar for the Shortcuts question field and Ask Marble.
/// Match the whole request. An unsupported constraint must never become an all-time record.
struct TrainingQuestionRequest {
    enum Kind {
        case record(ClosedRange<Int>), best(LiftStatistic), last, trend
        case ranking(ExerciseRanking, Int), sessions, totals, weekly, next, monthly, compare
        case atLoad(Double, WeightUnit), category(ExerciseCategory)
    }
    var kind: Kind
    var first = false
    var group: ExerciseCategory?
    var name: String?
    var period: TrainingPeriod = .all

    private static let counts = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight",
                                 "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen",
                                 "sixteen", "seventeen", "eighteen", "nineteen", "twenty"]
    private static func count(_ input: Substring) -> Int? {
        Int(input) ?? counts.firstIndex(of: String(input))
    }

    private static func splitPeriod(_ input: String) -> (String, TrainingPeriod)? {
        var text = input
        let periods = TrainingPeriod.allCases.map { ($0.label.lowercased(), $0) } +
            [("last 7 days", .sevenDays), ("last 4 weeks", .fourWeeks), ("past 30 days", .thirtyDays),
             ("past 90 days", .ninetyDays), ("previous month", .lastMonth), ("past week", .sevenDays),
             ("past seven days", .sevenDays), ("past 7 days", .sevenDays), ("past four weeks", .fourWeeks),
             ("past 4 weeks", .fourWeeks), ("previous week", .lastWeek), ("previous year", .lastYear),
             ("last thirty days", .thirtyDays), ("last ninety days", .ninetyDays), ("year to date", .year)]
        if let (suffix, value) = periods.first(where: { text.hasSuffix(" " + $0.0) }) {
            text.removeLast(suffix.count + 1)
            text = text.replacing(/[ ](?:over|in|during|for)(?: the)?$/, with: "")
            return (text, value)
        }
        return nil
    }

    static func parse(_ input: String) throws -> Self {
        let unsupported = WorkoutIntentFailure(message: "Try “One rep best on squat”, “Most repeated exercise last month” or the question menu.")
        guard input.count <= 240, !input.contains(/\d,\d|(?:^|\s)[−-]\d/) else { throw unsupported }
        var text = input.lowercased().replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: "what's", with: "what is")
            .replacing(/\b(\d+)\s*r\.?m\.?\b/, with: { "\($0.1) rep max" })
            .replacing(/\bpr\b/, with: "record")
            .replacing(/(\d)[–-](\d)/, with: { "\($0.1) to \($0.2)" })
            .replacing(/(\w)-rep\b/, with: { "\($0.1) rep" })
            .replacing(/[,?!]|\.(?!\d)/, with: " ")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        text = text.replacing(/^((hey )?siri )?(ask marble )?((what (is|was)|show me|tell me|check) )?(my )?/, with: "")
        text = text.replacing(/[ ](in|on|from) marble$/, with: "")

        // Resolve a time phrase before matching any exercise. Preserve unknown
        // qualifiers so the lookup cannot accidentally become an all-time PR.
        text = text.replacing(/^(?:over |during |in )?(last month|this month|last week|this week|last year|this year|yesterday|today) (.+)/, with: {
            "\($0.2) \($0.1)"
        })
        let period: TrainingPeriod
        (text, period) = splitPeriod(text) ?? (text, .all)
        func category(_ input: Substring) -> ExerciseCategory? {
            switch input {
            case "leg": return .legs
            case "pull-up bar", "pull up bar": return .bar
            case "shoulder": return .shoulders
            default: return ExerciseCategory(rawValue: String(input))
            }
        }
        if let m = text.wholeMatch(of: /top(?: (\d+|one|two|three|four|five))?(?: (pull[- ]up bar|\w+))? (?:exercises|lifts|movements)(?: by (sets|frequency|days|training days|reps|total reps|volume|weighted volume))?/) {
            let limit = m.1.map { count($0) ?? 0 } ?? 5
            let group = m.2.flatMap(category)
            guard (1...5).contains(limit), m.2 == nil || group != nil else { throw unsupported }
            let metric: ExerciseRanking
            switch m.3 {
            case "days", "training days": metric = .days
            case "reps", "total reps": metric = .reps
            case "volume", "weighted volume": metric = .volume
            default: metric = .sets
            }
            return Self(kind: .ranking(metric, limit), group: group, period: period)
        }
        if let m = text.wholeMatch(of: /(?:most repeated|most frequent|most common) (\w+) (?:exercise|lift)/), let group = category(m.1) {
            return Self(kind: .ranking(.sets, 1), group: group, period: period)
        }
        if let m = text.wholeMatch(of: /how many (\w+) (?:sets|reps) did i (?:do|log)/), let group = category(m.1) {
            return Self(kind: .totals, group: group, period: period)
        }
        switch text {
        case "how many workouts", "how many workouts did i do", "how many workouts did i finish",
             "how many workouts did i complete", "how many times did i work out", "workout count",
             "how many sessions did i complete", "how many times did i train", "completed workouts":
            return Self(kind: .sessions, period: period)
        case "favorite exercise by sets", "most used exercise", "most frequent lift", "what did i train the most",
             "which lift did i do most", "which lift did i do the most", "which exercise did i repeat most", "most repeated exercise", "most frequent exercise", "most common exercise", "most logged exercise",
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
        case "how many days did i work out", "how many training days", "total sets", "total reps", "training totals", "how often did i train", "how many days did i train", "how many sets did i do",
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
        if let m = text.wholeMatch(of: /(?:best|heaviest) (\w+) rep (?:(?:max|record) (?:on|for) )?(.+)/) {
            return try record(m.2, m.1)
        }
        if let m = text.wholeMatch(of: /(?:best|heaviest) (.+?) (?:single|1 rep max)/) {
            return Self(kind: .record(1...1), name: String(m.1), period: period)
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
        if let m = text.wholeMatch(of: /(?:how many (?:sets|reps) (?:did i (?:do for|do on|log for)|of)|how much volume (?:did i do (?:on|for)|for)) (.+?)(?: did i (?:do|log))?/) {
            return Self(kind: .totals, name: String(m.1), period: period)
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
        if let m = text.wholeMatch(of: /(?:when was the last time i (?:did )?|when did i last do )(.+)/), period == .all {
            return Self(kind: .last, name: String(m.1))
        }
        if let m = text.wholeMatch(of: /heaviest (?:set (?:on|for) )?(.+)/) {
            return Self(kind: .best(.heaviest), name: String(m.1), period: period)
        }
        if let m = text.wholeMatch(of: /most reps (?:on|for|of) (.+)/) {
            return Self(kind: .best(.mostReps), name: String(m.1), period: period)
        }
        throw unsupported
    }

    var analysisFocus: AnalysisFocus {
        switch kind {
        case .record, .trend, .atLoad, .best(.heaviest), .best(.estimatedMax): .strength
        case .ranking(.volume, _), .compare: .volume
        case .category, .ranking, .weekly, .sessions: .frequency
        default: .overview
        }
    }

    var analysisCategory: ExerciseCategory? {
        if case .category(let category) = kind { return category }
        return group
    }

    var followUpHint: String {
        switch kind {
        case .ranking: "Try “By days” or “By volume last month”."
        case .monthly: "Try “Last month” or “This month”."
        case .last, .trend: "Try “Five reps” or “Estimated max”."
        default: name == nil ? "Try “Last week” or “Last month”." : "Try “And for five last month?” or “Estimated max”."
        }
    }

    var supportsPeriod: Bool {
        switch kind {
        case .last, .trend, .category, .weekly, .next: false
        default: true
        }
    }

    /// A follow-up is scoped to an explicitly selected answer. No global
    /// “most recent exercise” or conversation state is shared between intents.
    func followUp(_ words: String) throws -> Self {
        let bad = WorkoutIntentFailure(message: "Try a period like “last month”, a rep count or a ranking metric. Start a new question to change exercises.")
        guard words.count <= 120 else { throw bad }
        let phrase = words.lowercased().replacing(/[,?!]/, with: " ")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
            .replacing(/^(?:and |how about |what about |what if )?(?:for )?/, with: "")
        var next = self
        if supportsPeriod, let (base, period) = Self.splitPeriod("followup " + phrase) {
            if case .monthly = kind, ![.month, .lastMonth].contains(period) { throw bad }
            if case .compare = kind, period == .all { throw bad }
            next.period = period
            if base == "followup" { return next }
            let rest = String(base.dropFirst("followup ".count))
            guard Self.splitPeriod("followup " + rest) == nil else { throw bad }
            return try next.followUp(rest)
        }
        if case .ranking(let metric, let limit) = kind {
            switch phrase {
            case "days", "by days", "by training days": next.kind = .ranking(.days, limit)
            case "reps", "by reps", "by total reps": next.kind = .ranking(.reps, limit)
            case "volume", "by volume", "by weighted volume": next.kind = .ranking(.volume, limit)
            case "sets", "by sets": next.kind = .ranking(.sets, limit)
            case "top five", "top 5": next.kind = .ranking(metric, 5)
            default: throw bad
            }
            return next
        }
        guard name != nil else { throw bad }
        next.first = false
        if let m = phrase.wholeMatch(of: /(\w+)(?:(?: to |[–-])(\w+))?(?: reps?)?/),
           let low = Self.count(m.1), let high = Self.count(m.2 ?? m.1), low > 0, low <= high {
            next.kind = .record(low...high)
            return next
        }
        switch phrase {
        case "first achieved", "when did i first hit that", "when did i first do that":
            guard case .record = kind else { throw bad }
            next.first = true
        case "estimated max", "estimated 1rm": next.kind = .best(.estimatedMax)
        case "best single", "logged single": next.kind = .record(1...1)
        case "totals", "training totals": next.kind = .totals
        case "heaviest set": next.kind = .best(.heaviest)
        case "most reps": next.kind = .best(.mostReps)
        default: throw bad
        }
        return next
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
        case .sessions: return try reader.completedSessions(period: period)
        case .ranking(let metric, let limit): return try reader.ranking(period: period, by: metric, limit: limit, category: group)
        case .weekly: return try reader.weeklyGoal()
        case .next: return try reader.nextSet()
        case .monthly: return try reader.monthly(previous: period == .lastMonth)
        case .category(let category): return try reader.category(category)
        case .compare where name == nil: return try reader.comparison(nil, period: period)
        case .totals where name == nil: return try reader.totals(nil, period: period, category: group)
        default: break
        }
        guard let id = exerciseID else { throw WorkoutIntentFailure(message: "Choose the exact exercise.") }
        switch kind {
        case .record(let range): return try reader.record(id, range: range, period: period, first: first)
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
