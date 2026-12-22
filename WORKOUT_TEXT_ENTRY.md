# Add Workout: text fidelity and review

## Plans · called "Saved workouts" before 2.10

Open the bookmark on Add to find a workout or copy the formatting prompt for ChatGPT or Codex. Paste the result in an empty editor, select a UTF-8 text file with File, or review shared text in Shared Workouts. The following example produces four targets.

~~~text
Marble: Strength
Front squat | 1x5 | 20 kg | 60s | Warm-up
Front squat | 2x3 | 60 kg | 180s | Elbows up
Chin-up | 1x8 | BW | 90s | Steady descent
~~~

The first line names the workout. Subsequent lines give the movement, sets × reps, load, rest after each set and an optional cue. Use lb, kg or BW. Rest accepts whole seconds or minutes. Repeat rows for changing loads. The lower end of a range becomes the initial target and the entire range stays in the cue. Supply a concrete weight for percentage work. Target RPE belongs in the cue. Effort today starts unrated.

Markdown and tab-separated tables can start with an optional title and a heading row of Exercise, Sets × reps, Weight, Rest and optionally Cue. Keep the columns in this order. A malformed row stops review with its line number. The plan parser accepts up to 128,000 bytes, 100 sets per row and 500 sets per workout. Parsing stays on the phone. There is no account link or remote journal access.

Review plan opens an editable title and an ordered preview. Edit Text returns to the source. Save workout opens the reusable copy. Identical imports reuse a copy. A reviewed single note can also be saved for later. The normal completed-workout flow remains available for ordinary notes.

Saving creates only a library item. Start workout resolves movements against the exercise library, remembers the matches and creates fresh targets. Resume active workout returns to an existing session. Items are independent of sessions, including when removed. The training screen shows current and next targets, rest, position and actual count. Edits and RPE affect only the logged set. Only confirmed entries reach history.

The additive V9 schema includes SavedWorkout. Backup format 3 includes the library. With no library items, exports still use format 1 or 2 as appropriate. Restoring the same backup twice preserves saved workout IDs.

## Add and live training · 2.8 (100)

The editor groups File, Dictate and the system Paste action. Paste appears only when text is available. The app checks availability without reading clipboard contents. Exercise recognition stays local and runs after a typing pause. The preview shows up to eight recognized rows and four unresolved lines. Review remains the place to verify the complete workout.

Samples are practice data. Clear stores a single in-memory undo value with the example flag. Another nonempty note supersedes that value. Undo does not restore a parsed review, survive a relaunch or write a completed session. At accessibility sizes the heading shortens to Note or Sample and exposes that same text to accessibility services.

The target stays fixed when the lifter edits today's reps. For untimed work, the confirmation label and the write share the same resolved load, reps and distance. The progress bar represents plan position, including skipped targets. The logged count uses the active session's actual entries, including extra sets. Undo reverses the most recent plan action. A timed set still requires a fresh value. The next exercise preview omits timed metrics to avoid implying a rounded sprint time is exact.

Storage stays at V8. The review and confirmation designs use the existing draft, duplicate check, import ledger and workout transactions.

## Training directly from a note

On Add, review one workout note, then choose Train from this note. The session starts now, even when the note contains an earlier date. Planned weight, reps, distance, duration and notes stay available at the gym. Planned effort and time are displayed as targets. Confirming a timed set requires a time recorded today. Start and stop the stopwatch or enter the value manually. Skipping and undo update the plan without inflating history. Starting a plan creates neither a completed workout nor an import-ledger entry. Examples, unresolved text and multi-workout imports stay in review. Each unresolved line has a labelled multiline field for corrections, with Try again and Keep in workout notes below it.

## 2.8 review and next-session behavior

Review starts with weights, units and reps. Missing RPE stays unreported. The unit chooser handles weights interpreted differently under lb and kg defaults. A training example returns to the editor without creating journal, session or ledger rows. CSV review counts excluded warm-ups, unreadable rows and rounded ratings and requires acknowledgment before a write. The original input remains available during review. A recognized export with zero working sets stays out of the free-text parser. Re-import still uses the existing workout identity.

A same-day duplicate shows a warning beside the review summary and “Already in your log” on the save button. Change the date to record the same note on a different day.

After a save, View workout opens that session. Train this again creates a new active session with uncompleted targets. Log a completed copy reviews a historical copy before saving. Timed targets ask for today's measured time.

## September 5, 2026 implementation

An owner Notes paste exposed a data-loss bug: two count-only drills were rejected,
and two sets of each sprint became one. Build 67 must not be treated as acceptance
of this feature. The replacement is being validated; see RELEASE_HANDOFF.md for
the current release state, not historical App Store entries elsewhere.

The regression source is:

```text
9/4/26

Straight Leg Speed Bounds (2 sets)

Knee Drive Speed Bounds (2 sets)

Resistance Rope Sprint 2 sets , 50m each

Sprints , 2 sets , 50m each
```

Expected: September 4, 2026; four exercise blocks in that order; eight sets. The
first four sets have no inferred reps, weight, distance, or duration. The last four
have distance 50 metres each and no invented reps, weight, or duration. The first
movement is not the session title. Preview and recovery create no journal entries;
confirmation saves one completed session, and replay cannot duplicate it.

## Interpretation contract

- Parse CSV and clear notation locally before invoking Apple Intelligence. If parsing
  is complete, return it directly. Otherwise try one notation rewrite, parse it
  deterministically, and validate its claims against the source. Use structured
  extraction only if that rewrite has no usable grounded content. A partial grounded
  rewrite retains unresolved source for review rather than claiming completeness.
- Treat explicit set counts as counts, including parentheses, punctuation,
  number words, count-first phrases, and per-set distance/time specifications.
- Missing metrics stay nil. A count-only exercise offers optional reps for future
  editing; it does not require the person to fabricate them. No SwiftData schema
  change is needed for these values.
- Preserve units and the relationship between each set's load and reps, including
  small kilogram loads. Bound expansion before allocating set arrays.
- Keep planned, skipped, corrected, contradictory, or unsupported text reviewable.
  A total distance does not establish a distance for every effort. Existing rep-range
  interpretation uses the lower bound, with the written range retained in notes.
- Check model claims against the movement's source span and typed metrics. Numbers
  appearing elsewhere in a workout do not justify a value. Preserve trustworthy
  deterministic blocks, their order, and repeated movements.
- Keep generated per-set array positions; never shift invalid values or repeat the
  final array element to invent missing measurements. Respect preferred weight units.

## Review and persistence

Review begins with exercise/set totals and per-exercise summaries, followed by
editable title, date, exercises, and metrics. Original input remains expandable.
Native controls and a solid action area support light/dark and Dynamic Type.
History preserves the saved exercise and set order, including repeated movements.
Train this again starts an empty session with ordered targets. Log a completed
copy opens an editable review draft.

Unresolved text is not disposable. The person can retry an edited line or explicitly
keep it in workout notes. Saving a single workout or selected batch blocks while
unresolved lines remain. A partially successful retry does not erase the remainder
or append duplicate partial results. Stable line IDs preserve edits when other rows
are removed. Resolved notes and review corrections participate in draft recovery.

An unanswered RPE stays unrated. The exercise’s rest target supplies the timer
when a note omits rest. Earlier versions stored an 8 for some unanswered ratings,
so existing ratings are preserved. Missing primary metrics stay empty.

## Apple Intelligence boundaries

Availability, locale and the circuit breaker are checked on device first. Complete,
plausible notation (per `ModelEscalationPolicy`) skips the model entirely. The
notation rewrite runs first; structured extraction runs only when the rewrite yields
no source-grounded content. Each pass gets one fresh-session retry, and only for
transient failures (guardrail, refusal, rate limit, concurrent requests); missing
assets or unclassified errors stop model calls for 10 minutes. Cancellation is
checked between stages. A conservative 4,000 UTF-8 byte per-session input budget,
then a token count against the context window, reserves room for instructions,
schema, and output; oversized source falls back without truncation. CSV never goes
through the model.
No cloud model, account, external workout upload, or subscription was added.

Guided generation provides a structured response, not proof that its facts are
correct. Source grounding and explicit unresolved review remain necessary. Lexical
grounding is conservative; it cannot establish universal understanding of every
language, ambiguity, or prose format. Do not claim perfect accuracy from a corpus
pass, fallback result, or simulator run.

Design decisions follow Apple's guidance on
[guided generation](https://developer.apple.com/documentation/foundationmodels/generating-swift-data-structures-with-guided-generation),
[context management](https://developer.apple.com/documentation/foundationmodels/managing-the-context-window),
[input boundaries](https://developer.apple.com/documentation/foundationmodels/improving-the-safety-of-generative-model-output), and
[evaluation](https://developer.apple.com/documentation/foundationmodels/evaluating-prompts-to-measure-performance-and-improve-model-responses).
Keep implementation within the deployed iOS 26 SDK; newer documentation may describe
beta APIs that are not available here.

## Validation

`WorkoutNotesAcceptanceTests` checks the actual note through review, JSON recovery,
save, persisted values, and deduplication. Counted-note and independent held-out
tests cover punctuation, notes, units, repeated blocks, skipped/planned activity,
total distance, correction language, and long source. Arbiter and generated-value
tests check fabricated values and array alignment independently of the model.

Run `make unit`, `make ui`, `make audit`, and normal snapshot comparisons. Intentional
layout reference changes must be recorded via `make snapshot-record` and visually
reviewed. Live Foundation Models evaluation must report direct generation separately
from the fallback pipeline. Mac model results are not iPhone acceptance.

The final local unit run (`work/workout-all-unit-v4.log`) passed **920 tests with
five skips**. The real Mac model harness passed **11/11 final pipeline cases**
with strict checks for every set, movement order/identity, stated metrics and units,
and absent metrics remaining absent. Date cases also matched the expected source
day. This is the deterministic/rewrite/conditional-extraction pipeline, not a claim
that direct structured model generation passed: earlier direct-only checks failed.
The five initially held-out cases exposed defects before correction and are now
regression cases, not an unseen final test set. See the saved analysis
`outputs/marble-workout-ai-evaluation.md` and its source-hash/evidence links in the
coordinating workspace. The harness ran on macOS 26.6.2 with Foundation Models
available; it compiles feature sources with minimal dependency stubs.

Local Notes review/timing audits passed in light/dark at default and largest text.
The largest simulator size does not support the Dynamic Type audit category;
contrast, clipping and interaction checks remain active. Native scroll-induced
footer contrast reports require an independent fully-visible re-audit before being
resolved. Full snapshots, UI, migration and exact-source GitHub checks are release
gates; these local results do not establish an uploaded or device-accepted build.

The old aggregate live corpus threshold and first-set-only expectations are
historical diagnostics, not sufficient release evidence. Exact per-set/nil
acceptance checks and the physical-device workflow remain required.
