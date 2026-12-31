import AppIntents
import Foundation
import SwiftData

nonisolated enum RepChoice: String, AppEnum, CaseIterable {
    case one, two, three, four, five, six, seven, eight, nine, ten, eleven, twelve
    case oneToFive, threeToFive, sixToEight, sixToTwelve, eightToTwelve, twelveToFifteen
    case custom, atLeast, each

    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Rep Count or Range" }
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] {
        [.one: "One", .two: "Two", .three: "Three", .four: "Four", .five: "Five", .six: "Six",
         .seven: "Seven", .eight: "Eight", .nine: "Nine", .ten: "Ten", .eleven: "Eleven", .twelve: "Twelve",
         .oneToFive: "One to five", .threeToFive: "Three to five", .sixToEight: "Six to eight",
         .sixToTwelve: "Six to twelve", .eightToTwelve: "Eight to twelve", .twelveToFifteen: "Twelve to fifteen",
         .custom: "Custom", .atLeast: "At least", .each: "Each rep count"]
    }
    var fixed: ClosedRange<Int>? {
        switch self {
        case .oneToFive: 1...5
        case .threeToFive: 3...5
        case .sixToEight: 6...8
        case .sixToTwelve: 6...12
        case .eightToTwelve: 8...12
        case .twelveToFifteen: 12...15
        case .custom, .atLeast, .each: nil
        case .one: 1...1
        case .two: 2...2
        case .three: 3...3
        case .four: 4...4
        case .five: 5...5
        case .six: 6...6
        case .seven: 7...7
        case .eight: 8...8
        case .nine: 9...9
        case .ten: 10...10
        case .eleven: 11...11
        case .twelve: 12...12
        }
    }

    var label: String {
        if let fixed { return Self.label(fixed) }
        switch self {
        case .atLeast: return "At least"
        case .each: return "Each rep count"
        default: return "Custom range"
        }
    }

    static func label(_ range: ClosedRange<Int>) -> String {
        if range.upperBound == Int.max { return "At least \(range.lowerBound) reps" }
        if range.lowerBound == range.upperBound { return range.lowerBound == 1 ? "1 rep" : "\(range.lowerBound) reps" }
        return "\(range.lowerBound)–\(range.upperBound) reps"
    }

    func bounds(minimum: Int?, maximum: Int?) throws -> ClosedRange<Int> {
        if let fixed { return fixed }
        guard let minimum, minimum > 0 else { throw WorkoutIntentFailure(message: "Choose a positive rep count.") }
        if self == .atLeast { return minimum...Int.max }
        let high = maximum ?? minimum
        guard high >= minimum else { throw WorkoutIntentFailure(message: "Choose an upper limit at least as high as the first count.") }
        if self == .each && high - minimum >= 12 {
            throw WorkoutIntentFailure(message: "Choose up to 12 consecutive rep counts to list.")
        }
        return minimum...high
    }
}

nonisolated enum TrainingPeriod: String, AppEnum, CaseIterable {
    case all, today, yesterday, week, lastWeek, month, lastMonth, sevenDays, fourWeeks, thirtyDays, ninetyDays, year, lastYear
    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Training Period" }
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] {
        [.all: "All time", .today: "Today", .week: "This week", .lastWeek: "Last week", .month: "This month",
         .lastMonth: "Last month", .fourWeeks: "Last four weeks", .thirtyDays: "Last 30 days", .year: "This year",
         .yesterday: "Yesterday", .sevenDays: "Last seven days", .ninetyDays: "Last 90 days", .lastYear: "Last year"]
    }

    var label: String {
        switch self {
        case .all: "All time"
        case .today: "Today"
        case .yesterday: "Yesterday"
        case .sevenDays: "Last seven days"
        case .ninetyDays: "Last 90 days"
        case .lastYear: "Last year"
        case .week: "This week"
        case .lastWeek: "Last week"
        case .month: "This month"
        case .lastMonth: "Last month"
        case .fourWeeks: "Last four weeks"
        case .thirtyDays: "Last 30 days"
        case .year: "This year"
        }
    }

    func window(now: Date, calendar: Calendar) throws -> Range<Date> {
        let today = calendar.startOfDay(for: now)
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) else {
            throw WorkoutIntentFailure(message: "Couldn't determine the training dates.")
        }
        let component: Calendar.Component
        switch self {
        case .all: return Date.distantPast..<tomorrow
        case .today: return today..<tomorrow
        case .week, .lastWeek: component = .weekOfYear
        case .month, .lastMonth: component = .month
        case .year, .lastYear: component = .year
        case .yesterday: component = .day
        case .sevenDays, .fourWeeks, .thirtyDays, .ninetyDays:
            let days = self == .sevenDays ? 7 : self == .fourWeeks ? 28 : self == .thirtyDays ? 30 : 90
            guard let start = calendar.date(byAdding: .day, value: -days, to: tomorrow)
            else { throw WorkoutIntentFailure(message: "Couldn't determine the training dates.") }
            return start..<tomorrow
        }
        guard let start = calendar.dateInterval(of: component, for: today)?.start,
              let prior = calendar.date(byAdding: component, value: -1, to: start)
        else { throw WorkoutIntentFailure(message: "Couldn't determine the training dates.") }
        return [.yesterday, .lastWeek, .lastMonth, .lastYear].contains(self) ? prior..<start : start..<tomorrow
    }
}

nonisolated enum LiftStatistic: String, AppEnum, CaseIterable {
    case heaviest, mostReps, repsAtLoad, estimatedMax, usual
    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Exercise Statistic" }
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] {
        [.heaviest: "Heaviest set", .mostReps: "Most reps", .repsAtLoad: "Most reps at a weight",
         .estimatedMax: "Best estimated one-rep max", .usual: "Usual range"]
    }
}

extension ExerciseCategory: AppEnum {
    nonisolated static var typeDisplayRepresentation: TypeDisplayRepresentation { "Exercise Category" }
    nonisolated static var caseDisplayRepresentations: [Self: DisplayRepresentation] {
        [.chest: "Chest", .back: "Back", .shoulders: "Shoulders", .biceps: "Biceps", .triceps: "Triceps",
         .core: "Core", .quads: "Quads", .hamstrings: "Hamstrings", .calves: "Calves", .legs: "Legs",
         .run: "Run", .power: "Power", .bar: "Pull-up bar exercises", .recover: "Recover", .other: "Other"]
    }
}

/// One suggested phrase parameter, e.g. "five rep bench press". Only the filter
/// survives in a saved shortcut. Never put performance data in its display name.
nonisolated struct RecordPreset: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Favorite Rep Record" }
    static var defaultQuery: RecordPresetQuery { .init() }
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }
    let id: String
    #if SIRI_AI_PREVIEW
    @Property(title: "Favorite record", description: "A favorite lift and exact rep count, without any logged performance.")
    nonisolated(unsafe) var name: String
    #else
    let name: String
    #endif
    var displayRepresentation: DisplayRepresentation { .init(title: "\(name)") }

    init(exerciseID: UUID, name: String, choice: RepChoice) {
        self.id = exerciseID.uuidString + "." + choice.rawValue
        self.name = choice.rawValue.capitalized + " rep " + name
    }

    static func parse(_ id: String) -> (UUID, RepChoice)? {
        let parts = id.split(separator: ".")
        guard parts.count == 2, let uuid = UUID(uuidString: String(parts[0])),
              let choice = RepChoice(rawValue: String(parts[1])), RecordPresetQuery.choices.contains(choice)
        else { return nil }
        return (uuid, choice)
    }
}

nonisolated struct RecordPresetQuery: EntityStringQuery {
    static let choices: [RepChoice] = [.one, .three, .five, .eight, .ten, .twelve]

    @MainActor
    func entities(for identifiers: [String]) async throws -> [RecordPreset] {
        let context = try AppIntentsSupport.resolvedContainer().mainContext
        let exercises = try context.fetch(FetchDescriptor<Exercise>())
        let byID = Dictionary(exercises.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return identifiers.compactMap { key in
            guard let (id, choice) = RecordPreset.parse(key), let lift = byID[id] else { return nil }
            return RecordPreset(exerciseID: id, name: lift.name, choice: choice)
        }
    }

    @MainActor
    func suggestedEntities() async throws -> [RecordPreset] {
        let context = try AppIntentsSupport.resolvedContainer().mainContext
        let exercises = try context.fetch(FetchDescriptor<Exercise>(sortBy: [SortDescriptor(\.name), SortDescriptor(\.id)]))
        let names = Dictionary(grouping: exercises, by: { $0.name.lowercased() })
        return exercises.filter {
            $0.isFavorite && $0.metrics.usesWeight && $0.metrics.usesReps && names[$0.name.lowercased()]?.count == 1
        }.prefix(8).flatMap { lift in
            Self.choices.map { RecordPreset(exerciseID: lift.id, name: lift.name, choice: $0) }
        }
    }

    @MainActor
    func entities(matching string: String) async throws -> [RecordPreset] {
        try await suggestedEntities().filter { $0.name.localizedCaseInsensitiveCompare(string) == .orderedSame }
    }
}
