import AppIntents
import SwiftData
import SwiftUI

/// The same choices and results as the voice actions, usable in a quiet gym.
private enum TrainingQuestion: String, CaseIterable {
    case record = "Rep record", last = "Last time", trend = "Strength trend", best = "Heaviest set"
    case most = "Most reps", load = "Reps at a weight", estimate = "Estimated max", usual = "Usual range"
    case rank = "Top exercises", totals = "Training totals", sessions = "Completed workouts"
    case sprint = "Fastest sprint", category = "Last trained", weekly = "Weekly goal"
    case compare = "Compare periods", monthly = "Monthly summary", next = "Next set"

    var requiresExercise: Bool {
        switch self {
        case .category, .weekly, .compare, .monthly, .next, .rank, .totals, .sessions: false
        default: true
        }
    }

    var allowsAll: Bool { self == .compare || self == .totals }

    var usesPeriod: Bool {
        switch self {
        case .last, .trend, .category, .weekly, .monthly, .next: false
        default: true
        }
    }

    var action: LocalizedStringResource {
        switch self {
        case .sessions: CompletedWorkoutsIntent.title
        case .rank: RankExercisesIntent.title
        case .totals: TrainingTotalsIntent.title
        case .record: CheckRepRecordIntent.title
        case .last: LastExerciseIntent.title
        case .trend: StrengthTrendIntent.title
        case .best, .most, .load, .estimate, .usual: ExerciseBestIntent.title
        case .sprint: SprintRecordIntent.title
        case .weekly: WeeklyProgressIntent.title
        case .compare: TrainingComparisonIntent.title
        case .monthly: MonthlyTrainingIntent.title
        case .next: NextSetIntent.title
        case .category: LastCategoryIntent.title
        }
    }

    var glyph: String {
        switch self {
        case .record, .best, .most, .load: "trophy"
        case .last, .category: "clock.arrow.circlepath"
        case .trend, .estimate, .usual: "chart.line.uptrend.xyaxis"
        case .sprint: "stopwatch"
        case .weekly: "target"
        case .sessions: "checkmark.circle"
        case .rank: "list.number"
        case .totals: "sum"
        case .compare: "chart.bar.xaxis"
        case .monthly: "calendar"
        case .next: "figure.strengthtraining.traditional"
        }
    }

    var accent: TrendsChartAccent {
        switch self {
        case .record, .best, .most, .load: TrendsPalette.record
        case .sprint: TrendsPalette.endurance
        case .trend, .estimate, .usual: TrendsPalette.strength
        default: TrendsPalette.training
        }
    }
}

private struct TrainingSelection: Equatable {
    var exerciseID: UUID?
    var question: TrainingQuestion = .record
    var reps: RepChoice = .five
    var period: TrainingPeriod = .all
    var comparison: TrainingPeriod = .fourWeeks
    var first = false
    var previous = false
    var low = 8
    var high = 12
    var weight: Double?
    var unit: WeightUnit = .lb
    var distance = 60.0
    var distanceUnit: DistanceUnit = .meters
    var ranking: ExerciseRanking = .sets
    var limit = 1
    var group: ExerciseCategory?
    var category: ExerciseCategory = .chest

    @MainActor
    func answer(using reader: TrainingReader) throws -> TrainingAnswer? {
        switch question {
        case .sessions: return try reader.completedSessions(period: period)
        case .rank: return try reader.ranking(period: period, by: ranking, limit: limit, category: group)
        case .totals: return try reader.totals(exerciseID, period: period)
        case .weekly: return try reader.weeklyGoal()
        case .monthly: return try reader.monthly(previous: previous)
        case .category: return try reader.category(category)
        case .compare: return try reader.comparison(exerciseID, period: comparison)
        case .next: return try reader.nextSet()
        default: break
        }
        guard let id = exerciseID else { return nil }
        switch question {
        case .record:
            return try reader.record(id, range: reps.bounds(minimum: low, maximum: high), period: period, each: reps == .each, first: reps != .each && first)
        case .last: return try reader.lastTime(id)
        case .trend: return try reader.trend(id)
        case .best: return try reader.statistic(id, kind: .heaviest, period: period)
        case .most: return try reader.statistic(id, kind: .mostReps, period: period)
        case .load: return try reader.statistic(id, kind: .repsAtLoad, period: period, weight: weight, unit: unit)
        case .estimate: return try reader.statistic(id, kind: .estimatedMax, period: period)
        case .usual: return try reader.statistic(id, kind: .usual, period: period)
        case .sprint: return try reader.sprint(id, distance: distance, unit: distanceUnit, period: period)
        default: return nil
        }
    }
}

struct AskMarbleSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Query(SetEntryQueries.recentEntriesForPicker) private var recent: [SetEntry]
    @State private var selection: TrainingSelection
    @State private var answer: TrainingAnswer?
    @State private var failure: String?
    @State private var words = ""
    @State private var submitted: TrainingQuestionRequest?
    @State private var refined = false
    @State private var matchedID: UUID?
    @State private var candidates: [Exercise] = []
    private struct FollowUp {
        let request: TrainingQuestionRequest
        let exerciseID: UUID?
        let title: String
    }
    @State private var followUp: FollowUp?
    @State private var search = false
    @State private var prepared = false
    @FocusState private var enteringNumber: Bool
    @FocusState private var enteringQuestion: Bool

    init(exerciseID: UUID? = nil) {
        _selection = State(initialValue: TrainingSelection(exerciseID: exerciseID))
    }

    private var exercise: Exercise? { exercises.first { $0.id == selection.exerciseID } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MarbleSpacing.m) {
                    if let followUp {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Following up on").font(.caption)
                            Text(followUp.title).font(.headline)
                            Text(followUp.request.followUpHint)
                                .font(.subheadline).foregroundStyle(Theme.secondaryTextColor(for: scheme))
                            Button("New question") {
                                self.followUp = nil
                                words = ""
                                submitted = nil
                                matchedID = nil
                                refresh()
                            }.frame(minHeight: 44).accessibilityIdentifier("Ask.Reset")
                        }
                    }
                    if refined && submitted != nil {
                        HStack {
                            Text("Updated answer").font(.headline)
                            Spacer()
                            Button("New question") {
                                words = ""
                                enteringQuestion = true
                            }.frame(minHeight: 44).accessibilityIdentifier("Ask.NewQuestion")
                        }
                    } else {
                        textQuestion
                    }
                    if followUp == nil && submitted == nil && words.isEmpty {
                        questionMenu
                        VStack(spacing: MarbleSpacing.xs) {
                            if selection.question.requiresExercise || selection.question.allowsAll {
                                exerciseButton
                            }
                            options
                        }
                        .trendsCard()
                    }
                    if !candidates.isEmpty {
                        VStack(alignment: .leading) {
                            Text("Which exercise?").font(.headline)
                            ForEach(candidates) { candidate in
                                Button {
                                    matchedID = candidate.id
                                    candidates = []
                                    refresh()
                                } label: {
                                    Text(candidate.name + " · " + candidate.category.displayName)
                                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                }.accessibilityIdentifier("Ask.Match.\(candidate.id)")
                            }
                        }.trendsCard()
                    } else if submitted != nil || (words.isEmpty && followUp == nil) || failure != nil {
                        result
                    }
                    NavigationLink {
                        WorkoutAnalysisView(period: analysisPeriod, exerciseID: analysisExercise,
                                            category: analysisCategory, focus: analysisFocus)
                    } label: {
                        Label("Analyze with ChatGPT", systemImage: "chart.xyaxis.line")
                            .font(.body.weight(.medium)).frame(maxWidth: .infinity, minHeight: 48)
                    }.accessibilityIdentifier("Ask.Analysis")
                    .disabled((!words.isEmpty || followUp != nil) && (submitted == nil || !candidates.isEmpty || failure != nil))
                    shortcutGuide
                }
                .frame(maxWidth: MarbleLayout.dashboardMaxWidth)
                .padding(MarbleLayout.pagePadding)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.backgroundColor(for: scheme))
            .foregroundStyle(Theme.primaryTextColor(for: scheme))
            .tint(Theme.primaryTextColor(for: scheme))
            .navigationTitle("Ask Marble")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.accessibilityIdentifier("Ask.Done")
                }
                if enteringNumber {
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button("Done") { enteringNumber = false }.accessibilityIdentifier("Ask.EndEditing")
                    }
                }
            }
            .sheet(isPresented: $search) {
                NavigationStack {
                    TrendsExerciseSearchView(exercises: exercises, entries: recent, selectedExerciseID: $selection.exerciseID,
                                             allowsAllExercises: selection.question.allowsAll)
                }
            }
            .onAppear {
                if !prepared {
                    prepared = true
                    let candidates = recent.filter { selection.exerciseID == nil || $0.exercise.id == selection.exerciseID }
                    if !candidates.isEmpty || selection.exerciseID == nil {
                        if let row = candidates.first(where: {
                            $0.exercise.metrics.usesWeight && $0.exercise.metrics.usesReps && ($0.weight ?? 0) > 0 && ($0.reps ?? 0) > 0
                        }), let reps = row.reps {
                            selection.exerciseID = row.exercise.id
                            selection.reps = RepChoice.allCases.first { $0.fixed == reps...reps } ?? .custom
                            if selection.reps == .custom {
                                selection.low = reps
                                selection.high = reps
                            }
                        } else if let row = candidates.first(where: { ($0.reps ?? 0) > 0 }) {
                            selection.exerciseID = row.exercise.id
                            selection.question = .most
                        } else if let row = candidates.first {
                            selection.exerciseID = row.exercise.id
                            selection.question = .last
                        } else { selection.question = .weekly }
                    }
                    selection.unit = WeightUnit(rawValue: SharedDefaults.suite.string(forKey: SharedDefaults.Key.preferredWeightUnit) ?? "") ?? .lb
                }
                refresh()
            }
            .onChange(of: words) {
                refined = false
                submitted = nil
                candidates = []
                matchedID = nil
                failure = nil
                answer = nil
                if words.isEmpty { refresh() }
            }
            .onChange(of: selection) { _, _ in refresh() }
            .onChange(of: scenePhase) { _, phase in if phase == .active { refresh() } }
            .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave, object: context)) { _ in refresh() }
        }
    }

    private var analysisPeriod: TrainingPeriod {
        if let submitted {
            if case .weekly = submitted.kind { return .week }
            if case .monthly = submitted.kind { return submitted.period == .lastMonth ? .lastMonth : .month }
            return submitted.period == .all ? .thirtyDays : submitted.period
        }
        switch selection.question {
        case .monthly: return selection.previous ? .lastMonth : .month
        case .weekly: return .week
        case .compare: return selection.comparison
        default: return selection.question.usesPeriod && selection.period != .all ? selection.period : .thirtyDays
        }
    }

    private var analysisExercise: UUID? {
        if submitted != nil { return matchedID }
        return selection.question.requiresExercise || selection.question.allowsAll ? selection.exerciseID : nil
    }

    private var analysisCategory: ExerciseCategory? {
        if let submitted { return submitted.analysisCategory }
        if selection.question == .category { return selection.category }
        return selection.question == .rank ? selection.group : nil
    }

    private var analysisFocus: AnalysisFocus {
        if let submitted { return submitted.analysisFocus }
        switch selection.question {
        case .record, .trend, .estimate, .best, .load: return .strength
        case .rank: return selection.ranking == .volume ? .volume : .frequency
        case .compare: return .volume
        case .sprint: return .endurance
        case .weekly, .category, .sessions: return .frequency
        default: return .overview
        }
    }

    private var textQuestion: some View {
        HStack(spacing: MarbleSpacing.xs) {
            TextField(followUp == nil ? "Ask about your training" : "Ask a follow-up", text: $words, axis: .vertical)
                .lineLimit(1...3)
                .focused($enteringQuestion)
                .submitLabel(.search)
                .onSubmit(ask)
                .autocorrectionDisabled()
                .accessibilityIdentifier("Ask.Text")
            if !words.isEmpty {
                Button { enteringQuestion = false; words = "" } label: {
                    Image(systemName: "xmark.circle.fill").frame(width: 44, height: 44)
                }.accessibilityLabel("Clear question").accessibilityIdentifier("Ask.Clear")
                Button(action: ask) {
                    Image(systemName: "arrow.up.circle.fill").font(.title).frame(width: 44, height: 44)
                }.accessibilityLabel("Ask").accessibilityIdentifier("Ask.Submit")
            } else {
                Image(systemName: "magnifyingglass").accessibilityHidden(true)
            }
        }
        .padding(.horizontal, MarbleSpacing.m)
        .frame(minHeight: 48)
        .background(Theme.chipFillColor(for: scheme), in: RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder private func refinements(for request: TrainingQuestionRequest) -> some View {
        if request.supportsPeriod || request.name != nil {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
            layout {
                if request.supportsPeriod {
                    Menu("Change period") {
                        ForEach(TrainingPeriod.allCases.filter { period in
                            if case .monthly = request.kind { return [.month, .lastMonth].contains(period) }
                            if case .compare = request.kind { return period != .all }
                            return true
                        }, id: \.self) { period in
                            Button(period.label) { refine(period.label) }
                                .accessibilityIdentifier("Ask.PeriodOption.\(period.rawValue)")
                        }
                    }.frame(minHeight: 44).accessibilityIdentifier("Ask.ChangePeriod")
                }
                if !typeSize.isAccessibilitySize { Spacer() }
                Menu("Follow up") {
                    if case .ranking = request.kind {
                        ForEach(["By sets", "By days", "By reps", "By volume", "Top five"], id: \.self) { phrase in
                            Button(phrase) { refine(phrase) }
                                .accessibilityIdentifier("Ask.Refine.\(phrase)")
                        }
                    } else if request.name != nil {
                        if case .record = request.kind {
                            Button("First achieved") { refine("First achieved") }
                                .accessibilityIdentifier("Ask.Refine.First")
                        }
                        ForEach(["Logged single", "Five reps", "Estimated max", "Training totals"], id: \.self) { phrase in
                            Button(phrase) { refine(phrase) }
                                .accessibilityIdentifier("Ask.Refine.\(phrase)")
                        }
                    }
                    Button("Type a follow-up") {
                        followUp = FollowUp(request: request, exerciseID: matchedID, title: answer?.title ?? words)
                        words = ""
                        enteringQuestion = true
                    }.accessibilityIdentifier("Ask.Refine.Type")
                }.frame(minHeight: 44).accessibilityIdentifier("Ask.FollowUp")
            }.font(.subheadline.weight(.semibold))
        }
    }

    private func refine(_ phrase: String) {
        guard let submitted else { return }
        do {
            self.submitted = try submitted.followUp(phrase)
            refined = true
            refresh()
        } catch { failed(error) }
    }

    private func ask() {
        enteringQuestion = false
        do {
            if let followUp {
                submitted = try followUp.request.followUp(words)
                matchedID = followUp.exerciseID
                self.followUp = nil
                refined = true
                refresh()
                return
            }
            let request = try TrainingQuestionRequest.parse(words)
            let matches = try request.candidates(in: TrainingReader(context: context))
            submitted = request
            matchedID = matches.count == 1 ? matches.first?.id : nil
            candidates = matches.count > 1 ? matches : []
            refresh()
        } catch {
            failed(error)
        }
    }

    private var questionMenu: some View {
        Menu {
            Picker("Question", selection: $selection.question) {
                ForEach(TrainingQuestion.allCases, id: \.self) { q in
                    Label(q.rawValue, systemImage: q.glyph).tag(q)
                }
            }
        } label: {
            HStack(spacing: MarbleSpacing.s) {
                TrendsGlyphBadge(systemName: selection.question.glyph, accent: selection.question.accent.color(for: scheme), size: 36)
                Text(selection.question.rawValue).font(TrendsFont.chapter).multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: "chevron.up.chevron.down").font(.body.bold())
            }
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("Question")
        .accessibilityValue(selection.question.rawValue)
        .accessibilityIdentifier("Ask.Question")
    }

    private var exerciseButton: some View {
        Button { search = true } label: {
            HStack {
                if let exercise { ExerciseIconView(exercise: exercise, fontSize: 22, frameSize: 30) }
                Text(exercise?.name ?? (selection.question.allowsAll ? "All exercises" : "Choose exercise"))
                    .font(MarbleTypography.rowTitle).multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: "magnifyingglass")
            }
            .frame(minHeight: 48).contentShape(Rectangle())
        }
        .accessibilityIdentifier("Ask.Exercise")
    }

    @ViewBuilder private var options: some View {
        if selection.question == .rank {
            LabeledContent("Rank by") {
                Picker("Rank by", selection: $selection.ranking) {
                    ForEach(ExerciseRanking.allCases, id: \.self) { Text($0.label).tag($0) }
                }.labelsHidden().accessibilityIdentifier("Ask.Ranking")
            }.frame(minHeight: 44)
            Picker("Category", selection: $selection.group) {
                Text("All categories").tag(nil as ExerciseCategory?)
                ForEach(ExerciseCategory.allCases) { Text($0.displayName).tag(Optional($0)) }
            }.accessibilityIdentifier("Ask.Group")
            Stepper("Top \(selection.limit)", value: $selection.limit, in: 1...5)
                .accessibilityIdentifier("Ask.Limit")
        }
        if selection.question == .record {
            Divider()
            repControls
        }
        if selection.question == .load {
            HStack {
                TextField(exercise?.resistanceTrackingStyle == .singleDumbbellPair ? "Weight each" : "Weight",
                          value: $selection.weight, format: .number)
                    .keyboardType(.decimalPad).focused($enteringNumber).accessibilityIdentifier("Ask.Weight")
                Picker("Unit", selection: $selection.unit) {
                    ForEach(WeightUnit.allCases) { Text($0.symbol).tag($0) }
                }.pickerStyle(.segmented).frame(maxWidth: 128).accessibilityIdentifier("Ask.Unit")
            }.frame(minHeight: 44)
        }
        if selection.question == .sprint {
            HStack {
                TextField("Distance", value: $selection.distance, format: .number)
                    .keyboardType(.decimalPad).focused($enteringNumber).accessibilityIdentifier("Ask.Distance")
                Picker("Unit", selection: $selection.distanceUnit) {
                    ForEach(DistanceUnit.allCases) { Text($0.title).tag($0) }
                }.accessibilityIdentifier("Ask.DistanceUnit")
            }.frame(minHeight: 44)
        }
        if selection.question.usesPeriod {
            Divider()
            LabeledContent("Period") {
                Picker("Period", selection: selection.question == .compare ? $selection.comparison : $selection.period) {
                    ForEach(TrainingPeriod.allCases.filter { selection.question != .compare || $0 != .all }, id: \.self) {
                        Text($0.label).tag($0)
                    }
                }.labelsHidden().accessibilityIdentifier("Ask.Period")
            }.frame(minHeight: 44)
        } else if selection.question == .monthly {
            Picker("Month", selection: $selection.previous) {
                Text("This month").tag(false)
                Text("Last month").tag(true)
            }.pickerStyle(.segmented).accessibilityIdentifier("Ask.Month")
        } else if selection.question == .category {
            LabeledContent("Category") {
                Picker("Category", selection: $selection.category) {
                    ForEach(ExerciseCategory.allCases) { Text($0.displayName).tag($0) }
                }.labelsHidden().accessibilityIdentifier("Ask.Category")
            }
        } else if selection.question == .weekly || selection.question == .next {
            Text(selection.question == .weekly ? "Each day with logged sets counts once." : "Read the plan without advancing it.")
                .font(MarbleTypography.rowSubtitle).frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var repControls: some View {
        VStack(spacing: MarbleSpacing.xs) {
            LabeledContent("Reps") {
                Picker("Reps", selection: $selection.reps) {
                    ForEach(RepChoice.allCases, id: \.self) { Text($0.label).tag($0) }
                }.labelsHidden().accessibilityIdentifier("Ask.Reps")
            }.frame(minHeight: 44)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6),
                                     count: typeSize.isAccessibilitySize ? 2 : 3), spacing: 6) {
                ForEach([RepChoice.one, .three, .five, .eight, .ten, .eightToTwelve], id: \.self) { choice in
                    let chosen = selection.reps == choice
                    Button {
                        selection.reps = choice
                        MarbleHaptics.selection()
                    } label: {
                        Text(choice.label.replacingOccurrences(of: " reps", with: "").replacingOccurrences(of: " rep", with: ""))
                            .font(.body.weight(.semibold)).monospacedDigit()
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(chosen ? Theme.backgroundColor(for: scheme) : Theme.primaryTextColor(for: scheme))
                            .background(chosen ? Theme.primaryTextColor(for: scheme) : Theme.chipFillColor(for: scheme), in: RoundedRectangle(cornerRadius: 12))
                    }
                    .accessibilityLabel(choice.label)
                    .accessibilityAddTraits(chosen ? .isSelected : [])
                    .accessibilityIdentifier("Ask.Reps.\(choice.rawValue)")
                }
            }
            if selection.reps.fixed == nil {
                Stepper("From \(selection.low)", value: $selection.low, in: 1...999)
                    .onChange(of: selection.low) { _, low in selection.high = max(selection.high, low) }
                    .accessibilityIdentifier("Ask.Minimum")
                if selection.reps != .atLeast {
                    Stepper("Through \(selection.high)", value: $selection.high, in: selection.low...999)
                        .accessibilityIdentifier("Ask.Maximum")
                }
            }
            if selection.reps != .each {
                Toggle("First achieved", isOn: $selection.first)
                    .tint(TrendsPalette.record.color(for: scheme))
                    .frame(minHeight: 44).accessibilityIdentifier("Ask.First")
            }
        }
    }

    @ViewBuilder private var result: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.s) {
            if let answer {
                TrainingAnswerLabel(answer: answer)
                if let submitted { refinements(for: submitted) }
                if let raw = answer.setID, let id = UUID(uuidString: raw) {
                    NavigationLink {
                        TrainingSetView(id: id)
                    } label: {
                        Label("View logged set", systemImage: "arrow.up.right").font(.body.weight(.semibold))
                            .frame(minHeight: 44)
                    }.accessibilityIdentifier("Ask.Source")
                }
            } else {
                Text(failure ?? "Choose an exercise to see your answer.")
                    .accessibilityIdentifier("Ask.Empty")
            }
        }
        .trendsCard()
    }

    /// Show a real registered phrase for this kind of answer. More complex
    /// questions go through the guided shortcut, which accepts a full sentence.
    private var siriExample: String? {
        let frequency = "Siri, what was my most repeated exercise last month in Marble?"
        let volume = "Siri, which exercise had the most volume last month in Marble?"
        let sessions = "Siri, how many workouts did I finish last month in Marble?"
        let days = "Siri, how many days did I train this month in Marble?"
        let estimate = "Siri, what is my estimated max on squat in Marble?"
        let last = "Siri, when did I last squat in Marble?"
        if let submitted {
            switch submitted.kind {
            case .ranking(.volume, _): return volume
            case .ranking: return frequency
            case .sessions: return sessions
            case .totals: return days
            case .best(.estimatedMax): return estimate
            case .last: return last
            case .record: return "Siri, what is my one rep best on squat in Marble?"
            default: return nil
            }
        }
        if !words.isEmpty || followUp != nil { return nil }
        switch selection.question {
        case .sessions: return sessions
        case .rank: return selection.ranking == .volume ? volume : frequency
        case .totals: return days
        case .estimate: return estimate
        case .last: return last
        default: return nil
        }
    }

    private var shortcutGuide: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.s) {
            Label("With Siri", systemImage: "waveform").font(TrendsFont.section)
            if let siriExample {
                Text("“\(siriExample)”")
                Text("For more questions, say “Ask Marble about my training” and answer the prompt.")
                    .font(MarbleTypography.rowSubtitle)
            } else if !words.isEmpty || followUp != nil {
                Text("“Siri, ask Marble about my training.”")
                Text("At the prompt, try “Top three exercises by volume last month”.")
                    .font(MarbleTypography.rowSubtitle)
            } else if selection.question == .record {
                Text("“Siri, check my rep record in Marble.”")
                    .font(MarbleTypography.rowTitle).fixedSize(horizontal: false, vertical: true)
                Text("Try “One rep best on squat” when prompted. To skip the questions, save Check Rep Record with your favorite lift and range in Shortcuts.")
                    .font(MarbleTypography.rowSubtitle).foregroundStyle(Theme.secondaryTextColor(for: scheme))
            } else {
                Text("“Siri, my \(selection.question.rawValue.lowercased()).”")
                    .font(MarbleTypography.rowTitle).fixedSize(horizontal: false, vertical: true)
                Text("In Shortcuts, add Marble’s \(String(localized: selection.question.action)) action, set your options and name it “My \(selection.question.rawValue.lowercased())”.")
                    .font(MarbleTypography.rowSubtitle).foregroundStyle(Theme.secondaryTextColor(for: scheme))
            }
            ShortcutsLink().accessibilityIdentifier("Ask.Shortcuts")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, MarbleSpacing.s)
    }

    private func refresh() {
        do {
            guard candidates.isEmpty else { return }
            let reader = TrainingReader(context: context)
            if let submitted {
                answer = try submitted.answer(using: reader, exerciseID: matchedID)
            } else if words.isEmpty && followUp == nil {
                answer = try selection.answer(using: reader)
            } else { return }
            failure = nil
        } catch {
            failed(error)
        }
    }

    private func failed(_ error: Error) {
        answer = nil
        failure = (error as? WorkoutIntentFailure)?.message ?? "Marble couldn’t read your workout history. Try again."
    }
}

/// An old answer always opens its source UUID, even when outside the chart window.
/// No editable bindings, note text, or automatic write-back on dismissal.
struct TrainingSetView: View {
    @Query private var rows: [SetEntry]
    @Query private var details: [SprintRepDetail]
    @Environment(\.colorScheme) private var scheme

    init(id: UUID) {
        _rows = Query(filter: #Predicate<SetEntry> { $0.id == id })
        _details = Query(filter: #Predicate<SprintRepDetail> { $0.setEntryID == id })
    }

    var body: some View {
        ScrollView {
            if let entry = rows.first {
                VStack(alignment: .leading, spacing: MarbleSpacing.m) {
                    Text(entry.performedAt.formatted(date: .long, time: .omitted)).font(MarbleTypography.rowSubtitle)
                    SetRowView(entry: entry, sprintDetail: details.first, accessibilityIdentifier: "TrainingSet.Row")
                    if let imported = entry.importedWorkout {
                        Text("Imported from \(imported.displayOrigin)").font(MarbleTypography.caption)
                    }
                }
                .trendsCard().padding(MarbleLayout.pagePadding)
            } else {
                ContentUnavailableView("Set unavailable", systemImage: "figure.strengthtraining.traditional",
                                       description: Text("This set may have been removed from your journal."))
            }
        }
        .background(Theme.backgroundColor(for: scheme))
        .navigationTitle("Logged set")
        .navigationBarTitleDisplayMode(.inline)
    }
}
