import SwiftData
import SwiftUI
import UniformTypeIdentifiers

private nonisolated struct AnalysisFile: FileDocument, Transferable {
    let data: Data
    static var readableContentTypes: [UTType] { [.commaSeparatedText] }
    init(_ csv: String) { data = Data(csv.utf8) }
    init(configuration: ReadConfiguration) throws {
        guard let contents = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        data = contents
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { $0.data }
            .suggestedFileName("Marble-Workouts.csv")
    }
}

struct WorkoutAnalysisView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var scheme
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @State private var period: TrainingPeriod = .thirtyDays
    @State private var exerciseID: UUID?
    @State private var category: ExerciseCategory?
    @State private var detail: AnalysisDetail = .sets
    @State private var focus: AnalysisFocus
    @State private var hideNames = false
    @State private var snapshot: WorkoutAnalysis?
    @State private var message: String?
    @State private var confirmCopy = false
    @State private var exporting = false
    @State private var document: AnalysisFile?

    init(period: TrainingPeriod = .thirtyDays, exerciseID: UUID? = nil,
         category: ExerciseCategory? = nil, focus: AnalysisFocus = .overview) {
        _category = State(initialValue: category)
        _focus = State(initialValue: focus)
        _period = State(initialValue: period)
        _exerciseID = State(initialValue: exerciseID)
    }

    var body: some View {
        List {
            Section {
                Picker("Focus", selection: $focus) {
                    ForEach(AnalysisFocus.allCases, id: \.self) { Text($0.label).tag($0) }
                }.accessibilityIdentifier("Analysis.Focus")
                Picker("Period", selection: $period) {
                    ForEach(TrainingPeriod.allCases, id: \.self) { Text($0.label).tag($0) }
                }.accessibilityIdentifier("Analysis.Period")
                if exerciseID == nil || category != nil {
                    Picker("Category", selection: $category) {
                        Text("All categories").tag(nil as ExerciseCategory?)
                        ForEach(ExerciseCategory.allCases) { Text($0.displayName).tag(Optional($0)) }
                    }.accessibilityIdentifier("Analysis.Category")
                }
                Picker("Exercise", selection: $exerciseID) {
                    Text("All exercises").tag(nil as UUID?)
                    ForEach(exercises.filter { category == nil || $0.category == category }) {
                        Text($0.name).tag(Optional($0.id))
                    }
                }.accessibilityIdentifier("Analysis.Exercise")
                Picker("Detail", selection: $detail) {
                    ForEach(AnalysisDetail.allCases, id: \.self) { Text($0.label).tag($0) }
                }.accessibilityIdentifier("Analysis.Detail")
                Toggle("Hide exercise names", isOn: $hideNames)
                    .accessibilityIdentifier("Analysis.HideNames")
            } header: {
                Text("Choose what to include")
            } footer: {
                Text("Notes, body measurements, supplements, photos and external workout imports stay private. This is a one-time copy.")
            }

            if let snapshot, let document {
                Section {
                    NavigationLink {
                        AnalysisPreview(snapshot: snapshot)
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Review \(snapshot.sets) \(snapshot.sets == 1 ? "set" : "sets")")
                                .font(.headline)
                            Text("\(snapshot.days) \(snapshot.days == 1 ? "training day" : "training days") · \(snapshot.dates)")
                                .font(.subheadline).foregroundStyle(Theme.secondaryTextColor(for: scheme))
                            if snapshot.excluded > 0 {
                                Text("\(snapshot.excluded) external \(snapshot.excluded == 1 ? "set" : "sets") excluded").font(.caption)
                            }
                        }.padding(.vertical, 4)
                    }.accessibilityIdentifier("Analysis.Review")
                    Text(snapshot.disclosure)
                        .font(.footnote).foregroundStyle(Theme.secondaryTextColor(for: scheme))
                        .accessibilityIdentifier("Analysis.Disclosure")
                    if snapshot.canCopy {
                        Button { confirmCopy = true } label: {
                            Label("Copy and open ChatGPT", systemImage: "doc.on.clipboard")
                        }.accessibilityIdentifier("Analysis.Copy")
                    }
                    Button { exporting = true } label: {
                        Label("Save CSV to Files", systemImage: "folder")
                    }.accessibilityIdentifier("Analysis.Save")
                    ShareLink(item: document, preview: SharePreview("Marble Workouts.csv")) {
                        Label("Share CSV", systemImage: "square.and.arrow.up")
                    }.accessibilityIdentifier("Analysis.Share")
                } header: {
                    Text("Workout data")
                } footer: {
                    Text(snapshot.canCopy
                        ? "Paste into ChatGPT and review before sending. Or save the file and attach it in a chat. OpenAI processes what you send under your ChatGPT settings."
                        : "For a smaller copy, try weekly totals. Or save the file and attach it in ChatGPT. OpenAI processes what you send under your ChatGPT settings.")
                }
                Section("Suggested question") {
                    Text(snapshot.prompt).font(.subheadline).textSelection(.enabled)
                    Button("Copy question") { copy(snapshot.prompt); message = "Question copied for two minutes." }
                        .accessibilityIdentifier("Analysis.CopyPrompt")
                }
            }

            if let message {
                Section { Text(message).accessibilityIdentifier("Analysis.Status") }
            }

            Section("Keep using ChatGPT") {
                DisclosureGroup("Refresh with Shortcuts") {
                    Text("In Shortcuts, add Prepare Workout Analysis from Marble. Choose the period, category, exercise, focus and detail. You can hide exercise names. Add Use Model, select Extension Model (ChatGPT), insert the previous result and add Show Result. Name the shortcut, then run it from Siri. Marble asks before releasing the data each time. Requires a compatible setup.")
                }.accessibilityIdentifier("Analysis.Shortcuts")
                DisclosureGroup("Connect through Apple Health") {
                    Text("For workout summaries, turn on Send sessions to Apple Health in Marble Settings. If Health is available in ChatGPT, open Health there and connect Apple Health. Choose the workout permissions you want. Individual set weights and reps stay in Marble. Use a one-time copy for those details.")
                    Link("About Health in ChatGPT", destination: URL(string: "https://help.openai.com/en/articles/20001036-health-in-chatgpt")!)
                        .accessibilityIdentifier("Analysis.HealthHelp")
                }.accessibilityIdentifier("Analysis.Health")
            }
        }
        .listStyle(.insetGrouped)
        .tint(Theme.primaryTextColor(for: scheme))
        .navigationTitle("Analyze with ChatGPT")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if snapshot == nil { refresh() } }
        .onChange(of: period) { refresh() }
        .onChange(of: exerciseID) { refresh() }
        .onChange(of: category) {
            exerciseID = nil
            refresh()
        }
        .onChange(of: detail) { refresh() }
        .onChange(of: focus) { refresh() }
        .onChange(of: hideNames) { refresh() }

        .fileExporter(isPresented: $exporting, document: document, contentType: .commaSeparatedText,
                      defaultFilename: "Marble-Workouts") { result in
            switch result {
            case .success: message = "CSV saved. Attach it in ChatGPT to start your analysis."
            case .failure: message = "Couldn’t save the file. Choose a different location."
            }
        }
        .alert("Copy workout data?", isPresented: $confirmCopy) {
            Button("Copy and open ChatGPT") {
                guard let snapshot, snapshot.canCopy else { return }
                copy(snapshot.text)
                message = "Copied for two minutes. Paste into a chat to review and send."
                openURL(URL(string: "https://chatgpt.com/")!)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("\(snapshot?.disclosure ?? "") Copied locally for two minutes. ChatGPT opens without your data. Paste and send only if you want to share with OpenAI.")
        }
    }

    private func copy(_ text: String) {
        UIPasteboard.general.setItems([[UTType.utf8PlainText.identifier: text]],
                                     options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(120)])
    }

    private func refresh() {
        do {
            let result = try WorkoutAnalysis.make(reader: TrainingReader(context: context), period: period, exerciseID: exerciseID,
                                                 category: category, detail: detail, focus: focus, hideNames: hideNames)
            snapshot = result
            document = AnalysisFile(result.csv)
            message = nil
        } catch {
            snapshot = nil
            document = nil
            message = (error as? WorkoutIntentFailure)?.message ?? "Couldn’t prepare your workout data. Try again."
        }
    }
}

private struct AnalysisPreview: View {
    let snapshot: WorkoutAnalysis
    var body: some View {
        let lines = snapshot.csv.components(separatedBy: "\r\n").dropLast()
        List {
            if !snapshot.localExerciseNames.isEmpty {
                Section {
                    DisclosureGroup("Exercise key · only in Marble") {
                        ForEach(snapshot.localExerciseNames.indices, id: \.self) { index in
                            LabeledContent("E\(index + 1)", value: snapshot.localExerciseNames[index])
                        }
                    }.accessibilityIdentifier("Analysis.Key")
                } footer: {
                    Text("These names stay out of the copy and CSV. Keys can change with each selection.")
                }
            }
            Section("Question") { Text(snapshot.prompt).textSelection(.enabled) }
            Section("CSV contents · \(max(0, lines.count - 1)) rows") {
                ForEach(lines.indices, id: \.self) { index in
                    Text(lines[index]).font(.system(.footnote, design: .monospaced)).textSelection(.enabled)
                }
            }
        }
        .navigationTitle("Review data")
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("Analysis.Preview")
    }
}
