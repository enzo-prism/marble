import SwiftUI

struct DailyHighlightsSection: View {
    let summary: DailyHighlightSummary
    let occurrence: DailyHighlightOccurrence
    let availableWidth: CGFloat
    let onCustomize: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.s) {
            sectionHeader
            DailyHighlightsCard(summary: summary, availableWidth: availableWidth)
        }
    }

    @ViewBuilder
    private var sectionHeader: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                sectionTitle
                customizeButton
            }
        } else {
            HStack(alignment: .center, spacing: MarbleSpacing.s) {
                sectionTitle
                Spacer(minLength: MarbleSpacing.xs)
                customizeButton
            }
        }
    }

    private var sectionTitle: some View {
        Text("Daily Highlights")
            .font(MarbleTypography.sectionTitle)
            .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("Trends.DailyHighlights")
    }

    private var customizeButton: some View {
        Button(action: onCustomize) {
            Label(expiryText, systemImage: "clock")
                .font(MarbleTypography.rowMeta)
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(minHeight: 44, alignment: .leading)
        .accessibilityLabel("Customize Daily Highlights window")
        .accessibilityValue(expiryText)
        .accessibilityIdentifier("Trends.DailyHighlights.Customize")
    }

    private var expiryText: String {
        "Until \(occurrence.interval.end.addingTimeInterval(-1).formatted(date: .omitted, time: .shortened))"
    }
}

private struct DailyHighlightsCard: View {
    let summary: DailyHighlightSummary
    let availableWidth: CGFloat

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.m) {
            cardHeader

            Text(summary.headline)
                .font(MarbleTypography.screenTitle)
                .foregroundStyle(primary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: MarbleSpacing.m) {
                ForEach(Array(summary.achievements.enumerated()), id: \.element.id) { index, achievement in
                    DailyHighlightAchievementView(achievement: achievement, index: index)

                    if index < summary.achievements.count - 1 {
                        Rectangle()
                            .fill(divider)
                            .frame(height: 0.5)
                            .accessibilityHidden(true)
                    }
                }
            }

            Rectangle()
                .fill(divider)
                .frame(height: 0.5)
                .accessibilityHidden(true)

            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: MarbleSpacing.s) { stats }
                } else {
                    HStack(alignment: .top, spacing: MarbleSpacing.s) { stats }
                }
            }

            DailyHighlightQuoteRotator(
                day: summary.day,
                availableWidth: max(0, availableWidth - 2 * MarbleSpacing.m)
            )
        }
        .padding(MarbleSpacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .marbleCardBackground()
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private var cardHeader: some View {
        if dynamicTypeSize.isAccessibilitySize {
            dayLabel
        } else {
            HStack(alignment: .firstTextBaseline, spacing: MarbleSpacing.s) {
                dayLabel
                Spacer(minLength: MarbleSpacing.xs)
                Text("marble")
                    .font(MarbleTypography.rowMeta.weight(.semibold))
                    .foregroundStyle(primary)
                    .accessibilityHidden(true)
            }
        }
    }

    private var dayLabel: some View {
        Text(dayEyebrow)
            .font(MarbleTypography.smallLabel)
            .tracking(0.8)
            .foregroundStyle(secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var stats: some View {
        ForEach(summary.stats.prefix(3)) { stat in
            VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                Text(stat.value)
                    .font(MarbleTypography.heading)
                    .monospacedDigit()
                    .foregroundStyle(primary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(stat.label.uppercased())
                    .font(MarbleTypography.smallLabel)
                    .tracking(0.5)
                    .foregroundStyle(secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(stat.value) \(stat.label)")
        }
    }

    private var primary: Color { Theme.primaryTextColor(for: colorScheme) }
    private var secondary: Color { Theme.secondaryTextColor(for: colorScheme) }
    private var divider: Color { Theme.subtleDividerColor(for: colorScheme) }

    private var dayEyebrow: String {
        summary.day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()).uppercased()
    }
}

private struct DailyHighlightAchievementView: View {
    let achievement: DailyHighlightAchievement
    let index: Int

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: MarbleSpacing.s) {
                    icon
                    achievementText
                }
            } else {
                HStack(alignment: .center, spacing: MarbleSpacing.s) {
                    icon
                    achievementText
                    Spacer(minLength: MarbleSpacing.xs)
                    Text(achievement.value)
                        .font(MarbleTypography.heading)
                        .monospacedDigit()
                        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                        .multilineTextAlignment(.trailing)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(achievement.accessibilityLabel)
        .accessibilityIdentifier("Trends.DailyHighlights.Achievement.\(index)")
    }

    private var icon: some View {
        Image(systemName: achievement.kind.systemImage)
            .font(MarbleTypography.sectionTitle)
            .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
            .frame(width: 36, height: 36)
            .background(Theme.controlFillColor(for: colorScheme), in: Circle())
            .accessibilityHidden(true)
    }

    private var achievementText: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
            Text(achievement.title.uppercased())
                .font(MarbleTypography.smallLabel)
                .tracking(0.6)
                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                .fixedSize(horizontal: false, vertical: true)
            if dynamicTypeSize.isAccessibilitySize {
                Text(achievement.value)
                    .font(MarbleTypography.screenTitle)
                    .monospacedDigit()
                    .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(achievement.detail)
                .font(MarbleTypography.rowMeta)
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
