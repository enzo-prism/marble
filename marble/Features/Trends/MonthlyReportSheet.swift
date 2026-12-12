import SwiftUI

/// The full monthly report: totals, month-over-month deltas, muscle focus,
/// and short insights. Insights are phrased on device (Apple Intelligence
/// when available, deterministic wording otherwise); the numbers on this
/// screen never depend on the model.
struct MonthlyReportSheet: View {
    let report: MonthlyReport

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss

    @AppStorage(SharedDefaults.Key.preferredWeightUnit, store: SharedDefaults.suite)
    private var preferredWeightUnitRaw = WeightUnit.lb.rawValue

    @State private var insights: TrainingInsights.Result?

    private var weightUnit: WeightUnit {
        WeightUnit(rawValue: preferredWeightUnitRaw) ?? .lb
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MarbleSpacing.l) {
                    statsGrid

                    if let comparisonLabel = report.comparisonLabel {
                        Text(comparisonLabel)
                            .font(MarbleTypography.caption)
                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    }

                    if let bodyweightText {
                        bodyweightSection(bodyweightText)
                    }

                    if !report.topMuscleGroups.isEmpty {
                        muscleFocusSection
                    }

                    insightsSection
                }
                .padding(MarbleLayout.pagePadding)
            }
            .background(Theme.backgroundColor(for: colorScheme))
            .navigationTitle(report.isMonthToDate ? "\(report.monthLabel) — so far" : report.monthLabel)
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarGlassBackground()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityIdentifier("Trends.MonthlyReportSheet.Done")
                }
            }
        }
        .task(id: preferredWeightUnitRaw) {
            insights = await TrainingInsights.insights(for: report, unit: weightUnit)
        }
    }

    private var statsGrid: some View {
        let cells: [(String, String, String?)] = [
            ("Sessions", "\(report.sessions)", report.sessionsDelta.map { String(format: "%+d", $0) }),
            ("Sets", "\(report.sets)", nil),
            ("Volume", MonthlyReportPhrasing.volumeText(kilograms: report.volumeKilograms, unit: weightUnit), report.volumeDeltaPercent.map { String(format: "%+.0f%%", $0) }),
            (report.prCount == 1 ? "Record" : "Records", "\(report.prCount)", report.prDelta.map { String(format: "%+d", $0) })
        ]

        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: MarbleSpacing.xs) {
            ForEach(cells, id: \.0) { title, value, delta in
                VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                    Text(title)
                        .font(MarbleTypography.smallLabel)
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                        .textCase(.uppercase)
                    HStack(alignment: .firstTextBaseline, spacing: MarbleSpacing.xxs) {
                        Text(value)
                            .font(MarbleTypography.screenTitle)
                            .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                            .monospacedDigit()
                            .lineLimit(nil)
                            .fixedSize(horizontal: false, vertical: true)
                        if let delta {
                            Text(delta)
                                .font(MarbleTypography.caption)
                                .monospacedDigit()
                                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                        }
                    }
                }
                .padding(MarbleSpacing.s)
                .frame(maxWidth: .infinity, alignment: .leading)
                .marbleCardBackground(cornerRadius: MarbleCornerRadius.medium)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(title) \(value)\(delta.map { ", \($0)" } ?? "")")
            }
        }
        .accessibilityIdentifier("Trends.MonthlyReportSheet.Stats")
    }

    // MARK: - Bodyweight

    /// "182.4 lb, down 1.8 lb across 6 weigh-ins" — omitted entirely when the
    /// month holds no weigh-in, so the report never invents a bodyweight story.
    private var bodyweightText: String? {
        guard let end = report.bodyweightEndKilograms else { return nil }
        let unit = weightUnit
        var parts = ["\(weightText(kilograms: end, in: unit)) \(unit.symbol)"]
        if let delta = report.bodyweightDeltaKilograms {
            let magnitude = weightText(kilograms: abs(delta), in: unit)
            if abs(LifterAnalytics.displayWeight(fromKilograms: delta, in: unit)) < 0.05 {
                parts.append("no change")
            } else {
                parts.append("\(delta > 0 ? "up" : "down") \(magnitude) \(unit.symbol)")
            }
        }
        let measurements = report.bodyweightMeasurements
        parts.append(measurements == 1 ? "1 weigh-in" : "\(measurements) weigh-ins")
        return parts.joined(separator: ", ")
    }

    private func weightText(kilograms: Double, in unit: WeightUnit) -> String {
        let value = LifterAnalytics.displayWeight(fromKilograms: kilograms, in: unit)
        return Formatters.weight.string(from: NSNumber(value: value)) ?? "\(Int(value))"
    }

    private func bodyweightSection(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.xxs) {
            Text("Bodyweight")
                .font(MarbleTypography.sectionTitle)
                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))

            Text(text)
                .font(MarbleTypography.rowSubtitle)
                .monospacedDigit()
                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                .fixedSize(horizontal: false, vertical: true)
                .padding(MarbleSpacing.s)
                .frame(maxWidth: .infinity, alignment: .leading)
                .marbleCardBackground(cornerRadius: MarbleCornerRadius.medium)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("Trends.MonthlyReportSheet.Bodyweight")
    }

    private var muscleFocusSection: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.s) {
            Text("Most Trained")
                .font(MarbleTypography.sectionTitle)
                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))

            VStack(spacing: 0) {
                ForEach(Array(report.topMuscleGroups.enumerated()), id: \.element.id) { index, focus in
                    HStack {
                        Text(focus.category.displayName)
                            .font(MarbleTypography.rowTitle)
                            .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                        Spacer()
                        Text(focus.sets == 1 ? "1 set" : "\(focus.sets) sets")
                            .font(MarbleTypography.rowMeta)
                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                            .monospacedDigit()
                    }
                    .padding(.vertical, MarbleSpacing.xs)
                    .accessibilityElement(children: .combine)

                    if index < report.topMuscleGroups.count - 1 {
                        Divider()
                            .overlay(Theme.subtleDividerColor(for: colorScheme))
                            .accessibilityHidden(true)
                    }
                }
            }
            .padding(.horizontal, MarbleSpacing.s)
            .padding(.vertical, MarbleSpacing.xxs)
            .marbleCardBackground(cornerRadius: MarbleCornerRadius.medium)
        }
    }

    private var insightsSection: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.s) {
            Text("Insights")
                .font(MarbleTypography.sectionTitle)
                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))

            if let insights {
                VStack(alignment: .leading, spacing: MarbleSpacing.s) {
                    ForEach(insights.lines, id: \.self) { insight in
                        Label {
                            Text(insight)
                                .font(MarbleTypography.rowSubtitle)
                                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                                .fixedSize(horizontal: false, vertical: true)
                        } icon: {
                            Image(systemName: "sparkle")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                        }
                    }
                }
                .padding(MarbleSpacing.s)
                .frame(maxWidth: .infinity, alignment: .leading)
                .marbleCardBackground(cornerRadius: MarbleCornerRadius.medium)
            } else {
                HStack(spacing: MarbleSpacing.s) {
                    ProgressView()
                    Text("Reading your month…")
                        .font(MarbleTypography.rowMeta)
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                }
                .padding(MarbleSpacing.s)
            }

            Text(Self.provenanceText(for: insights?.source))
                .font(MarbleTypography.caption)
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityIdentifier("Trends.MonthlyReportSheet.Insights")
    }

    /// Says who wrote the sentences: Apple Intelligence's phrasing and the
    /// fixed templates read alike, so the footer is the only place a reader
    /// can tell. Before the insights land it keeps the neutral promise.
    static func provenanceText(for source: TrainingInsights.Source?) -> String {
        switch source {
        case .appleIntelligence:
            return "Written with Apple Intelligence from your logged numbers, privately on this device. The numbers above come first."
        case .template, nil:
            return "Computed privately on this device. Insights phrase the stats above — the numbers come first."
        }
    }
}
