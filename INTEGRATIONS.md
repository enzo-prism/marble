# Marble Workout Import

How Marble pulls workouts in from other services, how each integration works, and **why
it's built this way**. If you only read one file about the import feature, read this one.

---

## Analyze with ChatGPT

Marble reads the local journal. Open **Progress → Details → Ask Marble → Analyze with ChatGPT** or **Settings → Data & Backups → Analyze with ChatGPT**. A record or ranking shown by Siri can also offer **Review analysis**. This opens the same editor without copying anything. A source set selects its exercise. A ranking preserves its category, including all categories when unfiltered. Check the period. Bounded selections carry over. All-time results start with the last 30 days for privacy, so select **All time** to include older records. Check **Review** for the exact prompt and CSV.

- **Focus** tailors the prompt to an overview, strength, frequency, volume or distance and time. A logged single requires a set with exactly one rep. Use individual sets for records and measured sprint times.
- **Weekly totals** replaces individual rows with totals for each exercise in consecutive seven-day blocks starting at local midnight on the first selected date. All time begins with the first eligible set. The prompt gives the last block’s length. Empty weeks leave gaps in the numbering. Active days can overlap across exercises. Use the overall count in the prompt. No exact dates, individual loads or set timestamps appear in this copy. Small groups can still reveal a single performance.
- **Hide exercise names** uses file-specific keys like E1. Expand **Exercise key** in Review for the local mapping. It is excluded from the clipboard and CSV. Check the key again after changing filters. Categories and performance totals remain visible, so this does not guarantee anonymity.

- **Copy and open ChatGPT** asks for confirmation. It copies the prompt and rows to the local clipboard for two minutes and opens ChatGPT without a data-bearing URL. Paste in a chat, edit the question and send when ready. If the website opens, switch to the ChatGPT app and paste there. Clearing the clipboard cannot revoke a paste or a sent message.
- **Save CSV to Files** creates a file you can attach in [ChatGPT data analysis](https://help.openai.com/en/articles/9213685-extracting-insights-with-chatgpt-data-analysis). **Share CSV** opens the system share sheet. Use **Copy question** for a starting prompt. Above 48,000 UTF-8 bytes, use a file or a smaller selection. Files persist in the location you choose.
- **Repeat with Shortcuts.** Add Marble’s **Prepare Workout Analysis**, choose a period, focus, detail and whether to hide names. Optionally limit the selection by category or exercise. Add [Use Model](https://support.apple.com/guide/shortcuts/use-apple-intelligence-in-shortcuts-tpg3vrvwmclv/ios), select **Extension Model (ChatGPT)**, put the previous result in the prompt and add **Show Result**. Name the shortcut to run it from Siri. Each run prepares current data and requests confirmation before returning it to the shortcut. Check downstream actions before allowing access. Requires a compatible device and enabled extension.
- **Workout summaries.** Enable **Send sessions to Apple Health** in Marble Settings. On eligible iPhones, connect Apple Health in [ChatGPT Health](https://help.openai.com/en/articles/20001036-health-in-chatgpt) and review the permissions. This uses Health workouts. For individual reps and loads use the snapshot.

### Scope and privacy

The snapshot is a one-time selection, with no background upload or ongoing access to Marble. OpenAI documents [custom MCP connections](https://help.openai.com/en/articles/12584461-connecting-custom-mcp-servers-in-chatgpt) as web-only. This mobile flow needs no Marble account, OAuth server or OpenAI API key. Data you send follows the receiving service’s settings. Siri and Apple Intelligence have separate system permissions.

For individual sets, each row contains a local date, file-specific exercise key, optional exercise name, category and available measurements. The load uses the original unit and indicates per-hand or added load. Total kilograms and kilogram-reps include the pair once. Distance is in meters and duration in seconds, including recorded sprint tenths. Empty values are unknown. Names may be personal. Inspect them before sharing. Custom names are quoted and formula-like prefixes are escaped.

Manual, pasted, typed and scanned sets are eligible. External workout imports are excluded, so totals may differ from local Siri and Progress answers. The file omits notes, body measurements, photos, health samples, supplements, session titles, precise timestamps, source identifiers and journal UUIDs. The review stays fixed until the selection changes or the screen is reopened. To refresh an attached file in a chat, generate a new copy and specify which file to use.

## Import a workout

Open **Add → More → Import Workouts**, or use the import button in **Log**. Choose Apple Health & Fitness, Garmin Connect, or Strava. The source review starts with the last 30 days and offers 90 days or one year. Tap the info button to inspect a workout. Select workouts and tap **Import** to save them. The receipt reports what reached the journal. Recently Imported opens the saved details.

| Source | Where the workouts come from |
|---|---|
| Apple Health & Fitness | Workouts shared with HealthKit, including Apple Watch workouts visible in Fitness. Rings, awards and steps are outside this workout importer. |
| Garmin Connect | Workouts written to Health by Garmin, or activity files exported as TCX from Garmin Connect on the web. |
| Strava | Activities written to Health by Strava, or TCX exports of the user's own GPS activities. A configured direct OAuth provider can supply this review in developer builds. |

Opening a source reads its available summaries. Saving requires an explicit selection. Optional auto-import is a separate Health setting and applies to new workouts across all Health sources.

**Duplicates.** A saved provider ID is marked **In journal**. Refreshes preserve selections by provider and external ID. The Health, Garmin-via-Health and Strava-via-Health screens share HealthKit IDs. Manual review flags a possible journal match when the activity kind matches, start times differ by at most two seconds and durations differ by at most five seconds. Select all new workouts skips these rows. The user can select a possible match individually. Providers can report different timings or sports, so distinct exports of the same event can still need manual review.

## How it's wired

All sources share one small abstraction so the UI and import logic never depend on a
specific service.

| Piece | File | Role |
|---|---|---|
| `WorkoutImportProvider` | `WorkoutImportProvider.swift` | Protocol: `authorizationStatus()`, `authorize()`, `fetchWorkouts(in:)` |
| `WorkoutImportRecord` | `WorkoutImportRecord.swift` | A normalized workout (source, externalID, date, kind, distance, duration, calories, HR, **originName**, strengthSets) |
| `WorkoutImporter` | `WorkoutImporter.swift` | Dedup + persistence. Skips anything already imported. |
| `WorkoutImportMapper` | `WorkoutImportMapper.swift` | Turns a record into `SetEntry`s (and resolves/creates `Exercise`s) |
| `ImportedWorkout` | `Models/ImportedWorkout.swift` | The dedup ledger. A DB-unique `deduplicationKey` (`"<source>:<externalID>"`) makes re-imports a no-op even under races. |
| `ImportViewModel` / `ImportView` | `ImportViewModel.swift` / `ImportView.swift` | Source chooser and independently scoped review screens. |

To add a source, you implement `WorkoutImportProvider` and map its activities into
`WorkoutImportRecord` — nothing else needs to change. See **Adding a source** below.

---

## The sources

### 1. Apple Health — the universal bridge (always on)

`HealthKit/HealthKitWorkoutProvider.swift`

Apple Health is the keystone. Garmin, Strava, Wahoo, Peloton, Zwift, and most fitness apps
can write workouts into HealthKit, so a **single** Health connection surfaces all of them.

- Workout import requests read access. Optional session export requests write access separately.
- Distance and active energy come straight off the workout; **average heart rate** is read
  separately via a discrete-average `HKStatisticsQuery` over each workout's time window (HR
  is stored as standalone samples, not a workout field), so Apple Watch and bridged sources
  alike get a `· NNN bpm avg` note.
- Each workout is labeled with its **true origin**: `originName(...)` inspects the HealthKit
  source name, bundle id, and device manufacturer and returns a recognizable brand
  ("Garmin", "Strava", "Apple Watch", …), falling back to the recording app's own name.
  That origin shows as a badge in the import list and in the saved note.

### 2. Garmin — through Apple Health (sanctioned, no credentials)

In Health, open the profile, choose Apps and Services, then Garmin Connect, and allow it to write Workouts. Sync the watch with Garmin Connect open. Allow Marble to read Workouts and refresh its Garmin screen. Marble checks the recording source before requesting per-workout heart-rate statistics. The Garmin review retains workout summaries and the original HealthKit IDs. Garmin strength workouts shared with Health generally carry session totals.

### 3. Strava through Health or direct OAuth

In Strava, open You → Settings → Manage Apps and Devices → Health. Connect, enable workout sharing, and turn on Send to Health. Return to Marble and refresh Strava. A workout written by Strava retains that attribution even if its device metadata mentions Garmin. [Strava sharing guide](https://support.strava.com/en-us/articles/15402024-apple-health-and-strava)

The existing optional direct connector uses `Strava/StravaClient.swift`, `Strava/StravaProvider.swift` and `OAuth/`.

- `ASWebAuthenticationSession` opens Strava's consent screen → authorization code → token
  exchange → bearer token. Access/refresh tokens live in the **Keychain** and refresh
  automatically. Marble pulls `athlete/activities` **summaries** only.
- The redirect URI's scheme is claimed transiently by `ASWebAuthenticationSession`, so it
  needs **no** `CFBundleURLTypes` entry in the app.

Direct sign-in requires an existing Strava application configuration. The standard TestFlight build uses Health and local file import. No new service credentials are needed.

### Garmin and Strava activity files

On Garmin Connect's website, open an activity, select its settings gear and export to TCX. On Strava's website, append `/export_tcx` to the URL of your own GPS activity. Save the file to Files and choose it in the corresponding Marble source. [Garmin export guide](https://support.garmin.com/en-SG/?faq=W1TvTPW8JZ6LfJSfK512Q8) · [Strava export guide](https://support.strava.com/en-us/articles/15401919-how-do-i-export-my-strava-data)

Marble reads one TCX file at a time on device, up to 32 MiB. File review includes every activity in the export regardless of age. Lap totals supply duration, distance and calories. Lap duration weights average heart rate, and the highest lap maximum supplies maximum heart rate. Missing optional metrics stay empty. The importer discards trackpoints and GPS coordinates. Reopening or renaming the file preserves the activity identity. FIT, GPX, account ZIP archives, and per-lift weight or rep detail are outside this file path.

---

## What gets imported

A `WorkoutImportRecord` maps to one or more `SetEntry`s **plus one enriched
`ImportedWorkout` ledger row** that keeps the workout-level detail:

- **Cardio** (run/ride/swim/walk/hike/gym-cardio/sports) → a single distance + duration
  entry named for its kind. The activity-type mapping covers the common HealthKit types
  (rowing, elliptical, HIIT, stair climbing, multisport, ball sports, …), so Garmin
  profiles stop collapsing into "Workout".
- **Strength** → if per-set detail is available, one entry per lift (exercise · weight ·
  reps); otherwise a single duration entry. *(Per-set detail isn't available through Apple
  Health — Garmin keeps reps/sets in its own cloud — so today it applies only to sources
  that expose it. Garmin TCX imports also use activity-level summaries.)*
- **Workout-level detail lives structured on `ImportedWorkout`** (kind, origin, source
  app, device, distance, duration, calories, avg/max heart rate, elevation gain,
  indoor/outdoor), captured via `HKWorkout.statistics(for:)` with a window-query fallback
  for bridged sources that don't associate their samples. Each `SetEntry` links back via
  `SetEntry.importedWorkout`, which powers the journal's origin badge, the set detail's
  read-only "Imported Workout" section, and the hub's history + detail sheet (with a live
  heart-rate sparkline re-queried from Health when enough samples exist — Garmin bridges
  HR sparsely). The ledger rides along in Marble's JSON backup, so a restore keeps origin
  badges, workout detail, and re-import dedup intact.
- The note is just the provenance line (`Imported from Garmin`); stats are no longer
  string-stuffed into notes.

**Auto-import** (`HealthAutoImportService`): optional, off by default. When enabled, each
foreground activation runs an incremental `HKAnchoredObjectQuery` (persisted
`HKQueryAnchor`, bounded by the enable date) and imports anything new through the same
dedup ledger. The anchor only advances after a successful save. No background-delivery
entitlement — sync happens when the app opens, which matches how Garmin's own
Health sync behaves anyway.

**Authorization honesty:** HealthKit never reveals read grants. The hub derives status
from `getRequestStatusForAuthorization` (ask vs. already-asked) and, on a zero-result
load, shows the permission path in Health and a longer date range. A completed permission
request does not prove Marble can read a particular workout.

We intentionally **don't** import GPS tracks, per-second streams, photos, or social data.

---

## On-device capture (scan, paste, CSV)

See [WORKOUT_TEXT_ENTRY.md](WORKOUT_TEXT_ENTRY.md) for the September 5 Notes-paste
regression, counted efforts, source-grounded model interpretation, and unresolved
text preservation. Review must account for every line before saving.

These paths are not `WorkoutImportProvider`s. They produce `ParsedWorkoutDraft`s, then
`WorkoutScanImporter` writes `SetEntry`s, an `ImportedWorkout` ledger row, and a finished
`WorkoutSession`. Source is `.photoScan` or `.textEntry`. Schema stays V6.

| Piece | Role |
|---|---|
| `Scan/DocumentScannerView` | System document scanner; **every page** is kept (not just page 0). |
| `Scan/WorkoutScanViewModel` | OCR → join pages → if the date-header segmenter finds N>1, hand the text to Paste or Type so library matching and batch review apply; N==1 stays on scan review with an image-hash identity **and** the same library matcher (exact/strong auto-bind; likely matches default to a new exercise). |
| `TextEntry/WorkoutSessionSegmenter` | Splits a Notes paste on date / weekday / month-name headers **and** numbered session labels (`Day 1`, `Session 2: Legs`). `"3/5 Bench 3x8"` is a set line, not a session break. OCR punctuation on a weekday (`Monday.`) still counts as a header. |
| `TextEntry/WorkoutCSVParser` | Deterministic Hevy / Strong tables. CSV never goes through Foundation Models. Hevy warmup rows are dropped; drop/failure sets stay and are tagged. A Hevy `failure` row with 0 reps (or no load) is kept. A `set_index` reset starts a new exercise so logging the same lift twice is not interleaved. `superset_id` becomes a set note. RPE maps to `SetEntry.difficulty`. Description / Workout Notes / exercise notes / set notes compose onto the session and sets. `end_time` or Strong `Duration` (`60m`) become session `endedAt` and ledger `durationSeconds`. EU/Android Strong (`;` delimiter, `Weight (kg)`, decimal commas) parses. Strong `Distance` uses km or mi from the preferred weight unit, not metres. Trailing `(Barbell)` equipment suffixes are stripped on the **draft name** after grouping, so `Squat (Barbell)` and `Squat (Dumbbell)` stay two exercises. |
| `TextEntry/WorkoutImportOrchestrator` | CSV wins over the text splitter; per-segment external IDs so one day of a week can skip independently. |
| `TextEntry/WorkoutTextEntryView` | Primary **Add** tab plus a reusable sheet handoff for Scan. File picker is `.txt` / `.csv` (not JSON). Multi-file Hevy/Strong headers merge. Complete notation uses the deterministic fast path; unresolved prose uses Apple Intelligence when available. N==1 → editable review; N>1 → Health-style batch list with per-row library / new / weak-match counts. Weak matches stay suggestions and default to create-new. Review shows rest, RPE, and notes before save. |
| `Intents/ReviewWorkoutTextIntent` + `ReviewWorkoutFileIntent` | Stages `PendingTextImport` and opens Add directly. If a draft already exists, the user chooses append, replace, or keep current. |

Provenance notes stay `"Imported from Hevy"` / `"Imported from Strong"` / `"Imported from Paste or Type"` / scanned.
User notes append after that (`Imported from Hevy. paused`). Identical text or CSV
identity re-imports stay unselected rather than duplicating. Re-scanning the same photo
skips; the scan review copy says so.

The deterministic parser also reads `RPE 8` / `rpe9` / `@RPE 8` on typed and scanned lines (not bare `@ 8`, which stays weight). Numbered session labels are titles, not exercises. Scan review can reorder exercises like Paste or Type. A blank RPE stays unrated. A blank rest value uses the exercise’s timer target.

Still out of scope: Share Extension, App Groups, a JSON workout schema, Foundation Models
as the session splitter, Garmin reverse-engineering, `ImportSource.hevy` / `.strong`.

---

## Privacy & security

- **Local-only.** The only network calls are Strava's OAuth/API requests; HealthKit is
  entirely on-device. Nothing is sent to Marble servers (there are none).
- **No credential storage.** For Strava we store only OAuth tokens (Keychain), never the
  password. For Garmin we never see credentials at all — Apple Health is the boundary.
- The privacy manifest (`marble/PrivacyInfo.xcprivacy`) declares no tracking and no data
  collection.

---

## Adding a source

1. Add a case to `ImportSource` (`Models/ImportedWorkout.swift`) with a display name + SF
   Symbol.
2. Implement `WorkoutImportProvider`. For an OAuth service, model it on `StravaProvider` /
   `StravaClient`; for a device/aggregator bridge, model it on `HealthKitWorkoutProvider`.
3. Map its activities to `WorkoutImportRecord` (a pure, unit-testable static function).
4. Add its route to the chooser and register its provider in `ImportView.default()`. For optional
   credentials, show the paths that work in the distributed build.
5. Add mapping tests next to the others in `Tests/Unit/ImportProviderMappingTests.swift`.

Dedup, persistence, selection UI, origin labeling, and the journal mapping all come for free
from the shared spine.

## Apple platform candidate (2026-11-11)

The platform branch shares workout commands across app, App Intents and the Watch
controller. All journal mutations save before timers, donations or system indexing.
Typed entities carry explicit units and sprint tenths; private entities require
authentication. Session repeats open editable review and do not bulk-write history.

Opt-in iPhone live Health tracking owns an HKWorkoutSession and live builder, with
pause/resume, recovery and stable journal-session sync identity. Historical export
uses the same identity to avoid duplicating native workouts; separate persisted
checkpoints allow retries after partial saves. Set RPE is not synthesized into workout
effort. Unclassified historical sessions export as Other with unknown location.
The Watch app controls the phone; it does not collect wrist HealthKit sensors.

The Share extension accepts bounded text, files and local image OCR. It stages up to
five items in the existing shared-keychain architecture; the containing app opens
review before any logging. Atomic slots and persistent keychain references keep a
stale review from deleting a replacement item. Production keychain ordering and
schema V6 remain unchanged; no App Group is introduced.

Dictation uses SpeechAnalyzer/SpeechTranscriber with local language assets and explicit
microphone permission. Captured text enters the same editable import review. Siri AI
preview skills are built separately and excluded from public targets. Current acceptance
limits and Apple references are in `APPLE_PLATFORM_IMPLEMENTATION.md`.
