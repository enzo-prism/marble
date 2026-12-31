# Marble Testing

## Ask Marble acceptance · build 118

Repeat the build 117 checks below with synthetic records only. Also verify these cases.

1. Type “Squat 1RM this month”. Follow up with “and for five last month?” then First achieved. Verify the actual winning count, period and source row. Unsupported edits must leave history untouched.
2. Rank three leg exercises by volume. Switch to days, then another month. Check ties and that neither category nor limit changes.
3. Finish two sessions on the same date. Add a standalone set on another date and an active workout. Compare completed sessions with distinct training days and set counts.
4. Open Review analysis from a record, then from a category ranking. Check the editor filters and confirm nothing is copied. A deleted source must fail. Check the default 30 days for all-time results.
5. Compare Individual sets with Weekly totals over a period with an empty week and a partial final week. Hide names and check the local key against the CSV. Check the precise time of a measured sprint, paired weights, exclusions, copy cancellation and the prompt for each focus.

### Installed-app registration on iOS 27.2 simulators

The App Intents testing service can briefly report that the validation bundle is absent (metadata error 400) or that a newly added intent is missing (401). Treat either as a failed check. Never retry a logging action in isolation. Check the installed metadata, then repeat the entire isolated suite with empty fixtures once the simulator has indexed the app.

```sh
app=$(xcrun simctl get_app_container "$MARBLE_SIMULATOR_ID" Prism.marble.validation app)
plutil -extract CFBundleVersion raw "$app/Info.plist"
ruby scripts/verify_intent_authentication.rb "$app"
xcrun simctl spawn "$MARBLE_SIMULATOR_ID" log show --last 5m --style compact \
  --predicate 'process == "linkd" AND eventMessage CONTAINS "Prism.marble.validation"'
```

On a new test simulator, open Shortcuts and confirm that the app has been indexed. For upgrade coverage, install the previous validation app, launch it and verify registration. Install the new build over it with the same validation identifier. Launch it and verify that iOS updated the phrases before rerunning the four tests below. A passing simulator run does not establish physical Siri recognition.

## Ask Marble acceptance · build 117

Use synthetic workouts only. Run TrainingReaderTests, TrainingQuestionTests, AppIntentEntityTests, AskMarbleUITests and AccessibilityAuditUITests/testAskMarbleAccessibility. Run the authentication verifier against the exported app and check the two Ask Marble phrases in compiled App Shortcuts metadata. Follow [preview validation](SiriAIPreview/README.md) separately. Compiled metadata and direct intent calls do not establish spoken recognition.

For the isolated iOS 27.2 simulator, select Xcode 27.3, set `MARBLE_SIMULATOR_ID` to the QA simulator, and run the following from the repository root.

```sh
TEST_RUNNER_MARBLE_SYSTEM_INTENTS=1 TEST_RUNNER_MARBLE_SIMULATOR_VALIDATION=1 \
  scripts/xcodebuild_test.sh -only-testing:MarbleUITests/AppIntentSystemPathUITests \
  MARBLE_BUNDLE_SUFFIX=.validation
```

The test launcher selects the dedicated fixture store before SwiftUI opens the first context. The preparation intent reads the same seeded exercise IDs. The system exercises direct and text requests, calendar filtering, source navigation, a repeat, session counts and sprint timing. Spoken Siri recognition requires a separate device check.

1. Log a squat single and a heavier five-rep set. Ask “What is my one rep best on squat in Marble?” Verify the single, date, unit and exact source. Without a single, expect a missing result. Ask separately for an estimate.
2. Put four sets of one exercise on one date and three sets of another on three dates last month. Include current-month rows and a tie. Verify “What was my most repeated exercise last month in Marble?” by sets, change the metric to days, then compare with a rolling 30 days.
3. Try “Ask Marble about my training”, disambiguate two bench variations, and repeat from the text field. Verify no set, session, timer or plan changes. Check authentication on a locked test device. Test custom names, per-hand weight, bodyweight reps, sprint tenths and empty history.
4. Review a one-exercise export from Ask Marble and an all-exercise export from Data & Backups. Check dates, name escaping, the excluded count, and absence of notes and IDs. Cancel the alert and verify the clipboard stays unchanged. With synthetic data only, test paste before and after two minutes, file attachment, oversized exports and canceling the Shortcuts confirmation. Verify a rerun reflects a newly logged set.
5. Physical automation requires the isolated validation app. Check spoken routing, Shortcuts, the ChatGPT extension and actual client handoff on compatible devices before claiming acceptance. Do not use a personal journal or send private records during QA.

## Design and workflow acceptance · build 110

1. Start a workout and log two sets. Tap a logged set: it must open for editing and add nothing. Tap **Repeat**, check the new set and rest countdown, then **Undo**. Scroll a long workout and confirm the countdown stays visible.
2. In Plans, open the weekly plan and give an exercise a target of 3 sets of 8 at a weight. Start that day's workout. The row should show the target and count each set. Finish and check duration, sets, volume, records and the comparison. Save it as a plan and share it.
3. In the logger, check the last result under the exercise name, the unit in the weight field, typed reps and recent reps. Save twice without closing, then tap **Done**. Expect two sets.
4. In Log, open a workout, an exercise and a single set. Find an old workout with the magnifier. In Calendar, check **Add photo**.
5. Log an exercise for the first time and expect no trophy. Beat it and expect one. Tap an exercise in Progress, close it, then use each section link in Details.
6. On a fresh install, expect one welcome screen, the unit question at the first weighted set, and the weekly goal question on the first finished workout only.
7. Repeat steps 1 to 4 with VoiceOver, maximum text and dark mode.

Automated coverage: `WorkoutFlowUITests`, `TrendsSmokeUITests`, `OnboardingFlowUITests`, `WeeklyPlanProgressTests`, `LogDaySectionTests`, `PersonalRecordsTests` and `TrainingFlowSnapshotTests`.

## Set logging acceptance · build 108

Build 110 replaced the slider and the separate **Save** and **Log set** buttons. Use the build 110 checks for those controls.

1. On an empty Add tab, tap **Log a set**. With a note in progress, confirm **Review Workout** is available and the toolbar **+** preserves the note.
2. Choose Bench Press. Enter 135 lb and 10 reps. Tap **Log set** twice rapidly. Expect one saved set and a single confirmation. The receipt should read 135 lb × 10. Try changing the next set to 140 lb × 9. The receipt must still show the first set until you log the second.
3. Wait longer than a minute before logging again. Check the new timestamp and rest countdown. Tap **Undo** and verify that only the second set and its own timer disappear. Tap **Done** and check the journal. Verify the separate **Save** path closes after one entry.
4. Repeat with kilograms, a per-hand exercise, a 30-rep prefill and a historical date. Check the entered values, stored total load and chosen day. A historical set must leave the active session and its timer alone. For sprints, time each rep and check every saved result appears in the final summary.
5. Train from a three-set note. Change the first target to seven reps, log it and check the actual result stays distinct from the next target. Skip one, undo the skip and finish. Check the count and history against actual work.
6. On iPhone, compare the short tap for a regular save with the success pattern for a record. Check the mark, numbers and progress with Reduce Motion. Try VoiceOver, dark mode and maximum text. Verify the announcement, the full receipt, Undo and the keyboard action. Report missed or doubled taps, touch feedback that feels too strong, or controls that shift unexpectedly.

The manual repeat test is in \`JournalFlowUITests.testLogTwoSetsFromAddAndUndoOnlyTheSecond\`. The guided workout test is in \`WorkoutHistoryUITests.testTrainDirectlyFromNoteLogsOnlyTheActualSet\`. Run \`AddSetAccessibilityUITests\` for largest-text bounds and \`SetLoggingTests\` for persisted values and removal.

## Saved workouts acceptance · build 106

1. On Add, open the bookmark. Copy the prompt. Try the [four-set example](WORKOUT_TEXT_ENTRY.md) via Paste, File and Share. Verify the same review each time. A percentage without a weight should identify its line. Paste into an existing note and confirm that the note survives.
2. Edit the title, save twice and check for one library item with that title. Confirm no journal activity. Relaunch and reopen the item. Check that the warm-up and its rest stay separate from the heavier pair.
3. Start the plan. Edit the load and reps, choose RPE 8, check the button and log. Verify rest starts, the next target has no rating and the original plan is unchanged. End rest, skip, undo and finish early. Check actual load, reps, rest and effort in History. Reuse the plan with a fresh session.
4. Save another plan during a session and confirm Resume opens the first session. Remove a saved item and verify active targets and past sets survive. Test backup and restore into an isolated installation with one partially completed workout.
5. Repeat the review, bookmark, start, edit and log actions with VoiceOver, maximum text and dark mode. Verify the countdown on a real phone after backgrounding and reopening the app.

## Typography acceptance · build 104

1. At the standard text setting, compare Add, Log, Progress and Details in both appearances. Check the editor placeholder against the first typed line. Compare sample notes with live recognition and review. Long names, units and prior-year dates should remain readable.
2. Check a long entry in Log, open a set, change a value, then cancel. Verify the set rows have space between them and the tap area still spans the row. Check Settings, History, Calendar and Supplements.
3. Repeat on a compact phone with larger text and Bold Text. Verify that headings and fields scale, the date moves below the exercise, and quotes only rotate through lines that fit. Confirm that the weekly widget and Live Activity keep their counts and units visible.
4. Run the unit and snapshot suites and accessibility audits. In the snapshot matrix, check chart labels and the workout editor as well as the three main tabs. Test VoiceOver, typing and reach on a physical device before public release.

## Progress acceptance · build 103

1. With five or more eligible exercises, open Progress. Verify five exercises in lifetime set-count order, each with its best weight, original unit and date. Check that there is one quote with attribution and one Details action. A recent timed workout should never displace the ranking. A history with fewer eligible records should show only those records. An empty history should explain how to earn a first record.
2. At standard text size, check that an ordinary five-row list and quote fit on an iPhone 17. Check that names and weights share a baseline. The list should have one Personal best heading, no visible rank numbers and no dividing lines. Check long names, mixed units, prior-year dates, light and dark mode, and the smallest supported widths. At XX Large and above the weight and date move under each name. Check that the quote fits without clipping with Bold Text enabled. With VoiceOver, check that rank, exercise, personal best and date are read together.
3. With motion enabled and VoiceOver off, leave the quote alone for at least 12 seconds. Test tap, both swipe directions and manual rotation with Reduce Motion. Open Details, change the range and select an exercise. Check the first-set comparison in Training, then return using Overview. The ranking and lifetime bests should be unchanged.
4. Compare the Progress snapshots for empty and populated states, run TrendsSmokeUITests and the dedicated Progress accessibility audit. Use a physical iPhone for the final motion, reach and VoiceOver checks.

## Build 100 acceptance

1. Open Add with an empty journal. Tap Strength, Clear, then Undo clear. Finish the example. Check that Log is empty. Repeat with a real note and verify its text returns. Try a long note, a mixed CSV and the system Paste action.
2. Enter `Bench Press 3x8 @ 135 lb`. Check the detected count above the keyboard. Review the numbers and choose **Train from this note**. Expect zero logged sets. Reduce the first target to seven reps and check that the button reports 135 lb × 7. Confirm once, skip once, undo the skip and skip both remaining targets. Expect one logged set at the end and one seven-rep entry in History.
3. Save a completed note, try a duplicate, then change the date. Check the last workout preview on Add. Train again, edit a weight and reps, reset the edits and confirm. For a timed movement, verify that starting the stopwatch prevents skipping and that a new target has no inherited time.
4. Check light and dark appearances, large text, landscape, VoiceOver order and one-handed use on a physical iPhone. Check that a pending workout resumes after termination. Keep the physical signoff tied to the signed source and build number.

The snapshot changes cover Add, the editor, recognition and larger exercise summaries. Keep the original recovery prompt and unrelated baselines. Run `make test`, `make ui` and `make audit` with the pinned runtime. Full release and physical checks still apply before public submission.

## Build 95 acceptance

Start a training plan directly from a reviewed strength note. Verify zero journal sets and zero import receipts before the first confirmation. Change eight reps to seven, confirm once, skip the remaining targets and finish. The session and journal must each contain one actual set. Round-trip an active plan through backup, reopen storage, and test edited reps, optional effort and timed intervals. Check older stores, including 2.7.1 (92) and TestFlight 2.8 (94). Verify review and workout controls in light and dark at standard and largest text settings.

## 2.8 acceptance and product study

Exercise a fresh install with an explicit-unit note and a bare weight, a disposable sample, an all-warm-up export, a mixed CSV and a repeated import. Check the journal, backup/restore, Progress, effort coverage and units. For live repeat, plan three sets, confirm eight and six, skip one, resume after termination, undo, and finish. Only completed sets count. Test a changed or deleted source, repeated Watch delivery, mixed units, large text, VoiceOver, and the prior public V6 store before release.

For an opt-in usability study, observe six to eight people using their own redacted notes. Time launch to a correct first personal save, check the actual rows, and observe their next real workout. For a six- to twelve-week notebook, compare manual-entry time with paste plus correction and final verification against identical expected records. Use matched datasets and alternate the order. Report raw completion counts and the measured ratio. For the 14-day return metric, count first real saves with a full follow-up window and subsequent sessions on a distinct actual training day. Exclude backfills and examples. This procedure does not add production telemetry.

## Workout imports (2.7.1 build 93)

- `ImportViewModelTests` covers source filtering, stable selection, bulk selection, retry and ledger writes. `TCXWorkoutFileTests` covers real file reads, multi-lap totals, weighted heart rate, incomplete exports and renamed files.
- `ImportFlowUITests/testGarminSelectionSurvivesRefreshAndAppearsInHealth` opens the importer from Add, saves a Garmin fixture, confirms its Apple Health ledger entry and opens the independent Strava selection. `ImportHubSnapshotTests` covers the chooser and review states. `AccessibilityAuditUITests/testWorkoutImportAccessibility` exercises the chooser and selection in light and dark.
- For device acceptance, choose Health access, exercise partial read access, sync Garmin Connect and Strava, then refresh. Confirm a real workout's date, source and metrics against the originating app. TestFlight notes include the user-facing file and repeat-import checks.

## Apple platform candidate (2026-11-12)

The frozen 2.7 (87) source `e39dae2fb7664038eddb70b969035349d99023d0` is merged through PR 57
and available on internal TestFlight (`VALID` / `IN_BETA_TESTING`). All five final
Mac Studio gates passed: unit 1,110 cases (six skips), snapshots 45 groups/65 cases,
UI 81 cases (four skips), accessibility 13 cases (two unsupported-runtime skips),
and all three shipped-store migrations. There were zero failures. The complete
manifest verifies 93 artifacts; the signed upload receipt and What to Test notes
match that source/build. See `RELEASE_HANDOFF.md` for paths and identities.

Public distribution is still 2.6.1 (84), with the older 2.7 (86) approval pending
manual release. The build-87 App Store submission awaits its required manual signoff.
The October history below does not certify this candidate.

The owner stopped further iPhone automation. Run all remaining automated tests on
this Mac Studio's simulators. Historical physical validation used the isolated
`Prism.marble.validation` installation; do not start more automated phone checks.
Physical-only behavior remains unverified until the owner checks the final binary.

Progress Details color checks cover every semantic accent against the actual page
and chart surfaces in light/dark and Increase Contrast: text requires 4.5:1 and
the least opaque bar gradient requires 3:1. Volume marks repeat their legend's
shapes, categorical charts keep direct labels/values, and Audio Graphs remain.
`testTrendsDetails` and `testTrendsCategoryCharts` extend the small-width/regular,
light/dark/default/largest-text snapshot matrix. Record references intentionally
and inspect them before accepting them; contrast tests do not replace `make audit`.
The 2026-11-24 redesign (Pulse card, consistency heatmap, card sections) is pinned
by `TrendsInsightsTests`: period windows, kg normalization, heatmap levels, streaks,
the All-time cap, and every layout's tap-to-day mapping. Snapshots render only the
device viewport, so the lower cards are reviewed by rendering the whole page into
one tall image. Daily Highlights now sits below the Pulse card. UI tests and the
Daily Highlights audit scroll it into view first, and the audit parks its header just
under the toolbar. iOS 27's audit falsely flags plain text inside Pulse tiles. Those
tiles are single accessibility elements, so the audit measures the drawn pixels of
the reported frame and keeps the issue unless it reaches 4.5:1.
The 2026-11-25 refinement adds `TrendsDeltaTextTests` (percent vs. multiple wording and
VoiceOver text, the "10×+" cap, "<0.1/wk"), a 1Y window test in `TrendRangeTests` (365 or
366 days), and million-pound volume cases in `TrainingInsightsTests`. For the tall-page
review, a temporary snapshot test renders `TrendsView(initialRange:initiallyShowsDetails:)`
at 393 × 8000 pt (display scale 2) for each range, both schemes, iPhone SE width, an
accessibility size and a filtered lift. Slice the output with ffmpeg, then delete the test
before committing.
The color system v3 (2.7.1 build 90) rewrote the `ThemeContrastTests` palette checks.
Each of the seven `TrendsPalette` roles must reach 3:1 non-text contrast against the page
and the card, in both schemes, and Increase Contrast must raise it. The six data hues must
stay distinct from each other. Heatmap day numbers must reach 4.5:1 on all four fill
levels. The old test required 4.5:1 "metric text" from every hue, but no hue colors text.
That rule is what forced the muddy palette.
The volume-tooltip fixture renders the production chart component directly, so
the bars, matching symbols/legend and selected values are actually in frame.
Category labels and values wrap above their bars. At accessibility sizes, the
weekly date range wraps below the plot instead of crowding axis tick labels.

Composer snapshots use an appeared native window, correct safe areas and three
identical rendered frames. Add/Live Preview also require OCR of the native title
and review action. Composer permits ten seconds for controls to settle, while
History retains its four-second deadline and matching system-text-size partitions.
The 64 Composer references were intentionally refreshed and separately verified;
this harness correction does not alter app behavior or the 0.98 pixel precision.

Review-label contrast rechecks bind repeated guidance to its exact exercise menu
and timing text to the identified switch. Measure the text child, excluding icons
and switch thumbs; require a hittable parent, the complete text inside the viewport,
full OCR and at least 4.5:1 contrast. A one-point margin captures native glyph overhang
from actual screen pixels while retaining the one-pixel OCR estimation tolerance.
Recheck flagged footer text even when it started visible before the audit scrolled.
Ambiguous identities and unknown, clipped or low-contrast text remain failures.

## Historical hardening candidate and distribution (2026-10-04)

- **Local candidate:** 2.6 (83), still under validation. It has not been uploaded,
  merged to main, or released publicly as part of this hardening work.
- **Public App Store:** 2.5 (77), build `20b9fd0a-d15d-45b0-b063-237efd6b1430`.
- **Latest internal TestFlight:** 2.6 (82), build
  `2da4ad84-097f-4f5d-83e8-b4257edef403`, `VALID` / `IN_BETA_TESTING`.
  Its What to Test notes were read back and strict validation returned zero errors
  and zero warnings. This is evidence for build 82 only.
- No 2.6 App Store version or submission has been created by this work. Physical
  iPhone acceptance is pending because the device is unavailable. Full final
  release gates are pending. The local broad accessibility run had seven passes,
  one runtime skip and two failures (notification navigation and a test-runner
  termination); the notification helper is corrected but rerun is pending.

### Completed checks for the hardening work

- Local unit suite: **979 executed, 6 skipped, zero failures**.
- Focused checks: **68 passed**, plus the duplicate-save UI check passed.
- Explicit opt-in store performance checks: **5 passed**. These synthetic store
  checks do not establish physical-device performance.
- Pinned Composer snapshot record and verification passed in GitHub run
  [37228655891](https://github.com/enzo-prism/marble/actions/runs/37228655891).
- Signed archive/export **dry run** passed in GitHub run
  [37229514800](https://github.com/enzo-prism/marble/actions/runs/37229514800).
  No binary was uploaded by that run.

These checks are scoped evidence, not a complete clean-source release manifest.
Final counts and candidate identity must be recorded after all gates finish.

**Historical release snapshot (verified 2026-08-30):** internal TestFlight build 63 was
uploaded from exact merged `main` source
`cbeb6d2f7131c14ab1327ff07e703f812a6fc754`; App Store Connect build
`15fc9492-9fa6-487c-aa8c-271f5aefc867` is `VALID`, internal `IN_BETA_TESTING`,
external `READY_FOR_BETA_SUBMISSION`, and strict validation is clean. App Store
2.4 separately remains `WAITING_FOR_REVIEW` with build 61 under submission
`ce4a0d8a-f5ea-4d1e-9463-03937e467343`. Build 63 was not attached to App Review;
production remains 2.3 build 56.

## Suites
- Unit tests: `MarbleTests` (logic, seed data, date grouping, contrast, workout-import
  mapping, the handwritten-scan parser/importer + a real Vision-OCR integration test, the
  `RenderMemo` cache, Strava credential resolution, bulk text/CSV import
  (`WorkoutCSVParserTests`, `WorkoutSessionSegmenterTests`, `WorkoutTextEntryViewModelTests`,
  `WorkoutScanViewModelTests`), and the **personal-records engine**
  `PersonalRecordsTests` — PR-badge trail, unit-normalized weight records, all-time bests,
  usual ranges, the live-PR projection, workout sessions, sprint-prescription target
  boundaries, frozen per-rep goal evaluation/persistence/orphan cleanup, V3-to-V4 migration,
  exercise-editor draft/type/validation/impact rules,
  backup/restore validation, and recovery safety). Runs in CI.
- Snapshot tests: `MarbleSnapshotTests` (SwiftUI rendering with SnapshotTesting), **including
  the five Weekly Goal widget families** at real widget point sizes
  (`WeeklyGoalWidgetSnapshotTests`).
- UI tests: `MarbleUITests` (end-to-end flows + screenshots), including first-run onboarding
  (`OnboardingFlowUITests`) and Settings, with the weigh-in log → edit → delete round trip
  (`SettingsFlowUITests`). Tab bar is **Add / Log / Progress** (`Tab.Add` /
  `Tab.Journal` / `Tab.Trends`). Calendar and Supplements are Log modes: `navigateToTab`
  taps Log first, then `Tab.Calendar` / `Tab.Supplements` on `LogModePicker` segments.
  The Add destination renders `WorkoutTextEntryView` directly and is the launch default.
- Composer snapshots: `WorkoutComposerSnapshotTests` cover empty input, live parsing feedback,
  and structured review across the full light/dark, regular/AX, SE/Pro matrix.
- Accessibility audits: `MarbleUITests/AccessibilityAuditUITests` (contrast/labels/targets/clipping).

## Durable release-gate evidence

PR CI includes navigation smoke tests. The nightly/manual Release checks workflow runs
all five gates with Xcode 27.0 (27A266a) and iOS 27.0. Production requires matching clean-source
evidence, an upload receipt binding the ASC build to that source, and explicit physical-iPhone
signoff; simulator success and an internal TestFlight upload are not device signoff.

Opt-in SQLite benchmarks use `MARBLE_RUN_STORE_PERFORMANCE=1` in the test runner for
`TrainingConsistencyQueryTests` and `WorkoutHistoryStorePerformanceTests`. These use
synthetic fixtures, separate contexts and a warm on-disk store. They do not measure cold
launch, real-device scrolling, or peak memory. Do not report those outcomes from these tests.
Progress and history have [Apple signpost intervals](https://developer.apple.com/documentation/os/ossignposter)
for follow-up Instruments measurements. Date-only projection was tested and rejected because
it was slower than the existing Progress fetch on this host.

Use the opt-in evidence runner when a candidate needs proof that survives focused reruns:

```sh
RELEASE_EVIDENCE_ROOT=/absolute/internal/path make release-evidence
```

On a shared Mac, also set `MARBLE_SIMULATOR_ID` to a dedicated simulator. The migration gate
uses the same device unless `SIMULATOR_UDID` is set separately; the runner never targets all
simulators.

The default gate set is unit, full snapshots, UI flows, accessibility, and shipped-source
migration. Migration runs public 2.6.1 (84), 2.5 (77) and 2.4 (61) sequentially; none of
these baselines may be omitted from production evidence. `MIGRATION_BASE_REF` selects a focused
diagnostic run only. Each invocation creates a new, non-overwriting directory under
`<root>/<full-git-sha>/build-<number>/<run-id>/`. Unit and snapshot suites retain independent
`.xcresult` bundles. UI and accessibility suites retain complete command logs and exit status
without multi-gigabyte screenshot/hierarchy attachments, and disable Xcode's post-test
sysdiagnose collection that otherwise creates a hidden DerivedData bundle. This keeps the
evidence durable on the same internal volume instead of failing mid-gate. `manifest.json` binds the exact Git SHA,
marketing version, build number, gate statuses, artifact sizes, and SHA-256 digests. Directory
artifacts use the documented `sha256-tree-v1` digest recorded in the manifest. The
machine-readable `coverage.complete_release_gate_set` field is true only when all five
required gates were requested.

The runner requires a clean worktree and stops trusting a run if HEAD, the build number, or
tracked/untracked candidate state changes during a gate. It still records earlier proof and
marks later gates skipped. Before each UI-style gate it boots and waits for the dedicated
simulator, terminates stale app/test-runner processes, and then starts the next `xcodebuild`;
the migration gate performs the same boot readiness check after its Release builds. To verify
retained evidence later:

```sh
make release-evidence-verify MANIFEST=/absolute/path/to/manifest.json
```

For an intentionally narrower diagnostic run, set `RELEASE_EVIDENCE_GATES` to a
space-separated subset of `unit snapshot ui accessibility migration`. A subset is useful
for workflow testing, but it is not full release proof.

### Daily Highlights coverage

- `DailyHighlightsTests` pins the default 8:00 PM/midnight boundaries, overnight anchoring,
  equal-time validation, DST gaps/repeated hours, empty/future-day hiding, genuine PR rules,
  mixed-unit weights, matched-distance run bests, Trends filter independence, all 45 sourced
  quote records, three-unique-per-day selection, adjacent-day separation, full-catalog
  schedule coverage, and the rotation-resume rules (a tapped quote holds for at least one
  full interval, then auto-rotation resumes; permanent under VoiceOver/Reduce Motion).
- `TrendsSnapshotTests.testTrendsDailyHighlights` records the celebration across iPhone SE
  and iPhone 15 Pro, light/dark, and default/Accessibility XXXL text.
- `TrendsSmokeUITests.testDailyHighlightsAppearOnlyInTheCelebrationWindowAndOpenSettings`
  proves evening visibility, manual quote advancement, absence of the removed Share control,
  settings access, and daytime removal.
- The populated Trends accessibility audit runs at 9:00 PM fixture time so the section is
  included, and `DerivationPerformanceTests` guards the builder with a 5,000-entry history.

### Performance regression coverage

- `DerivationPerformanceTests` measures Trends, Daily Highlights, personal-record badges,
  Journal grouping, and the Exercise Picker against histories of 5,000–10,000 entries.
- `ExercisePickerDerivedDataTests` pins recent/favorite/all partitioning after the picker moved
  to one cached derivation pass, and `WorkoutSessionQueryTests` pins the one-active/five-completed
  fetch limits used by the active workout sheet.
- `SeedDataTests.testOrphanMaintenanceRunsOncePerVersion` protects the versioned maintenance
  gate that keeps full-store orphan sweeps off routine launches.
- `DailyHighlightQueriesTests` is the correctness tripwire for the scoped Daily Highlights
  fetch: the day's rows plus the prior history of only that day's exercises must derive a
  summary identical to the full `SetEntry` table it replaced (including the all-time record
  veto a date-margin cut would miss), and exclude rows the builder never consumes.
- `ExercisePickerDerivedDataTests`' window cases pin the bounded picker recents query: an
  unfilled window is used as-is, a saturated window with enough distinct exercises skips
  escalation, and a single-exercise-saturated window escalates until recents match the
  unbounded query it replaced.
- `SprintPrescriptionTests` pins the key-column orphan sweeps (mixed tables delete only the
  orphan) and each backfill skip reason now enforced by the store predicate (missing
  duration, unprescribed exercise, invalid prescription).

## Archived suite inventory (counted from source, 2026-08-30)

- `Tests/Unit/` — **74 files, 824 test methods**.
- `Tests/Snapshots/` — **16 test files, 49 test methods**. The full runner schedules
  39 result-bundle groups and fails immediately if a source test is omitted.
- `Tests/UI/` — **21 files, 65 test methods**. `make ui` excludes the dedicated
  `AccessibilityAuditUITests`; `make audit` runs those audits plus focused largest-text suites.

## Build 63 internal TestFlight verification (2026-08-30)

- PR #31 candidate `d14350a4e8b0e5bcd3b4e26bfd24d4cae888df7f` passed CI
  `33344445695`. Byte-identical merge source
  `cbeb6d2f7131c14ab1327ff07e703f812a6fc754` passed exact-main CI
  `33350786978`: **824 executed, 823 passed, 1 intentional skip, 0 failures**.
- Before the final audit fixes, 108 focused parser/view-model tests passed and all
  eight updated composer live-preview snapshots were visually reviewed and replayed.
  The final local full snapshot/UI/accessibility/migration gate was attempted twice
  but hit a real host `ENOSPC` during simulator install/linking. It is not claimed as
  fresh build-63 evidence; build 63 remains internal TestFlight only.
- TestFlight workflow `33351130547` archived, signed, exported, and uploaded exact
  main. Build `15fc9492-9fa6-487c-aa8c-271f5aefc867` is `VALID`, internal
  `IN_BETA_TESTING`, external `READY_FOR_BETA_SUBMISSION`, and strict validation is
  0 errors, 0 warnings, 0 blockers, 0 informational findings. The en-US test note is
  localization `72d21275-c2ea-4d9a-b0c3-cf39f21ec4b5`.
- App Review 2.4 remains `WAITING_FOR_REVIEW` on build 61 and submission
  `ce4a0d8a-f5ea-4d1e-9463-03937e467343`. No external beta or public release occurred.

## Suite inventory (counted from source, 2026-07-25 — build 49)
- Build 49 additions: `Tests/Snapshots/WeeklyGoalWidgetSnapshotTests.swift` (9 cases × light/dark
  across all five widget families), `Tests/Unit/WeeklyGoalWidgetCopyTests.swift`,
  `Tests/UI/OnboardingFlowUITests.swift`, `Tests/UI/SettingsFlowUITests.swift`,
  `PersistenceRecoveryTests.testMigratesV4StoreToV5WithoutRecoveryOrDataLoss`, the
  `createdExercises` cases in `WorkoutImportMapperTests`, and the bodyweight-facts cases in
  `MonthlyReportTests`.
- **Swift 6 note:** the unit and snapshot targets build under the Swift 6 language mode, so
  test classes that touch app types are `@MainActor` (the app defaults to main-actor
  isolation). `MarbleUITests` stays on Swift 5 — XCUITest's `NSPredicate`/`XCUIElement`
  surface is not `Sendable`-annotated. See `AGENTS.md`.

## Prior suite inventory (counted from source, 2026-07-23)
- `Tests/Unit/` — **53 files, 55 classes, 505 test methods**. Added past build 46:
  `WeeklyGoalWidgetStateTests`' Smart Stack relevance cases, pinning the pure
  `WeeklyGoalWidgetState.relevanceScore` the widget wraps in `TimelineEntryRelevance`;
  `TrendsChartDescriptorTests`, covering the Audio Graph descriptor helper behind every
  Trends chart (axis ranges, spoken dates/values, point labels, assembled descriptors);
  `DailyHighlightsTests`' quote-rotation-resume cases for the pure
  `DailyHighlightQuoteRotation` schedule; `DailyHighlightQueriesTests` (scoped highlights
  fetch equivalence); and the picker-window and sprint-maintenance cases in
  `ExercisePickerDerivedDataTests` and `SprintPrescriptionTests`.
- `Tests/UI/` — **17 files, 49 test methods**: **45 flow cases** plus
  `AccessibilityAuditUITests`' 4. `make ui` runs the flows and skips that audit class;
  `make audit` runs the audit cases instead.
- Counts here are derived by counting source, not by hand-editing the previous number
  forward. The long-stale "264" and "254" both came from carrying an old number through a
  docs commit.

## Build 61 UI, accessibility, and release verification (2026-08-24)

- `make ui`: **58 passed, 0 failed** from the complete non-audit UI suite.
- `make audit`: **8 selected, 7 passed, 1 skipped, 0 failed**. The skip is the
  explicit iOS 26.5 runtime boundary: `performAccessibilityAudit` does not support the
  accessibility Dynamic Type category. Dedicated AX5 Add Set and Log mode suites passed.
- Literal `make test` passed. Unit: **812 executed, 811 passed, 1 skipped, 0 failed**.
  Snapshots: **49 executed across all 39 result-bundle groups, 49 passed, 0 failed**.
- Focused snapshot record/replay: the dedicated `MarbleSnapshotRecord` test plan rewrote the
  Calendar baseline (mtime changed with identical pixels), and a normal replay passed. This
  forward-tests the fixed recording path instead of treating a recording-mode exit code as
  proof that stale baselines were replaced.
- iPad Calendar portrait and landscape snapshots exposed reused sibling grid identities that
  hid January 1–6 in landscape. Weekday, leading-blank, and day identities are now namespaced;
  all four light/dark × default/AX5 iPad variants show the complete month and replay cleanly.
- Four compact-width iPhone landscape variants cover light/dark × default/AX5. They pin the
  readable-width height cap that prevents an 852-point landscape proposal from creating a
  roughly 920-point calendar on a 393-point-tall screen.
- After that final landscape-only layout correction,
  `make only TEST=MarbleUITests/CalendarFlowUITests` passed **3 of 3** cases. This closes the
  source delta after the earlier complete `make ui` run without overstating that run's timing.
- `make typecheck-tests`: **TEST BUILD SUCCEEDED** with no deprecation warning output after
  migrating the snapshot harness to the current `UITraitCollection` mutation API.
- Simulator automation does not replace the physical-device VoiceOver swipe-order and touch
  acceptance pass in `AppStore/PHYSICAL_DEVICE_CHECKLIST_2.4.md`.
- PR #29 merged as exact uploaded `main` source
  `9e8346f6cad4683991a78fbaf223baaf01e9f068`; exact-main CI run `32771324947`
  passed. TestFlight workflow `32772039189` archived, signed, exported, uploaded, and
  processed that SHA successfully.
- App Store Connect build `bbea8736-b964-4175-8c9c-b140ebcea4c1` is `VALID`, internal
  `IN_BETA_TESTING`, and external `READY_FOR_BETA_SUBMISSION`; strict TestFlight validation
  is **0 errors, 0 warnings, 0 blockers, 0 informational findings**. Internal **test group A**
  receives it through all-build access.
- Build 60 submission `5bd874ad-3619-4521-9231-fa45ee18a4b0` was canceled and is
  `COMPLETE`. Build 61 is attached to App Store 2.4 under submission
  `ce4a0d8a-f5ea-4d1e-9463-03937e467343`, which is `WAITING_FOR_REVIEW` with manual release.
  Public production remains 2.3 build 56.

## Build 60 replacement-candidate verification (2026-08-24)

- Exact uploaded GitHub `main` source:
  `b287d7238494799818db5947524a5cc05b9c8a9c`. Exact-main CI run
  `32704746418` passed.
- App Store Connect build `ef651ca3-451f-468b-903a-1239bcf6dc39` is `VALID`,
  internal `IN_BETA_TESTING`, and external `READY_FOR_BETA_SUBMISSION`.
  TestFlight workflow `32705379775` archived, signed, exported, uploaded, and
  processed the exact `main` SHA successfully. Internal **test group A** received
  it through all-build access.
- Strict TestFlight validation: **0 errors, 0 warnings, 0 blockers, 0 informational
  findings**.
- Reachability regression coverage:
  `WorkoutFlowUITests.testStartWorkoutReachableFromDefaultAddTab` launches the
  default Add tab, opens the workout from `Workout.Open`, and starts a session
  with no pre-existing active-workout accessory.
- PR-celebration regression coverage:
  `WorkoutTextEntryViewModelTests.testCelebrationStaysQuietWhenReviewCreatesDuplicateExercise`
  and `testCelebrationUsesReviewedLibraryIDForDuplicateNames` pin explicit
  create-new behavior and exact reviewed-library UUID resolution.
- Local candidate checks completed before commit: 810 unit tests passed with one
  intentional skip; test-bundle typecheck succeeded; the three focused workout UI
  regressions passed; and the six-test accessibility gate passed with one
  runtime-unsupported Dynamic Type audit skipped. The affected
  `JournalSnapshotTests.testDefaultAddTabVisible` snapshot also passed without
  re-recording. The broad snapshot run still has host-rendering/scroll-position
  drift in the unchanged Add Set baseline. Exact-main CI and exact-binary
  archive/sign/export/upload/processing now pass; the host-sensitive broad snapshot
  drift, migration rerun, physical-device acceptance, and soak remain separate
  evidence rather than implied by TestFlight processing.
- At the build 60 release checkpoint, the build 59 submission
  `2233970e-2288-4bf4-a52f-8bc5c47f639a` was canceled and is `COMPLETE`;
  build 60 was attached to version 2.4 under submission
  `5bd874ad-3619-4521-9231-fa45ee18a4b0`. That submission is now also `COMPLETE`
  after build 61 replaced it. Manual release and the public 2.3 storefront remain unchanged.

## Archived verification (2026-08-24, AI-first Add build 59)

- PR #27 merged as `eead033`; exact-main CI run `32700219443` passed. TestFlight
  release run `32700683071` archived, signed, exported, uploaded, and processed
  that exact SHA successfully.
- App Store Connect build `3235fff4-515a-40db-9239-41338ec34ead` is `VALID`,
  internal `IN_BETA_TESTING`, and passes `asc validate testflight` with 0 issues.
- Integrated unit suite: **808 tests executed, 1 skipped, 0 failures**.
- The complete snapshot suite passed earlier in this feature branch across all
  **49 source methods / 39 result-bundle groups**. After the final Add hierarchy
  and disabled-action contrast refinements, the 5 directly affected methods
  (`WorkoutComposerSnapshotTests`, the default Add tab, and the component gallery)
  were re-recorded, visually reviewed, and replayed with **0 failures**.
- `make ui` passed **55 of 56** flow cases before exposing one real Accessibility
  XXXL hierarchy regression on the Add screen. The editor was moved ahead of
  supporting copy; that previously failing case then passed in isolation. The 55
  unaffected cases were not redundantly rerun after the layout-only correction.
- `make audit` selected **6 tests: 5 passed, 1 skipped, 0 failures**. The skip is
  the existing runtime-unsupported Dynamic Type audit. The full default-text audit
  covered populated/empty and light/dark states, including the new Add screen.
- `make typecheck-tests` succeeded. The only output is the three already known
  test-harness deprecation warnings in snapshot support code.

## Archived verification (2026-08-21, 2.4 release readiness)

- Integrated unit suite: **800 tests passed, 1 skipped, 0 failures**.
- Full UI suite: **55 tests passed, 0 failures** on the dedicated iPhone 17 Pro
  simulator, including the 10 App Store screenshot flows and the focused
  largest-text coverage.
- The snapshot runner passed **46/46 source test methods across 38 result bundles**
  against the reviewed working-tree baselines. The intentional refresh covers 156 PNGs:
  26 Add Set, 8 Calendar, 56 Journal, 16 Supplements, 48 Trends, and 2 Weekly Goal.
- `make audit` selected **6 tests: 5 passed, 1 skipped, 0 failures**. The default
  audit passed across populated/empty and light/dark states, both focused
  largest-text suites passed, and the runtime-unsupported Dynamic Type audit
  remains the intentional skip.
- The dedicated shipped-source migration gate passed from 2.3 build 56 source
  `c0cef9e` to the candidate: required V2/V3/V5 tables remained present and the
  nonempty seeded exercise library was preserved **40 → 40**. Simulator Release
  builds use only the active architecture so the gate does not create an unused
  x86_64 slice before exercising the real store overlay. The harness polls for
  the previous Release's actual store instead of assuming a fixed cold-launch
  duration, and emits container/launch diagnostics if that store never appears.
- `AppStoreScreenshotUITests.test02PasteOrTypeReview` passed on iOS 26.5 and captured
  a deterministic two-workout Hevy batch review into workspace QA output.
  `AppStore/screenshots/2.4/manifest.json` defines a truthful 10-shot 2.4 story; no
  final iPhone/iPad PNG set is checked in and no screenshot replacement was uploaded.
- TestFlight build 57 is in external Test Group B and waiting for Beta App Review.
- App Store 2.4 strict validation exits 0 with **0 errors, 0 warnings, 0 blockers,
  and 2 informational findings** (manual release; privacy publish state unverified).
  It remains unsubmitted in `PREPARE_FOR_SUBMISSION`. Physical iPhone/iPad checks remain in
  `AppStore/PHYSICAL_DEVICE_CHECKLIST_2.4.md`.

## Archived verification (2026-08-20, bulk import honesty)

- Adds coverage for Hevy `set_index` resets, `superset_id` notes, Strong distance
  units, semicolon/`Weight (kg)` CSV, typed `RPE 8` / `@RPE 8`, `Day N` session
  splits **without phantom Day/Session exercises**, Hevy failure 0-rep rows,
  Strong equipment-suffix stripping, likely matches defaulting to create-new,
  scan library matching, and scan exercise reorder.
- GitHub Actions `CI / unit-tests` on `macos-26`: **green** on PR #24 merge SHA
  `df05585` (run `32334810598`) — **800 tests, 1 skipped, 0 failures**.
- Hub button and journal origin under test are **Paste or Type**; do not look for
  "Typed Workout". File picker accepts `.txt` / `.csv` only.
- No schema change (still V6). Marketing version **2.4**, project build **57**.
- TestFlight **2.4 build 57 `VALID`** (buildId `a8f9716a-5b39-4013-a795-181344ff54a6`,
  Actions run `32335409907`). Snapshots / UI / `make audit` still need a Mac.

## Archived verification (2026-08-20, bulk import fidelity)

- New unit coverage: Hevy/Strong warmup skip, RPE/notes/session clock, multi-page
  OCR join + N>1 scan handoff, OCR weekday punctuation headers, unique
  new-exercise counts, batch match breakdown (library / new / weak).
- GitHub Actions `CI / unit-tests` (`make unit` on macos-26): **green** on PR #23
  (run `32330557151`, SHA `cbd5116`) — **774 tests, 1 skipped, 0 failures**.
- Hub button under test is **Paste or Type** (`Import.TextEntry.Open`); do not
  look for "Typed Workout". File picker accepts `.txt` / `.csv` only.
- No schema change (still V6).

## Archived verification (2026-08-16, Train / Log / Progress IA on main)
- GitHub Actions `CI / unit-tests` (`make unit` on macos-26): **green** on PR #19
  (run `31967686916`) after restoring `WeeklyGoalCopy.progress` and removing
  `marble/AppIcon.icon/` (`actool` nil-object crash).
- Snapshots, UI flows, and `make audit` were not run here (Linux Cloud Agent;
  no Xcode). Re-record widget/Log/Progress snapshots on a Mac before treating
  `make test` as green.
- No schema change (still V6). This IA subsequently shipped publicly as 2.3 build 56.

## Archived verification (2026-07-30, import review timing wave on main)
- `MarbleTests` (`make unit`): **648 passed (1 skipped), 0 failed** — adds
  `WorkoutScanImporterTimingTests` (workout date stamps all sets, per-set
  `performedAt` override wins, `ImportedWorkout` ledger date = earliest effective
  set date) and extends `WorkoutScanViewModelTests` (addSet template copies the
  per-set override).
- `make audit`: green (both review screens gained the `ImportDateSection`
  pickers/toggle and per-set override affordances).
- `make typecheck-tests`: clean (pre-existing deprecation warnings only).
- No schema change (still V6), so the migration-release gate was not required.

## Verification (2026-07-30, free-form notation wave on main)
- `MarbleTests` (`make unit`): **645 passed (1 skipped), 0 failed** — adds
  `HandwrittenWorkoutParserFreeFormTests` (32 tests: hyphenated units, en-dash rep
  ranges, intensity-% noise, distance B-values, leading-spec lines, "N by M",
  single/double/triple rep words, name-filler stripping, bare-number weight/reps
  threshold, and the verbatim pole-vault user note).
- Live on-device model eval: **25/25 (100%)**, twice consecutively (corpus now
  16 notation + 9 prose after re-tiering cases the deterministic parser learned).
  Arbiter scoring gained colon-duration tokens and a coverage component so
  plausible-but-incomplete drafts can't beat drafts that explain more of the text.

## Verification (2026-07-29 late, parsing-quality wave on main)
- `MarbleTests` (`make unit`): **612 passed (1 skipped), 0 failed** — adds
  `WorkoutDraftArbiterTests` and `WorkoutParseCorpusTests` (24-case corpus: notation
  cases pinned against the deterministic parser; prose cases pinned as
  deterministic-parser failures so the model path's reason-to-exist stays visible).
- Live on-device model eval (opt-in, not CI):
  `TEST_RUNNER_MARBLE_FM_EVAL=1 make only TEST=MarbleTests/FoundationModelsLiveEvalTests`
  on an Apple Silicon Mac with Apple Intelligence enabled. Pass rate **21/24 (88%)**
  against the ≥80% threshold; run-to-run jitter of ±1 case is expected (intermittent
  model refusals despite greedy sampling). Baseline before the overhaul: 50%.
- `make audit`: green (prewarm hooks touched Scan/TextEntry sheets).

## Verification (2026-07-29, free-text import wave on main)
- `MarbleTests` (`make unit`): **594 passed, 0 failed** — the 560 below plus the
  free-text import suites: `ExerciseMatcherTests` (normalization, aliases, typo/word-order
  tolerance, ranking), `WorkoutTextEntryViewModelTests` (parse → match → review → commit,
  overrides, dedup), and `HandwrittenWorkoutParserRestTests` (rest notation incl.
  rest-only continuation lines).
- `make audit` (accessibility audit UI tests): green after the Import screen gained the
  Typed Workout section.
- `make typecheck-tests`: clean.

## Verification (2026-07-28, sprint V6 work on main)
- `MarbleTests` (`make unit`): **560 passed, 0 failed** — 519 on build 49 plus the sprint
  V6 suites: `SprintTimingTests` (tenths canon), `SprintVariantTests` (target math, tenths
  evaluation, primary selection, adoption sweep, legacy mirror, orphan sweeps),
  `SprintProgressionTests` + `SprintTrendsBuilderTests` (progression nudges, Trends
  derivation), `SprintTimePRTests` (fastest-time PR trail + stopwatch engine),
  `SchemaV6MigrationTests` (V5→V6 additive migration, multi-variant coexistence), and the
  `SprintVariantDraft` cases in `ExerciseEditorDraftTests`.
- `MarbleUITests/JournalFlowUITests.testSprintExerciseShowsDistanceAndDurationLogging`
  updated for the tenths flow (decimal `AddSet.Sprint.Time` field replaces the h/m/s
  duration menus for sprint exercises; `SetDetail.Sprint.Time` for detailed reps).

## Archived release verification (2026-07-25, 2.2 build 49)
- `MarbleTests` (`make unit`): **519 passed, 0 failed** — 505 on build 48 plus the V4→V5
  recovery case, three `createdExercises` cases, five monthly-report bodyweight cases, and
  `WeeklyGoalWidgetCopyTests`.
- `MarbleSnapshotTests` (`make snapshot`): **all 27 groups green** against baselines
  re-recorded on this build (see the stale-baseline note below).
- `MarbleUITests`: `OnboardingFlowUITests`, `SettingsFlowUITests`, `SmokeNavigationUITests`,
  and `CalendarFlowUITests` — **8 cases passed** (the suites new in or touched by this build).
- `AccessibilityAuditUITests` (`make audit`): **passed** after the Body/Settings/widget changes.
- Everything builds under the **Swift 6 language mode** except `MarbleUITests` (see `AGENTS.md`).
- Signed **build 49** Release archive + export passed; App Store Connect processing is `VALID`
  (buildId `5fe06de0-fc7a-4829-b4d7-a5f6f15d7f31`, uploaded 2026-07-25 to internal
  `test group A`). It is **not** attached to the in-review version.

## Prior release verification (2026-07-23, 2.2 build 47)
- `MarbleTests`: **505 passed, 0 failed** locally and in GitHub CI for the PR #12 merge —
  the counted inventory above (53 files / 55 classes / 505 methods) matches this run.
- `AccessibilityAuditUITests` (`make audit`): **passed** after the best-practices changes.
- Signed **build 47** Release archive/export passed; App Store Connect processing is
  `VALID` (buildId `83f4e8ca-a4cf-41ac-8080-4f8703851a42`, uploaded 08:03 PDT).
- App Review submission uses the Mac-based release gate below. Hardware-only Apple
  integrations remain recommended checks before manual public release, but they do not block
  submission when their logic, routing, packaging, and simulator fallbacks pass locally.

## Prior release verification (2026-07-22, 2.2 build 46)
- `MarbleTests`: **460 passed, 0 failed** locally and in GitHub CI run `29976114363`.
  2.2 added ten suites:
  `SharedDefaultsTests`, `WeeklyGoalWidgetStateTests`, `OnboardingGateTests`,
  `PreferredWeightUnitTests`, extended `RestActivityControllerTests`,
  `AppIntentEntityTests`, `LogSetIntentTests`, `BodyMetricEntryTests`,
  `RelativeStrengthTests`, `SchemaV5MigrationTests`.
- `MarbleUITests`: **all 44 flow cases executed — 43 passed, 1 failed** (`make ui`,
  2026-07-21, after the 2.2 defect fixes). The failure is
  `AppStoreScreenshotUITests.test07TrainingCalendar` waiting on `Calendar.MonthTitle`;
  **verified pre-existing, not a 2.2 regression**: the same test fails identically on a
  clean `origin/main` worktree on this host (`UICalendarView` render timing). Re-verify the
  same way before blaming a change — `git worktree add <dir> origin/main` then
  `make only TEST=MarbleUITests/AppStoreScreenshotUITests/test07TrainingCalendar`.
- `AccessibilityAuditUITests` (`make audit`): **passed** against the new Settings, Onboarding
  and bodyweight surfaces on the simulator it was first run on.
- ⚠️ **The contrast audit is simulator-dependent — verify against a baseline before believing
  a failure.** On a freshly created simulator the same suite fails
  `testAccessibilityAudit_DefaultText` with *"Contrast **nearly passed** — Contrast is not high
  enough … unless font size is larger"* on the `ExercisePickerView` section headers ("Recent",
  "All Exercises"). This was proven environmental on 2026-07-21: a clean `origin/main`
  worktree fails **identically, same two labels, same simulator**, while the same commit
  passed on a different simulator minutes earlier. Real contrast is pinned by
  `ThemeContrastTests` in the unit suite, which is the authority. Reproduce a baseline the
  same way before blaming a change:
  ```sh
  git worktree add <dir> origin/main && cd <dir> && MARBLE_SIMULATOR_ID=<udid> make audit
  ```
- **Run UI tests on a dedicated simulator.** This Mac is shared with other agent sessions,
  and a second session's app running on the same simulator makes XCUITest treat it as an
  interrupting element — the symptom is a storm of "Activation point invalid" failures
  across unrelated tests plus `Wait for <other.bundle.id> to idle` in the log. Create one
  and pin it:
  ```sh
  xcrun simctl create "iPhone 17 Pro Marble CI" "iPhone 17 Pro" com.apple.CoreSimulator.SimRuntime.iOS-26-5
  MARBLE_SIMULATOR_ID=<udid> make ui
  ```
  Never `xcrun simctl shutdown all` and never `pkill CoreSimulatorService` — both destroy
  the other session's simulators (the latter wiped the whole device registry once).
- Signed **build 46** Release archive/export passed for `Prism.marble` and
  `Prism.marble.MarbleWidgets`; IPA integrity and embedded versions passed. App Store Connect
  processing is `VALID` and `IN_BETA_TESTING`.

### Daily Highlights subtle quote verification (2026-07-22, 2.2 build 46)

- Removed the dedicated divider, quote icon, “Evening Note” label, serif emphasis, and
  pagination pills; the rotating quote is now secondary italic footer copy with a compact
  author and position line.
- The focused Daily Highlights snapshot comparison passed after intentionally refreshing the
  four changed default-size baselines; the Accessibility XXXL images remained byte-identical.
- The quote interaction/window test and focused light/dark accessibility audits passed.
- Full `MarbleTests`: **460 passed, 0 failed**.
- Rotation, manual advancement, the 44-point target, Dynamic Type, VoiceOver, and Reduce
  Motion behavior remain intact.
- Signed archive/export and TestFlight processing passed. IPA SHA-256 is
  `56e063e773647e7ea32cd6d4cfc3b1ff46052abab9c841972f148b3147b982e8`.
- App Store Connect build `1d775573-47fb-4757-bdbc-0cf600d5edfd` is `VALID` and
  `IN_BETA_TESTING` in internal all-build group `test group A`.

### Daily Highlights monochrome redesign verification (2026-07-22, 2.2 build 45)

- The eight Daily Highlights baselines were intentionally refreshed and visually inspected:
  iPhone SE and iPhone 15 Pro, light/dark, default/Accessibility XXXL. The focused snapshot
  test passed after recording.
- The focused time-window/settings/quote interaction test passed, including manual quote
  advancement and confirmation that the removed Share surface stays absent.
- Focused Daily Highlights accessibility audits passed in light and dark appearance.
- Full `MarbleTests`: **460 passed, 0 failed**. The broader snapshot target still has the
  unrelated Add Set baseline drift documented in `work/codex-workflow-papercuts.md`.
- Signed app and widget archive/export passed; IPA SHA-256 is
  `1467d8a93e6a9c14e95faf84c5b35c81ea118f6a9cf3b0aa8fc6105959e21207`.
- App Store Connect build `685b7870-70ac-4b5c-b686-e0bd607c9c26` is `VALID` and
  `IN_BETA_TESTING` in internal all-build group `test group A`.
- **Counting caveat (resolved 2026-07-21):** count *unique* case names, not
  `Test Case ... passed/failed` lines. XCTest re-runs a case after a simulator crash, so the
  raw line count both double-counts and under-reports; an earlier run looked like "39 of 44"
  purely from that. To reconcile a run:
  ```sh
  grep -oE "Test Case '-\[MarbleUITests\.[A-Za-z]+ [a-zA-Z0-9_]+\]' (passed|failed)" <log> \
    | sort -u | wc -l    # expect 44
  ```
  Note the two original `AccessibilityAuditUITests` cases share the
  `testAccessibilityAudit_` prefix — a regex that stops at the underscore collapses them
  into one and skews the historical arithmetic.

### Daily Highlights verification (2026-07-22, 2.2 build 43)

- `DailyHighlightsTests`: 12 passed, 0 failed, including schedule/DST boundaries, genuine
  records, run-distance matching, filter independence, all 45 sourced quotes, and the full
  15-day quote cycle.
- `TrendsSmokeUITests.testDailyHighlightsAppearOnlyInTheCelebrationWindowAndOpenSettings`:
  passed; the card appears at 9:00 PM, advances its quote manually, has no Share control,
  disappears at noon, and opens its schedule editor.
- Focused Daily Highlights accessibility audits: light and dark both passed on iOS 26.5.
- `TrendsSnapshotTests.testTrendsDailyHighlights`: passed across iPhone SE and iPhone 15 Pro,
  light/dark, and default/Accessibility XXXL text; all eight baselines are checked in.
- `DerivationPerformanceTests`: the 5,000-entry Daily Highlights benchmark averaged 0.022
  seconds on the local simulator host.
- Full `MarbleTests`: 455 passed, 0 failed. The changed Daily Highlights snapshot matrix is
  green; the broader snapshot target still has unrelated Add Set baseline drift documented
  in `work/codex-workflow-papercuts.md`.
- Signed Release archive and App Store export passed for `Prism.marble` and
  `Prism.marble.MarbleWidgets`; App Store Connect reports build 43
  (`e77804de-5c5b-4e89-b44c-6d5adca1a19f`) `VALID` and `IN_BETA_TESTING` for the internal
  all-build group `test group A`.

## Standing caveats (carried forward)
- `AccessibilityAuditUITests`: the iOS 26.5 runtime skips its unsupported Dynamic Type audit,
  which is covered instead by dedicated XXXL tests for Workout, Trends, Exercise Picker,
  Exercise Library, and New Exercise.
- Previous-release Release migration gate: it asserts the exercise count is unchanged across
  the overlay. Caveat: it asserts only `before == after` and never that the count is non-zero,
  so it passes vacuously if the base app's launch has not finished seeding — see
  `scripts/test_previous_release_migration.sh`.
- One Trends chart-coordinate UI case has historically needed an immediate isolated retry
  after a full-suite run; it has always passed unchanged on retry.
- Feature-verification pass on the Apple Health / Watch / Garmin import path and the AI
  photo-scan pipeline. The real Vision OCR step is proven by
  `WorkoutTextRecognizerIntegrationTests`; the Foundation Models parser is availability-
  gated and falls back when the model is unavailable. The Mac's iOS 27.2 simulator
  can execute the actual model once ready, as verified in this candidate's corpus runs.
  Real Watch/Garmin sensor data and physical handwriting-capture accuracy remain
  device checks; simulator model latency does not establish iPhone performance.
- `make verify-widget-plist` confirms `MarbleWidgets/Info.plist` exists before unit/test runs.

## Continuous integration
- `.github/workflows/ci.yml` runs `make unit` (the `MarbleTests` suite) on every PR and on
  pushes to `main`/`release/**`.
- Snapshot and UI suites are intentionally **not** in CI — snapshot comparisons are
  sub-pixel sensitive to the rendering host, so run `make snapshot` / `make ui` locally.
- The workflow needs a macOS runner with Xcode 26.x + the iOS 26 simulator runtime
  (`runs-on: macos-26`); switch to a self-hosted runner if that image isn't available.

## Run
Preferred Makefile targets:
- `make quick` (unit + quick snapshots)
- `make test` (unit + snapshots)
- `make unit` (unit only)
- `make snapshot` (snapshots only)
- `make snapshot-quick` (quick snapshots only)
- `make snapshot-record` (records baselines; sets `RECORD_SNAPSHOTS=1`)
- `make ui-smoke` (fast navigation smoke)
- `make ui` (UI flow tests; excludes the separate accessibility audit so long-running
  audit sampling cannot degrade later simulator interactions)
- `make audit` (accessibility audits)
- `make only TEST='MarbleUITests/JournalFlowUITests/testAddEditDuplicateDeleteSet'`

All Make test targets default `DERIVED_DATA_PATH` to the checkout's ignored
`DerivedData/` directory on the internal disk. Override it with another absolute internal
path when needed; do not point Xcode or these wrappers at the retired PortableSSD.

## Local App Store submission gate

Complete `make release-evidence` on a clean final candidate. The required gates
are unit, full snapshots, UI, accessibility and migration. Migration covers public 2.6.1 (84),
2.5 (77) and 2.4 (61); a focused override is not complete production coverage.
Preserve the manifest and exact-source upload receipt, and complete
[the 2.6 physical-device checklist](AppStore/PHYSICAL_DEVICE_CHECKLIST_2.6.md).
The verifier checks that all evidence identifies the same final SHA/version/build.

A ready simulator can exercise the Mac's actual Foundation Models model. The local
iOS 27.2 simulator on macOS 27.2.1 has produced real responses; modelNotReady during
initial setup is not quality acceptance. Mac model results do not establish iPhone
latency, locked-device keychain sharing, spoken Siri recognition, physical Apple
Health integration or device performance. The owner has stopped further iPhone
automation; remaining automated checks run on this Mac Studio's simulators.

## Archived physical-device acceptance pass for 2.4

Record the full pass in [`AppStore/PHYSICAL_DEVICE_CHECKLIST_2.4.md`](AppStore/PHYSICAL_DEVICE_CHECKLIST_2.4.md).

- Current live internal TestFlight build: **2.4 (60)**; `VALID` and
  `IN_BETA_TESTING` in internal test group A.
- External state for build 60 is `READY_FOR_BETA_SUBMISSION`.
- Exact processed build 60 source is `b287d7238494799818db5947524a5cc05b9c8a9c`.
  Run this full pass against that TestFlight build before any later manual public
  release. App Review is `WAITING_FOR_REVIEW`; public production remains 2.3.
- This section exercises Apple-owned surfaces beyond the deterministic local gate. It is
  the product acceptance/soak evidence before manual public release.

### 2.4 and carried-forward device payload

- **Real import soak** — import representative Hevy and Strong exports, including EU
  semicolon/decimal-comma CSV, plus multi-day Notes and multi-page scans. Confirm session
  boundaries, exercise matching, order, RPE/rest/notes, failed sets, and dedup behavior.
- **Accessibility acceptance** — complete core Add / Log / Progress flows with VoiceOver,
  Accessibility 5 text size, and Voice Control. Include paste/type → review → structured
  save plus active-workout accessory → Add Set. Record device-only failures before
  declaring accessibility features in App Store Connect.
- **Daily Highlights** — after logging today, open Trends during the default 8:00 PM–11:59 PM
  window. Confirm the card shows only truthful progress from that day, uses the clean
  monochrome hierarchy, and cycles among three quotes. Confirm the quote stays visually
  secondary with no heading, icon, divider, or pagination pills, and that there is no Share
  button. Confirm Settings →
  Training → Daily Highlights changes the window, then check a custom window that crosses
  midnight.
- **Log Again best cue** — confirm weighted exercises show the heaviest prior weight, runs
  show the fastest time at the same distance, and bodyweight exercises show the most reps.
- **Weekly Goal widget** — add it in all five families: Home Screen small and medium, and
  Lock Screen circular, rectangular, and inline. Check each shows real progress, not the
  neutral "Open Marble" placeholder. **Lock the phone and confirm the Lock Screen families
  still render** — the snapshot is stored `AfterFirstUnlockThisDeviceOnly`, so this is the
  one check that proves the accessibility level is right. Tap through and confirm the
  `marble://trends` deep link lands on Trends.
  - **Siri refresh check.** With the app closed, log a
    set via Siri ("Log a set in Marble" / "Log my last set again in Marble") and confirm the
    Weekly Goal widget updates its count **without ever opening the app**.
- **Rest timer Live Activity** — log a set with rest > 0, then use the **`+30s`** and
  **`End`** buttons on both the Lock Screen and the Dynamic Island expanded view. Confirm
  `+30s` actually extends the countdown and `End` dismisses the activity. Then verify the
  single-timer invariant on a physical device:
  1. Let a rest reach `0:00`, then activate Marble; its card must disappear rather than remain
     stacked. iOS does not guarantee app execution at the exact background expiry moment.
  2. Log several sets back to back; only the newest rest may be visible.
  3. Force-quit and relaunch during a rest; at most one timer survives and `+30s` / `End`
     still operate on that exact card.
  4. Background Marble past expiry, reopen it, and confirm no expired cards remain.
- **Control Center** — add the "Log a Set" control in Control Center, and confirm it opens
  Marble to quick log. Also try it from the Lock Screen and the Action button.
- **Onboarding** — install fresh (delete the app first) and walk all three pages: what
  Marble is, weekly goal, default weight unit. Confirm the chosen unit is what Add Set
  defaults to. Then confirm an **upgrading** user never sees onboarding.
- **Settings** — open Workout → Settings and exercise every row: units, weekly goal,
  notifications, Health auto-import and session-export toggles, Data & Backups, privacy
  explainer, version footer. Confirm the Import screen's toggles and the Settings toggles
  stay in sync (same `@AppStorage` keys).
- **Siri & Spotlight** — say "Log a set in Marble", and try the parameterized form with an
  exercise name. Search an exercise name in Spotlight and confirm it appears and opens.
  Try start-workout and finish-workout phrases. Confirm a dumbbell-pair exercise logged via
  intent records the same weight the in-app form would.
- **Bodyweight + DOTS** — enable Health bodyweight import and confirm entries arrive
  deduplicated; add a manual weigh-in; check the Trends bodyweight chart and the DOTS line
  on the e1RM section. Confirm the men/women coefficient picker in the Log Weight sheet
  changes the score.
  Confirm bodyweight entries can be edited/deleted and the DOTS coefficient picker is also
  reachable from Settings → Body.
- **Restore from backup** — restore a JSON backup and confirm the data lands. Then check
  the Weekly Goal widget without reopening the app: the restore refreshes it (plus the
  weekly-goal reminder, Spotlight, and the parameterised Siri phrases) right after a
  successful restore — the old "widget does not refresh after a restore" gap is closed.

### Apple best-practices device-only checks
- **Rest-complete notification** — log a set with rest > 0, background Marble, and let the
  countdown reach `0:00`. A local **"Rest complete"** notification must arrive with the app
  backgrounded. Then log another rest and end it
  early with the Live Activity's `End` button: the pending notification must be cancelled —
  no alert should arrive at the original end time.
- **Live Activity stale state** — start a rest, force-kill Marble, and leave the phone
  alone. At rest end + 60 seconds the card must flip to the quiet **"Rest over"** state
  instead of a frozen-but-live-looking timer (the controller stamps
  `staleDate = restEndsAt + 60s`; the widget renders `context.isStale`).
- **Always-On Display** — with an AOD-capable phone, let the screen dim during a rest and
  confirm the Live Activity dims with it (reduced-luminance treatment) rather than staying
  full brightness.
- **Widget quick-log button** — on the **medium** Home Screen family, tap the "Log set"
  capsule (not the card body). It must deep-link straight to the quick-log sheet via
  `marble://quicklog`; tapping anywhere else on the card still lands on Trends.
- **Tinted / clear Home Screen rendering** — switch the Home Screen to tinted and clear
  icon modes and check the widget: the progress arc and the quick-log capsule pick up the
  accent (`widgetAccentable` grouping) while the track and copy keep their hierarchy —
  nothing should flatten to one tone.
- **TipKit tips** — on a fresh install, confirm each tip appears exactly once near its
  surface: the scan tip on the Import scan button, the coaching tip on the Focus lift card,
  and the PR-feed tip on the PR feed header. Use each surface, then revisit: no tip may
  ever reappear.
- **Audio Graphs** — with VoiceOver on, focus a Trends chart, open the rotor, choose
  **"Chart Details"**, and play the audio graph. Every Trends chart (consistency, volume,
  e1RM, bodyweight, …) must offer one, with sensible spoken axis ranges and values.
- **Spotlight removal** — delete an unused exercise, then search its name in Spotlight
  immediately: it must be gone without relaunching the app (per-item de-index on delete).

### Carried-forward regression pass (2.1 payload)
- Start and finish a workout session, log planned and repeated sets, review recent workouts,
  check weekly-goal/priority-lift/monthly-report Trends, and export + restore a JSON backup.
  Confirm the backup disclosure that media is excluded. The backup payload now covers every
  schema entity — weigh-ins, the import ledger, progress-media *metadata* (never the photo
  or video binaries themselves), and custom reminders — and a restored reminder should fire
  again without reopening the Notifications screen.
- Sprint pass: create a 150 m sprint exercise with 4 repetitions, test a 19-second target
  and a 19–21-second range, log all four reps with RPE and recovery, confirm goal feedback
  at both range boundaries, and verify the final rep closes the sequence without a fifth
  accidental repetition. Confirm Journal previews show target + check/x-mark + hit/miss text,
  then open Set Details and verify Recorded, Target, the boundary explanation, and saved-goal
  provenance. Reopen the exercise and confirm its prescription persisted; changing it must
  not change the result on an already logged rep.
- Exercise-library pass: verify duplicate-free recent/favorite/all ordering, create from a
  partial search, filter by category, edit appearance through Advanced, confirm dirty-draft
  protection, verify history/planned-workout impact prompts, and confirm used exercises
  cannot be deleted.

Simulator prerequisite:
- The Make targets use `scripts/sim_destination.sh` to find an iPhone simulator.
- If it reports no available iPhone simulator, install the required iOS platform in Xcode
  before debugging test failures. CLI equivalent on Xcode 26:
  `xcodebuild -downloadPlatform iOS`.

Snapshot selection overrides:
- `SNAPSHOT_SUITE=quick|full` (default `full`)
- `SNAPSHOT_GROUPS_OVERRIDE` (comma-separated list of snapshot test identifiers)

## Snapshot baselines re-recorded on build 49 (2026-07-25)

**Every baseline was stale before this build.** `testTrendsPopulated` failed on clean
`main` (verified by stashing the build-49 work and re-running it): the references predate the
Trends 2.0 Focus card, so they showed the detailed-analytics strip where the current screen
shows Focus. Snapshots are **not** in CI — only `make unit` is — so nothing caught the drift.
Baselines were re-recorded with `make snapshot-record` and spot-checked by eye.

If you add a snapshot suite, consider whether it can join CI; a baseline nobody runs is not
coverage.

## Snapshot baselines
- Stored by SnapshotTesting in `Tests/Snapshots/__Snapshots__`.
- Diff output appears alongside snapshots (e.g. `__diffs__` folders) when failures occur.
- Update intentionally with `make snapshot-record` and commit the new images.
- Snapshot suite runs in small groups to avoid simulator flakiness; results land in `TestResults/MarbleSnapshots_*.xcresult`.
- Snapshot runs log each variant as a separate test activity for faster diagnosis.

### Composer date pill depends on the CI runner (2026-10-29)

The review timing section uses a system compact `DatePicker`. At accessibility text sizes
it draws the date as either "Jan 15, 2025" or "1/15/25", and which one has changed with the
`macos-26` runner environment rather than with Marble code. The 2026-10-04 Composer
re-record captured "1/15/25"; runs on 2026-10-29 (pinned Xcode 26.6, iOS 26.5) draw
"Jan 15, 2025", as the 2026-09-19 baselines did. That broke the eight `_a11y` variants of
`testWorkoutComposerReview` and `testWorkoutComposerCorrectedWeightAfterRecovery` on `main`.
They were replaced with the CI failure images from run 40977926958 after checking that each
differs from its old reference only inside the date-pill rows.

If only those variants fail and the difference image shows only the date pill, treat it as
runner drift: take the new images from the CI run's xcresult (or record on the pinned
toolchain) and verify in CI. Do not change the picker or loosen precision to hide it.

## Add a new snapshot state
1. Add a new scenario in a `*SnapshotTests.swift` file under `Tests/Snapshots`.
2. If the scenario needs seeded data, add it in `Tests/Snapshots/SnapshotFixtures.swift`.
3. Use the `assertSnapshot(_:named:)` helper to run across the device/appearance/type matrix.

## Add a new UI test
1. Create a test file under `Tests/UI` and subclass `MarbleUITestCase`.
2. Use `launchApp(...)`, `navigateToTab(...)`, and `takeScreenshot(...)` helpers.
3. Every tappable element must have an accessibility identifier (see `AGENTS.md`).

## Failure artifacts
- UI test failures attach a screenshot and UI hierarchy (`app.debugDescription`).
- Snapshot failures are grouped per device/appearance/type variant in test logs.

## Determinism hooks
UI tests rely on these environment variables:
- `MARBLE_UI_TESTING=1`
- `MARBLE_DISABLE_ANIMATIONS=1`
- `MARBLE_RESET_DB=1`
- `MARBLE_NOW_ISO8601=<fixed date>`
- `MARBLE_FIXTURE_MODE=populated|empty`
- `MARBLE_FORCE_COLOR_SCHEME=light|dark`
- `MARBLE_FORCE_DYNAMIC_TYPE=<UIContentSizeCategory rawValue>`
- `MARBLE_ENABLE_REST_PILL=1` — opt back in to the tab-bar rest pill (hidden by
  default under UI testing so it can't overlay unrelated flows). The pill's
  countdown runs on the wall clock, so pass a *real* `MARBLE_NOW_ISO8601` when
  using it (see `RestTimerPillUITests`).
- `MARBLE_FORCE_ONBOARDING=1` — forces the onboarding flow regardless of the
  `didCompleteOnboarding` gate (`TestHooks.forceOnboarding` → `OnboardingGate`).
  `AppStoreScreenshotUITests.test09PrivateOnboarding` verifies the first privacy page and
  device-neutral copy on both screenshot simulators.

## Known test gaps
Recorded honestly so nobody assumes coverage that isn't there. Tracked in `ROADMAP.md`
under **Known gaps / next up**.

**Closed in build 49** (all four gaps below were open through build 48):
- ~~No automated end-to-end onboarding completion flow.~~ `Tests/UI/OnboardingFlowUITests.swift`
  walks all three pages, finishes, asserts the app is revealed, and asserts the unit chosen
  during onboarding reaches Settings. It is the first test to drive the
  `MARBLE_FORCE_ONBOARDING` hook (which had zero references in `Tests/` outside the
  screenshot capture).
- ~~Settings has no automated interaction coverage.~~ `Tests/UI/SettingsFlowUITests.swift`
  reveals every row on the screen (scrolling first — `List` rows below the fold are absent
  from the accessibility tree) and drives log-weigh-in → history → swipe-delete.
- ~~No widget snapshot suite.~~ `Tests/Snapshots/WeeklyGoalWidgetSnapshotTests.swift`
  snapshots all five families in light and dark at real widget point sizes, each with a live
  snapshot and in the neutral "no trustworthy data" state. The layouts moved to
  `marble/Shared/WeeklyGoalWidgetViews.swift` (app + widget membership) to make this possible;
  `WeeklyGoalWidgetCopyTests` pins the copy layer, including the unknown-`stateRaw` fallback.
- ~~No V4→V5 case in `PersistenceRecoveryTests`.~~
  `testMigratesV4StoreToV5WithoutRecoveryOrDataLoss` seeds a real V4 store, reopens it through
  `makeRecoveringContainer`, and asserts the rows survive, the new table exists, and **no
  `.corrupt` backup was written** — a V4 store falling into the recovery path would reset a
  shipping user's journal.

Still open:
- No automated coverage of the Live Activity's system presentation (device-only).
- Strava's OAuth round trip is unverified end to end; it ships unconfigured.

## Apple platform validation (2026-11-11 candidate)

Use stable Xcode 27.0 (27A266a) with the iOS/watchOS 27.0 runtimes. Deployment
remains iOS 26.0. Snapshot baselines were intentionally moved to this renderer;
recording alone is not a passing snapshot verification. Run the complete `make test`,
`make ui`, `make audit` and migration gates on the final committed candidate.

The owner has stopped physical automation; the configuration below documents prior
checks and simulator-capable probes, not authorization to restart phone tests.
Physical automation, if separately authorized later, must target **Prism.marble.validation**, never the installed
production journal. Pass `MARBLE_BUNDLE_SUFFIX=.validation` and the matching manual
development profiles for app, widgets, Share, Watch and UI runner. Both XCUIApplication
and AppIntentsTesting use the same explicit validation bundle ID. Never fall back to
the production identifier when target metadata is missing. The prepare intent requires
the validation suffix and uses its own persistent store, because the system may relaunch
the app between invocations. Release builds contain neither fixture nor repair intents.

Opt-in platform checks (prepend `TEST_RUNNER_` when invoking xcodebuild):

- `MARBLE_SYSTEM_INTENTS=1`: `AppIntentSystemPathUITests` validates typed set/session
  results, sprint tenths, repeat identity, finish and subsequent entity queries. Returned
  entity identifiers may omit bundle qualification; compare their instance IDs.
- `MARBLE_NATIVE_HEALTH_ACCEPTANCE=1`: `NativeWorkoutDeviceUITests` requests Health
  consent through Settings and checks start/pause/resume, background/return and save.
  It also runs in the isolated simulator. The iOS 27 consent sheet requires selecting
  the workout-writing switch before Allow becomes enabled. Cleanup targets only its
  recorded validation session and exact source/sync ID; never delete by a broad date range.
- `SharedWorkoutInboxDeviceTests`: native keychain capacity, concurrency, reopening
  and exact-row deletion. Requires an empty validation inbox and removes only its own IDs.
  Simulator success does not prove physical access-group enforcement.
- `MARBLE_FM_EVAL=1`: `FoundationModelsLiveEvalTests` runs the actual installed model and
  attaches per-case pass/failure and latency JSON. An unavailable-model skip is not a pass.
- `MARBLE_SIMULATOR_VALIDATION=1`: points only simulator UI tests at
  `Prism.marble.validation`; build with `MARBLE_BUNDLE_SUFFIX=.validation` as well.
  This enables isolated simulator probes of the system-intent test service. The
  physical UI-test target stays hardcoded to Validation, with no production fallback.
- `MARBLE_SPEECH_ACCEPTANCE=1`: `SpeechTranscriberDeviceTests` transcribes a synthetic
  bundled workout using installed local speech assets. This file-only check can run on
  Simulator; unsupported local speech models are an explicit skip. Physical runs still
  require the isolated Validation bundle. This does not establish microphone
  capture acceptance; separately verify the Record/Stop/Use Text and permission-denial UI.
- `MARBLE_MICROPHONE_ACCEPTANCE=1`: `WorkoutDictationDeviceUITests` checks live
  Record/Stop/Use Text in the isolated app. At `MARBLE_MICROPHONE_READY`, play the
  bundled `Tests/Unit/Fixtures/WorkoutDictation.aiff` near the phone within twelve
  seconds. The check expects Bench Press in the editable result, clears its own draft
  and never saves a workout. Run in a quiet room; no transcript is explicitly logged
  or attached. Failure diagnostics can include the visible UI.
- `MARBLE_DEVICE_KEEP_AWAKE=1`: keeps only the foreground Validation app awake during
  long checks. Terminating it releases the assertion; production builds ignore the flag.

Also verify native Health background/recovery, physical Lock Screen/Live Activity controls,
the Share extension-to-app review handoff, and paired Watch reconnect/retry/rest alerts.
Watch simulator compilation is not wrist sensor acceptance. Custom Siri AI skill compilation,
Siri Evaluations and conversational/card acceptance require the separate 27.3 preview
setup in `SiriAIPreview/README.md`; regular App Intents tests cannot establish those results.

### Extracted authentication metadata

After building, run `ruby scripts/verify_intent_authentication.rb /absolute/path/to/marble.app`.
The verifier reads Apple's extracted metadata, rather than inferring protection from
a Swift property declaration. CI checks the simulator bundle and TestFlight checks
the archive before export. A missing action or implicit/always-allowed policy fails.
Entity presentation policies belong to the 27.3 preview and do not replace intent-level
authentication in the stable build. Actual locked-device behavior is a separate check.
