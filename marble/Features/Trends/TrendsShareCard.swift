import Foundation
import SwiftData
import SwiftUI

/// One row of the Progress Top Exercises card: an exercise ranked by lifetime
/// SetEntry count plus its lifetime personal best.
///
/// PB definition (documented per contract): `PersonalRecords.records(for:entries:)`
/// `.heaviestEntry` — the max-weight set, unit-normalized. Weight and
/// performed-date come from that same set; the date uses
/// `DateHelper.dayLabel`, matching the rest of Trends ("Today",
/// "Yesterday", …), plus the year when the best is from an earlier year.
/// Only exercises with a usable weight PR and date qualify.
struct TrendsShareCardRow: Equatable {
    let exerciseID: UUID
    let exerciseName: String
    let weight: String
    let date: String
    var bestSummary: String { "\(weight) · \(date)" }
}

/// Pure, unit-testable engine behind the Progress first-screen Top Exercises card.
enum TrendsShareCard {
    static let maxRows = 5

    /// The overview card always describes the lifter's whole history. It reads
    /// every SetEntry instead of the Progress range query, so neither the
    /// ranking nor a PB changes with the range chosen in Details.
    static func lifetimeTopExercises(
        in context: ModelContext,
        limit: Int = maxRows,
        now: Date = AppEnvironment.now
    ) -> [TrendsShareCardRow] {
        let entries = (try? context.fetch(FetchDescriptor<SetEntry>())) ?? []
        return topExercises(from: entries, limit: limit, now: now)
    }

    /// Top `limit` exercises with a dated weight PR, ranked by SetEntry count. Ties break alphabetically
    /// (case-insensitive) so the ranking is deterministic.
    static func topExercises(
        from entries: [SetEntry],
        limit: Int = maxRows,
        now: Date = AppEnvironment.now
    ) -> [TrendsShareCardRow] {
        let grouped = Dictionary(grouping: entries) { $0.exercise.id }
        let ranked = grouped.values.sorted { lhs, rhs in
            if lhs.count != rhs.count { return lhs.count > rhs.count }
            let lhsName = lhs.first?.exercise.name ?? ""
            let rhsName = rhs.first?.exercise.name ?? ""
            return lhsName.localizedCaseInsensitiveCompare(rhsName) == .orderedAscending
        }
        return Array(ranked.lazy.compactMap { group -> TrendsShareCardRow? in
            guard let exercise = group.first?.exercise else { return nil }
            let records = PersonalRecords.records(for: exercise, entries: Array(group))
            guard let entry = records.heaviestEntry,
                  let weight = entry.weight, weight.isFinite, weight > 0,
                  entry.performedAt.timeIntervalSinceReferenceDate.isFinite else { return nil }
            return TrendsShareCardRow(
                exerciseID: exercise.id,
                exerciseName: exercise.name,
                weight: exercise.formattedWeightSummary(weight, unit: entry.weightUnit),
                date: bestDateLabel(for: entry.performedAt, now: now)
            )
        }.prefix(max(0, limit)))
    }

    /// Lifetime bests can be years old, and "Mon, Mar 3" would read as this
    /// year, so earlier years show the year instead of the weekday.
    private static func bestDateLabel(for date: Date, now: Date, calendar: Calendar = .current) -> String {
        if calendar.isDate(date, equalTo: now, toGranularity: .year) {
            return DateHelper.dayLabel(for: date, now: now, calendar: calendar)
        }
        return Formatters.dayWithYear.string(from: date)
    }
}

/// Only the ranking and dated personal bests belong on the overview.
struct TrendsShareCardView: View {
    let rows: [TrendsShareCardRow]

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.xl) {
            Text("Top Exercises")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            if rows.isEmpty {
                Text("Log a weighted set to see your personal records here.")
                    .font(MarbleTypography.rowSubtitle)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(Array(rows.enumerated()), id: \.element.exerciseID) { index, row in
                    record(row, rank: index + 1)
                }
            }
        }
        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
        .padding(.horizontal, MarbleSpacing.l)
        .padding(.vertical, MarbleSpacing.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surfaceColor(for: colorScheme), in: .rect(cornerRadius: TrendsLayout.cardRadius))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Trends.TopExercises")
    }

    private func record(_ row: TrendsShareCardRow, rank: Int) -> some View {
        let secondary = Theme.secondaryTextColor(for: colorScheme)
        return HStack(alignment: .firstTextBaseline, spacing: MarbleSpacing.s) {
            Text("\(rank)")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(secondary)
            let name = Text(row.exerciseName)
                .font(MarbleTypography.rowTitle)
                .fixedSize(horizontal: false, vertical: true)
            if dynamicTypeSize >= .xxLarge {
                VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                    name
                    ViewThatFits(in: .horizontal) {
                        Text("PB \(row.bestSummary)").fixedSize()
                        VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                            Text("PB \(row.weight)")
                            Text(row.date)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .font(.subheadline)
                    .foregroundStyle(secondary)
                }
            } else {
                name
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: MarbleSpacing.xxxs) {
                    Text("PB \(row.weight)")
                        .font(.subheadline.weight(.medium).monospacedDigit())
                    Text(row.date)
                        .font(.footnote)
                        .foregroundStyle(secondary)
                }
                .fixedSize()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(rank). \(row.exerciseName)")
        .accessibilityValue("Personal best \(row.weight), \(row.date)")
        .accessibilityIdentifier("Trends.TopExercise.\(rank)")
    }
}
