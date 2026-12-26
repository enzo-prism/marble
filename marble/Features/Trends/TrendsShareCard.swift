import Foundation
import SwiftData
import SwiftUI

/// One row of the Progress Top Exercises list: an exercise ranked by lifetime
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
    let displayWeight: String
    let weight: String
    let date: String
    var bestSummary: String { "\(weight) · \(date)" }
}

/// Pure, unit-testable engine behind the Progress first-screen Top Exercises list.
enum TrendsShareCard {
    static let maxRows = 5

    /// The overview always describes the lifter's whole history. It reads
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
            let input = exercise.displayedWeightInput(from: weight) ?? weight
            let number = Formatters.weight.string(from: NSNumber(value: input)) ?? "\(input)"
            let suffix = exercise.resistanceTrackingStyle == .singleDumbbellPair ? " each" : ""
            return TrendsShareCardRow(
                exerciseID: exercise.id,
                exerciseName: exercise.name,
                displayWeight: "\(number) \(entry.weightUnit.symbol)\(suffix)",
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

/// Keep the complete record and date in the spoken value and the exercise sheet.
struct TrendsShareCardView: View {
    let rows: [TrendsShareCardRow]
    let onSelect: (UUID) -> Void
    @Environment(QuickLogCoordinator.self) private var quickLog
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 0) {
            if rows.isEmpty {
                Button {
                    MarbleHaptics.lightImpact()
                    quickLog.open()
                } label: {
                    Label("Log a weighted set", systemImage: "plus")
                        .font(MarbleTypography.button)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, MarbleSpacing.m)
                        .padding(.vertical, MarbleSpacing.s)
                        .frame(minHeight: MarbleLayout.minimumTouchTarget)
                        .background(Theme.controlFillColor(for: colorScheme), in: .rect(cornerRadius: MarbleCornerRadius.large))
                }
                .buttonStyle(MarblePressStyle())
                .accessibilityHint("Opens the set logger. Weighted sets appear in Progress.")
                .accessibilityIdentifier("Trends.Overview.LogSet")
                .padding(.top, MarbleSpacing.xxl)
            } else {
                ForEach(Array(rows.enumerated()), id: \.element.exerciseID) { index, row in
                    if index > 0 { Divider().accessibilityHidden(true) }
                    Button { onSelect(row.exerciseID) } label: {
                        record(row)
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(index + 1). \(row.exerciseName)")
                    .accessibilityValue("Personal best \(row.weight), \(row.date)")
                    .accessibilityHint("Shows progress")
                    .accessibilityIdentifier("Trends.TopExercise.\(index + 1)")
                }
            }
        }
        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
        .frame(maxWidth: .infinity)
        .padding(.horizontal, MarbleSpacing.xs)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Trends.TopExercises")
    }

    private func record(_ row: TrendsShareCardRow) -> some View {
        let layout = typeSize >= .xxLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: MarbleSpacing.xxxs))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: MarbleSpacing.s))
        return HStack(spacing: MarbleSpacing.s) {
            layout {
                Text(row.exerciseName)
                    .font(.body.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                MetricSummaryText(row.displayWeight)
                    .font(.body.weight(.semibold).monospacedDigit())
                    .fixedSize(horizontal: typeSize < .xxLarge, vertical: true)
            }
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .accessibilityHidden(true)
        }
        .padding(.vertical, MarbleSpacing.m)
        .frame(minHeight: MarbleLayout.minimumTouchTarget)
        .contentShape(Rectangle())
    }
}
