import SwiftUI
import SwiftData

struct SplitView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @Query(filter: #Predicate<SplitPlan> { $0.isActive == true }, sort: \SplitPlan.updatedAt, order: .reverse)
    private var plans: [SplitPlan]

    var body: some View {
        NavigationStack {
            Group {
                if let plan = activePlan {
                    splitList(plan: plan)
                } else {
                    emptyState
                }
            }
            .navigationTitle("Weekly Plan")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarGlassBackground()
        }
    }

    private var activePlan: SplitPlan? {
        plans.first
    }

    private func splitList(plan: SplitPlan) -> some View {
        List {
            Section {
                ForEach(orderedDays(from: plan)) { day in
                    NavigationLink(value: day.id) {
                        SplitDayRowView(day: day)
                    }
                    .marbleRowInsets()
                    .accessibilityIdentifier("Split.Day.\(day.weekday.displayName)")
                }
            } header: {
                SectionHeaderView(title: "Days")
            }
        }
        .listStyle(.plain)
        .listRowSeparatorTint(Theme.subtleDividerColor(for: colorScheme))
        .scrollContentBackground(.hidden)
        .contentMargins(.top, MarbleSpacing.xs, for: .scrollContent)
        .background(Theme.backgroundColor(for: colorScheme))
        .accessibilityIdentifier("Split.List")
        .navigationDestination(for: UUID.self) { dayID in
            if let day = orderedDays(from: plan).first(where: { $0.id == dayID }) {
                SplitDayEditorView(day: day)
            } else {
                missingDayState
            }
        }
    }

    private var emptyState: some View {
        // Scrolls so the button stays reachable at the largest text sizes.
        ScrollView {
            VStack(spacing: MarbleSpacing.m) {
                EmptyStateView(
                    title: "No weekly plan yet",
                    message: "Choose what to train each day. Today’s plan then waits for you on Add.",
                    systemImage: "calendar.badge.plus"
                )
                Button("Create Plan") {
                    SeedData.ensureSplitPlan(in: modelContext)
                }
                .buttonStyle(MarbleActionButtonStyle(prominence: .primary))
                .accessibilityIdentifier("Split.Create")
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, MarbleSpacing.xl)
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .scrollBounceBehavior(.basedOnSize)
        .background(Theme.backgroundColor(for: colorScheme))
        .accessibilityIdentifier("Split.EmptyState")
    }

    private func orderedDays(from plan: SplitPlan) -> [SplitDay] {
        plan.days.sorted {
            if $0.order != $1.order {
                return $0.order < $1.order
            }
            return $0.weekday.rawValue < $1.weekday.rawValue
        }
    }

    private var missingDayState: some View {
        ContentUnavailableView("Day Unavailable", systemImage: "calendar")
            .background(Theme.backgroundColor(for: colorScheme))
    }
}

private struct SplitDayRowView: View {
    let day: SplitDay

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: MarbleLayout.rowInnerSpacing) {
            Text(day.weekday.displayName)
                .font(MarbleTypography.rowTitle)
                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))

            Text(day.title.isEmpty ? "Rest" : day.title)
                .font(MarbleTypography.rowSubtitle)
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .accessibilityIdentifier("Split.DayTitle.\(day.weekday.displayName)")

            if plannedSetCount > 0 {
                Text("\(plannedSetCount) planned \(plannedSetCount == 1 ? "set" : "sets")")
                    .font(MarbleTypography.rowMeta)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
            }

            if let notes = day.notes, !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(notes)
                    .font(MarbleTypography.rowMeta)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .lineLimit(1)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
    }

    private var accessibilitySummary: String {
        var parts = [day.weekday.displayName]
        let title = day.title.trimmingCharacters(in: .whitespacesAndNewlines)
        parts.append(title.isEmpty ? "Rest" : title)
        if plannedSetCount > 0 {
            parts.append("\(plannedSetCount) planned \(plannedSetCount == 1 ? "set" : "sets")")
        }
        if let notes = day.notes?.trimmingCharacters(in: .whitespacesAndNewlines), !notes.isEmpty {
            parts.append(notes)
        }
        return parts.joined(separator: ", ")
    }

    private var plannedSetCount: Int {
        day.plannedSets.count
    }
}
