import SwiftUI
import SwiftData

enum WorkoutImportRoute: String, CaseIterable, Identifiable {
    case health, garmin, strava
    var id: Self { self }

    var title: String {
        switch self {
        case .health: "Apple Health & Fitness"
        case .garmin: "Garmin Connect"
        case .strava: "Strava"
        }
    }

    var symbol: String {
        switch self {
        case .health: "heart.fill"
        case .garmin: "figure.run"
        case .strava: "figure.outdoor.cycle"
        }
    }

    func subtitle(_ source: ImportSource) -> String {
        switch self {
        case .health: "All workouts in Health"
        case .garmin: "Apple Health or a TCX file"
        case .strava: source == .strava ? "Strava account or a TCX file" : "Apple Health or a TCX file"
        }
    }

    func originFilter(for source: ImportSource) -> String? {
        guard source == .appleHealth else { return nil }
        switch self {
        case .health: return nil
        case .garmin: return "Garmin"
        case .strava: return "Strava"
        }
    }
}

struct WorkoutSourceReview: View {
    let route: WorkoutImportRoute
    let source: ImportSource
    let filename: String?
    @State private var viewModel: ImportViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openURL) private var openURL
    @State private var choosingFile = false
    @State private var loadingFile = false
    @State private var fileError: String?
    @State private var days = 30
    @State private var preparing = true
    @State private var detailSelection: ImportDetailSelection?
    @State private var showingSetup = false
    @State private var autoImportEnabled = HealthAutoImportService.shared.isEnabled
    @State private var healthExportEnabled = UserDefaults.standard.bool(forKey: HealthSessionExporter.enabledDefaultsKey)
    private let autoImport = HealthAutoImportService.shared

    init(route: WorkoutImportRoute, provider: WorkoutImportProvider, viewModel: ImportViewModel? = nil) {
        self.route = route
        filename = (provider as? TCXWorkoutFile)?.filename
        source = provider.source
        _preparing = State(initialValue: viewModel == nil)
        _viewModel = State(initialValue: viewModel ?? ImportViewModel(providers: [provider], originFilter: route.originFilter(for: provider.source)))
    }

    private var state: ImportViewModel.SourceState { viewModel.states[source] ?? .init() }
    private var busy: Bool { preparing || state.isFetching || viewModel.isImporting }

    var body: some View {
        ScrollViewReader { proxy in
            fileImportContent.safeAreaInset(edge: .bottom) {
                if !viewModel.selection.isEmpty && state.errorMessage == nil {
                    let count = viewModel.selection.count
                    Button("Import \(count) \(count == 1 ? "workout" : "workouts")") {
                        Task {
                            await viewModel.importSelected(into: modelContext)
                            proxy.scrollTo("outcome", anchor: .top)
                        }
                    }
                    .buttonStyle(MarbleActionButtonStyle(expandsHorizontally: true, prominence: .primary))
                    .disabled(busy)
                    .accessibilityIdentifier("Import.Confirm")
                    .padding().background(Theme.backgroundColor(for: colorScheme))
                }
            }
        }
    }

    @ViewBuilder private var fileImportContent: some View {
        if route != .health && filename == nil {
            reviewList.modifier(WorkoutFilePicker(route: route, choosingFile: $choosingFile,
                                                  loading: $loadingFile, error: $fileError))
        } else {
            reviewList
        }
    }

    private var fileSection: some View {
        Section {
            Button { choosingFile = true } label: {
                actionLabel("Choose a TCX file", symbol: "doc")
            }
                .accessibilityIdentifier("Import.TCX.Choose")
                .disabled(loadingFile || viewModel.isImporting)
            if loadingFile { ProgressView("Reading activity…") }
            if let fileError { Text(fileError).accessibilityIdentifier("Import.TCX.Error") }
        } footer: {
            Text(route == .garmin
                 ? "On the Garmin Connect website, open an activity and choose Export to TCX from its settings."
                 : "On the Strava website, add /export_tcx to the address of your own GPS activity.")
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
        }
    }

    private var reviewList: some View {
        List {
            if let summary = viewModel.lastSummary {
                Section {
                    let count = summary.importedWorkouts
                    Label(count == 1 ? "1 workout added to your journal" : "\(count) workouts added to your journal", systemImage: "checkmark.circle")
                        .id("outcome")
                        .accessibilityIdentifier("Import.Summary")
                    if summary.skipped > 0 { Text("\(summary.skipped) already in your journal.") }
                }
            }
            if let error = viewModel.importErrorMessage ?? state.errorMessage {
                Section {
                    Text(error).id("outcome").accessibilityIdentifier("Import.Error")
                    if filename != nil && state.errorMessage != nil {
                        Button("Try again") { Task { await load() } }.accessibilityIdentifier("Import.TCX.Retry")
                    }
                }
            }
            if state.status == .authorized {
                if let filename {
                    Section("\(route.title) activity file") { Text(filename) }
                } else {
                    dateRangeSection
                }
            } else if preparing {
                ProgressView("Checking availability…")
            } else {
                Section {
                    Text(source == .appleHealth
                         ? "Allow Marble to read workouts in Apple Health. You choose which ones to add to your journal."
                         : "Sign in to Strava to review your activities and choose which ones to add.")
                    if case .needsConfiguration(let message) = state.status {
                        Text(message ?? "This source is unavailable on this device.")
                    } else {
                        Button(source == .appleHealth ? "Choose Health access" : "Connect Strava") {
                            Task {
                                preparing = true
                                await viewModel.connect(source)
                                if state.status == .authorized { await load() }
                                preparing = false
                            }
                        }
                        .accessibilityIdentifier("Import.\(source.rawValue).Connect")
                    }
                }
            }
            if route != .health && filename == nil { fileSection }
            if state.status == .authorized {
                if state.isFetching || preparing {
                    ProgressView("Finding workouts…")
                } else if state.hasLoaded && state.errorMessage == nil {
                    results
                }
            }
            if source == .appleHealth {
                Section {
                    DisclosureGroup(route == .health ? "Check Health permissions" : "Set up sharing", isExpanded: $showingSetup) {
                        setupInstructions
                    }
                    .accessibilityIdentifier("Import.Setup")
                    if route == .health && state.status == .authorized {
                        DisclosureGroup("Automatic import and export") { autoImportRow }
                            .accessibilityIdentifier("Import.SyncOptions")
                    }
                }
            } else if filename == nil && state.status == .authorized {
                Button("Disconnect Strava") { Task { await viewModel.disconnect(source) } }
                    .disabled(busy)
                    .accessibilityIdentifier("Import.strava.Disconnect")
            }
        }
        .tint(Theme.primaryTextColor(for: colorScheme))
        .navigationTitle(filename == nil ? route.title : "Review file")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(Theme.backgroundColor(for: colorScheme))
        .task {
            await viewModel.refreshStatus()
            if state.status == .authorized { await load() }
            showingSetup = route != .health && state.records.isEmpty
            preparing = false
        }
        .onChange(of: days) { Task { await load() } }
        .importWorkoutDetails($detailSelection, healthProvider: viewModel.provider(for: source) as? HealthKitWorkoutProvider)
    }

    private var dateRangeSection: some View {
        Section {
            Menu {
                Picker("Date range", selection: $days) {
                    Text("Last 30 days").tag(30)
                    Text("Last 90 days").tag(90)
                    Text("Last year").tag(365)
                }
            } label: {
                HStack {
                    Text("Date range").fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Text(days == 365 ? "Last year" : "Last \(days) days")
                        .fixedSize(horizontal: false, vertical: true)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption).accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(busy)
            .accessibilityIdentifier("Import.Range")
            Button { Task { await load() } } label: {
                actionLabel("Refresh workouts", symbol: "arrow.clockwise")
            }
                .disabled(busy)
                .accessibilityIdentifier("Import.Refresh")
        }
    }

    private func actionLabel(_ title: String, symbol: String) -> some View {
        HStack(spacing: MarbleSpacing.s) {
            Image(systemName: symbol).accessibilityHidden(true)
            Text(title).fixedSize(horizontal: false, vertical: true)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }

    private func load() async {
        await viewModel.fetch(source, into: modelContext, lookbackDays: filename == nil ? days : 0)
    }

    @ViewBuilder private var results: some View {
        if state.records.isEmpty {
            Section {
                Text("No workouts in this range").font(MarbleTypography.sectionTitle)
                Text(route == .health ? "Try a longer date range or check Marble’s workout access in Health." :
                    source == .strava ? "Try a longer date range or check the activities in your Strava account." :
                    "Check sharing below, sync your activities, then refresh this list.")
            }
            .accessibilityIdentifier("Import.Empty")
        } else {
            let available = state.newRecords
            let inJournal = state.records.filter { state.alreadyImported.contains($0.externalID) }.count
            Section {
                if !available.isEmpty {
                    Button(available.allSatisfy { viewModel.selection.contains($0.id) } ? "Clear selection" : "Select all new workouts") {
                        viewModel.toggleAllNew(in: source)
                    }
                    .disabled(busy)
                    .accessibilityIdentifier("Import.SelectAll")
                }
                ForEach(state.records) { record in recordRow(record, source: source) }
            } header: {
                let matches = state.possibleMatches.count
                let counts = [
                    available.isEmpty ? nil : "\(available.count) new",
                    matches > 0 ? "\(matches) possible \(matches == 1 ? "match" : "matches")" : nil,
                    inJournal > 0 ? "\(inJournal) in journal" : nil
                ]
                Text(counts.compactMap { $0 }.joined(separator: " · "))
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
            }
        }
    }

    @ViewBuilder private var setupInstructions: some View {
        if route == .garmin {
            Text("In Health, tap your profile, then Apps and Services. Choose Garmin Connect and allow it to write Workouts. Sync your watch with Garmin Connect open, then return here and refresh.")
            Button("Open Garmin Connect") { openGarminConnect() }
                .accessibilityIdentifier("Import.GarminBridge.Open")
        } else if route == .strava {
            Text("In Strava, open You → Settings → Manage Apps and Devices → Health. Connect, allow workout sharing, and turn on Send to Health. Return here and refresh.")
            Link("Strava sharing instructions", destination: URL(string: "https://support.strava.com/en-us/articles/15402024-apple-health-and-strava")!)
                .accessibilityIdentifier("Import.Strava.Help")
        }
        Text("In Health, tap your profile → Apps and Services → Marble. Allow Marble to read Workouts. Heart Rate is optional.")
    }

    private func openGarminConnect() {
        // Garmin Connect's registered scheme is the ConnectIQ one (gcm-ciq);
        // the legacy garminconnect:// is tried second, with the App Store page
        // as the always-works fallback.
        let schemeURL = URL(string: "gcm-ciq://")!
        let legacyURL = URL(string: "garminconnect://")!
        let storeURL = URL(string: "https://apps.apple.com/app/garmin-connect/id583446403")!
        openURL(schemeURL) { accepted in
            if accepted { return }
            openURL(legacyURL) { legacyAccepted in
                if !legacyAccepted { openURL(storeURL) }
            }
        }
    }

    private var autoImportRow: some View {
        VStack(alignment: .leading, spacing: MarbleSpacing.xxs) {
            Toggle("Auto-import new workouts", isOn: $autoImportEnabled)
                .font(MarbleTypography.rowTitle)
                .tint(Theme.dividerColor(for: colorScheme))
                .onChange(of: autoImportEnabled) { _, enabled in
                    autoImport.setEnabled(enabled)
                    MarbleHaptics.selection()
                }
                .accessibilityIdentifier("Import.AutoImport.Toggle")

            Text("Each time you open Marble, workouts recorded after you turned this on are added to your journal automatically.")
                .font(MarbleTypography.caption)
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .fixedSize(horizontal: false, vertical: true)

            if let result = autoImport.lastResult {
                Text("Last auto-import: \(result.importedWorkouts) workout\(result.importedWorkouts == 1 ? "" : "s") on \(Formatters.day.string(from: result.date))")
                    .font(MarbleTypography.caption)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .accessibilityIdentifier("Import.AutoImport.LastResult")
            }

            Divider()
                .overlay(Theme.subtleDividerColor(for: colorScheme))
                .padding(.vertical, MarbleSpacing.xxs)
                .accessibilityHidden(true)

            Toggle("Send sessions to Apple Health", isOn: $healthExportEnabled)
                .font(MarbleTypography.rowTitle)
                .tint(Theme.dividerColor(for: colorScheme))
                .onChange(of: healthExportEnabled) { _, enabled in
                    MarbleHaptics.selection()
                    UserDefaults.standard.set(enabled, forKey: HealthSessionExporter.enabledDefaultsKey)
                    guard enabled else { return }
                    Task {
                        let granted = await HealthSessionExporter.shared.requestAuthorization()
                        if granted {
                            await HealthSessionExporter.shared.exportIfEnabled(from: modelContext)
                        } else {
                            healthExportEnabled = false
                            UserDefaults.standard.set(false, forKey: HealthSessionExporter.enabledDefaultsKey)
                        }
                    }
                }
                .accessibilityIdentifier("Import.HealthExport.Toggle")

            Text("Completed training days are saved to Apple Health as strength workouts with your session effort (RPE), so Marble sessions count toward Apple's Training Load.")
                .font(MarbleTypography.caption)
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .fixedSize(horizontal: false, vertical: true)
        }
        .marbleRowInsets()
        .listRowBackground(Theme.backgroundColor(for: colorScheme))
    }

    private func recordRow(_ record: WorkoutImportRecord, source: ImportSource) -> some View {
        let saved = state.alreadyImported.contains(record.externalID)
        let selected = viewModel.selection.contains(record.id)
        let label = HStack(spacing: MarbleSpacing.s) {
            Image(systemName: saved ? "checkmark.seal" : selected ? "checkmark.circle.fill" : "circle")
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(record.title).font(MarbleTypography.sectionTitle)
                if let origin = record.originName {
                    Text(origin).font(MarbleTypography.rowSubtitle)
                }
                Text(detailLine(for: record)).font(.caption).monospacedDigit()
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                if saved { Text("In journal").font(.caption).bold() }
                if state.possibleMatches.contains(record.externalID) {
                    Text("Similar workout in journal. Select to add separately.").font(.caption).bold()
                }
            }
            Spacer(minLength: 0)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        return HStack(spacing: MarbleSpacing.s) {
            if saved {
                label.accessibilityElement(children: .combine)
                    .accessibilityIdentifier("Import.\(source.rawValue).Row.\(record.externalID).Imported")
            } else {
                Button {
                    viewModel.toggle(record)
                    MarbleHaptics.selection()
                } label: { label }
                .buttonStyle(.plain)
                .disabled(busy)
                .accessibilityValue(selected ? "Selected" : "Not selected")
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("Import.\(source.rawValue).Row.\(record.externalID)")
            }

            Button {
                detailSelection = ImportDetailSelection(details: .init(record: record), loadsHeartRate: source == .appleHealth)
            } label: {
                Image(systemName: "info.circle")
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Details for \(record.title)")
            .accessibilityIdentifier("Import.\(source.rawValue).Row.\(record.externalID).Detail")
        }
    }

    private func detailLine(for record: WorkoutImportRecord) -> String {
        var parts: [String] = [record.date.formatted(date: .abbreviated, time: .shortened)]
        if let duration = record.durationSeconds, duration > 0 {
            parts.append(DateHelper.formattedDuration(seconds: duration))
        }
        if let distance = record.distanceMeters, distance > 0 {
            parts.append(ImportedWorkoutDetailView.distanceText(distance))
        }
        if let calories = record.calories, calories > 0 {
            parts.append("\(Int(calories)) kcal")
        }
        if let heartRate = record.averageHeartRate, heartRate > 0 {
            parts.append("\(Int(heartRate)) bpm")
        }
        return parts.joined(separator: " · ")
    }

}
