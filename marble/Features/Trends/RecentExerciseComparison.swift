import SwiftData
import SwiftUI

/// Read just the most recent movement and its two comparable training days.
struct RecentExerciseComparison: View {
    @Query private var latest: [SetEntry]

    init() {
        var query = FetchDescriptor<SetEntry>(sortBy: [SortDescriptor(\.performedAt, order: .reverse)])
        query.fetchLimit = 1
        _latest = Query(query)
    }

    var body: some View {
        if let entry = latest.first {
            TrainingDayComparison(entry: entry)
        }
    }
}

private struct TrainingDayComparison: View {
    @Query private var today: [SetEntry]
    @Query private var previous: [SetEntry]

    init(entry: SetEntry) {
        let id = entry.exercise.id
        let start = Calendar.current.startOfDay(for: entry.performedAt)
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? .distantFuture
        _today = Query(filter: #Predicate<SetEntry> {
            $0.exercise.id == id && $0.performedAt >= start && $0.performedAt < end
        }, sort: \SetEntry.performedAt)
        var query = FetchDescriptor<SetEntry>(predicate: #Predicate { $0.exercise.id == id && $0.performedAt < start },
                                              sortBy: [SortDescriptor(\.performedAt, order: .reverse)])
        query.fetchLimit = 1
        _previous = Query(query)
    }

    var body: some View {
        if let first = today.first {
            VStack(alignment: .leading, spacing: MarbleSpacing.s) {
                Text(first.exercise.name).font(MarbleTypography.sectionTitle)
                ComparisonSetLink(entry: first)
                if let prior = previous.first {
                    PreviousFirstSet(entry: prior, current: first)
                } else {
                    Text("Your baseline. Compare after your next workout with this exercise.")
                        .font(MarbleTypography.rowMeta)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct PreviousFirstSet: View {
    @Query private var first: [SetEntry]
    let current: SetEntry
    init(entry: SetEntry, current: SetEntry) {
        self.current = current
        let id = entry.exercise.id
        let start = Calendar.current.startOfDay(for: entry.performedAt)
        let end = entry.performedAt
        var query = FetchDescriptor<SetEntry>(predicate: #Predicate {
            $0.exercise.id == id && $0.performedAt >= start && $0.performedAt <= end
        }, sortBy: [SortDescriptor(\.performedAt)])
        query.fetchLimit = 1
        _first = Query(query)
    }
    var body: some View {
        if let prior = first.first {
            if let change = FirstSetComparison.change(current: current, previous: prior) {
                Text(change).font(MarbleTypography.rowMeta)
            }
            ComparisonSetLink(entry: prior)
        }
    }
}

enum FirstSetComparison {
    static func change(current: SetEntry, previous: SetEntry) -> String? {
        guard current.exercise.id == previous.exercise.id,
              (current.weight == nil && previous.weight == nil) || current.weightUnit == previous.weightUnit,
              (current.distance == nil && previous.distance == nil) || current.distanceUnit == previous.distanceUnit else { return nil }
        let nowDetail = sprintDetail(current)
        let thenDetail = sprintDetail(previous)
        guard nowDetail?.variantID == thenDetail?.variantID else { return nil }
        let sameLoad = current.weight == previous.weight
        let sameDistance = current.distance == previous.distance
        let sameReps = current.reps == previous.reps
        let nowTime = nowDetail?.durationTenths ?? current.durationSeconds.map { $0 * 10 }
        let thenTime = thenDetail?.durationTenths ?? previous.durationSeconds.map { $0 * 10 }
        if sameLoad, sameDistance, nowTime == thenTime, let reps = current.reps, let prior = previous.reps, reps != prior {
            let count = abs(reps - prior)
            return "\(count) \(reps > prior ? "more" : "fewer") \(count == 1 ? "rep" : "reps") on your first set."
        }
        if sameReps, sameDistance, nowTime == thenTime, let weight = current.weight, let prior = previous.weight, weight != prior {
            let amount = current.exercise.formattedWeightSummary(abs(weight - prior), unit: current.weightUnit)
            return "\(amount) \(weight > prior ? "more" : "less") on your first set."
        }
        if sameLoad, sameReps, sameDistance, let time = nowTime, let prior = thenTime, time != prior {
            let delta = Double(abs(time - prior)) / 10
            return "\(delta.formatted()) s \(time < prior ? "shorter" : "longer") on your first set."
        }
        if sameLoad, sameReps, nowTime == thenTime, let distance = current.distance, let prior = previous.distance, distance != prior {
            let amount = current.exercise.formattedDistanceSummary(abs(distance - prior), unit: current.distanceUnit)
            return "\(amount) \(distance > prior ? "farther" : "shorter") on your first set."
        }
        return sameReps && sameLoad && sameDistance && nowTime == thenTime ? "Your first set matched last time." : nil
    }

    static func sprintDetail(_ entry: SetEntry) -> SprintRepDetail? {
        guard entry.durationSeconds != nil else { return nil }
        let id = entry.id
        return try? entry.modelContext?.fetch(FetchDescriptor<SprintRepDetail>(predicate: #Predicate { $0.setEntryID == id })).first
    }
}

private struct ComparisonSetLink: View {
    let entry: SetEntry
    var body: some View {
        NavigationLink {
            SetDetailView(entry: entry)
        } label: {
            VStack(alignment: .leading) {
                Text(entry.performedAt, format: .dateTime.month().day().year())
                    .font(MarbleTypography.caption)
                Text(SetRowView.performanceText(entry, sprintDetail: FirstSetComparison.sprintDetail(entry)))
                    .font(MarbleTypography.rowSubtitle)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .accessibilityHint("Open the first recorded set on this day")
    }
}
