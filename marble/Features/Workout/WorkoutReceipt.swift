import AppIntents
import SwiftData
import SwiftUI

struct WorkoutReceipt: View {
    let session: WorkoutSession
    @State private var sprintDetails: [UUID: SprintRepDetail] = [:]
    @State private var summary: WorkoutSummary?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorScheme) private var colorScheme

    struct Line: Identifiable {
        let id: UUID
        let exerciseID: UUID
        let text: String
        var count = 1
        var label: String { count == 1 ? text : "\(count) sets · \(text)" }
    }

    static func lines(for session: WorkoutSession, details: [UUID: SprintRepDetail]) -> [Line] {
        var result: [Line] = []
        for entry in session.orderedEntries {
            let metrics = SetRowView.performanceText(entry, sprintDetail: details[entry.id])
            let text = entry.exercise.name + " · " + metrics
            if result.last?.exerciseID == entry.exercise.id, result.last?.text == text {
                result[result.count - 1].count += 1
            } else {
                result.append(Line(id: entry.id, exerciseID: entry.exercise.id, text: text))
            }
        }
        return result
    }
    @Environment(\.modelContext) private var context

    var body: some View {
        let prescription = try? WorkoutPrescription.find(session.id, in: context)
        let count = session.entries.count
        let facts = summary ?? WorkoutSummary.make(for: session, in: context)
        Section {
            VStack(alignment: .leading, spacing: MarbleSpacing.s) {
                HStack(spacing: MarbleSpacing.xs) {
                    SetLogMark(record: false)
                    Text("Workout finished")
                        .font(MarbleTypography.screenTitle)
                        .accessibilityAddTraits(.isHeader)
                }
                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                // Without a plan to compare with, the figures below say it.
                if let line = prescription?.summary(for: session) ?? (count == 0 ? "No sets logged" : nil) {
                    Text(line)
                        .font(MarbleTypography.rowTitle)
                        .accessibilityIdentifier("Workout.Receipt.Count")
                }
                if count > 0 {
                    stats(facts)
                    if let comparison = facts.comparison {
                        Text(comparison).font(MarbleTypography.body)
                            .accessibilityIdentifier("Workout.Receipt.Comparison")
                    }
                    ForEach(facts.records.prefix(WorkoutSummary.maximumRecords)) { record in
                        iconLine(record.text, systemImage: "trophy.fill").font(MarbleTypography.rowTitle)
                            .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                            .accessibilityIdentifier("Workout.Receipt.Record")
                    }
                    Divider()
                }
                let lines = Self.lines(for: session, details: sprintDetails)
                ForEach(lines.prefix(4)) { item in
                    Text(item.label).font(MarbleTypography.body)
                }
                if lines.count > 4 {
                    let more = lines.dropFirst(4).reduce(0) { $0 + $1.count }
                    Text(more == 1 ? "1 more set in History" : "\(more) more sets in History")
                        .font(MarbleTypography.rowSubtitle)
                }
                if let prescription { SaveOriginalButton(prescription: prescription) }
                if count > 0 {
                    if prescription == nil { SaveAsPlanButton(session: session) }
                    ShareLink(item: WorkoutSessionEntity(session), preview: SharePreview(session.displayTitle)) {
                        Label("Share workout", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true))
                    .accessibilityIdentifier("Workout.Receipt.Share")
                    WeeklyGoalPrompt()
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(MarbleSpacing.m)
            .marbleCardBackground()
            .listRowSeparator(.hidden)
            .marbleRowInsets()
            .task(id: session.id) {
                summary = facts
                let ids = session.entries.filter { $0.durationSeconds != nil }.map(\.id)
                guard !ids.isEmpty else { return }
                let details = try? context.fetch(FetchDescriptor<SprintRepDetail>(
                    predicate: #Predicate { ids.contains($0.setEntryID) }))
                sprintDetails = Dictionary((details ?? []).map { ($0.setEntryID, $0) }, uniquingKeysWith: { first, _ in first })
            }
        }
    }

    /// Wrapped text lines up under itself, not under the icon.
    private func iconLine(_ text: String, systemImage: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: MarbleSpacing.xs) {
            Image(systemName: systemImage).accessibilityHidden(true)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private func stats(_ facts: WorkoutSummary) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: MarbleSpacing.xs))
            : AnyLayout(HStackLayout(alignment: .top, spacing: MarbleSpacing.m))
        return layout {
            if let duration = facts.duration { stat(duration, "Time") }
            stat("\(facts.setCount)", facts.setCount == 1 ? "Set" : "Sets")
            if let volume = facts.volume { stat(volume, "Volume") }
        }
        .accessibilityIdentifier("Workout.Receipt.Stats")
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
            Text(value).font(MarbleTypography.screenTitle.monospacedDigit())
            Text(label).font(MarbleTypography.rowMeta)
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

struct SaveAsPlanButton: View {
    let session: WorkoutSession
    @Environment(\.modelContext) private var context
    @State private var saved = false
    @State private var message: String?

    var body: some View {
        Button {
            do {
                _ = try SavedWorkout.save(WorkoutRepeatDraft.make(from: session), in: context)
                saved = true
                MarbleHaptics.success()
            } catch { message = error.localizedDescription }
        } label: {
            Label(saved ? "Saved to Plans" : "Save as a plan", systemImage: saved ? "bookmark.fill" : "bookmark")
        }
        .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true))
        .disabled(saved)
        .accessibilityIdentifier("Workout.SaveAsPlan")
        if let message { Text(message).font(MarbleTypography.body) }
    }
}

struct SaveOriginalButton: View {
    let prescription: WorkoutPrescription
    @Environment(\.modelContext) private var context
    @State private var message: String?

    var body: some View {
        if let savedID = prescription.savedID,
           let saved = try? context.fetch(FetchDescriptor<SavedWorkout>(predicate: #Predicate { $0.id == savedID })).first,
           let draft = try? prescription.read(), saved.matches(draft) {
            Label("Original plan saved", systemImage: "bookmark.fill")
                .font(MarbleTypography.rowSubtitle).accessibilityIdentifier("Workout.OriginalSaved")
        } else {
            Button {
                do {
                    _ = try SavedWorkout.save(prescription.read(), in: context, linking: prescription)
                } catch { message = error.localizedDescription }
            } label: {
                Label("Save original plan", systemImage: "bookmark")
                    .fixedSize(horizontal: false, vertical: true)
            }
            .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .standard))
            .accessibilityIdentifier("Workout.SaveOriginal")
            if let message { Text(message).font(MarbleTypography.body) }
        }
    }
}
