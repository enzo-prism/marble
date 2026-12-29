import Foundation
import SwiftData
import SwiftUI

/// One row of the Progress Top Exercises list: an exercise ranked by lifetime
/// SetEntry count plus its lifetime personal best.
///
/// PB definition (documented per contract): `PersonalRecords.records(for:entries:)`
/// `.heaviestEntry` — the max-weight set, unit-normalized. Weight and
/// date come from that same set. Show the calendar date under the weight.
/// VoiceOver retains the familiar Trends day labels, including "Today".
/// Only exercises with a usable weight PR and date qualify.
struct TrendsShareCardRow: Equatable {
    let exerciseID: UUID
    let exerciseName: String
    let displayWeight: String
    let displayDate: String
    let weight: String
    let date: String
    let recordsToday: PersonalRecordBadge
    var spokenValue: String {
        let best = "Personal best \(weight), \(date)"
        return recordsToday.isEmpty ? best : "\(recordsToday.accessibilityDescription) today. \(best)"
    }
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
        let calendar = Calendar.current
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
            // A tie can move the best date, and a rep PR can be at a lighter load.
            // Only replay the journal's PR rules for exercises trained today.
            let today = group.filter { calendar.isDate($0.performedAt, inSameDayAs: now) }
            var recordsToday: PersonalRecordBadge = []
            if !today.isEmpty {
                let badges = PersonalRecords.badges(for: group)
                for set in today {
                    if let badge = badges[set.id] { recordsToday.formUnion(badge) }
                }
            }
            let thisYear = calendar.isDate(entry.performedAt, equalTo: now, toGranularity: .year)
            let stamp = Date.FormatStyle.dateTime.month(.abbreviated).day()
            let displayDate = entry.performedAt.formatted(thisYear ? stamp : stamp.year())
            return TrendsShareCardRow(
                exerciseID: exercise.id,
                exerciseName: exercise.name,
                displayWeight: "\(number) \(entry.weightUnit.symbol)\(suffix)",
                displayDate: displayDate,
                weight: exercise.formattedWeightSummary(weight, unit: entry.weightUnit),
                date: thisYear
                    ? DateHelper.dayLabel(for: entry.performedAt, now: now)
                    : Formatters.dayWithYear.string(from: entry.performedAt),
                recordsToday: recordsToday
            )
        }.prefix(max(0, limit)))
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
                    .accessibilityValue(row.spokenValue)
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

    @ViewBuilder
    private func exerciseTitle(_ row: TrendsShareCardRow) -> some View {
        let name = Text(row.exerciseName).font(.body.weight(.medium))
        if row.recordsToday.isEmpty {
            name
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: MarbleSpacing.xs) {
                    name
                    recordBadge
                }
                VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                    name
                    recordBadge
                }
            }
        }
    }

    private var recordBadge: some View {
        HStack(spacing: MarbleSpacing.xxxs) {
            Image(systemName: "party.popper.fill")
                .symbolRenderingMode(.monochrome)
            Text("PR")
        }
        .font(.caption2.weight(.semibold))
        .fixedSize()
        .padding(.horizontal, MarbleSpacing.xxs)
        .padding(.vertical, 3)
        .background(Theme.controlFillColor(for: colorScheme), in: Capsule())
    }

    private func record(_ row: TrendsShareCardRow) -> some View {
        let stacked = typeSize >= .xxLarge
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: MarbleSpacing.xxxs))
            : AnyLayout(HStackLayout(spacing: MarbleSpacing.s))
        return HStack(spacing: MarbleSpacing.s) {
            layout {
                exerciseTitle(row)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: stacked ? .leading : .trailing, spacing: MarbleSpacing.xxxs) {
                    MetricSummaryText(row.displayWeight)
                        .font(.body.weight(.semibold).monospacedDigit())
                    Text(row.displayDate)
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                }
                .fixedSize(horizontal: !stacked, vertical: true)
            }
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .accessibilityHidden(true)
        }
        .padding(.vertical, stacked ? MarbleSpacing.m : MarbleSpacing.s)
        .frame(minHeight: MarbleLayout.minimumTouchTarget)
        .contentShape(Rectangle())
    }
}
