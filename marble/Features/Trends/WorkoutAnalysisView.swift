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
    @State private var snapshot: WorkoutAnalysis?
    @State private var message: String?
    @State private var confirmCopy = false
    @State private var exporting = false
    @State private var document: AnalysisFile?

    init(period: TrainingPeriod = .thirtyDays, exerciseID: UUID? = nil) {
        _period = State(initialValue: period)
        _exerciseID = State(initialValue: exerciseID)
    }

    var body: some View {
        List {
            Section {
                Picker("Period", selection: $period) {
                    ForEach(TrainingPeriod.allCases, id: \.self) { Text($0.label).tag($0) }
                }.accessibilityIdentifier("Analysis.Period")
                Picker("Exercise", selection: $exerciseID) {
                    Text("All exercises").tag(nil as UUID?)
                    ForEach(exercises) { Text($0.name).tag(Optional($0.id)) }
                }.accessibilityIdentifier("Analysis.Exercise")
            } header: {
                Text("Choose what to include")
            } footer: {
                Text("Creates a one-time snapshot. Includes exercise names, categories, dates, sets, reps, weights, distances and times. Excludes notes, measurements, supplements, photos and workouts imported from external services.")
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
                                Text("\(snapshot.excluded) external sets excluded").font(.caption)
                            }
                        }.padding(.vertical, 4)
                    }.accessibilityIdentifier("Analysis.Review")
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
                        : "For this many sets, save the file and attach it in ChatGPT. OpenAI processes what you send under your ChatGPT settings.")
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
                    Text("In Shortcuts, add Prepare Workout Analysis from Marble. Choose a period and optionally an exercise. Add Use Model, select Extension Model (ChatGPT), insert the previous result and add Show Result. Name the shortcut, then run it from Siri. Marble asks before releasing the data each time. Requires a compatible setup.")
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

        .fileExporter(isPresented: $exporting, document: document, contentType: .commaSeparatedText,
                      defaultFilename: "Marble-Workouts") { result in
            switch result {
            case .success: message = "CSV saved. Attach it in ChatGPT to start your analysis."
            case .failure: message = "Couldn’t save the file. Choose a different location."
            }
        }
        .confirmationDialog("Copy workout data?", isPresented: $confirmCopy, titleVisibility: .visible) {
            Button("Copy and open ChatGPT") {
                guard let snapshot, snapshot.canCopy else { return }
                copy(snapshot.text)
                message = "Copied for two minutes. Paste into a chat to review and send."
                openURL(URL(string: "https://chatgpt.com/")!)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The selected sets and question go on this device’s clipboard for two minutes. ChatGPT opens without your data. Paste and send only if you want to share with OpenAI.")
        }
    }

    private func copy(_ text: String) {
        UIPasteboard.general.setItems([[UTType.utf8PlainText.identifier: text]],
                                     options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(120)])
    }

    private func refresh() {
        do {
            let result = try WorkoutAnalysis.make(reader: TrainingReader(context: context), period: period, exerciseID: exerciseID)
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
            Section("Question") { Text(snapshot.prompt).textSelection(.enabled) }
            Section("CSV contents · \(snapshot.sets) sets") {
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
