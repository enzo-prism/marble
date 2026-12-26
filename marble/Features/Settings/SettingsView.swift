import SwiftData
import SwiftUI

/// The single place Marble's preferences live.
///
/// Before 2.2 these were scattered: the weekly target was implicit in Trends,
/// the reminder toggle only existed inside Notifications, and both Apple Health
/// switches were buried in the import hub. This screen consolidates them without
/// forking their state — every control here drives the same key or service the
/// original screen drives, so the two surfaces can never disagree.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @AppStorage(SharedDefaults.Key.preferredWeightUnit, store: SharedDefaults.suite)
    private var preferredWeightUnitRaw = WeightUnit.lb.rawValue

    @AppStorage(SharedDefaults.Key.weeklySessionTarget, store: SharedDefaults.suite)
    private var weeklyTarget = TrainingConsistency.defaultWeeklyTarget

    @AppStorage(SharedDefaults.Key.weeklyGoalReminderEnabled, store: SharedDefaults.suite)
    private var weeklyGoalReminderEnabled = true

    // Health state mirrors the import hub exactly: the service owns the truth,
    // these are just the view's copy of it.
    @State private var autoImportEnabled = HealthAutoImportService.shared.isEnabled
    @AppStorage(MarbleHaptics.enabledKey) private var hapticsEnabled = true
    @AppStorage(NativeWorkoutController.enabledKey) private var liveWorkoutsEnabled = false
    @State private var healthExportEnabled = UserDefaults.standard.bool(forKey: HealthSessionExporter.enabledDefaultsKey)
    @State private var bodyMetricsEnabled = BodyMetricsAutoImportService.shared.isEnabled
    @State private var showingData = false
    @State private var showingDailyHighlights = false
    @State private var showingWeightEntry = false
    @State private var showingWeightHistory = false

    @AppStorage(BodyMetricsPreferences.dotsUsesFemaleCoefficientsKey)
    private var dotsUsesFemaleCoefficients = false

    private let autoImport = HealthAutoImportService.shared

    private static let weeklyTargetRange = 2...6

    private var weightUnit: WeightUnit {
        WeightUnit(rawValue: preferredWeightUnitRaw) ?? .lb
    }

    var body: some View {
        NavigationStack {
            List {
                unitsSection
                trainingSection
                bodySection
                notificationsSection
                healthSection
                dataSection
                aboutSection
            }
            .listStyle(.plain)
            .listRowSeparatorTint(Theme.subtleDividerColor(for: colorScheme))
            .scrollContentBackground(.hidden)
            .background(Theme.backgroundColor(for: colorScheme))
            // No identifier on the List: a container's accessibilityIdentifier
            // propagates onto and overrides its children, which hid every
            // Settings.* row from the tests. Identify leaf controls only.
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarGlassBackground()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: dismiss.callAsFunction)
                        .accessibilityIdentifier("Settings.Done")
                }
            }
        }
        .sheet(isPresented: $showingData) {
            // Data & Backups brings its own NavigationStack and Done button, so
            // it is presented rather than pushed.
            DataManagementView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .sheetGlassBackground()
        }
        .sheet(isPresented: $showingDailyHighlights) {
            DailyHighlightsSettingsView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .sheetGlassBackground()
        }
        .sheet(isPresented: $showingWeightEntry) {
            BodyMetricEntryView()
        }
        .sheet(isPresented: $showingWeightHistory) {
            BodyMetricHistoryView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .sheetGlassBackground()
        }
    }

    // MARK: - Units

    private var unitsSection: some View {
        Section {
            VStack(alignment: .leading, spacing: MarbleSpacing.xxs) {
                Picker("Default weight unit", selection: Binding(
                    get: { weightUnit },
                    set: { newValue in
                        guard newValue != weightUnit else { return }
                        preferredWeightUnitRaw = newValue.rawValue
                        MarbleHaptics.selection()
                    }
                )) {
                    ForEach(WeightUnit.allCases) { unit in
                        Text(unit.symbol).tag(unit)
                    }
                }
                .pickerStyle(.segmented)
                .tint(Theme.dividerColor(for: colorScheme))
                .frame(minHeight: 44)
                .accessibilityLabel("Default weight unit")
                .accessibilityIdentifier("Settings.WeightUnit")

                Text("New sets start in this unit. Each set keeps its own unit, so you can still switch a single set without touching your history.")
                    .font(MarbleTypography.caption)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .marbleRowInsets()
            .listRowSeparator(.hidden)
            .listRowBackground(Theme.backgroundColor(for: colorScheme))
        } header: {
            SectionHeaderView(title: "Units")
        }
    }

    // MARK: - Training

    private var trainingSection: some View {
        Section {
            VStack(alignment: .leading, spacing: MarbleSpacing.xxs) {
                Stepper(
                    value: $weeklyTarget,
                    in: Self.weeklyTargetRange,
                    step: 1
                ) {
                    HStack {
                        Text("Weekly sessions")
                            .font(MarbleTypography.rowTitle)
                            .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                            .lineLimit(nil)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: MarbleSpacing.s)
                        Text("\(weeklyTarget)")
                            .font(MarbleTypography.rowSubtitle)
                            .monospacedDigit()
                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    }
                }
                .onChange(of: weeklyTarget) { _, _ in
                    MarbleHaptics.selection()
                }
                .frame(minHeight: 44)
                .accessibilityLabel("Weekly session goal")
                .accessibilityValue("\(weeklyTarget) sessions per week")
                .accessibilityIdentifier("Settings.WeeklyTarget")

                Text("Trends measures your consistency against this number.")
                    .font(MarbleTypography.caption)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .marbleRowInsets()
            .listRowSeparator(.hidden)
            .listRowBackground(Theme.backgroundColor(for: colorScheme))

            Toggle(isOn: $hapticsEnabled) {
                VStack(alignment: .leading, spacing: MarbleSpacing.xxs) {
                    Text("Haptic feedback")
                        .font(MarbleTypography.rowTitle)
                    Text("Feel taps when you change a value, log a set or finish resting.")
                        .font(MarbleTypography.caption)
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(Theme.dividerColor(for: colorScheme))
            .accessibilityIdentifier("Settings.Haptics")
            .marbleRowInsets()
            .listRowBackground(Theme.backgroundColor(for: colorScheme))

            Button {
                showingDailyHighlights = true
            } label: {
                HStack(spacing: MarbleLayout.rowSpacing) {
                    Image(systemName: "sparkles")
                        .frame(width: MarbleLayout.rowIconSize)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: MarbleSpacing.xxxs) {
                        Text("Daily Highlights")
                            .font(MarbleTypography.rowTitle)
                            .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                        Text(dailyHighlightsWindowSummary)
                            .font(MarbleTypography.rowMeta)
                            .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    }

                    Spacer(minLength: MarbleSpacing.s)

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .marbleRowInsets()
            .listRowBackground(Theme.backgroundColor(for: colorScheme))
            .accessibilityLabel("Daily Highlights")
            .accessibilityValue(dailyHighlightsWindowSummary)
            .accessibilityIdentifier("Settings.DailyHighlights")
        } header: {
            SectionHeaderView(title: "Training")
        }
    }

    private var dailyHighlightsWindowSummary: String {
        let defaults = SharedDefaults.suite
        let enabled = defaults.object(forKey: SharedDefaults.Key.dailyHighlightsEnabled) as? Bool ?? true
        guard enabled else { return "Off" }
        let start = defaults.object(forKey: SharedDefaults.Key.dailyHighlightsStartMinute) as? Int
            ?? DailyHighlightWindow.defaultStartMinute
        let end = defaults.object(forKey: SharedDefaults.Key.dailyHighlightsEndMinute) as? Int
            ?? DailyHighlightWindow.defaultEndMinute
        return "\(formattedHighlightTime(start))–\(formattedHighlightTime(end))"
    }

    private func formattedHighlightTime(_ minute: Int) -> String {
        let calendar = Calendar.autoupdatingCurrent
        let day = calendar.startOfDay(for: AppEnvironment.now)
        let date = calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: day) ?? day
        return date.formatted(date: .omitted, time: .shortened)
    }

    // MARK: - Body

    /// Bodyweight lives here as well as in Trends for two reasons found in the
    /// 2.4 review: a lifter whose weigh-ins arrive through Apple Health may
    /// never open the Log Weight sheet, and that sheet was the *only* place the
    /// DOTS coefficient set could be chosen — so those users were silently
    /// scored on men's coefficients. Both controls drive the same keys the sheet
    /// drives, so the two surfaces cannot disagree.
    private var bodySection: some View {
        Section {
            VStack(alignment: .leading, spacing: MarbleSpacing.xxs) {
                Picker("Relative strength scoring", selection: $dotsUsesFemaleCoefficients) {
                    Text("Men").tag(false)
                    Text("Women").tag(true)
                }
                .pickerStyle(.segmented)
                .tint(Theme.dividerColor(for: colorScheme))
                .frame(minHeight: 44)
                .onChange(of: dotsUsesFemaleCoefficients) { _, _ in
                    MarbleHaptics.selection()
                }
                .accessibilityLabel("Relative strength scoring")
                .accessibilityIdentifier("Settings.DotsCoefficients")

                Text("DOTS scores a lift against bodyweight using sex-specific coefficients. This only affects the relative-strength line in Trends.")
                    .font(MarbleTypography.caption)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .marbleRowInsets()
            .listRowSeparator(.hidden)
            .listRowBackground(Theme.backgroundColor(for: colorScheme))

            Button {
                showingWeightEntry = true
            } label: {
                HStack {
                    Label("Log Weight", systemImage: "scalemass")
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: MarbleSpacing.s)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
            .marbleRowInsets()
            .listRowBackground(Theme.backgroundColor(for: colorScheme))
            .accessibilityIdentifier("Settings.LogWeight")

            Button {
                showingWeightHistory = true
            } label: {
                HStack {
                    Label("Weigh-Ins", systemImage: "list.bullet")
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: MarbleSpacing.s)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
            .marbleRowInsets()
            .listRowBackground(Theme.backgroundColor(for: colorScheme))
            .accessibilityIdentifier("Settings.WeighIns")
        } header: {
            SectionHeaderView(title: "Body")
        } footer: {
            Text("Edit or delete any weigh-in — a typo would otherwise skew your bodyweight trend and every DOTS score.")
                .font(MarbleTypography.caption)
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Notifications

    private var notificationsSection: some View {
        Section {
            VStack(alignment: .leading, spacing: MarbleSpacing.xxs) {
                Toggle("Weekly goal reminder", isOn: $weeklyGoalReminderEnabled)
                    .font(MarbleTypography.rowTitle)
                    .tint(Theme.dividerColor(for: colorScheme))
                    .onChange(of: weeklyGoalReminderEnabled) { _, enabled in
                        MarbleHaptics.selection()
                        if !enabled {
                            WeeklyGoalReminder.removePending()
                        }
                    }
                    .accessibilityIdentifier("Settings.WeeklyGoalReminder")

                Text("A single quiet nudge on the last realistic evening to keep your weekly goal — cancelled automatically once you've trained.")
                    .font(MarbleTypography.caption)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .marbleRowInsets()
            .listRowSeparator(.hidden)
            .listRowBackground(Theme.backgroundColor(for: colorScheme))

            NavigationLink {
                NotificationsView(scheduler: CustomNotificationScheduler.live())
            } label: {
                Label("Custom Reminders", systemImage: "bell")
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .marbleRowInsets()
            .listRowBackground(Theme.backgroundColor(for: colorScheme))
            .accessibilityIdentifier("Settings.Notifications")
        } header: {
            SectionHeaderView(title: "Notifications")
        }
    }

    // MARK: - Apple Health

    private var healthSection: some View {
        Section {
            VStack(alignment: .leading, spacing: MarbleSpacing.xxs) {
                Toggle("Auto-import new workouts", isOn: $autoImportEnabled)
                    .font(MarbleTypography.rowTitle)
                    .tint(Theme.dividerColor(for: colorScheme))
                    .onChange(of: autoImportEnabled) { _, enabled in
                        autoImport.setEnabled(enabled)
                        MarbleHaptics.selection()
                    }
                    .accessibilityIdentifier("Settings.HealthAutoImport")

                Text("Each time you open Marble, workouts recorded after you turned this on are added to your journal automatically.")
                    .font(MarbleTypography.caption)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .marbleRowInsets()
            .listRowSeparator(.hidden)
            .listRowBackground(Theme.backgroundColor(for: colorScheme))

            VStack(alignment: .leading, spacing: MarbleSpacing.xxs) {
                Toggle("Import bodyweight", isOn: $bodyMetricsEnabled)
                    .font(MarbleTypography.rowTitle)
                    .tint(Theme.dividerColor(for: colorScheme))
                    .onChange(of: bodyMetricsEnabled) { _, enabled in
                        // Persist first, then ask for read access and roll the
                        // toggle back if denied — same flow as the import hub.
                        MarbleHaptics.selection()
                        BodyMetricsAutoImportService.shared.setEnabled(enabled)
                        guard enabled else { return }
                        Task {
                            do {
                                try await HealthBodyMetricsProvider().authorize()
                                await BodyMetricsAutoImportService.shared.syncIfEnabled(into: modelContext)
                            } catch {
                                bodyMetricsEnabled = false
                                BodyMetricsAutoImportService.shared.setEnabled(false)
                            }
                        }
                    }
                    .accessibilityIdentifier("Settings.HealthBodyMetrics")

                Text("Weigh-ins recorded by a smart scale or the Health app flow into your bodyweight trend, and unlock strength relative to bodyweight.")
                    .font(MarbleTypography.caption)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .marbleRowInsets()
            .listRowSeparator(.hidden)
            .listRowBackground(Theme.backgroundColor(for: colorScheme))

            VStack(alignment: .leading, spacing: MarbleSpacing.xxs) {
                Toggle("Track live strength workouts in Apple Health", isOn: $liveWorkoutsEnabled)
                    .font(MarbleTypography.rowTitle)
                    .tint(Theme.dividerColor(for: colorScheme))
                    .onChange(of: liveWorkoutsEnabled) { _, enabled in
                        if enabled {
                            Task { if !(await NativeWorkoutController.shared.authorize()) { liveWorkoutsEnabled = false } }
                        } else {
                            Task { await NativeWorkoutController.shared.finish() }
                        }
                    }
                    .accessibilityIdentifier("Settings.LiveHealthWorkout")
                Text("New workouts track strength training with an unspecified location, collect available sensor data and save to Apple Health when finished. Heart rate requires a compatible connected sensor. Your set history stays in Marble.")
                    .font(MarbleTypography.caption)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .marbleRowInsets()
            .listRowSeparator(.hidden)
            .listRowBackground(Theme.backgroundColor(for: colorScheme))

            VStack(alignment: .leading, spacing: MarbleSpacing.xxs) {
                Toggle("Send sessions to Apple Health", isOn: $healthExportEnabled)
                    .font(MarbleTypography.rowTitle)
                    .tint(Theme.dividerColor(for: colorScheme))
                    .onChange(of: healthExportEnabled) { _, enabled in
                        // Same flow as the import hub: persist first, then ask
                        // for write access and roll the toggle back if denied.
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
                    .accessibilityIdentifier("Settings.HealthExport")

                Text("Completed workouts are saved to Apple Health. Historical sessions without an activity classification use Other. Set difficulty is not treated as a session effort rating; you can rate effort in Apple Health.")
                    .font(MarbleTypography.caption)
                    .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .marbleRowInsets()
            .listRowSeparator(.hidden)
            .listRowBackground(Theme.backgroundColor(for: colorScheme))
        } header: {
            SectionHeaderView(title: "Apple Health")
        }
    }

    // MARK: - Data

    private var dataSection: some View {
        Section {
            Button {
                showingData = true
            } label: {
                HStack {
                    Label("Data & Backups", systemImage: "externaldrive")
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: MarbleSpacing.s)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
            .frame(minHeight: 44)
            .marbleRowInsets()
            .listRowBackground(Theme.backgroundColor(for: colorScheme))
            .accessibilityIdentifier("Settings.Data")
        } header: {
            SectionHeaderView(title: "Data")
        } footer: {
            Text("Export a backup, restore one, and manage your exercise library.")
                .font(MarbleTypography.caption)
                .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - About

    private var aboutSection: some View {
        Section {
            VStack(alignment: .leading, spacing: MarbleSpacing.s) {
                Text("Marble stores everything on your device. No account, no server, no tracking.")
                    .font(MarbleTypography.rowSubtitle)
                    .foregroundStyle(Theme.primaryTextColor(for: colorScheme))
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)

                HStack {
                    Text("Version")
                        .font(MarbleTypography.rowMeta)
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: MarbleSpacing.s)
                    Text(Self.versionText)
                        .font(MarbleTypography.rowMeta)
                        .monospacedDigit()
                        .foregroundStyle(Theme.secondaryTextColor(for: colorScheme))
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("Settings.Version")
            }
            .marbleRowInsets()
            .listRowSeparator(.hidden)
            .listRowBackground(Theme.backgroundColor(for: colorScheme))
        } header: {
            SectionHeaderView(title: "About")
        }
    }

    /// "2.2 (41)" — falls back gracefully because this project generates its
    /// Info.plist and the keys can be absent in some test hosts.
    static var versionText: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "—"
        let build = info?["CFBundleVersion"] as? String
        guard let build, !build.isEmpty else { return version }
        return "\(version) (\(build))"
    }
}

#Preview {
    SettingsView()
}
