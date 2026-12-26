import SwiftData
import SwiftUI

struct SavedWorkoutRoute: Identifiable {
    let id = UUID()
    var workout: UUID?
}

/// Presented from Add. Route to the workout sheet only after this sheet has left.
struct SavedWorkoutsView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Query(sort: \SavedWorkout.createdAt, order: .reverse) private var saved: [SavedWorkout]
    @Query(WorkoutSessionQueries.active) private var active: [WorkoutSession]
    @Query(filter: #Predicate<SplitPlan> { $0.isActive == true }) private var weekly: [SplitPlan]
    @State private var showingWeekly = false
    @State private var path: [UUID]
    @State private var removal: UUID?
    @State private var failure: String?
    @State private var copied = false
    let openSession: (() -> Void)?

    init(route: SavedWorkoutRoute, openSession: (() -> Void)?) {
        _path = State(initialValue: route.workout.map { [$0] } ?? [])
        self.openSession = openSession
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    Button { showingWeekly = true } label: {
                        HStack(spacing: MarbleSpacing.s) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Weekly plan").font(MarbleTypography.heading)
                                Text(weeklySummary)
                                    .font(MarbleTypography.rowSubtitle)
                                    .foregroundStyle(Theme.secondaryTextColor(for: scheme))
                            }
                            .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right")
                                .font(MarbleTypography.rowSubtitle.weight(.semibold))
                                .foregroundStyle(Theme.secondaryTextColor(for: scheme))
                                .accessibilityHidden(true)
                        }
                        .frame(minHeight: 54)
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("Saved.WeeklyPlan")
                }
                if saved.isEmpty {
                    Section {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Save a workout to use again").font(MarbleTypography.screenTitle)
                            Text("Paste a plan or choose a text file on Add, review it, then tap Save workout. Only sets you log will count in Progress.")
                        }.padding(.vertical, 12)
                    }.listRowBackground(Color.clear)
                }
                ForEach(saved) { item in
                    NavigationLink(value: item.id) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(item.title).font(MarbleTypography.heading)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(WorkoutOutline.summary(item.exerciseCount, item.setCount))
                                .font(MarbleTypography.rowSubtitle)
                                .foregroundStyle(Theme.secondaryTextColor(for: scheme))
                        }
                        .frame(minHeight: 54)
                        .padding(.vertical, 4)
                    }.accessibilityIdentifier("Saved.Row.\(item.id)")
                }
                Section {
                    Button {
                        UIPasteboard.general.string = WorkoutTable.prompt
                        copied = true
                    } label: {
                        HStack(spacing: MarbleSpacing.s) {
                            Image(systemName: copied ? "checkmark" : "doc.on.doc").accessibilityHidden(true)
                            Text(copied ? "Prompt copied" : "Copy workout prompt")
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .font(MarbleTypography.button)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .accessibilityLabel(copied ? "Prompt copied" : "Copy workout prompt")
                    .accessibilityIdentifier("Saved.CopyPrompt")
                } footer: {
                    Text("Paste the prompt into ChatGPT or Codex with your request. Copy the result back into Add.")
                        .foregroundStyle(Theme.secondaryTextColor(for: scheme))
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.backgroundColor(for: scheme))
            .navigationTitle("Plans")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.accessibilityIdentifier("Saved.Done")
                }
            }
            .navigationDestination(for: UUID.self) { id in
                if let item = saved.first(where: { $0.id == id && !$0.isDeleted }),
                   let draft = try? item.read() {
                    detail(item, draft)
                } else {
                    ContentUnavailableView("Workout unavailable", systemImage: "bookmark.slash")
                }
            }
        }
        .font(MarbleTypography.body)
        .tint(.primary)
        .sheet(isPresented: $showingWeekly) { SplitView() }
        .alert("Plans", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
            Button("OK", role: .cancel) { }.accessibilityIdentifier("Saved.Error.OK")
        } message: { Text(failure ?? "") }
    }

    private var weeklySummary: String {
        let days = (weekly.first?.days ?? []).filter {
            !$0.plannedSets.isEmpty || !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }.count
        return days == 0 ? "Choose what to train each day" : "\(days) training \(days == 1 ? "day" : "days")"
    }

    private func detail(_ item: SavedWorkout, _ draft: ParsedWorkoutDraft) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(draft.title).font(MarbleTypography.hero).accessibilityAddTraits(.isHeader)
                WorkoutOutline(draft: draft)
            }.frame(maxWidth: MarbleLayout.formMaxWidth, alignment: .leading).padding()
        }
        .background(Theme.backgroundColor(for: scheme))
        .navigationTitle("Saved plan")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Remove workout", systemImage: "trash") { removal = item.id }
                    .accessibilityIdentifier("Saved.Delete")
            }
        }
        .confirmationDialog("Remove this saved plan?", isPresented: Binding(
            get: { removal != nil }, set: { if !$0 { removal = nil } }
        ), titleVisibility: .visible, presenting: removal) { id in
            Button("Remove workout", role: .destructive) {
                guard let workout = saved.first(where: { $0.id == id }) else { return }
                path = []
                context.delete(workout)
                if !context.saveOrRollback() { failure = "Couldn’t remove this workout." }
            }.accessibilityIdentifier("Saved.Delete.Confirm")
        } message: { _ in Text("Your active workout and logged sets will stay in Marble.") }
        .safeAreaInset(edge: .bottom) {
            if let openSession {
                VStack(spacing: 8) {
                    if let current = active.first {
                        Text("Finish \(current.displayTitle) before starting a new workout.")
                            .font(MarbleTypography.rowSubtitle).multilineTextAlignment(.center)
                    }
                    Button {
                        do {
                            if active.isEmpty {
                                let session = try item.start(in: context)
                                MarbleHaptics.workoutStarted()
                                Task {
                                    await NativeWorkoutController.shared.start(for: session)
                                    await WorkoutActivityController.refresh()
                                }
                            } else {
                                MarbleHaptics.lightImpact()
                            }
                            openSession()
                            dismiss()
                        } catch {
                            MarbleHaptics.error()
                            failure = error.localizedDescription
                        }
                    } label: {
                        Label(active.isEmpty ? "Start workout" : "Resume active workout", systemImage: "play.fill")
                            .lineLimit(nil)
                    }
                    .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .primary))
                    .accessibilityLabel(active.isEmpty ? "Start workout" : "Resume active workout")
                    .accessibilityIdentifier("Saved.Start")
                }.padding().background(Theme.backgroundColor(for: scheme))
            } else {
                Button("Done") { dismiss() }
                    .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .primary))
                    .accessibilityIdentifier("Saved.Close").padding()
            }
        }
    }
}

/// Collapse only identical adjacent prescriptions. A warm-up, cue or rest change
/// always gets its own line, even when the weight is unchanged.
struct WorkoutOutline: View {
    let draft: ParsedWorkoutDraft
    @Environment(\.colorScheme) private var scheme

    static func summary(_ movements: Int, _ sets: Int) -> String {
        "\(movements) \(movements == 1 ? "exercise" : "exercises") · \(sets) \(sets == 1 ? "set" : "sets")"
    }

    struct Run: Identifiable {
        let set: ParsedSetDraft
        var id: UUID { self.set.id }
        let start: Int
        var end: Int

        var label: String { start == end ? "\(start)" : "\(start)–\(end)" }
        var metrics: String {
            var parts: [String] = []
            if let weight = set.weight { parts.append("\(weight.formatted()) \(set.weightUnit.symbol)") }
            if let reps = set.reps {
                parts.append(set.weight == nil ? "\(reps) \(reps == 1 ? "rep" : "reps")" : "× \(reps)")
            }
            if let distance = set.distance { parts.append("\(distance.formatted()) \(set.distanceUnit.symbol)") }
            if let seconds = set.durationSeconds { parts.append(DateHelper.formattedDuration(seconds: seconds)) }
            if let effort = set.difficulty { parts.append("RPE \(effort)") }
            return parts.isEmpty ? "One effort" : parts.joined(separator: " ")
        }
    }

    static func runs(_ sets: [ParsedSetDraft]) -> [Run] {
        var groups: [Run] = []
        for (index, set) in sets.enumerated() {
            if var previous = groups.last?.set {
                previous.id = set.id
                if previous == set {
                    groups[groups.count - 1].end += 1
                    continue
                }
            }
            groups.append(Run(set: set, start: index + 1, end: index + 1))
        }
        return groups
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(Self.summary(draft.exercises.count, draft.totalSetCount))
                .font(MarbleTypography.body).accessibilityIdentifier("Saved.Summary")
            if let note = draft.notes, !note.isEmpty { Text(note) }
            ForEach(draft.exercises) { exercise in
                Divider()
                Text(exercise.name).font(MarbleTypography.screenTitle)
                    .foregroundStyle(Theme.primaryTextColor(for: scheme))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("Saved.Exercise.\(exercise.id)")
                ForEach(Self.runs(exercise.sets)) { run in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(run.label)
                            .font(MarbleTypography.rowSubtitle.monospacedDigit().weight(.semibold))
                            .padding(.vertical, 6).padding(.horizontal, 8)
                            .frame(minWidth: 40)
                            .background(Theme.controlFillColor(for: scheme), in: .rect(cornerRadius: 8))
                            .accessibilityLabel("Set \(run.label)")
                        VStack(alignment: .leading, spacing: 5) {
                            Text(run.metrics).font(MarbleTypography.sectionTitle.monospacedDigit())
                            if let rest = run.set.restSeconds {
                                Label(rest == 0 ? "No rest" : "Rest \(DateHelper.formattedDuration(seconds: rest))",
                                      systemImage: "timer").font(MarbleTypography.rowSubtitle)
                            }
                            if let note = run.set.notes { Text(note).font(MarbleTypography.rowSubtitle) }
                        }
                    }.accessibilityElement(children: .combine)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}
