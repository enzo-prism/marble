import SwiftData
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Where the text-entry flow lives. The primary tab keeps a draft alive across
/// tab switches; the sheet mode preserves the scan/import handoff experience.
enum WorkoutTextEntryPresentation: Equatable {
    case sheet
    case primaryTab
}

/// The end-to-end "type or paste a workout" flow: free text → on-device parse →
/// review matches/edit → add to journal. The review step is the scan flow's
/// reviewer plus per-exercise library matching, so the user approves exactly
/// which rows are reused or created.
struct WorkoutTextEntryView: View {
    @State private var viewModel: WorkoutTextEntryViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(QuickLogCoordinator.self) private var quickLog
    @FocusState private var textFocused: Bool
    @Query(WorkoutSessionQueries.recentCompleted) private var recentSessions: [WorkoutSession]
    @Query(WorkoutSessionQueries.active) private var activeSessions: [WorkoutSession]
    /// Exercises opened for editing in review; the rest read as one line.
    @State private var openExercises: Set<UUID> = []
    /// A repeated note needs a new date, so the date leads the review. It stays
    /// there after the date changes instead of jumping away mid-edit.
    @State private var datesFirst = false
    @State private var clearedNote: (text: String, example: Bool)?
    @State private var showingDiscardDialog = false
    /// Whether the clipboard holds text worth offering a Paste button for.
    /// `hasStrings` reads no content, so it never trips the paste-permission
    /// prompt; refreshed when the sheet appears and when the app foregrounds.
    @State private var clipboardHasText = false
    @State private var libraryRoute: SavedWorkoutRoute?
    @State private var launchingSaved = false
    @State private var savedWorkout: WorkoutSession?
    @State private var showingWorkoutSources = false
    @State private var showingFileImporter = false
    @State private var checkingUnit = false
    @State private var showingUnitChoice = false
    @State private var showingDictation = false
    @State private var showingSharedInbox = false
    @State private var sharedWorkoutCount = 0
    @State private var showingPlan = false
    @State private var showingSettings = false
    @State private var showingIncomingTextChoice = false
    @State private var pendingIncomingText: String?
    @State private var pendingReviewDraft: ParsedWorkoutDraft?
    @State private var showingIncomingReviewChoice = false
    @State private var showingSavedSheetDraft = false
    @State private var hasSavedSheetDraft = false
    private let autoPreviewOnAppear: Bool
    private let presentation: WorkoutTextEntryPresentation
    private let onShowJournal: (() -> Void)?
    private let onShowWorkout: (() -> Void)?
    private let prewarmsModel: Bool
    @State private var didAutoPreview = false
    @State private var didPrewarmModel = false

    init(
        initialText: String = "",
        autoPreview: Bool? = nil,
        presentation: WorkoutTextEntryPresentation = .sheet,
        onShowJournal: (() -> Void)? = nil,
        onShowWorkout: (() -> Void)? = nil,
        prewarmsModel: Bool = true,
        draftStore: (any WorkoutEntryDraftStoring)? = nil
    ) {
        let trimmed = initialText.trimmingCharacters(in: .whitespacesAndNewlines)
        let store = draftStore ?? WorkoutEntryDraftStore.applicationStore(
            slot: presentation == .primaryTab ? "primary" : "sheet"
        )
        let model = WorkoutTextEntryViewModel(initialText: initialText, draftStore: store)
        _viewModel = State(wrappedValue: model)
        _pendingIncomingText = State(initialValue: (model.hasRestoredDraft || model.hasUnreadableSavedDraft) && !trimmed.isEmpty ? initialText : nil)
        self.autoPreviewOnAppear = autoPreview ?? !trimmed.isEmpty
        self.presentation = presentation
        self.onShowJournal = onShowJournal
        self.onShowWorkout = onShowWorkout
        self.prewarmsModel = prewarmsModel
    }

    init(initialReviewDraft: ParsedWorkoutDraft, draftStore: (any WorkoutEntryDraftStoring)? = nil) {
        let model = WorkoutTextEntryViewModel(draftStore: draftStore ?? WorkoutEntryDraftStore.applicationStore(slot: "sheet"))
        self.init(viewModel: model)
        // View values can be reconstructed after commit. Only the retained
        // model's appearance lifecycle may create a new persistent draft.
        _pendingReviewDraft = State(initialValue: initialReviewDraft)
    }

    /// Test seam so unit-driven previews aren't required to go through `init(initialText:)`.
    init(
        viewModel: WorkoutTextEntryViewModel,
        presentation: WorkoutTextEntryPresentation = .sheet,
        onShowJournal: (() -> Void)? = nil,
        onShowWorkout: (() -> Void)? = nil,
        prewarmsModel: Bool = true
    ) {
        _viewModel = State(wrappedValue: viewModel)
        self.autoPreviewOnAppear = false
        self.presentation = presentation
        self.onShowJournal = onShowJournal
        self.onShowWorkout = onShowWorkout
        self.prewarmsModel = prewarmsModel
    }

    var body: some View {
        NavigationStack {
            content
                .background(Theme.backgroundColor(for: colorScheme))
                .navigationTitle(navigationTitle)
                .navigationBarTitleDisplayMode(.inline)
                .navigationBarGlassBackground()
                .toolbar { toolbarContent }
                .safeAreaInset(edge: .top) {
                    if presentation == .primaryTab && sharedWorkoutCount > 0 {
                        Button("Shared Workouts (\(sharedWorkoutCount))", systemImage: "tray") { showingSharedInbox = true }
                            .buttonStyle(MarbleActionButtonStyle())
                            .accessibilityIdentifier("WorkoutEntry.SharedInbox")
                            .padding(.horizontal)
                    }
                    if presentation == .primaryTab && hasSavedSheetDraft {
                        Button("Resume Saved Import", systemImage: "square.and.pencil") {
                            showingSavedSheetDraft = true
                        }
                        .buttonStyle(MarbleActionButtonStyle())
                        .accessibilityIdentifier("WorkoutEntry.Draft.ResumeSheet")
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Theme.backgroundColor(for: colorScheme))
                    }
                    if let message = viewModel.draftStorageMessage {
                        VStack(alignment: .leading) {
                            Text(message).font(MarbleTypography.body)
                            Button(viewModel.hasUnreadableSavedDraft ? "Try Opening Again" : "Try Saving Again") {
                                if viewModel.hasUnreadableSavedDraft { viewModel.retryOpeningDraft() }
                                else { viewModel.saveDraftNow() }
                            }
                                .buttonStyle(MarbleActionButtonStyle())
                                .accessibilityIdentifier("WorkoutEntry.Draft.Retry")
                        }
                        .padding()
                        .background(Theme.backgroundColor(for: colorScheme))
                    }
                }
        }
        // HIG sheet-dismissal protection: a swipe-down must not silently throw
        // away typed text or a reviewed draft; the imported phase stays freely
        // dismissible.
        .interactiveDismissDisabled(presentation == .sheet && hasUnsavedEdits)
        .confirmationDialog(
            "Discard this import?",
            isPresented: $showingDiscardDialog,
            titleVisibility: .visible
        ) {
            Button("Discard", role: .destructive) { discardCurrentDraft() }
                .accessibilityIdentifier("WorkoutEntry.Draft.ConfirmDiscard")
            if presentation == .sheet && !viewModel.hasUnreadableSavedDraft {
                Button("Save Draft & Close") {
                    if viewModel.saveDraftNow() { dismiss() }
                }
                .accessibilityIdentifier("WorkoutEntry.Draft.SaveAndClose")
            }
            Button("Keep Editing", role: .cancel) {}
        }
        .confirmationDialog(
            "Use the workout you selected?",
            isPresented: $showingIncomingReviewChoice,
            titleVisibility: .visible
        ) {
            Button("Replace with Selected Workout", role: .destructive) {
                guard let incoming = pendingReviewDraft else { return }
                pendingReviewDraft = nil
                viewModel.startReview(with: incoming)
            }
            .accessibilityIdentifier("WorkoutEntry.Incoming.Repeat")
            Button("Keep Saved Draft", role: .cancel) { pendingReviewDraft = nil }
                .accessibilityIdentifier("WorkoutEntry.Incoming.KeepSaved")
        }
        .confirmationDialog(
            "You already have a workout draft",
            isPresented: $showingIncomingTextChoice,
            titleVisibility: .visible
        ) {
            if viewModel.phase == .input {
                Button("Add to Current Draft") { applyIncomingText(replacing: false) }
                    .accessibilityIdentifier("WorkoutEntry.Incoming.Append")
            }
            Button("Replace Current Draft", role: .destructive) { applyIncomingText(replacing: true) }
                .accessibilityIdentifier("WorkoutEntry.Incoming.Replace")
            Button("Keep Current Draft", role: .cancel) { pendingIncomingText = nil }
                .accessibilityIdentifier("WorkoutEntry.Incoming.Keep")
        } message: {
            Text("Choose how to handle the workout sent to Marble.")
        }
        // Apple's Foundation Models guidance reserves prewarming for a strong
        // near-term signal. The first typed character while the editor is
        // focused is that signal; merely launching the default tab is not.
        .task(id: textFocused && !viewModel.text.isEmpty) {
            guard prewarmsModel,
                  textFocused,
                  !viewModel.text.isEmpty,
                  !didPrewarmModel else { return }
            didPrewarmModel = true
            FoundationModelsWorkoutScanParser.prewarm()
        }
        .task { clipboardHasText = UIPasteboard.general.hasStrings }
        .task {
            if let incoming = pendingReviewDraft,
               viewModel.prepareInitialReview(incoming, in: modelContext) {
                pendingReviewDraft = nil
            }
        }
        .task {
            guard autoPreviewOnAppear, !didAutoPreview, !viewModel.hasRestoredDraft, !viewModel.hasUnreadableSavedDraft else { return }
            didAutoPreview = true
            await viewModel.preview(in: modelContext)
        }
        .task {
            refreshSavedSheetDraft()
            consumePendingTextImportIfNeeded()
        }
        .onChange(of: viewModel.hasRestoredDraft) { wasRestored, isRestored in
            if wasRestored && !isRestored && pendingIncomingText != nil {
                showingIncomingTextChoice = true
            } else if wasRestored && !isRestored && pendingReviewDraft != nil {
                showingIncomingReviewChoice = true
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .marbleOpenTextImport)) { _ in
            consumePendingTextImportIfNeeded()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            clipboardHasText = UIPasteboard.general.hasStrings
            refreshSavedSheetDraft()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { viewModel.saveDraftNow() }
        }
        .onDisappear { viewModel.saveDraftNow() }
        .sheet(isPresented: $showingSavedSheetDraft, onDismiss: refreshSavedSheetDraft) {
            WorkoutTextEntryView(presentation: .sheet)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $libraryRoute, onDismiss: {
            if launchingSaved {
                launchingSaved = false
                onShowWorkout?()
            } else if presentation == .sheet {
                dismiss()
            }
        }) { route in
            SavedWorkoutsView(route: route, openSession: onShowWorkout == nil ? nil : { launchingSaved = true })
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingWorkoutSources) {
            ImportView.default()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .fileImporter(
            isPresented: $showingFileImporter,
            allowedContentTypes: [.commaSeparatedText, .plainText],
            allowsMultipleSelection: true
        ) { result in
            ingestFiles(result)
        }
        .sheet(isPresented: $showingPlan) {
            SplitView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .sheetGlassBackground()
        }
        .task { sharedWorkoutCount = (try? SharedWorkoutInbox.items().count) ?? 0 }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { sharedWorkoutCount = (try? SharedWorkoutInbox.items().count) ?? 0 }
        }
        .sheet(isPresented: $showingSharedInbox, onDismiss: { sharedWorkoutCount = (try? SharedWorkoutInbox.items().count) ?? 0 }) { SharedWorkoutInboxView() }
        .sheet(isPresented: $showingDictation) {
            WorkoutDictationSheet { text in
                guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
                viewModel.ingestPastedText(text)
            }
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .sheetGlassBackground()
        }
    }

    // MARK: - Phases

    @ViewBuilder
    private var content: some View {
        if viewModel.hasRestoredDraft || viewModel.hasUnreadableSavedDraft {
            ScrollView {
                VStack(spacing: MarbleSpacing.l) {
                    Image(systemName: "square.and.pencil").font(.largeTitle).accessibilityHidden(true)
                    Text(viewModel.hasUnreadableSavedDraft ? "Your draft needs attention" : "Your workout draft is ready").font(MarbleTypography.screenTitle)
                    Text(viewModel.hasUnreadableSavedDraft ? "Try opening your saved draft again, or discard it to start a new workout." : "Your edits and exercise matches are saved. Pick up where you left off.")
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    Button("Resume Workout") { viewModel.resumeDraft(in: modelContext) }
                        .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .primary))
                        .disabled(viewModel.hasUnreadableSavedDraft)
                        .accessibilityIdentifier("WorkoutEntry.Draft.Resume")
                    Button("Discard Draft", role: .destructive) { showingDiscardDialog = true }
                        .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true))
                        .accessibilityIdentifier("WorkoutEntry.Draft.Discard")
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: 560)
                .padding(MarbleSpacing.l)
                .frame(maxWidth: .infinity)
            }
        } else {
        switch viewModel.phase {
        case .input: inputView
        case .processing: processingView
        case .batchReview:
            WorkoutTextBatchReview(
                viewModel: viewModel,
                onReview: { viewModel.openSession($0) },
                onImport: { viewModel.commitSelected(into: modelContext) }
            )
        case .review:
            if viewModel.isWorkoutTable {
                planReview
            } else {
                reviewView
                    .onChange(of: viewModel.alreadyImported, initial: true) { _, repeated in
                        if repeated { datesFirst = true }
                    }
                    .onDisappear { datesFirst = false }
            }
        case .imported: importedView
        }
        }
    }

    private var planReview: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                TextField("Workout title", text: $viewModel.draft.title, axis: .vertical)
                    .font(MarbleTypography.hero)
                    .accessibilityLabel("Workout title")
                    .accessibilityIdentifier("Saved.Title")
                Text("Save now and log each set when you train.")
                    .font(MarbleTypography.body)
                WorkoutOutline(draft: viewModel.draft)
            }
            .frame(maxWidth: MarbleLayout.formMaxWidth, alignment: .leading)
            .padding()
        }
        .safeAreaInset(edge: .bottom) {
            VStack {
                if let error = viewModel.errorMessage { Text(error).font(MarbleTypography.rowSubtitle) }
                saveAction
            }
            .padding()
            .background(Theme.backgroundColor(for: colorScheme))
        }
    }

    private var saveAction: some View {
        Button {
            if let id = viewModel.saveForLater(in: modelContext) {
                libraryRoute = SavedWorkoutRoute(workout: id)
                MarbleHaptics.success()
            }
        } label: {
            HStack(spacing: MarbleSpacing.s) {
                Image(systemName: "bookmark").accessibilityHidden(true)
                Text("Save workout")
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true,
            prominence: viewModel.isWorkoutTable ? .primary : .standard))
        .disabled(!viewModel.canTrainFromNote)
        .accessibilityLabel("Save workout")
        .accessibilityIdentifier("Saved.Save")
    }

    private var inputView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MarbleSpacing.m) {
                if showsStartCard, let onShowWorkout {
                    AddStartCard(active: activeSessions.first, recent: recentSessions, onOpen: onShowWorkout)
                }
                HStack(alignment: .firstTextBaseline, spacing: MarbleSpacing.xs) {
                    let largeText = dynamicTypeSize.isAccessibilitySize
                    let title = viewModel.isExample ? "Sample note" : "Workout note"
                    Text(largeText ? (viewModel.isExample ? "Sample" : "Note") : title)
                        .font(MarbleTypography.heading)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                    if !viewModel.text.isEmpty {
                        clearWorkoutButton
                    } else if let note = clearedNote {
                        Button {
                            viewModel.startNewWorkout(with: note.text, example: note.example)
                            MarbleHaptics.lightImpact()
                            clearedNote = nil
                        } label: {
                            Text(largeText ? "Undo" : "Undo clear")
                                .accessibilityLabel("Undo clear")
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .font(MarbleTypography.button)
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("TextEntry.UndoClear")
                    }
                }
                .frame(minHeight: 44)

                VStack(spacing: 0) {
                    noteEditor
                    Divider().padding(.horizontal, MarbleSpacing.m)
                    sourceActions
                        .padding(.horizontal, MarbleSpacing.s)
                        .padding(.vertical, MarbleSpacing.xxxs)
                }
                .background(Theme.controlFillColor(for: colorScheme), in: .rect(cornerRadius: 18))
                .overlay {
                    RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(textFocused ? Theme.primaryTextColor(for: colorScheme) :
                                        Theme.subtleDividerColor(for: colorScheme), lineWidth: textFocused ? 2 : 1)
                        .allowsHitTesting(false)
                }
                .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: textFocused)
                .onChange(of: viewModel.text) {
                    if !viewModel.text.isEmpty { clearedNote = nil }
                }

                if viewModel.isExample {
                    Label("Practice only. This won’t go in your log.", systemImage: "info.circle")
                        .font(MarbleTypography.rowTitle)
                        .accessibilityIdentifier("WorkoutEntry.ExampleNotice")
                }

                if viewModel.text.isEmpty {
                    if offersExamples { examples }
                } else if let preview = viewModel.livePreview {
                    livePreviewView(preview)
                }

                Label(viewModel.privacyCaption, systemImage: "lock.fill")
                    .font(MarbleTypography.caption)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("WorkoutEntry.IntelligenceStatus")

                if let message = viewModel.errorMessage {
                    Text(message)
                        .font(MarbleTypography.rowMeta)
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                        .accessibilityIdentifier("TextEntry.Error")
                }
            }
            .padding(MarbleSpacing.m)
            .frame(maxWidth: MarbleLayout.formMaxWidth)
            .frame(maxWidth: .infinity)
        }
        .animation(reduceMotion ? nil : .snappy, value: showsStartCard)
        .accessibilityIdentifier("WorkoutEntry.Root")
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            if presentation == .primaryTab, !textFocused,
               viewModel.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Button {
                    MarbleHaptics.lightImpact()
                    quickLog.open()
                } label: {
                    Label("Log a set", systemImage: "plus")
                }
                // The start card holds the screen's one primary action.
                .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: showsStartCard ? .standard : .primary))
                .padding(.horizontal, MarbleSpacing.m)
                .padding(.vertical, MarbleSpacing.s)
                .frame(maxWidth: MarbleLayout.formMaxWidth)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("WorkoutEntry.LogSet")
                .background(Theme.backgroundColor(for: colorScheme))
                .overlay(alignment: .top) { Divider() }
            } else {
                reviewButton
            }
        }
    }

    private var reviewButton: some View {
        Button {
            textFocused = false
            let original = viewModel.text
            checkingUnit = true
            Task {
                let needsUnit = await viewModel.needsUnitChoice()
                checkingUnit = false
                guard viewModel.text == original, viewModel.phase == .input else { return }
                if needsUnit { showingUnitChoice = true }
                else { await viewModel.preview(in: modelContext) }
            }
        } label: {
            Text(previewButtonTitle)
        }
        .buttonStyle(MarbleActionButtonStyle(
            isEnabledOverride: !viewModel.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            expandsHorizontally: true,
            prominence: .primary
        ))
        .disabled(checkingUnit || viewModel.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        .padding(.horizontal, MarbleSpacing.m)
        .padding(.vertical, MarbleSpacing.s)
        .frame(maxWidth: MarbleLayout.formMaxWidth)
        .frame(maxWidth: .infinity)
        .background(Theme.backgroundColor(for: colorScheme))
        .accessibilityIdentifier("TextEntry.Preview")
        .confirmationDialog("Which unit did you use for weights without a unit?", isPresented: $showingUnitChoice, titleVisibility: .visible) {
            ForEach(WeightUnit.allCases) { unit in
                Button(unit.symbol) {
                    viewModel.chooseDefaultUnit(unit)
                    Task { await viewModel.preview(in: modelContext) }
                }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var noteEditor: some View {
        TextEditor(text: $viewModel.text)
            .font(MarbleTypography.body)
            .focused($textFocused)
            .marbleKeyboardToolbar(doneIdentifier: "TextEntry.Keyboard.Done")
            .scrollContentBackground(.hidden)
            .writingToolsBehavior(.disabled)
            .padding(MarbleSpacing.s)
            .frame(minHeight: editorMinimumHeight)
            .overlay(alignment: .topLeading) {
                if viewModel.text.isEmpty {
                    Text("Type or paste your workout…")
                        .font(MarbleTypography.body)
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                        .padding(MarbleSpacing.s)
                        .padding(.top, 8)
                        .padding(.leading, 5)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityIdentifier("TextEntry.Editor")
            .accessibilityLabel("Workout text")
            .accessibilityHint("Type or paste a workout in plain language or common workout notation.")
            .task(id: viewModel.text) {
                await viewModel.updateLivePreview(for: viewModel.text)
            }
            .dropDestination(for: String.self) { items, _ in
                guard !items.isEmpty else { return false }
                viewModel.ingestSources(items)
                return true
            }
    }

    private var sourceActions: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Button("File", systemImage: "folder") { showingFileImporter = true }
                .accessibilityLabel("Choose file")
                .accessibilityIdentifier("TextEntry.ChooseFile")
            Button("Dictate", systemImage: "mic") { showingDictation = true }
                .accessibilityLabel("Dictate workout")
                .accessibilityIdentifier("TextEntry.Dictate")
            if clipboardHasText {
                if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 0) }
                // Only the system paste action can read the clipboard.
                PasteButton(payloadType: String.self) { viewModel.ingestSources($0) }
                    .labelStyle(.titleAndIcon)
                    .buttonBorderShape(.capsule)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("TextEntry.Paste")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .font(MarbleTypography.button)
        .buttonStyle(NoteSourceStyle())
        .tint(Theme.primaryTextColor(for: colorScheme))
    }

    private struct NoteSourceStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .padding(.horizontal, MarbleSpacing.xxxs)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
                .opacity(configuration.isPressed ? 0.65 : 1)
        }
    }

    /// Hidden while a note is being written, so the note has the whole screen.
    private var showsStartCard: Bool {
        presentation == .primaryTab && onShowWorkout != nil && !textFocused && viewModel.text.isEmpty
    }

    /// Samples teach the notation; a saved workout shows it was learned.
    private var offersExamples: Bool {
        activeSessions.isEmpty && recentSessions.isEmpty
    }

    private var examples: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Try a sample")
                .font(MarbleTypography.sectionTitle)
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, MarbleSpacing.xxxs)
            sample("Strength", symbol: "dumbbell", title: "Strength", detail: "Bench press 3×8 @ 135 lb",
                   note: "Bench press 3x8 @ 135 lb")
            Divider()
            sample("Run", symbol: "figure.run", title: "Run", detail: "5 km in 28 minutes",
                   note: "Easy run today: 5 kilometers in 28 minutes")
            Divider()
            sample("Multiple", symbol: "calendar", title: "Multiple days", detail: "Monday push · Wednesday pull",
                   note: "Monday — Push\nBench 3x8 @ 185 lb\nCable fly 3x12\n\nWednesday — Pull\nDeadlift 3x5 @ 225 lb\nPull ups 3x8")
        }
        .padding(.top, MarbleSpacing.xs)
    }

    private func sample(_ id: String, symbol: String, title: String, detail: String, note: String) -> some View {
        Button {
            textFocused = false
            viewModel.startNewWorkout(with: note, example: true)
            MarbleHaptics.selection()
        } label: {
            HStack(spacing: MarbleSpacing.s) {
                Image(systemName: symbol)
                    .frame(width: 38, height: 38)
                    .background(Theme.controlFillColor(for: colorScheme), in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                    Text(title).font(MarbleTypography.rowTitle)
                    Text(detail).font(MarbleTypography.rowSubtitle).foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.left").font(.subheadline).accessibilityHidden(true)
            }
            .padding(.vertical, MarbleSpacing.s)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Fills the editor for practice. Nothing will be saved.")
        .accessibilityIdentifier("WorkoutEntry.Example.\(id)")
    }

    private var clearWorkoutButton: some View {
        Button {
            MarbleHaptics.lightImpact()
            clearedNote = (viewModel.text, viewModel.isExample)
            viewModel.reset()
        } label: {
            Text("Clear").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
        }
        .font(MarbleTypography.button)
        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
        .frame(minHeight: 44)
        .accessibilityIdentifier("TextEntry.Clear")
        .accessibilityHint("Removes all text from the workout editor.")
    }

    private var editorMinimumHeight: CGFloat {
        if dynamicTypeSize.isAccessibilitySize {
            return 240
        }
        return textFocused ? 140 : 180
    }

    private var previewButtonTitle: String {
        if viewModel.isWorkoutTable { return "Review plan" }
        if let preview = viewModel.livePreview, preview.sessionCount > 1 {
            return "Review Workouts"
        }
        return "Review Workout"
    }

    private var processingStageLabel: String {
        if let batch = viewModel.batchProgress, batch.total > 1 {
            return "Reading workout \(batch.current) of \(batch.total)…"
        }
        switch viewModel.parseStage {
        case .readingNotation: return "Reading your text…"
        case .interpreting: return "Interpreting with Apple Intelligence…"
        case .finalizing: return "Matching your exercise library…"
        }
    }

    private var processingView: some View {
        VStack(spacing: MarbleSpacing.s) {
            VStack(spacing: MarbleSpacing.s) {
                ProgressView()
                    .tint(Theme.primaryTextColor(for: colorScheme))
                Text(processingStageLabel)
                .font(MarbleTypography.caption)
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(processingStageLabel)
            .accessibilityIdentifier("TextEntry.Processing")

            // Reading with the on-device model can take several seconds; the
            // user can always get back to their text without discarding it.
            Button("Stop") { viewModel.stopProcessing() }
                .font(MarbleTypography.caption)
                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                .frame(minHeight: 44)
                .accessibilityHint("Returns to your text without reading it")
                .accessibilityIdentifier("TextEntry.StopProcessing")
        }
        .frame(maxWidth: 260)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Per-line feedback under the editor, recomputed after a short typing
    /// pause: recognized exercises read as a confirmation, and
    /// unrecognized lines are flagged while fixing them is cheapest — before
    /// Preview, not after.
    @ViewBuilder
    private func livePreviewView(_ preview: WorkoutTextEntryViewModel.LivePreview) -> some View {
        if !preview.recognized.isEmpty || !preview.unrecognized.isEmpty || preview.sessionCount > 1 {
            VStack(alignment: .leading, spacing: MarbleSpacing.xs) {
                if preview.sessionCount > 1 {
                    Label(
                        "Looks like \(preview.sessionCount) workouts · \(preview.totalSets) sets",
                        systemImage: preview.unrecognized.isEmpty
                            ? "checkmark.circle.fill"
                            : "exclamationmark.circle"
                    )
                    .font(MarbleTypography.rowSubtitle)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .accessibilityIdentifier("TextEntry.LivePreview")
                    ForEach(Array(preview.recognized.prefix(8))) { line in
                        Text("\(line.name) · \(line.setCount) set\(line.setCount == 1 ? "" : "s")")
                            .font(MarbleTypography.rowSubtitle)
                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    }
                    ForEach(Array(preview.unrecognized.prefix(4).enumerated()), id: \.offset) { _, line in
                        Label(line, systemImage: "exclamationmark.circle")
                            .font(MarbleTypography.rowSubtitle)
                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    }
                    if !preview.unrecognized.isEmpty {
                        Text("\(preview.unrecognized.count) \(preview.unrecognized.count == 1 ? "line needs" : "lines need") review before this batch can be added.")
                            .font(MarbleTypography.rowSubtitle)
                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    }
                } else {
                    if !preview.recognized.isEmpty {
                        Text("Detected · \(preview.totalSets) \(preview.totalSets == 1 ? "set" : "sets")")
                            .font(MarbleTypography.sectionTitle)
                            .accessibilityIdentifier("TextEntry.LivePreview")
                    }
                    ForEach(preview.recognized.prefix(8)) { line in
                        Label(
                            "\(line.name) · \(line.setCount) set\(line.setCount == 1 ? "" : "s")",
                            systemImage: "checkmark.circle.fill"
                        )
                        .font(MarbleTypography.rowSubtitle)
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    }
                    ForEach(Array(preview.unrecognized.prefix(4).enumerated()), id: \.offset) { _, line in
                        Label(line, systemImage: "exclamationmark.circle")
                            .font(MarbleTypography.rowSubtitle)
                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    }
                    if preview.recognized.count > 8 {
                        Text("Review to see all \(preview.recognized.count) exercises.").font(MarbleTypography.rowSubtitle)
                    }
                    if !preview.unrecognized.isEmpty {
                        Text("\(preview.unrecognized.count) \(preview.unrecognized.count == 1 ? "line needs" : "lines need") review.")
                            .font(MarbleTypography.rowSubtitle)
                    }
                }
            }
        }
    }

    private var dateSection: some View {
        ImportDateSection(
            idPrefix: "TextEntry",
            performedAt: $viewModel.draft.performedAt,
            notes: $viewModel.draft.notes,
            durationSeconds: viewModel.draft.durationSeconds
        )
        .onChange(of: viewModel.draft.performedAt) { _, _ in
            viewModel.refreshDuplicateState(in: modelContext)
        }
    }

    private var reviewView: some View {
        VStack(spacing: 0) {
            List {
                // Default rows are grey cards in dark mode and invisible in light.
                Group {
                Section {
                    if viewModel.isExample { Text("Example · Nothing will be saved").font(MarbleTypography.sectionTitle) }
                    Text(reviewSummary)
                        .font(MarbleTypography.heading)
                        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("TextEntry.ReviewSummary")
                    if viewModel.alreadyImported {
                        Text(WorkoutTextEntryViewModel.duplicateGuidance)
                            .font(MarbleTypography.rowMeta)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("TextEntry.AlreadyImported")
                    }
                    if let onShowWorkout, offersTraining {
                        VStack(alignment: .leading, spacing: MarbleSpacing.xs) {
                            Text("Starting now? Log each set as you go.")
                                .font(MarbleTypography.rowSubtitle)
                                .fixedSize(horizontal: false, vertical: true)
                            trainingAction(onShowWorkout)
                        }
                    }
                    if viewModel.canTrainFromNote && (onShowWorkout != nil || presentation == .sheet) {
                        saveAction
                    }
                } header: {
                    WorkoutReviewSectionHeader(title: "Your workout", identifier: "Summary")
                }

                if let disclosure = viewModel.importDisclosure {
                    Section("Import changes") {
                        Text(disclosure)
                        Toggle("Accept these changes", isOn: $viewModel.acceptedImportChanges)
                    }
                }
                if datesFirst { dateSection }
                Section {
                    ForEach($viewModel.draft.exercises) { $exercise in
                        TextEntryExerciseSection(
                            exercise: $exercise,
                            isOpen: Binding(
                                get: { openExercises.contains(exercise.id) },
                                set: { if $0 { openExercises.insert(exercise.id) } else { openExercises.remove(exercise.id) } }
                            ),
                            workoutDate: viewModel.draft.performedAt,
                            resolution: viewModel.resolution(for: exercise.id),
                            onChoose: { choice in viewModel.choose(choice, for: exercise.id) },
                            onNameChanged: { viewModel.refreshResolution(forExerciseWithID: exercise.id) },
                            onAddSet: { viewModel.addSet(toExerciseWithID: exercise.id) },
                            onRemoveExercise: { viewModel.removeExercise(withID: exercise.id) },
                            onRemoveSets: { offsets in viewModel.removeSets(fromExerciseWithID: exercise.id, at: offsets) },
                            canMoveUp: viewModel.exerciseIndex(withID: exercise.id).map { $0 > 0 } ?? false,
                            canMoveDown: viewModel.exerciseIndex(withID: exercise.id).map { $0 < viewModel.draft.exercises.count - 1 } ?? false,
                            onMove: { delta in viewModel.moveExercise(withID: exercise.id, by: delta) }
                        )
                    }
                    Button {
                        viewModel.addExercise()
                        if let added = viewModel.draft.exercises.last { openExercises.insert(added.id) }
                    } label: {
                        Label("Add exercise", systemImage: "plus")
                            .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("TextEntry.AddExercise")
                } header: {
                    WorkoutReviewSectionHeader(title: "Exercises", identifier: "Exercises")
                } footer: {
                    // Footer, not an inline row: it annotates the section rather
                    // than being content the user acts on.
                    if viewModel.newExerciseCount > 0 {
                        Text("\(viewModel.newExerciseCount) new exercise\(viewModel.newExerciseCount == 1 ? "" : "s") will be added to your library.")
                            .font(MarbleTypography.caption)
                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                            .accessibilityIdentifier("TextEntry.NewExerciseSummary")
                    }
                }

                if !viewModel.unparsedLines.isEmpty {
                    Section {
                        ForEach(viewModel.unparsedReviewLines) { line in
                            UnparsedLineRow(text: line.text, index: line.index, onSubmit: { edited in
                                Task { await viewModel.retryUnparsedLine(id: line.id, replacement: edited) }
                            }, onKeepNote: { edited in
                                viewModel.keepUnparsedLineAsNote(id: line.id, replacement: edited)
                            })
                        }
                    } header: {
                        WorkoutReviewSectionHeader(title: "Keep every detail", identifier: "Unresolved")
                    } footer: {
                        VStack(alignment: .leading, spacing: MarbleSpacing.xxs) {
                            if let note = viewModel.modelIssueNote {
                                Text(note)
                                    .accessibilityIdentifier("TextEntry.ModelIssue")
                            }
                            Text("Edit the text and try again, or keep it in workout notes.")
                                .accessibilityIdentifier("TextEntry.Unparsed.Guidance")
                        }
                        .font(MarbleTypography.caption)
                        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                    }
                }

                Section {
                    TextField("Workout title", text: $viewModel.draft.title, axis: .vertical)
                        .font(MarbleTypography.rowTitle)
                        .lineLimit(1...4)
                        .frame(minHeight: 44, alignment: .leading)
                        .accessibilityLabel("Workout title")
                        .accessibilityIdentifier("TextEntry.Title")
                } header: {
                    WorkoutReviewSectionHeader(title: "Title", identifier: "Workout")
                } footer: {
                    // Model reads are good but not exact; say so where the numbers
                    // are reviewed rather than implying the parse is certain.
                    if viewModel.draft.interpretedByModel == true {
                        Label("Read with Apple Intelligence — check the numbers before adding.", systemImage: "apple.intelligence")
                            .font(MarbleTypography.caption)
                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                            .accessibilityIdentifier("TextEntry.ReadWithAppleIntelligence")
                    }
                }

                if !datesFirst { dateSection }

                if !viewModel.reviewSourceText.isEmpty {
                    Section {
                        DisclosureGroup {
                            Text(viewModel.reviewSourceText)
                                .font(MarbleTypography.rowMeta)
                                .textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("TextEntry.SourceText")
                        } label: {
                            Text("Original text")
                                .lineLimit(nil)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .accessibilityIdentifier("TextEntry.SourceDisclosure")
                        }
                    }
                }

                if let message = viewModel.errorMessage {
                    Section {
                        Text(message)
                            .font(MarbleTypography.rowMeta)
                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                            .accessibilityIdentifier("TextEntry.Error")
                    }
                }
                }
                .listRowBackground(Theme.backgroundColor(for: colorScheme))
            }
            .listStyle(.insetGrouped)
            // Keep the first review heading clear of the navigation scroll edge.
            .contentMargins(.top, MarbleSpacing.s, for: .scrollContent)
            .scrollContentBackground(.hidden)
            .background(Theme.backgroundColor(for: colorScheme))
            .clipped()
            if !viewModel.isDrillingInFromBatch {
                importButton
            }
        }
    }

    private var offersTraining: Bool {
        onShowWorkout != nil && viewModel.canTrainFromNote && activeSessions.isEmpty
    }

    private func trainingAction(_ onShowWorkout: @escaping () -> Void) -> some View {
        Button {
            guard let session = viewModel.startTraining(in: modelContext) else {
                MarbleHaptics.error()
                return
            }
            MarbleHaptics.workoutStarted()
            onShowWorkout()
            Task {
                await NativeWorkoutController.shared.start(for: session)
                await WorkoutActivityController.refresh()
            }
        } label: {
            HStack(spacing: MarbleSpacing.s) {
                Image(systemName: "play.fill").accessibilityHidden(true)
                Text("Train from this note")
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .primary))
        .accessibilityLabel("Train from this note")
        .accessibilityHint("Start now. Each set enters your log when you confirm it.")
        .accessibilityIdentifier("TextEntry.TrainFromNote")
    }

    private var importButton: some View {
        Button {
            viewModel.commit(into: modelContext)
        } label: {
            VStack(spacing: 2) {
                if offersTraining {
                    Text("Already finished?").font(.caption)
                }
                Text(importButtonTitle).lineLimit(nil)
            }
        }
        .buttonStyle(MarbleActionButtonStyle(
            expandsHorizontally: true,
            prominence: offersTraining ? .standard : .primary
        ))
        .disabled(!viewModel.canCommitWorkout || (viewModel.importDisclosure != nil && !viewModel.acceptedImportChanges))
        .accessibilityLabel(importButtonTitle)
        .accessibilityHint(offersTraining ? "Records the whole workout as completed." : "")
        .accessibilityIdentifier("TextEntry.Import")
        .padding(.horizontal, MarbleSpacing.m)
        .padding(.vertical, MarbleSpacing.s)
        .frame(maxWidth: MarbleLayout.formMaxWidth)
        .frame(maxWidth: .infinity)
        .background(Theme.backgroundColor(for: colorScheme))
    }

    private func exerciseReviewSummary(_ exercise: ParsedExerciseDraft) -> String {
        exercise.reviewSummary
    }

    private var reviewSummary: String {
        let exercises = viewModel.draft.importableExercises.count
        let sets = viewModel.draft.totalSetCount
        return "\(exercises) exercise\(exercises == 1 ? "" : "s") · \(sets) set\(sets == 1 ? "" : "s")"
    }

    private var importButtonTitle: String {
        if viewModel.isExample { return "Finish example" }
        if viewModel.alreadyImported { return "Already in your log" }
        if !viewModel.unparsedLines.isEmpty { return "Review details" }
        let count = viewModel.draft.totalSetCount
        guard count > 0 else { return "Add to Log" }
        return "Add \(count) set\(count == 1 ? "" : "s") to Log"
    }

    private var importedView: some View {
        ScrollView {
            importedSummary
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
                .padding(MarbleSpacing.l)
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .scrollBounceBehavior(.basedOnSize)
    }

    private var importedSummary: some View {
        VStack(spacing: MarbleSpacing.m) {
            Image(systemName: (viewModel.lastSummary?.importedWorkouts ?? 0) > 0 ? "checkmark.circle.fill" : "info.circle")
                .font(.system(size: 52, weight: .light))
                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                .accessibilityHidden(true)
            if let summary = viewModel.lastSummary {
                Text(importedHeadline(summary))
                    .font(MarbleTypography.screenTitle)
                    .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                    .accessibilityIdentifier("TextEntry.Imported")
                if summary.importedWorkouts == 1 {
                    VStack(spacing: MarbleSpacing.xs) {
                        ForEach(viewModel.draft.importableExercises.prefix(3)) { exercise in
                            Text(exerciseReviewSummary(exercise)).font(MarbleTypography.body.monospacedDigit())
                        }
                        if viewModel.draft.importableExercises.count > 3 {
                            Text("+ \(viewModel.draft.importableExercises.count - 3) more").font(MarbleTypography.rowSubtitle)
                        }
                    }
                }
                if let volume = viewModel.celebration.volumeText {
                    Text("\(volume) total volume")
                        .font(MarbleTypography.rowSubtitle)
                        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                        .accessibilityIdentifier("TextEntry.ImportedVolume")
                }
                if !viewModel.celebration.prExercises.isEmpty {
                    Label(
                        "New PR\(viewModel.celebration.prExercises.count == 1 ? "" : "s"): \(viewModel.celebration.prExercises.joined(separator: ", "))",
                        systemImage: "trophy.fill"
                    )
                    .font(MarbleTypography.rowSubtitle)
                    .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                    .accessibilityIdentifier("TextEntry.ImportedPRs")
                }
                if summary.createdExercises > 0 {
                    Text("\(summary.createdExercises) new exercise\(summary.createdExercises == 1 ? "" : "s") added to your library.")
                        .font(MarbleTypography.rowMeta)
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                }
                if summary.skipped > 0 {
                    Text(summary.importedWorkouts == 0
                         ? "Already in your log."
                         : "Skipped \(summary.skipped) already imported.")
                        .font(MarbleTypography.rowMeta)
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                }
            }
            if presentation == .primaryTab {
                if let id = viewModel.lastSummary?.savedSessionID {
                    Button("View workout") {
                        savedWorkout = try? modelContext.fetch(FetchDescriptor<WorkoutSession>(predicate: #Predicate { $0.id == id })).first
                        if savedWorkout == nil { onShowJournal?() }
                    }
                    .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .primary))
                    .accessibilityIdentifier("TextEntry.Imported.ViewWorkout")
                    .sheet(item: $savedWorkout) { session in
                        NavigationStack {
                            WorkoutSessionDetailView(session: session)
                                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { savedWorkout = nil } } }
                        }
                    }
                }
                Button("View Log") { onShowJournal?() }
                    .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: viewModel.lastSummary?.savedSessionID == nil ? .primary : .standard))
                    .accessibilityIdentifier("TextEntry.Imported.ViewLog")


                Button("Add Another Workout") { viewModel.reset() }
                    .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .standard))
                    .accessibilityIdentifier("TextEntry.Imported.AddAnother")
            } else {
                Button("Done") { dismiss() }
                    .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .primary))
                    .accessibilityIdentifier("TextEntry.ImportedDone")

            }
        }
        .multilineTextAlignment(.center)
    }

    private func importedHeadline(_ summary: WorkoutImporter.Summary) -> String {
        if summary.importedWorkouts > 1 {
            return "Added \(summary.importedWorkouts) workouts"
        }
        if summary.importedSets > 0 {
            return "Added \(summary.importedSets) set\(summary.importedSets == 1 ? "" : "s")"
        }
        return "Nothing new to import"
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if presentation == .sheet {
            ToolbarItem(placement: .topBarLeading) {
                Button(leadingToolbarTitle) {
                    if viewModel.isDrillingInFromBatch {
                        viewModel.returnToBatch()
                    } else if viewModel.phase == .batchReview {
                        viewModel.editText()
                    } else if hasUnsavedEdits {
                        showingDiscardDialog = true
                    } else {
                        dismiss()
                    }
                }
                .accessibilityIdentifier("TextEntry.Dismiss")
            }
        }

        if presentation == .primaryTab,
           !viewModel.hasRestoredDraft,
           !viewModel.hasUnreadableSavedDraft,
           viewModel.isDrillingInFromBatch {
            ToolbarItem(placement: .topBarLeading) {
                Button("Workouts") { viewModel.returnToBatch() }
                    .accessibilityIdentifier("TextEntry.Batch.Back")
            }
        }

        if presentation == .primaryTab,
           (viewModel.phase == .input || viewModel.phase == .imported) {
            if let onShowWorkout {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        textFocused = false
                        libraryRoute = SavedWorkoutRoute()
                    } label: {
                        // A toolbar shows only a label's icon, and this one
                        // needs its name.
                        Text("Plans").font(MarbleTypography.button)
                            .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                    }
                    .accessibilityIdentifier("Saved.Open")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: onShowWorkout) {
                        Image(systemName: "figure.strengthtraining.traditional")
                    }
                    .accessibilityLabel("Start or open workout")
                    .accessibilityIdentifier("Workout.Open")
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Import Workouts", systemImage: "square.and.arrow.down") { showingWorkoutSources = true }
                        .accessibilityIdentifier("WorkoutEntry.ImportSources")
                    Button("Shared Workouts", systemImage: "tray") { showingSharedInbox = true }
                        .accessibilityIdentifier("WorkoutEntry.SharedInbox.Menu")
                    Button {
                        showingPlan = true
                    } label: {
                        Label("Weekly Plan", systemImage: "calendar")
                    }
                    .accessibilityIdentifier("Workout.Plan")

                    Button {
                        showingSettings = true
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                    .accessibilityIdentifier("Workout.Settings")
                } label: {
                    Image(systemName: "ellipsis")
                }
                .accessibilityLabel("More")
                .accessibilityIdentifier("Workout.More")
            }

            LogSetToolbarItems()
        }

        if viewModel.phase == .review && !viewModel.hasRestoredDraft && !viewModel.hasUnreadableSavedDraft {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit Text") { viewModel.editText() }
                    .accessibilityIdentifier("TextEntry.EditText")
            }
        }
        if viewModel.phase == .batchReview && !viewModel.hasRestoredDraft && !viewModel.hasUnreadableSavedDraft {
            ToolbarItem(placement: .topBarTrailing) {
                Button(viewModel.allImportableSelected ? "Deselect All" : "Select All") {
                    viewModel.toggleSelectAllImportable()
                }
                .disabled(!viewModel.canToggleBatchSelection)
                .accessibilityIdentifier("TextEntry.Batch.SelectAll")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit Text") { viewModel.editText() }
                    .accessibilityIdentifier("TextEntry.EditText")
            }
        }
    }

    private var leadingToolbarTitle: String {
        if viewModel.isDrillingInFromBatch { return "Workouts" }
        switch viewModel.phase {
        case .review, .batchReview: return "Cancel"
        default: return "Done"
        }
    }

    /// Unsaved work worth protecting from an accidental dismissal: typed text
    /// (kept through the processing step) or a reviewed draft with importable
    /// sets. The imported phase never blocks — the work is already saved.
    private var hasUnsavedEdits: Bool {
        switch viewModel.phase {
        case .input, .processing:
            return !viewModel.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .review:
            return viewModel.draft.hasContent
        case .batchReview:
            return viewModel.sessions.contains { $0.draft.hasContent }
        case .imported:
            return false
        }
    }

    private var navigationTitle: String {
        switch viewModel.phase {
        case .batchReview: return "Review Workouts"
        case .review:
            if viewModel.isDrillingInFromBatch { return viewModel.draft.title }
            return "Review Workout"
        case .imported: return presentation == .primaryTab ? "Workout Added" : "Imported"
        default: return presentation == .primaryTab ? "Add" : "Paste or Type"
        }
    }

    /// Review Workout intents and `marble://import` route to the primary editor.
    /// The staged text never enters a URL and is consumed by exactly this root
    /// destination, then reviewed through the same parser as direct input.
    private func consumePendingTextImportIfNeeded() {
        guard presentation == .primaryTab,
              let seed = PendingTextImport.consume() else { return }
        let incoming = seed.trimmingCharacters(in: .whitespacesAndNewlines)
        let current = viewModel.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !incoming.isEmpty else { return }
        if !current.isEmpty, current != incoming {
            pendingIncomingText = incoming
            showingIncomingTextChoice = true
            return
        }
        viewModel.startNewWorkout(with: incoming)
        Task { await viewModel.preview(in: modelContext) }
    }

    private func applyIncomingText(replacing: Bool) {
        guard let incoming = pendingIncomingText else { return }
        pendingIncomingText = nil
        if replacing {
            viewModel.startNewWorkout(with: incoming)
        } else {
            viewModel.ingestPastedText(incoming)
        }
        Task { await viewModel.preview(in: modelContext) }
    }

    private func ingestFiles(_ result: Result<[URL], Error>) {
        switch result {
        case .failure:
            viewModel.errorMessage = "Couldn't open that file. Try a .txt or .csv export."
        case .success(let urls):
            var parts: [String] = []
            for url in urls {
                let accessed = url.startAccessingSecurityScopedResource()
                defer {
                    if accessed { url.stopAccessingSecurityScopedResource() }
                }
                guard let data = try? Data(contentsOf: url) else { continue }
                if let text = String(data: data, encoding: .utf8)
                    ?? String(data: data, encoding: .utf16) {
                    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmed.isEmpty { parts.append(trimmed) }
                }
            }
            guard !parts.isEmpty else {
                viewModel.errorMessage = "That file didn't contain any text."
                return
            }
            viewModel.ingestSources(parts)
        }
    }

    private func refreshSavedSheetDraft() {
        guard presentation == .primaryTab else { return }
        let url = WorkoutEntryDraftStore.applicationStore(slot: "sheet").url
        hasSavedSheetDraft = FileManager.default.fileExists(atPath: url.path)
    }

    private func discardCurrentDraft() {
        // Capture and clear pending requests before reset changes recovery state.
        // Discarding an older draft should open the selected repeat/handoff.
        let incomingReview = pendingReviewDraft
        let incomingText = pendingIncomingText
        pendingReviewDraft = nil
        pendingIncomingText = nil
        if let incomingReview {
            viewModel.startReview(with: incomingReview)
        } else if let incomingText {
            viewModel.startNewWorkout(with: incomingText)
            Task { await viewModel.preview(in: modelContext) }
        } else {
            viewModel.reset()
            if presentation == .sheet { dismiss() }
        }
    }
}

/// Review headings stay legible at the scroll edges in both appearances.
private struct WorkoutReviewSectionHeader: View {
    let title: String
    let identifier: String
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Text(title)
            .font(MarbleTypography.sectionTitle)
            .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
            .fixedSize(horizontal: false, vertical: true)
            .background(Theme.backgroundColor(for: colorScheme))
            .accessibilityIdentifier("TextEntry.SectionHeader." + identifier)
    }
}

// MARK: - Unparsed line row

/// One "couldn't read" line in review: the raw text, editable in place. Submitting
/// hands the edited text back to the parser; a line that now parses joins the
/// draft, one that still doesn't stays listed with the new text.
private struct UnparsedLineRow: View {
    let text: String
    let index: Int
    var onSubmit: (String) -> Void
    var onKeepNote: (String) -> Void

    @State private var editedText: String
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorScheme) private var colorScheme

    init(text: String, index: Int, onSubmit: @escaping (String) -> Void, onKeepNote: @escaping (String) -> Void) {
        self.text = text
        self.index = index
        self.onSubmit = onSubmit
        self.onKeepNote = onKeepNote
        _editedText = State(initialValue: text)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.s) {
            TextField("Workout detail", text: $editedText, axis: .vertical)
                .font(MarbleTypography.rowSubtitle)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2... : 3...)
                .textFieldStyle(.roundedBorder)
                .frame(minHeight: 44)
                .accessibilityLabel("Workout detail \(index + 1)")
                .onSubmit { onSubmit(editedText) }
                .submitLabel(.done)
                .accessibilityIdentifier("TextEntry.Unparsed.Line.\(index)")
            Button { onSubmit(editedText) } label: {
                Text("Try again")
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
                .accessibilityIdentifier("TextEntry.Unparsed.Retry.\(index)")
            Button { onKeepNote(editedText) } label: {
                Text("Keep in workout notes")
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
                .accessibilityIdentifier("TextEntry.Unparsed.KeepNote.\(index)")
        }
        .buttonStyle(.plain)
        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
        .onChange(of: text) { _, newValue in editedText = newValue }
    }
}

// MARK: - Exercise section

private struct TextEntryExerciseSection: View {
    @Binding var exercise: ParsedExerciseDraft
    @Binding var isOpen: Bool
    /// The workout-level date, seeding any per-set date & time override.
    let workoutDate: Date?
    let resolution: WorkoutTextEntryViewModel.Resolution?
    var onChoose: (WorkoutTextEntryViewModel.Resolution.Choice) -> Void
    var onNameChanged: () -> Void
    var onAddSet: () -> Void
    var onRemoveExercise: () -> Void
    var onRemoveSets: (IndexSet) -> Void
    /// Reorder affordances: review order is the order the workout saves in, so
    /// a paste that listed exercises out of order is fixable here. Button-based
    /// because an open exercise spans several rows, which SwiftUI's move
    /// handles would tear apart.
    var canMoveUp: Bool
    var canMoveDown: Bool
    var onMove: (Int) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        summaryRow
        if isOpen {
            TextField("Exercise name", text: $exercise.name, axis: .vertical)
                .lineLimit(1...4)
                .textFieldStyle(.roundedBorder)
                .controlSize(.large)
                .frame(minHeight: 44, alignment: .leading)
                .accessibilityLabel("Exercise name")
                .font(MarbleTypography.rowTitle)
                .onChange(of: exercise.name) { _, _ in onNameChanged() }
                .accessibilityIdentifier("TextEntry.Exercise.Name.\(exercise.id.uuidString)")

            ImportExerciseMatchRow(
                exerciseName: exercise.name,
                exerciseID: exercise.id,
                idPrefix: "TextEntry",
                resolution: resolution,
                onChoose: onChoose
            )

            if !exercise.sets.isEmpty && exercise.sets.allSatisfy({ !$0.hasAnyValue }) {
                Text("Reps unspecified · \(exercise.sets.count) \(exercise.sets.count == 1 ? "set" : "sets")")
                    .font(MarbleTypography.caption)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("TextEntry.Exercise.CountOnly.\(exercise.id.uuidString)")
            }

            // No `.onDelete`: `ImportSetTimingRows` attaches `.swipeActions`,
            // which suppresses the synthesized Delete, so it re-adds an
            // explicit destructive Delete wired to the same removal closure.
            ForEach($exercise.sets) { $set in
                ImportSetTimingRows(
                    idPrefix: "TextEntry",
                    set: $set,
                    workoutDate: workoutDate,
                    onDelete: {
                        if let index = exercise.sets.firstIndex(where: { $0.id == set.id }) {
                            onRemoveSets(IndexSet(integer: index))
                        }
                    }
                ) {
                    TextEntrySetRow(set: $set, metrics: exercise.metricsProfile)
                }
            }

            Button(action: onAddSet) {
                Label("Add set", systemImage: "plus")
                    .font(MarbleTypography.button)
                    .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("TextEntry.Exercise.AddSet.\(exercise.id.uuidString)")

            HStack(spacing: MarbleSpacing.s) {
                Spacer(minLength: 0)
                Button { onMove(-1) } label: {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .disabled(!canMoveUp)
                .opacity(canMoveUp ? 1 : 0.3)
                .accessibilityLabel("Move exercise up")
                .accessibilityIdentifier("TextEntry.Exercise.MoveUp.\(exercise.id.uuidString)")
                Button { onMove(1) } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .disabled(!canMoveDown)
                .opacity(canMoveDown ? 1 : 0.3)
                .accessibilityLabel("Move exercise down")
                .accessibilityIdentifier("TextEntry.Exercise.MoveDown.\(exercise.id.uuidString)")
                Button(role: .destructive, action: onRemoveExercise) {
                    Label("Remove", systemImage: "trash")
                        .labelStyle(.iconOnly)
                        .font(MarbleTypography.caption)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .accessibilityIdentifier("TextEntry.Exercise.Remove.\(exercise.id.uuidString)")
            }
        }
    }

    /// What was read, in one line. Tapping it opens the same exercise for edits.
    private var summaryRow: some View {
        Button { isOpen.toggle() } label: {
            HStack(spacing: MarbleSpacing.s) {
                VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                    // The name field sits right below an open row.
                    Text(isOpen ? "Edit exercise" : exercise.trimmedName.isEmpty ? "New exercise" : exercise.trimmedName)
                        .font(MarbleTypography.exerciseName)
                    if !isOpen, !exercise.sets.isEmpty {
                        Text(exercise.reviewPerformance)
                            .font(MarbleTypography.body.monospacedDigit())
                    }
                    if !isOpen, resolution?.autoConfidence == .likely {
                        Label("Close match. Check the exercise.", systemImage: "exclamationmark.circle")
                            .font(MarbleTypography.rowSubtitle)
                    }
                }
                .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: "chevron.down")
                    .font(MarbleTypography.rowSubtitle.weight(.semibold))
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .rotationEffect(.degrees(isOpen ? 180 : 0))
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(exercise.trimmedName.isEmpty ? "New exercise" : exercise.reviewSummary)
        .accessibilityValue(isOpen ? "Open for editing" : "")
        .accessibilityHint(isOpen ? "Closes the editor" : "Edits this exercise")
        .accessibilityIdentifier("TextEntry.ExerciseSummary.\(exercise.id.uuidString)")
    }
}

// MARK: - Set row

private struct TextEntrySetRow: View {
    @Binding var set: ParsedSetDraft
    let metrics: ExerciseMetricsProfile

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.s) {
            if metrics.usesWeight {
                HStack {
                    OptionalNumberField(
                        title: "Weight",
                        formatter: Formatters.weight,
                        value: $set.weight,
                        accessibilityIdentifier: "TextEntry.Set.Weight.\(set.id.uuidString)"
                    )
                    Picker("Unit", selection: $set.weightUnit) {
                        ForEach(WeightUnit.allCases) { unit in
                            Text(unit.symbol).tag(unit)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 120)
                    .accessibilityIdentifier("TextEntry.Set.WeightUnit.\(set.id.uuidString)")
                }
            }

            if metrics.usesReps {
                OptionalIntegerField(
                    title: "Reps",
                    value: $set.reps,
                    accessibilityIdentifier: "TextEntry.Set.Reps.\(set.id.uuidString)"
                )
            }

            if metrics.usesDistance {
                HStack {
                    OptionalNumberField(
                        title: "Distance",
                        formatter: Formatters.distance,
                        value: $set.distance,
                        accessibilityIdentifier: "TextEntry.Set.Distance.\(set.id.uuidString)"
                    )
                    Picker("Unit", selection: $set.distanceUnit) {
                        ForEach(DistanceUnit.allCases) { unit in
                            Text(unit.symbol.uppercased()).tag(unit)
                        }
                    }
                    .pickerStyle(.menu)
                    .accessibilityIdentifier("TextEntry.Set.DistanceUnit.\(set.id.uuidString)")
                }
            }

            if metrics.usesDuration {
                HStack {
                    Text("Duration")
                        .font(MarbleTypography.rowSubtitle)
                        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                    Spacer()
                    DurationPicker(durationSeconds: $set.durationSeconds)
                        .accessibilityIdentifier("TextEntry.Set.Duration.\(set.id.uuidString)")
                }
            }

            ImportSetAnnotationFields(idPrefix: "TextEntry", set: $set)
        }
        .padding(.vertical, MarbleSpacing.xs)
    }
}
