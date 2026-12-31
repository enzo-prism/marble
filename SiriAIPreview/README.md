# Siri AI developer preview

Updated December 31, 2026. Marble's public
configuration builds with stable Xcode 27.0 and deploys to iOS 26. Preview custom
tools require Xcode/iOS 27.3 and supported Apple Intelligence hardware.

Apple makes this preview available to development-signed installations and internal
TestFlight testers. External TestFlight and App Store installations do not receive
it. Do not describe these experimental capabilities as a public shipped feature.

Sources:
- [Preview availability](https://developer.apple.com/documentation/appintents/siri-ai-developer-preview)
- [Custom tools and entities](https://developer.apple.com/documentation/appintents/bringing-custom-actions-and-content-to-siri)
- [Compiled app skills](https://developer.apple.com/documentation/appintents/orchestrating-complex-actions-with-app-skills)
- [Siri evaluations](https://developer.apple.com/documentation/sirievaluations)
- [App Intents system-path testing](https://developer.apple.com/documentation/appintentstesting)

## Normal configuration

The release configuration does not define `SIRI_AI_PREVIEW` or include the skills
bundle. The normal App Intents expose complete set metrics, typed confirmed sets,
precise duration, corrections by stable set ID, actual workout lookup/open/repeat
review, and rest start/adjust/skip. Successful live logging shares persistence,
session attachment and rest policy with the UI. Repetition preserves sprint detail.

A workout-long ActivityKit card represents the real journal workout. Optional
HealthKit tracking owns genuine live sensor collection. `LongRunningIntent` is for
active computational work with progress; it is not a workout lifecycle mechanism.

## Ask Marble

Open Progress → Details → Ask Marble (waveform). The first answer uses a
recent weighted set and its actual rep count. With no history it opens the
weekly goal. Select a different question from the heading. The reader uses
the journal directly, including standalone and imported sets, and returns
a structured Training Answer. No new HealthKit or remote service is needed.

Ask Marble is the tenth built-in shortcut. Try “What is my one rep best on squat in Marble?” or “What was my most repeated exercise last month in Marble?” Include the app name. For other questions, say “Ask Marble about my training” and answer the prompt, type in Ask Marble, or use the question menu. The English question parser supports a finite set of patterns. Try “best squat for five reps”, “estimated max for squat”, “last time on bench press”, “how often did I squat last month?” or “top five exercises this year”. Each independent Siri invocation starts fresh. System conversational follow-ups are a separate preview test.

**In-app follow-ups.** After typing a supported question, use Change period or Follow up. Try “Squat 1RM” → “And for five last month?” → “First achieved”. Try “Top three leg lifts by volume last month” → “By days”. The current answer retains the matched lift ID or ranking scope. A new question or dismissal ends the context.

**Additional App Shortcut phrases** include “When did I last squat in Marble?”, “What is my estimated max on squat in Marble?”, “Which exercise had the most volume last month in Marble?” and “How many workouts did I finish last month in Marble?”. Count Completed Workouts uses the finished session’s local start date and counts multiple sessions on a single day. Standalone sets and active workouts contribute to training totals only.

**Result actions.** [Interactive snippets](https://developer.apple.com/documentation/AppIntents/displaying-static-and-interactive-snippets) can show View logged set and Review analysis for a source set, or Review analysis for a ranking. Opening the authenticated editor sends nothing. A missing source set must fail without expanding the selection.

Rank Exercises defaults to logged sets. Other metrics count distinct local training days, sum reps or sum weighted volume. Last month is the prior calendar month. Last 30 days includes today. A tie has no single winner. Get Training Totals scopes these metrics to one exercise, one category or the whole journal. Both actions use the same reader as Progress. For analysis outside Marble, see [ChatGPT setup](../INTEGRATIONS.md#analyze-with-chatgpt).

One variable
per phrase lets people supply an exercise or a count and answer a follow-up.
For a favorite, “What is my five rep bench press record in Marble?” uses one
combined preset. Up to eight distinct favorite lifts get six presets each.
A preset stores the filter and exercise ID. Every run reads the current result.
Actual phrasing and routing still require real device testing.

For other phrases, save a named shortcut using a Marble action. For example,
choose Check Last Exercise, select Bench Press and name the shortcut “Last
bench.” The Check Exercise Best action covers heaviest, most reps, reps at a
weight, usual range and estimated max. Other actions cover strength trend,
weekly goal, last training day by category, monthly summary, volume comparisons,
next planned set and sprint records.

- Exact, inclusive, minimum and per-count queries are distinct. For a custom
  exact count set equal limits. Each rep count lists up to twelve rows.
- Weights compare in kilograms. Answers preserve the winning unit and per-hand
  convention. Ties prefer more reps and then the latest occurrence. First
  achieved locates the earliest equivalent result in the selected window.
- Logged singles and estimates are separate. Only estimates have the 12-rep
  formula cap. A lookup can find a first set even before it earns a badge.
- Last time excludes an active workout. The all-time record can include a
  saved set in that workout. Comparisons use an equally long preceding window.
- These actions require authentication. Results omit journal notes, body
  measurements and Health samples. Opening a source uses its stable ID and
  shows an unavailable message if the entry has been removed.

## Reproducible development configuration

`build_preview.rb` creates an ignored `.MarbleSiriPreview.xcodeproj` alongside the
normal project. It enables preview annotations only in Debug, adds exactly one
skills bundle to the app resources, validates Apple's restricted skill format,
and checks for the compiled Metadata.appintents/Skills.skillsc file. It runs
Apple’s metadata analyzer on the resulting app. It refuses Xcode/SDKs older
than 27.3 and does not archive, upload or submit a public binary.

For an unsigned compile and metadata check, with Xcode 27.3 selected and
the Gemfile installed, run the following. No simulator is booted.

```sh
BUNDLE_GEMFILE=SiriAIPreview/Gemfile bundle exec ruby SiriAIPreview/build_preview.rb \
  simulator /absolute/path/to/preview-derived-data
```

With a supported Xcode selected and a physical iOS 27.3+ device:

```sh
BUNDLE_GEMFILE=SiriAIPreview/Gemfile bundle install
BUNDLE_GEMFILE=SiriAIPreview/Gemfile bundle exec ruby SiriAIPreview/build_preview.rb \
  DEVICE_UDID /absolute/path/to/preview-derived-data \
  CODE_SIGN_STYLE=Manual \
  MARBLE_BUNDLE_SUFFIX=.validation \
  MARBLE_DEVELOPMENT_PROFILE='Marble Validation Development 2026-11-11' \
  MARBLE_WIDGET_DEVELOPMENT_PROFILE='Marble Validation Widgets Development 2026-11-11' \
  MARBLE_SHARE_DEVELOPMENT_PROFILE='Marble Validation Share Development 2026-11-11' \
  MARBLE_WATCH_DEVELOPMENT_PROFILE='Marble Validation Watch Development 2026-11-11'
```

Use the matching profiles for the actual device. Check the generated project's
resource type in Xcode if a changed beta no longer recognizes the bundle. A raw
copy of SKILL.md files is not evidence that Apple compiled or indexed app skills.

## Acceptance

`conversations.json` specifies the conversational corpus and exact data assertions.
The unsigned 27.3 preview build and compiled skills have been verified.
The manifest is scenario data. The device-only test
`AppIntentSystemPathUITests/testSiriRepRecordFollowUp` uses SiriEvaluations
to check the exact record, a follow-up range, the chosen action and bundle,
and an unchanged set count. It requires both `MARBLE_SYSTEM_INTENTS=1` and
`MARBLE_SIRI_EVALUATIONS=1` in the UI runner, an isolated development-signed
Marble Validation installation and an eligible physical device on iOS 27.3+.
Never enable it against a personal journal. A compile check cannot establish
whether a device will route the phrase or produce the expected reply.

Before enabling the preview for internal distribution:

1. Build with the actual 27.3 SDK and verify compiled skills in the resulting app.
2. Run Integration Advisor, including tool conformance interactions with
   `PredictableIntent`, `UndoableIntent` and `LiveActivityIntent`.
3. Implement/run the scenario corpus through the installed beta's SiriEvaluations
   API. Check the saved journal after every turn, including failure/ambiguity cases.
4. Run each scenario repeatedly, with the app foregrounded, backgrounded with its
   name in the request, and with its workout Live Activity active.
5. Verify explicit authentication, unit conversion, tenths precision, corrections,
   deleted entities, and zero writes before a bulk workout's editable review.
6. Review privacy wording: on-device workout parsing and dictation are local;
   Siri is an Apple system service and may process the exposed data using Apple's
   infrastructure. Avoid extending Marble's local-processing promise to Siri.

App skills guide selection and conversation. Bounds, persistence, stable identity,
unit conversion and review requirements belong in code and tests.
