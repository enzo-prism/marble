import Foundation
import SwiftData

/// Optional sets, reps and load for one weekly plan row. Refers to its
/// `PlannedSet` by raw UUID because shipped entities must keep their shape.
@Model
final class PlannedSetTarget {
    static let setRange = 1...20
    static let repRange = 1...100

    @Attribute(.unique) var plannedSetID: UUID
    var sets: Int
    var reps: Int?
    /// Stored the way `SetEntry.weight` is, so a dumbbell pair holds both hands.
    var weight: Double?
    var weightUnit: WeightUnit
    var updatedAt: Date

    init(plannedSetID: UUID, sets: Int, reps: Int? = nil, weight: Double? = nil,
         weightUnit: WeightUnit = .lb, updatedAt: Date = Date()) {
        self.plannedSetID = plannedSetID
        self.sets = sets
        self.reps = reps
        self.weight = weight
        self.weightUnit = weightUnit
        self.updatedAt = updatedAt
    }

    static func isValid(sets: Int, reps: Int?, weight: Double?) -> Bool {
        setRange.contains(sets) && (reps.map(repRange.contains) ?? true)
            && (weight.map { $0.isFinite && $0 > 0 && $0 <= 1_000_000 } ?? true)
    }

    /// "3 × 8 at 185 lb"
    func summary(for exercise: Exercise) -> String {
        var text = reps.map { "\(sets) × \($0)" } ?? (sets == 1 ? "1 set" : "\(sets) sets")
        if let weight { text += " at \(exercise.formattedWeightSummary(weight, unit: weightUnit))" }
        return text
    }

    @MainActor
    static func remove(for plannedSetIDs: [UUID], in context: ModelContext) {
        let targets = (try? context.fetch(FetchDescriptor<PlannedSetTarget>(
            predicate: #Predicate { plannedSetIDs.contains($0.plannedSetID) }))) ?? []
        targets.forEach { context.delete($0) }
    }
}
