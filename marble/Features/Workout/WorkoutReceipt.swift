import SwiftData
import SwiftUI

struct WorkoutReceipt: View {
    let session: WorkoutSession
    @State private var sprintDetails: [UUID: SprintRepDetail] = [:]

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
        Section {
            VStack(alignment: .leading, spacing: MarbleSpacing.s) {
                Label("Workout finished", systemImage: "checkmark.circle.fill")
                    .font(MarbleTypography.sectionTitle).accessibilityAddTraits(.isHeader)
                Text(prescription?.summary(for: session) ?? (count == 1 ? "1 set logged" : "\(count) sets logged"))
                    .font(MarbleTypography.rowTitle)
                    .accessibilityIdentifier("Workout.Receipt.Count")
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
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(MarbleSpacing.m)
            .marbleCardBackground()
            .listRowSeparator(.hidden)
            .marbleRowInsets()
            .task(id: session.id) {
                let ids = session.entries.filter { $0.durationSeconds != nil }.map(\.id)
                guard !ids.isEmpty else { return }
                let details = try? context.fetch(FetchDescriptor<SprintRepDetail>(
                    predicate: #Predicate { ids.contains($0.setEntryID) }))
                sprintDetails = Dictionary((details ?? []).map { ($0.setEntryID, $0) }, uniquingKeysWith: { first, _ in first })
            }
        }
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
