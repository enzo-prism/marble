import SwiftUI
import SwiftData
import TipKit

struct ImportView: View {
    let providers: [WorkoutImportProvider]
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showingScan = false
    @State private var detailSelection: ImportDetailSelection?
    @Query(sort: \ImportedWorkout.importedAt, order: .reverse)
    private var importHistory: [ImportedWorkout]
    private let scanTip = ScanWorkoutTip()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(WorkoutImportRoute.allCases) { route in
                        if let provider = provider(for: route) {
                            NavigationLink {
                                WorkoutSourceReview(route: route, provider: provider)
                            } label: {
                                Label {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(route.title).font(MarbleTypography.sectionTitle)
                                        Text(route.subtitle(provider.source)).font(MarbleTypography.rowSubtitle)
                                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                                    }
                                    .padding(.vertical, 4)
                                } icon: {
                                    if !typeSize.isAccessibilitySize { Image(systemName: route.symbol) }
                                }
                            }
                            .accessibilityIdentifier("Import.Source.\(route.rawValue)")
                        }
                    }
                }
                Section {
                    Button {
                        scanTip.invalidate(reason: .actionPerformed)
                        showingScan = true
                    } label: {
                        HStack(spacing: MarbleSpacing.s) {
                            Image(systemName: "doc.text.viewfinder").accessibilityHidden(true)
                            Text("Scan a Workout").fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Scan a Workout")
                    .popoverTip(scanTip)
                    .accessibilityIdentifier("Import.Scan.Open")
                }
                historySection
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Theme.backgroundColor(for: colorScheme))
            .tint(Theme.primaryTextColor(for: colorScheme))
            .navigationTitle("Import Workouts")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarGlassBackground()
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                        .accessibilityIdentifier("Import.Done")
                }
            }
            .sheet(isPresented: $showingScan) {
                WorkoutScanView()
                    .modelContext(modelContext)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .sheetGlassBackground()
            }
            .importWorkoutDetails($detailSelection, healthProvider: providers.first { $0.source == .appleHealth } as? HealthKitWorkoutProvider)
        }
    }

    private func provider(for route: WorkoutImportRoute) -> WorkoutImportProvider? {
        if route == .strava, let direct = providers.first(where: { $0.source == .strava }) { return direct }
        return providers.first { $0.source == .appleHealth }
    }

    /// What's already been imported, newest first, so the hub doubles as a
    /// receipt: each row opens the same detail screen as a fetched workout.
    @ViewBuilder
    private var historySection: some View {
        if !importHistory.isEmpty {
            Section {
                ForEach(importHistory.prefix(5)) { workout in
                    Button {
                        detailSelection = ImportDetailSelection(
                            details: ImportedWorkoutDetailView.Details(workout: workout),
                            loadsHeartRate: workout.source == .appleHealth
                        )
                    } label: {
                        historyRow(workout)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("Import.History.Row.\(workout.id)")
                    .marbleRowInsets()
                    .listRowBackground(Theme.backgroundColor(for: colorScheme))
                }
                if importHistory.count > 5 {
                    Text("and \(importHistory.count - 5) more in your journal")
                        .font(MarbleTypography.caption)
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                        .marbleRowInsets()
                        .listRowBackground(Theme.backgroundColor(for: colorScheme))
                }
            } header: {
                SectionHeaderView(title: "Recently Imported")
                    .accessibilityIdentifier("Import.History")
            }
        }
    }

    private func historyRow(_ workout: ImportedWorkout) -> some View {
        HStack(spacing: MarbleSpacing.s) {
            Image(systemName: (workout.kind ?? .other).systemImage)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: MarbleSpacing.xs) {
                    Text(workout.title)
                        .font(MarbleTypography.rowTitle)
                        .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                    Text(workout.displayOrigin).font(.caption)
                }
                Text("\(Formatters.day.string(from: workout.workoutDate)) · \(workout.setsImported) set\(workout.setsImported == 1 ? "" : "s")")
                    .font(MarbleTypography.rowMeta)
                    .monospacedDigit()
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
            }
            Spacer(minLength: MarbleSpacing.xs)
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

}

extension ImportView {
    static func `default`() -> ImportView {
        // Apple Health is always available and is the sanctioned bridge for Apple Watch,
        // Garmin, and other devices that sync to HealthKit.
        #if DEBUG
        if TestHooks.isUITesting, ProcessInfo.processInfo.environment["MARBLE_IMPORT_FIXTURES"] == "1" {
            return ImportView(providers: [ImportReviewFixture()])
        }
        #endif
        var providers: [WorkoutImportProvider] = [HealthKitWorkoutProvider()]

        // Strava is a direct, official OAuth connector. It appears only once a developer
        // has wired up their own Strava API credentials in the Info.plist; otherwise we
        // hide a row that could never connect.
        let stravaConfiguration = StravaConfiguration.resolved
        if stravaConfiguration.isConfigured {
            providers.append(
                StravaProvider(client: StravaClient(configuration: stravaConfiguration))
            )
        }

        return ImportView(providers: providers)
    }
}
