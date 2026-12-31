# Marble

[marble.fit on the App Store](https://apps.apple.com/us/app/marble-fit/id6757725234) · [Official website](https://marble-fit.app/) · [Workout guides](https://marble-fit.app/guides/) · [Release notes](https://marble-fit.app/releases/)

Marble is a free, offline workout journal for iPhone and iPad by Lorenzo Quaid Sison. Paste a workout from Apple Notes, scan a handwritten page or import a Hevy or Strong CSV. Review the sets before saving and track personal records without a Marble account.

**Public release** — On December 19, 2026, the US App Store listed version 2.7.1 for iOS and iPadOS 26 or later. The paired Apple Watch companion controls an iPhone workout. The [App Store listing](https://apps.apple.com/us/app/marble-fit/id6757725234) shows the version available today.

## Marble 2.10 development notes

The following build notes describe work on the main branch. Features in development may differ from the App Store download.

### Training follow-ups · build 118

In **Progress → Details → Ask Marble**, try “Squat 1RM this month” and choose **Follow up → Type a follow-up**. Ask “And for five last month?” to check the same lift for five reps in the previous calendar month. Or ask “Top three leg exercises by volume last month” and switch to **By days**. The category and date stay selected. Start a new question to change lifts.

With Siri, try “How many workouts did I finish last month in Marble?” Two completed sessions on the same day count twice. Check **Training totals** for distinct training days and sets, including standalone entries.

Choose **Review analysis** on a supported record or ranking result, or **Analyze with ChatGPT** in Marble. Pick a focus and review the data first. For a smaller copy choose **Weekly totals** and **Hide exercise names**. The exercise key in Review stays in Marble. See [analysis options](INTEGRATIONS.md#analyze-with-chatgpt).

### Ask Marble · build 117

Open **Progress → Details → Ask Marble** (waveform). Type a question or choose from the menu. Try “What’s my one rep best on squat?” or “What was my most repeated exercise last month?” A single has exactly one logged rep. The ranking counts sets in the previous calendar month and reports ties. You can also rank by training days, reps or weighted volume. Tap **View logged set** to check a record.

With Siri, add “in Marble” to those examples or say “Ask Marble about my training” and answer the prompt. See [Siri and Shortcuts](SiriAIPreview/README.md#ask-marble) for supported questions, named shortcuts and device testing.

For longer analysis, choose **Analyze with ChatGPT** from Ask Marble or **Settings → Data & Backups**. Review selected sets, then copy and paste in a chat or attach a CSV. [Setup, privacy and repeat use](INTEGRATIONS.md#analyze-with-chatgpt) cover Shortcuts and Apple Health. Marble connects to no new server.

Build 116 removed Emily Dickinson from the Progress overview rotation. Daily Highlights keeps its own selection.

### Training quotes · build 115

Progress and Daily Highlights share 50 new [training quotes](ATHLETE_QUOTES.md#training-quotes--build-115). Tap a quote to advance or swipe to move in either direction. The app measures each line at your text size and skips anything that would be cut off.

### Training, logging and history · build 110

**Live workout.** Tap a logged set to edit it. **Repeat** logs another one like it, with **Undo** beside the confirmation. The rest countdown stays pinned under the list. A weekly plan exercise can carry a target such as 3 × 8 at 185 lb, and its row counts the sets you have done. Finishing opens a summary with duration, sets, volume, records and a comparison with the last similar workout. Save it as a plan or share it from there.

**Set logger.** The last result for an exercise sits under its name. Type reps or pick a recent count. The weight unit lives inside the weight field. One button saves the set and keeps the logger open; **Done** closes it.

**Add.** One card offers the next step: resume, start today's plan, or start a workout. The note field is directly below. Samples appear until your first workout is saved. Reusable workouts are called **Plans** everywhere, and the weekly plan is one of them. Review opens with the exercises, then title, date and notes.

**Log.** Sets are grouped by workout and exercise. Open an exercise for its individual sets, or tap the workout for its details. The magnifier finds past workouts.

**Records and Progress.** The first time you log an exercise is a starting point, so a trophy now means you beat an earlier result. Tap an exercise in Progress for its history. Details has links to its sections and shows the weekly goal on one line.

**First run.** One welcome screen. Marble asks for lb or kg at your first weighted set, and for a weekly goal after your first finished workout.

Weekly plan targets add `PlannedSetTarget` in schema V11 and use backup format 5. Older backups still restore.

### Logging sets · build 108

Build 110 replaced the rep slider and the separate **Save** and **Log set** buttons described in earlier notes. A double tap still saves one set, and **Undo** removes the most recent set shown and its rest timer.

### Typography · build 104

Marble uses SF Pro through the iOS system font. At the standard text setting, workout notes and row titles use 15 pt, supporting text uses 13 pt and captions stay at 12 pt. Larger headings use 17, 20 or 28 pt. Names, numbers and sections share the styles in [DesignTokens.swift](marble/Theme/DesignTokens.swift). Keep native text scaling, tabular digits for changing values and full-size action targets. Use the platform system face for Apple Watch, symbols and scripts that need a fallback.

### Progress overview · build 103

**Progress** shows up to five exercises and a rotating quote. Exercises appear in order of lifetime set count. VoiceOver reads the rank with each name. The Personal best column pairs each record with its date and original unit. With larger text the numbers move below the name. Tap or swipe the quote to change it.

Use **Details** for charts and comparisons. In Training, the first-set comparison follows the most recent movement in the selected range or the exercise you selected. Its previous training day can precede the range. Return with **Overview** to see your lifetime ranking.

### Workout notes and live sets · build 100

Start in **Add**. Type a note, dictate, choose a file, or tap a sample. **Undo clear** restores the most recently cleared note until you enter another one. A restored sample stays in practice mode. After review, **Train from this note** starts an empty session. **Add to Log** records a workout you already finished.

During training, compare the target with the log button. Changing eight reps to seven changes the button to **Log 135 lb × 7** for a 135 lb set. The plan advances on a skip, but only saved sets increase the logged count. At the end you can undo the last action, add another set or finish. The [testing guide](TESTING.md) covers these flows.

Plans resume after relaunch or backup restore. Enter a new measurement or use the stopwatch for timed movements. The last completed session with sets can seed a new live workout. **Log a completed copy** still opens a review for retrospective entry. Unit and weekly goal preferences live in Settings and Progress.

New missing effort is stored as zero, outside the valid 1–10 RPE scale, and excluded from averages and effort-dependent coaching. Previously stored ratings, including deliberate eights and indistinguishable historical defaults, are preserved. Rest values describe timer targets. V7 introduced the live plan. V8 adds pending note targets. Backups containing these targets use format 2 so older apps cannot silently drop them. Other exports retain format 1.

A local-only workout + supplements journal for iOS, built with SwiftUI and SwiftData — and
a calm UI layer for pulling in workouts from Apple Health, Garmin, and Strava.

## Progress Details redesign — 2.7.1 (88)

Progress → Details was redesigned on 2026-11-24 for build **2.7.1 (88)**. It opens on a
**Pulse** card: the range's sets, the change against the previous window of the same length,
a daily rhythm chart, and tiles for best week, volume, effort and supplements. A
**consistency heatmap** replaces the line chart; its layout follows the range (a strip for
7D, a calendar for 30D, a contribution grid for 90D, twelve mini-months for 1Y/All). It marks
PRs, rings today, opens a day on tap, and lists streaks and the most active weekday. Weekly
volume is shown in real units with an average line and a best-week marker. Lifts,
goal ring, records, 1RM, muscle groups, rep ranges, effort, bodyweight, supplements, sprints
and range bests are now consistent cards. The building blocks live in
`marble/Features/Trends/TrendsDesignSystem.swift`. Period comparison and heatmap maths are
in `TrendsInsights.swift`, with unit tests. The Add/Log UI and the Progress overview keep
the monochrome treatment.

## Progress Details color system — 2.7.1 (90)

On 2026-11-25 the Details colors were redesigned. The old palette used about ten hues, each
darkened until it passed 4.5:1 as if it were text, so light mode came out muddy (olive,
rust, forest green, plum) and every card had a different color. The new palette
(`TrendsPalette`) has six hues tuned in OKLCH, each with one meaning everywhere: training
blue, strength violet, effort pink, record amber, endurance teal and body green, plus a
neutral grey for "not yet". Hues only color marks and glyphs, so they are held to the
correct 3:1 non-text contrast and can stay clear and vivid. Bars are solid. Heatmap day
numbers pick black or white ink per cell. Stat glyphs inside a card share that card's hue.
A muscle below range is grey, not a warning orange. The Summary chapter badge is neutral.

## Progress Details refinement — 2.7.1 (89)

On 2026-11-25 Details was checked against Apple's current chart, typography,
accessibility and writing guidance, and the gaps were fixed:
- **Honest numbers.** e1RM is shown in whole pounds or half kilos (not "215.83 lb").
  Monthly volume reads "1M lb", matching the Pulse tile, instead of "1000.6k lb". Gains of
  200% or more read as a multiple ("3.4×"), capped at "10×+", where they used to show "999+%".
- **Right chart form.** Supplements are daily or weekly totals, so they are bars with a
  headline ("8 logs on 6 days"). Effort shows a point on every rated day and a labeled average.
- **No empty charts.** A lift with one session shows the value and what unlocks the trend
  (`TrendsSingleSessionNote`) instead of a lone dot.
- **Large text.** The monthly report card stacks into rows at accessibility sizes, and the
  heatmap legend swatches scale with text. Labels are title case across the page.
- **Data fixes.** 1Y now spans 365 or 366 days (it was 367), and a muscle trained less
  than 0.05 sets a week reads "<0.1/wk" instead of "0.0/wk".

## Apple platform release — 2.7 (87)

The Siri/Shortcuts, workout-long Live Activity, optional native Health tracking,
on-device dictation, Share inbox, Watch controller and colored Progress Details
improvements are merged into main through [PR 57](https://github.com/enzo-prism/marble/pull/57).
Build **2.7 (87)** is `VALID` and `IN_BETA_TESTING` on internal TestFlight. All five
release gates passed locally on the Mac Studio; the signed upload uses that exact source.

App Store Connect readback on 2026-11-24 shows **2.7 (86)** live (`READY_FOR_SALE`). That
build predates these features, and its release closed the 2.7 TestFlight train. They
reach the App Store through **2.7.1 (88)**, which also carries the Progress Details
redesign. Any App Store submission still needs the release verifier's exact-build
manual signoff. See
[release identities and remaining steps](RELEASE_HANDOFF.md) and
[implementation and acceptance boundaries](APPLE_PLATFORM_IMPLEMENTATION.md).
Custom Siri AI skills remain a separate iOS 27.3 developer preview, excluded from
this public archive.

## What it is

September 5 Add Workout improvements and their fidelity contract are documented in
[WORKOUT_TEXT_ENTRY.md](WORKOUT_TEXT_ENTRY.md). The current distribution and acceptance state is recorded above; this feature
documentation alone does not establish an App Store release.

The tab bar is three destinations: **Add**, **Log**, and **Progress**. Calendar and
Supplements are modes inside Log (not separate tabs). Deep links `marble://calendar` and
`marble://supplements` still open those modes.

- **Add** — Marble's default AI-first composer. Paste or type a workout in plain language,
  common gym notation, or a Hevy/Strong CSV; Apple Intelligence structures prose on device
  when available, while the deterministic parser handles notation and provides the fallback.
  Nothing is logged until the user reviews and confirms the structured sets. Raw text,
  reviewed corrections, dates, exercise matches, and batch selections persist as a private
  draft across relaunches, with explicit Resume and Discard actions. Plan, Settings, and manual quick log remain toolbar
  actions. Existing active sessions open from the tab-bar accessory as a secondary sheet
  (rest timer wins over the session pill).
- **Log** — fast logging of sets (weight, reps, distance, duration, RPE, rest) with
  per-exercise metric profiles, plus Calendar and Supplements as Log modes.
  **Personal-best (PR) badges** celebrate record sets right in the history, and the logging
  screen shows your current PR (heaviest + most reps) and usual range so you can shoot to
  beat it — with a live record preview the moment your entry passes your best.
- **Progress** — **Top Exercises** lists the five most frequently logged exercises
  across your whole history, each with its lifetime PR weight + set date (exercises without
  both are excluded before the limit). It never follows the Details range picker; bests from
  an earlier year show the year. Then a subtle rotating training-quote footer
  (short quotes that fit one line, tap or swipe to move through them),
  with one Details action by default and generous whitespace; weekly goal, highlights,
  training analytics, reports, body metrics, habits, supplements, milestones, and
  records remain organized one tap away.
- **Workout history** — Log groups sets by workout and exercise. Use its magnifier to search
  completed sessions by workout or exercise and filter by date. Open a session to review its sets or repeat it as a fresh, editable draft;
  repetition never logs anything without confirmation.
- **Exercise library** — name a new movement to see three suggested emoji, then tap to choose its icon. A searchable, category-filterable home for creating, favoriting,
  and safely editing reusable exercises. Explicit tracking types keep standard setup short,
  while Custom exposes every metric requirement. See
  [`EXERCISE_LIBRARY.md`](EXERCISE_LIBRARY.md).
- **Calendar** — month view with workout-day markers, day detail, and progress photos/videos
  (Log → Calendar).
- **Sprint workouts** — create multiple reusable sprint plans per exercise ("60 m speed",
  "150 m tempo") with a repetition count and an exact or ranged target time in **tenths of
  a second**; log every sprint with a built-in stopwatch or typed decimal time, RPE, rest,
  rep progress, and immediate goal feedback, then get a sequence rollup after the final
  rep. Log previews show an accessible green hit, red miss, or neutral unscored state
  plus a "Fastest" PR trail per distance; Progress charts best-time progression and weekly
  goal hit rate, and plans that keep getting beaten earn a progression nudge.
  See [`SPRINT_WORKOUTS.md`](SPRINT_WORKOUTS.md).
- **Daily Highlights** — from 8:00 PM through 11:59 PM by default, Progress celebrates
  that day's genuine PRs in a clean monochrome card with a quiet rotating footer drawn
  from 131 bundled quotes, including 25 short athlete quotes (tap or swipe to move through them).
  Only complete quotes fitting a single line at the current width and text size are eligible.
  The window is
  customizable and the feature remains entirely on-device.
  See [`DAILY_HIGHLIGHTS.md`](DAILY_HIGHLIGHTS.md).
- **Body** — log bodyweight (and body fat) in whichever unit you think in, stored as
  canonical kilograms. Weigh-ins are **editable and deletable** from Progress, Settings, and
  the Calendar day summary, so a typo can't quietly skew your bodyweight trend or your DOTS
  relative-strength score. The monthly report reads the month's first and last weigh-in.
- **Data safety** — export and restore exercises, sets, supplements, sessions, and plans as
  JSON. Progress photos and videos remain on-device and are intentionally excluded.
  If the store cannot open, Marble preserves its original files and presents Retry and
  explicit recovery-copy export instead of silently opening an empty journal.
- **Import** — open **Add → More → Import Workouts**, or the import button in **Log**. Review Apple Health & Fitness workouts, Garmin Connect or Strava activities shared with Health, or an exported Garmin/Strava TCX file. Select individual workouts or all new ones. You can also scan
  every page of a handwritten notebook, or **Paste or Type** a workout / week of Notes / a
  Hevy or Strong CSV. Scan and typed paths read on-device (Apple Intelligence when
  available, deterministic parser otherwise), split dated sessions, match the exercise
  library, and wait for review before anything is logged. See
  [`INTEGRATIONS.md`](INTEGRATIONS.md).
- **Rest timer** — after interactive set logging, a tab-bar pill counts the rest down inside
  the app (iOS 26 bottom accessory, with an End button), while a WidgetKit Live Activity
  mirrors it on the Lock Screen / Dynamic Island.

Marble stores the journal locally and runs workout parsing and in-app dictation on device. Marble has no account or application server. Siri, Apple Health, optional Strava integration, and user-initiated sharing follow the privacy settings of Apple and the apps the person chooses.

## Distribution history (October 30, 2026)

- **Public App Store:** 2.6 (83), build `81bbf2fe-1fdc-4f32-bae4-e2ded7b684dd`,
  `READY_FOR_DISTRIBUTION`. Shipped source is `8d46a09` (PR #45, tag `v2.6-83`).
- **In App Review:** 2.6.1 (84), version `7cb21391-b238-4beb-9be0-bd6ba557c9b9`, submitted
  2026-10-30 as `b0ce529c-d8ad-4bc2-a369-aa3408be6a04` (`WAITING_FOR_REVIEW`). Release type is
  after approval, so it goes public as soon as Apple approves it.
- **Internal TestFlight:** 2.7 (85), build `4de0ef0f-7dc9-405e-8a6c-706b6658e309`, `VALID` /
  `IN_BETA_TESTING` from `main` `5edb94b` (2026-10-30). Not submitted for App Store review.
- Physical-device signoff and final five-gate evidence for build 83 are not recorded
  in git. See RELEASE_HANDOFF.md for the `Release checks` history and fixes.

See [RELEASE_HANDOFF.md](RELEASE_HANDOFF.md) for exact release evidence and
[TESTING.md](TESTING.md) for test scope.

## Archived state (2026-09-19)

**2.5 build 78 is available on internal TestFlight**, adding 25 sourced athlete quotes
(131 total) and enforcing complete single-line quotes in Progress and Daily
Highlights. Quotes that do not fit the current width, Dynamic Type size, and
Bold Text setting are skipped. See [`ATHLETE_QUOTES.md`](ATHLETE_QUOTES.md).

Build 78 is verified `VALID` / `IN_BETA_TESTING` in internal **test group A**.
App Store 2.5 is separately `PENDING_DEVELOPER_RELEASE`; this internal beta does
not publish that App Store version. Current upload evidence and validation are
tracked in [`RELEASE_HANDOFF.md`](RELEASE_HANDOFF.md).

- **Build 63 Add responsiveness + Progress performance** (exact uploaded `main`
  source `cbeb6d2f7131c14ab1327ff07e703f812a6fc754`; App Store Connect build
  `15fc9492-9fa6-487c-aa8c-271f5aefc867`): defers hidden Progress analytics until
  Details, debounces/cancels live workout previews off the main actor, stabilizes
  preview row identity, keeps relative-date prose as notes, and prevents unreadable
  multi-workout blocks from disappearing. Exact-main CI passed 824 tests with one
  intentional skip; TestFlight is `VALID` / `IN_BETA_TESTING` with clean strict
  validation. App Review remains on build 61. No schema change (still V6).

- **Build 61 UI and accessibility candidate** (exact uploaded `main` source
  `9e8346f6cad4683991a78fbaf223baaf01e9f068`; App Store Connect build
  `bbea8736-b964-4175-8c9c-b140ebcea4c1`):
  polishes the default Add composer hierarchy, Calendar, Add Set actions, progress-media
  editing, and grayscale Progress charts across light, dark, Increased Contrast, Reduced
  Transparency, maximum Larger Text, and iPad layouts. It also fixes an adaptive-color
  actor-isolation crash, namespaced iPad Calendar grid identities so the first week cannot
  disappear in landscape, bounds the compact Calendar on landscape iPhones, and makes
  snapshot recording overwrite stale baselines reliably.
  Build 61 does not change the SwiftData schema (still V6). It is `VALID`, internal
  `IN_BETA_TESTING`, external `READY_FOR_BETA_SUBMISSION`, and strict TestFlight validation
  is clean. It is attached to App Store 2.4 and `WAITING_FOR_REVIEW` under manual release.

- **Build 60 fixed replacement candidate** (exact uploaded `main` source
  `b287d7238494799818db5947524a5cc05b9c8a9c`; App Store Connect build
  `ef651ca3-451f-468b-903a-1239bcf6dc39`): restores an always-reachable
  **Start or open workout** action from the default Add tab, including when no
  session is active, and makes the post-import PR celebration use the exact
  exercise identity approved in review. Choosing create-new for a duplicate name
  no longer compares against an unrelated same-named library exercise. Build 60 is
  `VALID` and `IN_BETA_TESTING` in internal **test group A**; its external state is
  `READY_FOR_BETA_SUBMISSION`. Its App Review submission is now `COMPLETE` after build 61
  replaced it; build 60 was never publicly live. Release remains manual and public production
  remains 2.3 build 56. No schema change (still V6).

- **AI-first Add** (2.4 build 59, feature source `c8200e2`): Add replaces Train as the
  default tab. Paste or type plain-language prose, gym notation, multi-day Notes,
  or a Hevy/Strong CSV; Apple Intelligence structures prose on device when
  available, while deterministic parsing handles notation and fallback. Users
  review the structured workout before saving. Draft recovery, Shortcut handoff,
  exact exercise identity, unresolved-line retry, and the active-workout accessory
  are covered by the build-59 test plan. No schema change (still V6).

- **Bulk import honesty** (2.4 TestFlight build 57 `VALID`, buildId
  `a8f9716a-5b39-4013-a795-181344ff54a6`, PR #24 merge `df05585`): Hevy same-lift
  re-logs keep order; EU Strong CSV parses; `Day 1` labels are titles not exercises;
  weak matches do not auto-merge into the library; scan review matches exercises,
  reorders, and shows rest/RPE/notes; **Paste or Type** is the user-facing name.
  This wave is **not** in the public 2.3 binary. No schema change (still V6).
- **Bulk import fidelity** (on `main`, PR #23 merge `cbd5116`): Hevy CSV skips warmup
  sets, maps RPE and notes, and keeps the session clock; multi-page scans concatenate OCR
  and hand a dated week to Paste or Type; batch review is honest about library / new /
  weak matches. No schema change (still V6). Linux CI gate is `make unit` on `macos-26`
  (774 tests green on that merge).
- **Train / Log / Progress IA** (shipped publicly as App Store 2.3 build 56 from PR #19
  merge `c0cef9e`): three tab-bar destinations;
  Calendar and Supplements are Log modes; planned sets with history complete in one tap
  (`SetLogging.repeatLatest`); Log Set is a medium morphing sheet from `+`; session
  accessory when a workout is live; lock-screen widget copy drops two-digit streaks. No
  schema change (still V6). CI `make unit` on `macos-26` is green. See
  [`RELEASE_HANDOFF.md`](RELEASE_HANDOFF.md) for the current release boundary.
- **`main` carries the Typed Workout order/progress/delight wave** (shipped in 2.3
  build 55, TestFlight `VALID` 2026-08-05): the journal now lists an imported workout
  in the exact order the review
  screen showed (the importer spaces otherwise-identical set timestamps by a
  millisecond ordinal cascade — newest-first sort reproduces review order, explicit
  per-set times still win); preview generation shows a staged determinate progress
  bar with percent (real pipeline stages, each Apple Intelligence pass reported);
  the input step gains a system Paste button (no clipboard-permission prompt, no
  programmatic clipboard reads); review gains exercise reorder controls (saved order
  follows it); and the imported screen celebrates total volume (Σ weight × reps in
  the user's preferred unit) plus any beaten PRs via the existing records engine.
  The deterministic parser also learned rep ladders/pyramids ("225x5/3/1", "5/3/1 @
  225", "3x10-8-6" — one set per rung), strips tempo notation as noise (fixes the
  corruption where "3x5 tempo 31x1" became sets of 3 lb and 31 lb), and reads
  round/circuit headers ("3 rounds:", "Circuit 1", "three rounds:") as structure —
  counted headers multiply the following movements' sets instead of becoming junk
  exercises. No schema change (still V6). Unit suite **706 tests** green.
- **`main` carries the app-export paste + zero-silent-loss wave** (shipped in 2.3
  build 55, TestFlight `VALID` 2026-08-05): Hevy ("Set 1: 60 kg x 10") and Strong
  exports paste correctly with
  weight and reps; Notes-style blocks (a name line then "185 x 8" per set) import;
  every line the parser can't read is surfaced in review with inline edit +
  re-parse; "1,025 lb" no longer becomes 1 lb; AMRAP/failure keep their set count;
  EMOM expands; prose is flagged for review instead of mangled into fake exercises;
  "yesterday" sets the date; the input step marks each line recognized/not per
  keystroke; and unitless weights default to the user's preferredWeightUnit instead
  of hardcoded lb. Unit suite 682 tests green at merge.
- **`main` carries the import review timing wave** (shipped in TestFlight build 54 and
  included in later builds): both
  import review screens (Scan + Typed Workout) gain workout-level date & time control
  (compact pickers, progressive "Include Time" toggle) and per-set date & time overrides
  (context menu / leading swipe on a set row) so multi-day pages and mixed sessions land
  on the right days; the import-history ledger records the earliest effective set date;
  and both sheets get dismissal protection ("Discard this import?") so a swipe-down
  can't silently throw away a reviewed draft. No schema change (still V6). Unit suite
  **648 tests** green; accessibility audit green.
- **`main` carries the free-form notation parsing wave** (first shipped in build 53):
  driven by a real pole-vault note build 52 mangled — the deterministic parser learned
  hyphenated units, en-dash rep ranges, intensity-% noise, distance sets ("4×20m"),
  spec-first lines, "5 by 5", rep words, and name-filler stripping; the arbiter gained
  coverage scoring. Live eval: **25/25 (100%)** stable (see TESTING.md).
- **`main` carries the on-device parsing quality overhaul** (shipped in build 52):
  the FoundationModels pipeline behind Typed Workout and Scan was rebuilt — the model now
  reports counts/values (`setCount`) and code expands sets; a second model pass rewrites
  prose into gym notation for the deterministic parser; a new `WorkoutDraftArbiter`
  scores every candidate draft against the source text so the deterministic parse always
  wins on notation input; guardrail refusals on benign gym prose are handled with
  Apple's permissive-transformation mode plus one retry. Measured on a 24-case eval
  corpus: 50% → **88%** exact-parse rate (see TESTING.md for the opt-in live eval).
- **`main` carries the free-text workout import wave** (shipped in build 51):
  a "Typed Workout" path on the Import screen — type or paste a workout in plain words
  ("Bench press 3x8 @ 185, rest 90s"), parsed on-device (FoundationModels when Apple
  Intelligence is available, the deterministic notation parser otherwise) into a review
  screen where every exercise shows whether it logs to an existing library exercise or
  creates a new one, adjustable per exercise before committing. Ships with:
  1. **`ExerciseMatcher`** — alias-aware (db/bb/ohp/rdl…), word-order-independent,
     typo-tolerant matching of parsed names to the library, so imports stop silently
     creating near-duplicate exercises.
  2. **Rest-notation parsing** — "rest 90s", "90s rest", "rest 2 min", and rest-only
     lines now land in `SetEntry.restAfterSeconds` (scan flow gains this too).
  3. **`ImportSource.textEntry`** + a source-parameterised `WorkoutScanImporter`; same
     dedup ledger (identical text re-imports warn), **no schema change** (still V6).
  Unit suite **594 tests** green; accessibility audit green.
- **`main` also carries the sprint V6 feature wave** (shipped in build 50): schema V6 adds
  `SprintVariant` + `SprintRepDetail` (pure additive, no migration stage), bringing:
  1. **Tenths-precision sprint timing** — targets and times are canonical tenths
     (`SprintTiming`; 14.8 beats 15), entered as decimal seconds; the shipped whole-second
     column keeps the rounded value for every legacy consumer.
  2. **A built-in stopwatch** in the sprint logger (start/stop fills the time, rolls into
     the rest timer; unit-tested engine, hidden under UI testing).
  3. **Multiple sprint plans per exercise** — "60 m speed" and "150 m tempo" on one
     exercise, with a plan picker in the logger; the legacy single `SprintPrescription`
     lives on as a synced mirror of the primary plan for pre-V6 surfaces and backups.
  4. **A sequence rollup** after Save Final Rep (hits, best, average, per-rep results).
  5. **Sprint analytics** — a "Fastest" PR trail per exercise + distance in the Journal,
     and a Sprints section in Trends (best-time progression, weekly goal hit rate, full
     Audio Graph descriptors), plus **progression nudges** after two ≥80%-hit sessions.
  See [`SPRINT_WORKOUTS.md`](SPRINT_WORKOUTS.md). Unit suite **560 tests** green,
  including `SchemaV6MigrationTests`.
- **Also on `main`: a 10-fix reliability pass** on top of build 49, from a
  full-codebase bug audit (models/persistence, views, widgets/intents/timers). Highlights:
  1. **Number fields no longer corrupt grouped values** — the editing field displayed
     "1,500" but parsed every comma as a decimal point, so touching a 1,000+ value (or any
     grouped value in comma-decimal locales) silently collapsed it to 1.5.
  2. **Deleting a set from Set Details no longer writes to the deleted model** on dismissal
     (the SwiftData destroyed-backing-data crash pattern).
  3. **The Control Center "Log a Set" control actually opens the logger** — it now routes
     through the `marble://quicklog` deep link instead of an in-process notification that the
     widget-extension process compiles out.
  4. **Backup restore** dedups HealthKit weigh-ins by `healthKitUUID` (not just row id) and
     never adopts a set entry into a second workout session.
  5. **First-run seeding** stamps its one-time flags only after a durable save, so a single
     failed save can no longer leave a permanently empty exercise library.
  6. **Calendar backdated sets** no longer attach to today's active workout session.
  7. **Journal undo-delete** restores the entry's imported-workout lineage and
     workout-session membership.
  8. **Weekly-goal reminder** never nags users with zero logged sets; **rest-complete
     notifications** can no longer fire for a rest that was already ended or replaced
     (schedule/cancel are serialized).
  9. **Reps prefill** is no longer silently clamped to 20 (only the slider pins to its track).
  10. Demo-recording seed hook: `MARBLE_SEED_DEMO_FIXTURES` seeds the screenshots fixture on
     a normal (non-UI-testing) launch, and the fixture's active session now matches
     whatever split the capture day seeds.
- Unit suite **519 tests** green after the pass; full test-target compile clean.

## Prior state (2026-07-25)

- **On TestFlight: 2.2 (build 49).** Build 48 plus the five items from the build-48 codebase
  review — see [`ROADMAP.md`](ROADMAP.md) → Known gaps / next up, where every closed gap is
  struck through with what closed it:
  1. **Weigh-ins are editable and deletable** (`BodyMetricHistoryView`, reachable from Trends,
     Settings, and the Calendar day summary). Before this, `BodyMetricEntryView`'s edit path had
     no caller, so a typo'd weigh-in was permanent — and it skewed every DOTS score.
  2. **The release-safety test gate is closed**: onboarding flow, Settings flow, a widget
     snapshot suite for all five families, and a V4→V5 case through the *recovery* container.
  3. **Deployment floor 26.2 → 26.0** — build 48 excluded every device on 26.0/26.1 for one API.
  4. **Import-created exercises reach Spotlight and Siri immediately**, plus the three
     unshipped 2.4 Body items (Calendar weight-on-day, monthly-report bodyweight facts, quick
     weight entry from Settings).
  5. **Swift 6 language mode** for app, widget, and the unit/snapshot test targets; `UndoableIntent`
     so a Siri-logged set can be undone.
- Unit suite **519 tests**, snapshots re-recorded and green, `make audit` green.
- **2.2 (build 48) is still the build in App Review** — build 49 does not replace it.

## Prior state (2026-07-23)

- **Live on the App Store: 2.1 (build 40)**, released 2026-07-21
  (`READY_FOR_DISTRIBUTION` in the
  App Store Connect API).
  It carries builds 35–39 — workout sessions, sprint prescriptions, the Exercise Library
  redesign, and JSON backups. No phased release was configured, so it went to 100% at once.
- **On TestFlight: 2.2 (build 47)** — `VALID`, uploaded 2026-07-23 at 08:03 PDT (build id
  `83f4e8ca-a4cf-41ac-8080-4f8703851a42`) to the all-build internal group `test group A`.
  **Not yet submitted to App Review.** Build 47 is build 46 plus the Apple-best-practices
  merge (PR #12): intents refresh the widget/reminder/Spotlight, complete JSON backup,
  Live Activity staleDate + rest-complete alert, TipKit tips live, Audio Graph chart
  descriptors, Smart Stack relevance, the widget quick-log link, the extension privacy
  manifest, and the scoped-query performance pass (505 unit tests, CI green). 2.2 is the "ambient" release,
  which closes the gap between how much Marble knows
  and how little of it is reachable from outside the app:
  - **Weekly Goal widget** — Home Screen (small/medium) and Lock Screen (circular/rectangular/
    inline), fed by a snapshot the app publishes into a shared keychain access group
    (`SharedKeychain`). The widget never opens the SwiftData store, so the crash-recovery
    path is untouched.
  - **Interactive rest timer** — `+30s` / `End` buttons on the Lock Screen and Dynamic Island,
    plus a **Control Center** "Log a Set" control.
  - **Onboarding** (what Marble is, weekly goal, default weight unit) and a real **Settings**
    screen; Data & Backups now lives one level in, under Settings.
  - **Siri & Spotlight** — `ExerciseEntity` (`AppEntity` + `IndexedEntity`), a parameterized
    `LogSetIntent`, and start/finish workout intents.
  - **Bodyweight** — `BodyMetricEntry` (schema **V5**, additive), Apple Health bodyweight
    import, a bodyweight trend, and DOTS relative strength.
- **✅ The App Group archiving blocker is resolved (2026-07-21)** — see
  [`RELEASE_HANDOFF.md`](RELEASE_HANDOFF.md). The widget snapshot moved to a keychain access
  group (`L49MKXGVM4.Prism.marble.shared`) that the existing App Store profiles already grant,
  so **no portal capability and no profile regeneration are needed**.
- **Known gaps:** most of the "wired up but inert" 2.2 defects were closed on
  `feature/apple-best-practices` (2026-07-22): TipKit tips now present, Siri-logged sets
  refresh the widget/reminder/Spotlight, backup covers every entity, deleted exercises leave
  Spotlight immediately. Still open: bodyweight entries can't be edited or deleted, and the
  DOTS coefficient picker only lives in the Log Weight sheet. See **Known gaps / next up** in
  [`ROADMAP.md`](ROADMAP.md) before promising anything works.
- **[`RELEASE_HANDOFF.md`](RELEASE_HANDOFF.md) is the authoritative, dated source of truth
  for release state** — read it before any release/signing work.

### Release history

- **2.1 (build 39)** surfaced sprint goals in the Journal: every rep shows its saved exact or
  ranged target with accessible green-hit / red-miss / neutral-unscored feedback, and Set
  Details compares the recorded result against the frozen per-rep goal and explains the
  outcome. Additive `MarbleSchemaV4` plus legacy-backfill provenance, backup/restore
  validation, and duplicate/undo/intent support preserve history when an exercise goal
  changes.
- **2.1 (build 38)** redesigned exercise creation and management end to end: a searchable,
  category-filterable Exercise Library; explicit tracking types; contextual fields; safe
  draft editing; duplicate-name validation; unsaved-change protection; history/planned-plan
  impact warnings; and guarded deletion. Sprint setup became a direct type with distance,
  repeats, exact/ranged target time, and one recovery control.
- **2.1 (build 37)** added reusable sprint prescriptions: fixed distance and
  repeats, exact or ranged whole-second target times, prescribed recovery, per-rep RPE/rest
  logging, goal feedback, plan/picker summaries, JSON backup/restore, and additive V3
  persistence.
- **2.1 (build 36)** fixed the build-35 launch crash for existing users by removing a
  redundant SwiftData stage and letting the additive `WorkoutSession` schema migrate
  automatically. **Adding a `MigrationStage` for an additive change is what caused that
  crash** — see `AGENTS.md`. It retains first-class session history, the session-led Workout
  tab, focused Trends, JSON backup/restore, safer recovery, and visible save failures.
- **1.9 (build 33)** added **lifter-focused analytics** to Trends: an estimated-1RM
  progression chart per exercise (Epley, sets ≤12 reps, unit-normalized — with the
  all-time best marked), sets per muscle group with weekly averages (RP volume-landmark
  style), rep-range distribution (1–5 / 6–12 / 13+), and an Effort chart (average RPE per
  day/week — the fatigue/adaptation cue). Pure engine in
  `marble/Features/Trends/LifterAnalytics.swift`; also fixes lift-bests comparing weights
  across units without normalizing. Unit suite is **193 tests**.
- **1.9 (build 32)** is a **performance pass for all supported iPhones** (A13 floor): the
  Trends queries are finally range-scoped (`TrendsView` shell + `TrendsContentView`
  rebuilding `@Query` predicates per range — the documented dynamic-query pattern); the
  calendar day-sheet's media query is day-scoped at init; Journal/Trends/Calendar/
  Supplements memo signatures use one-row `updatedAt` probes (`LatestUpdateQueries`,
  new indexes on `SetEntry`/`SupplementEntry`/`ProgressMediaAttachment`) instead of
  walking every row per frame; Supplements grouping is memoized like Journal. Proven
  behavior-preserving by an equivalence test; three `measure()` benchmarks guard the
  hot derivations at 5k-row scale. Unit suite is **182 tests**.
- **1.9 (build 31)** overhauls the **workout import** feature end-to-end: structured
  workout detail (kind, origin, source app, device, distance, duration, calories, avg/max
  heart rate, elevation, indoor/outdoor) captured on the `ImportedWorkout` ledger with
  every journal entry linked back (`SetEntry.importedWorkout`); a read-only workout detail
  sheet with a live heart-rate sparkline (Swift Charts + `HKStatisticsCollectionQuery`);
  optional **auto-import** of new Apple Health workouts on every app-open (incremental
  `HKAnchoredObjectQuery` with a persisted anchor, `HealthAutoImportService`); honest
  read-authorization UX (`getRequestStatusForAuthorization` — the old build misread the
  write-side sharing status); an expanded activity-type mapping (rowing/HIIT/elliptical/
  sports/multisport); Garmin bridge status + step-by-step setup + `gcm-ciq://` deep link;
  an import history section; and provenance badges on imported sets in the journal. See
  [`INTEGRATIONS.md`](INTEGRATIONS.md).
- **1.9 (build 30)** was an iOS 26 design/UX polish pass: an in-app **rest-timer pill**
  (tab-bar bottom accessory with live countdown + End button — the rest timer finally has an
  in-app surface; the Lock Screen Live Activity mirrors it), an Import-sheet zoom morph from
  its toolbar button, `ToolbarSpacer` grouping so the primary "+" gets its own glass capsule,
  an explicit Cancel button on Log Set, and a selection-haptics pass (preset chips, trend
  range, calendar days, Supplements quick-add/delete with explicit save-or-rollback). Unit
  suite is **168 tests**; a new `RestTimerPillUITests` covers the pill end-to-end.
- Previous baseline: **1.9 (build 29)** added a **personal-records (PR)** feature on
  top of build 28: all-time heaviest-weight and most-reps bests per exercise, a celebratory
  trophy badge on every record-setting set in the Journal/quick-log card, and a "Personal
  best" target card + live "New PR!" cue while logging (see `marble/Components/
  PersonalRecords.swift`). `origin/release/1.9` may still point at the older 1.9 build 20
  release baseline unless explicitly updated.
- Builds 27–28 added, on top of build 26: a **performance + iOS 26 pass** (the
  Trends/Calendar/Journal screens memoize their derived data via `RenderMemo` instead of
  re-deriving on every render/scrub; all view models moved to `@Observable`;
  `SupplementEntry.takenAt` is indexed), a **handwritten workout scan** feature under
  `marble/Features/Import/Scan/` (on-device Vision OCR + a deterministic parser, optional
  on-device LLM path, wired into the Import hub), and an iOS 26 polish pass (SF Symbols
  Magic Replace on toggle icons).
- **2.0 (build 34)** shipped the Trends coaching layer; it is the version App Store 2.0
  released under.
- `MarbleWidgets` target is wired into the app build and its `Info.plist` is checked by
  Makefile test targets.

## Run

- Open `marble.xcodeproj` in Xcode (26.x; the target deploys to **iOS 26.0**).
- Select an iOS Simulator and run the `marble` scheme.

## Architecture

- **SwiftUI + SwiftData, local-only.** Tab bar: **Add / Log / Progress** (Calendar and
  Supplements are Log modes). Feature folders under `marble/Features/` still use the
  historical names: `Body`, `Calendar`, `Import`, `Journal`, `Notifications`, `Onboarding`,
  `RestTimer`, `Settings`, `Split`, `Supplements`, `Trends`, and `Workout`. Code shared
  with the widget extension lives in `marble/Shared/`; App Intents live in `marble/Intents/`.
- **Models** (`marble/Models/`) are SwiftData `@Model` types plus a rich domain core in
  `Enums.swift` (the configurable per-exercise metric profiles).
- **Versioned schema — currently V11.** `marble/Persistence/MarbleSchema.swift` declares V1,
  additive V2 workout-session storage, additive V3 sprint prescriptions, additive V4 per-rep
  sprint goal snapshots, additive V5 `BodyMetricEntry`, additive V6 `SprintVariant` +
  `SprintRepDetail`, and `MarbleMigrationPlan`. Every change so far has been additive, so
  `MarbleMigrationPlan.stages` is `[]` and must stay that
  way — an explicit stage for an additive change is what crashed build 35 on launch.
  The container **self-recovers** from a failed migration without overwriting older recovery
  copies.
- **Design system** (`marble/Theme/`, `marble/Components/`) — the monochrome "Marble" brand
  with Liquid Glass confined to navigation surfaces. Progress Details uses semantic
  chart/metric color, paired with labels and symbols, with light/dark and Increase
  Contrast variants; all calculations and analytical detail remain available. Its cards,
  section headers, delta pills, glyph badges, stat rows, axes and reveal motion come from
  `marble/Features/Trends/TrendsDesignSystem.swift`. Reveal motion honors Reduce Motion
  and the test hooks.
- **Import** (`marble/Features/Import/`) — a small `WorkoutImportProvider` abstraction over
  Apple Health, Garmin and Strava TCX files, and optionally the direct Strava connector. The Garmin and Strava Health views share the same ledger as Apple Health. Full design and verification steps in
  [`INTEGRATIONS.md`](INTEGRATIONS.md).
- **Live Activity** (`marble/Features/RestTimer/` + `MarbleWidgets/`) — the app starts one
  workout-long activity with integrated rest; the widget extension renders the Lock Screen / Dynamic
  Island UI. Release archive/export signing now covers `Prism.marble.MarbleWidgets`.
- Privacy manifest at `marble/PrivacyInfo.xcprivacy`.

## Documentation map

| File | What it covers |
|---|---|
| [`INTEGRATIONS.md`](INTEGRATIONS.md) | Workout import — how each source works and **why** |
| [`SPRINT_WORKOUTS.md`](SPRINT_WORKOUTS.md) | Sprint prescription attributes, logging flow, and persistence |
| [`EXERCISE_LIBRARY.md`](EXERCISE_LIBRARY.md) | Exercise creation, attributes, discovery, editing, and deletion safety |
| [`DAILY_HIGHLIGHTS.md`](DAILY_HIGHLIGHTS.md) | End-of-day celebration rules, time-window semantics, privacy, and tests |
| [`ROADMAP.md`](ROADMAP.md) | H2 2026 plan: what shipped in 2.2, **known gaps / next up**, and why the Watch app was deferred |
| [`CLOUD_RELEASE.md`](CLOUD_RELEASE.md) | How Cloud Agents publish to TestFlight and the App Store |
| [`AGENTS.md`](AGENTS.md) | Coding, UI, testing, and release rules for contributors/agents |
| [`RELEASE_HANDOFF.md`](RELEASE_HANDOFF.md) | Dated source of truth for release/version/signing state |
| [`TESTING.md`](TESTING.md) | Test suites, deterministic launch hooks, snapshot rules, on-device checklist |
| [`ASC.md`](ASC.md) | App Store Connect (`asc`) command reference for this app |
| [`MarbleWidgets/SETUP.md`](MarbleWidgets/SETUP.md) | Widget extension target: what's wired, release signing, how to exercise it |
| [`WORKFLOW_PAPERCUTS.md`](WORKFLOW_PAPERCUTS.md) | Running log of tooling friction hit during agent sessions |
| [`AdditionalDocumentation/INDEX.md`](AdditionalDocumentation/INDEX.md) | Apple framework docs to consult per UI area |

## Testing

- `make unit` — unit suite (`MarbleTests`); runs in CI.
- `make test` — unit + snapshots. `make ui` — UI flows. `make audit` — accessibility audits.
- See [`TESTING.md`](TESTING.md) for the full matrix and determinism hooks.

## CI

`.github/workflows/ci.yml` runs `make unit` on PRs and pushes to `main`/`release/**`. It
needs a runner with Xcode 26.x + the iOS 26 simulator runtime. Snapshot/UI suites are
intentionally local-only (sub-pixel sensitive to the rendering host).

TestFlight and App Store publishing are separate manual workflows
(`.github/workflows/release-testflight.yml`, `release-appstore.yml`). See
[`CLOUD_RELEASE.md`](CLOUD_RELEASE.md).
