import SwiftData
import SwiftUI

/// The one thing to do next on Add: resume, start today's plan, or start.
struct AddStartCard: View {
    let active: WorkoutSession?
    let recent: [WorkoutSession]
    let onOpen: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query(filter: #Predicate<SplitPlan> { $0.isActive == true }, sort: \SplitPlan.updatedAt, order: .reverse)
    private var plans: [SplitPlan]
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.s) {
            if let active {
                resume(active)
            } else if let day = todayPlan {
                heading(day.title.trimmedOrNil ?? "\(day.weekday.displayName) workout",
                        caption: "Today’s plan", detail: exerciseList(day))
                startButton("Start today’s plan")
            } else {
                if let last = recent.first(where: { !$0.entries.isEmpty }) {
                    heading(last.displayTitle,
                            caption: "Last workout · \(last.startedAt.formatted(.dateTime.month().day()))",
                            detail: ExerciseSetGroup.names(in: last.orderedEntries))
                    startButton("Start workout")
                    TrainAgainButton(source: last, prominent: false, onOpen: onOpen)
                } else {
                    heading("Ready to train?", caption: nil, detail: "Log each set as you go.")
                    startButton("Start workout")
                }
            }
            if failed {
                Text("Marble couldn’t start the workout. Try again.")
                    .font(MarbleTypography.rowSubtitle)
                    .accessibilityIdentifier("WorkoutEntry.StartError")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MarbleSpacing.m)
        .marbleCardBackground()
    }

    @ViewBuilder private func resume(_ session: WorkoutSession) -> some View {
        let cue = GuidedWorkout.cue(for: session, in: modelContext)
        heading(session.displayTitle, caption: "In progress", detail: nil)
        if let cue {
            Text(cue.finished ? cue.progress : cue.progress + " · " + cue.next)
                .font(MarbleTypography.sectionTitle)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("WorkoutEntry.NextTarget")
            if cue.total > 0 {
                let prescription = try? WorkoutPrescription.find(session.id, in: modelContext)
                SetProgressTrack(position: cue.position, total: cue.total, skipped: Set(prescription?.skipped ?? []))
            }
        } else if !session.entries.isEmpty {
            Text("\(session.entries.count) \(session.entries.count == 1 ? "set" : "sets") logged")
                .font(MarbleTypography.rowSubtitle)
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
        }
        Button {
            MarbleHaptics.lightImpact()
            onOpen()
        } label: {
            Label("Resume workout", systemImage: "play.fill")
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
        }
        .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .primary))
        .accessibilityIdentifier("WorkoutEntry.ResumeSession")
    }

    @ViewBuilder private func heading(_ title: String, caption: String?, detail: String?) -> some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
            if let caption {
                Text(caption)
                    .font(MarbleTypography.rowSubtitle)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
            }
            Text(title)
                .font(MarbleTypography.screenTitle)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("WorkoutEntry.StartCard.Title")
            // The largest sizes keep this space for the note below.
            if let detail, !dynamicTypeSize.isAccessibilitySize {
                Text(detail)
                    .font(MarbleTypography.rowSubtitle)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
            }
        }
        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
        .fixedSize(horizontal: false, vertical: true)
    }

    private func startButton(_ title: String) -> some View {
        Button(action: start) {
            Label(title, systemImage: "play.fill")
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
        }
        .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .primary))
        .accessibilityIdentifier("WorkoutEntry.StartWorkout")
    }

    private func start() {
        guard let session = WorkoutCommands.start(in: modelContext) else {
            MarbleHaptics.error()
            failed = true
            return
        }
        failed = false
        MarbleHaptics.workoutStarted()
        onOpen()
        Task {
            await NativeWorkoutController.shared.start(for: session)
            await WorkoutActivityController.refresh()
        }
    }

    /// Today's planned day, until a workout with its title is finished today.
    private var todayPlan: SplitDay? {
        let now = AppEnvironment.now
        let weekday = Calendar.current.component(.weekday, from: now)
        guard let day = plans.first?.days.first(where: { $0.weekday.calendarWeekday == weekday }),
              day.title.trimmedOrNil != nil || !day.plannedSets.isEmpty else { return nil }
        let title = WorkoutSessionIntentSupport.suggestedTitle(in: modelContext, now: now)
        let done = recent.contains {
            $0.title == title && Calendar.current.isDate($0.startedAt, inSameDayAs: now)
        }
        return done ? nil : day
    }

    private func exerciseList(_ day: SplitDay) -> String? {
        let names = day.plannedSets.sorted { $0.order < $1.order }.map(\.exercise.name)
        return ExerciseSetGroup.names(names)
    }
}

private extension String {
    var trimmedOrNil: String? {
        let value = trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }
}
