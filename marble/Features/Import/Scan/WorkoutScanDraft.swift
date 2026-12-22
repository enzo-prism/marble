import Foundation

/// A workout parsed from a photographed / scanned handwritten note, *before* the
/// user reviews it and commits it to the journal.
///
/// These are pure value types with no dependency on Vision, the on-device model,
/// SwiftData, or SwiftUI, so the parsing and mapping logic is fully unit-testable.
/// The flow is: image → OCR text → `ParsedWorkoutDraft` (this) → user review/edit →
/// `WorkoutScanImporter` → `SetEntry`s in the journal.
nonisolated struct ParsedWorkoutDraft: Equatable, Sendable, Codable {
    /// The session date written on the note, if one was recognized. `nil` means
    /// "use now" at import time.
    var performedAt: Date?
    /// Session end from a structured export (`end_time`, or start + Duration).
    /// Handwritten drafts leave this nil and the importer uses the set cascade.
    var endedAt: Date?
    /// Wall-clock length of the session when the source stated one. `nil` for
    /// handwritten pages so the ledger does not invent a sub-second duration
    /// from the order-preservation cascade.
    var durationSeconds: Int?
    /// Workout-level note from the source (Hevy description, Strong Workout Notes).
    var notes: String?
    /// A short human label (a header line on the note, or a default).
    var title: String
    var exercises: [ParsedExerciseDraft]
    /// Provenance: `true` when the on-device model's reading of the text won
    /// `WorkoutDraftArbiter` (including after merging fields from the other
    /// parses); `nil` for the deterministic parse and structured imports.
    /// Optional so drafts encoded before this field existed still decode.
    var interpretedByModel: Bool?

    init(
        performedAt: Date? = nil,
        endedAt: Date? = nil,
        durationSeconds: Int? = nil,
        notes: String? = nil,
        title: String = "Scanned workout",
        exercises: [ParsedExerciseDraft] = [],
        interpretedByModel: Bool? = nil
    ) {
        self.performedAt = performedAt
        self.endedAt = endedAt
        self.durationSeconds = durationSeconds
        self.notes = notes
        self.title = title
        self.exercises = exercises
        self.interpretedByModel = interpretedByModel
    }

    /// Exercises that actually carry at least one set — the only ones worth importing.
    var importableExercises: [ParsedExerciseDraft] {
        exercises.filter { !$0.sets.isEmpty && !$0.trimmedName.isEmpty }
    }

    /// True when there is at least one set worth importing.
    var hasContent: Bool { !importableExercises.isEmpty }

    var totalSetCount: Int { importableExercises.reduce(0) { $0 + $1.sets.count } }
}

nonisolated struct ParsedExerciseDraft: Equatable, Sendable, Identifiable, Codable {
    var id: UUID
    var name: String
    var sets: [ParsedSetDraft]
    /// Review-time import instructions. Parsers leave these at their defaults;
    /// the review model fills them only after the user approves a library match.
    var libraryExerciseID: UUID?
    var createsNewLibraryExercise: Bool
    /// Keep an editable metric visible while its last value is temporarily
    /// blank. Review establishes this once; parsers still infer from values.
    var reviewMetricsProfile: ExerciseMetricsProfile? = nil

    init(
        id: UUID = UUID(),
        name: String,
        sets: [ParsedSetDraft] = [],
        libraryExerciseID: UUID? = nil,
        createsNewLibraryExercise: Bool = false
    ) {
        self.id = id
        self.name = name
        self.sets = sets
        self.libraryExerciseID = libraryExerciseID
        self.createsNewLibraryExercise = createsNewLibraryExercise
    }

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Aggregate metrics profile across the exercise's sets: a metric is "used" when
    /// any set carries a value for it. This becomes the `ExerciseMetricsProfile` for a
    /// newly created `Exercise`, so a bodyweight movement (reps only) doesn't get
    /// mislabeled as requiring a weight, and a timed hold tracks only duration.
    var metricsProfile: ExerciseMetricsProfile {
        if let reviewMetricsProfile { return reviewMetricsProfile }
        let usesWeight = sets.contains { $0.weight != nil }
        let usesReps = sets.contains { $0.reps != nil }
        let usesDistance = sets.contains { $0.distance != nil }
        let usesDuration = sets.contains { $0.durationSeconds != nil }
        // A count-only drill ("Bounds, 2 sets") records completed efforts without
        // asserting any repetitions. Keep reps available for later editing, but
        // do not turn missing information into a required or fabricated value.
        if !usesWeight && !usesReps && !usesDistance && !usesDuration {
            return ExerciseMetricsProfile(weight: .none, reps: .optional, durationSeconds: .none)
        }
        return ExerciseMetricsProfile(
            weight: usesWeight ? .required : .none,
            reps: usesReps ? .required : .none,
            distance: usesDistance ? .required : .none,
            durationSeconds: usesDuration ? .required : .none
        )
    }
}

extension ParsedExerciseDraft {
    @MainActor var reviewSummary: String { "\(trimmedName) · \(reviewPerformance)" }

    /// The sets alone, for a row that already shows the exercise name.
    @MainActor var reviewPerformance: String {
        let count = sets.count
        let base = "\(count) \(count == 1 ? "set" : "sets")"
        guard let first = sets.first else { return base }
        if sets.allSatisfy({ !$0.hasAnyValue }) { return base + " · reps not specified" }
        if let weight = first.weight, first.reps != nil,
           sets.allSatisfy({ $0.weight == weight && $0.weightUnit == first.weightUnit && $0.reps != nil
               && $0.distance == nil && $0.durationSeconds == nil }) {
            let reps = sets.prefix(5).compactMap(\.reps).map(String.init).joined(separator: ", ")
            return "\(weight.formatted()) \(first.weightUnit.symbol) × \(reps)" + (count > 5 ? " … · \(count) sets" : "")
        }
        var groups: [(text: String, count: Int)] = []
        var represented = 0
        for set in sets {
            var metrics: [String] = []
            if let weight = set.weight {
                let reps = set.reps.map { " × \($0)" } ?? ""
                metrics.append("\(weight.formatted()) \(set.weightUnit.symbol)" + reps)
            } else if let reps = set.reps {
                metrics.append("\(reps) reps")
            }
            if let distance = set.distance { metrics.append("\(distance.formatted()) \(set.distanceUnit.symbol)") }
            if let time = set.durationSeconds { metrics.append(DateHelper.formattedDuration(seconds: time)) }
            let text = metrics.isEmpty ? "unspecified" : metrics.joined(separator: " · ")
            if groups.last?.text == text {
                groups[groups.count - 1].count += 1
            } else {
                guard groups.count < 3 else { break }
                groups.append((text, 1))
            }
            represented += 1
        }
        if groups.count == 1, let group = groups.first, group.count == count {
            return base + " · " + group.text + (count > 1 ? " each" : "")
        }
        let description = groups.map { $0.count == 1 ? $0.text : "\($0.count) sets of \($0.text)" }.joined(separator: ", ")
        let remaining = count - represented
        return base + " · " + description + (remaining > 0 ? " · +\(remaining) more" : "")
    }
}

nonisolated struct ParsedSetDraft: Equatable, Sendable, Identifiable, Codable {
    var id: UUID
    var weight: Double?
    var weightUnit: WeightUnit
    var reps: Int?
    /// Distance expressed in `distanceUnit` (matching how `SetEntry` stores it).
    var distance: Double?
    var distanceUnit: DistanceUnit
    var durationSeconds: Int?
    /// Present only on active session targets, never copied to history or saved workouts.
    var positionInExercise: String?
    /// Rest taken after this set, when the source text states one ("90s rest",
    /// "rest 2 min"). `nil` falls back to the exercise's default at import time.
    var restSeconds: Int?
    /// Per-set completion override. `nil` means "use the workout's date" — the
    /// common case; the review screen only materializes a value here when the
    /// user explicitly overrides one set's date or time.
    var performedAt: Date?
    /// RPE from a structured export. `nil` leaves effort unreported.
    var difficulty: Int?
    /// Source note for this set (exercise notes, set notes, drop/failure tag).
    /// Provenance is composed at import time, not here.
    var notes: String?

    init(
        id: UUID = UUID(),
        weight: Double? = nil,
        weightUnit: WeightUnit = .lb,
        reps: Int? = nil,
        distance: Double? = nil,
        distanceUnit: DistanceUnit = .meters,
        durationSeconds: Int? = nil,
        restSeconds: Int? = nil,
        performedAt: Date? = nil,
        difficulty: Int? = nil,
        notes: String? = nil
    ) {
        self.id = id
        self.weight = weight
        self.weightUnit = weightUnit
        self.reps = reps
        self.distance = distance
        self.distanceUnit = distanceUnit
        self.durationSeconds = durationSeconds
        self.restSeconds = restSeconds
        self.performedAt = performedAt
        self.difficulty = difficulty
        self.notes = notes
    }

    var hasAnyValue: Bool {
        weight != nil || reps != nil || distance != nil || durationSeconds != nil
    }
}
