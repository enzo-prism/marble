# Marble Release Handoff

## Training follow-ups · 2.10 (118) · December 31, 2026

[Build 118 in TestFlight](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/9de11e64-427b-467b-8899-1baafae2f040) is valid and in internal testing with test group A. Apple reported no other groups. The en-US notes matched the repository. Strict validation returned zero errors, warnings or blockers. No external beta or App Store submission was made.

The Xcode 27.0 archive used [63114ba](https://github.com/enzo-prism/marble/commit/63114ba293fd9467fd5544cdfe91d9953dae6eb4). The exported IPA SHA-256 is `11004af1909f546bf006edfca7f43698833dbf1c87d9747b90a0a21db8d8bbb6`. The four bundle signatures and versions, private action authentication and 19 Ask Marble phrase templates were verified in the IPA. The test setup action and preview skills were absent. [ef557e8](https://github.com/enzo-prism/marble/commit/ef557e82bdbfe12d929a544adaf6f96ae6c233aa) scopes the privacy assertion to the review sheet because the underlying Progress view remains in the accessibility tree. It changes no app code.

[Ask Marble](SiriAIPreview/README.md#ask-marble) can refine a typed question, rank by category and metric, and count completed workouts separately from days with sets. The [ChatGPT review](INTEGRATIONS.md#analyze-with-chatgpt) preserves relevant filters and offers weekly totals and local exercise keys. No ongoing access is granted.

Using Xcode 27.3 and iOS 27.2 simulators, 1,191 unit tests passed and 10 skipped. All ten Progress snapshot tests, six focused UI and accessibility checks, and four release metadata checks passed. The four installed-app tests passed after registration on a fresh simulator and again after installing the 118 validation app over 117. Earlier attempts saw stale or missing system metadata. See [registration diagnostics](TESTING.md#installed-app-registration-on-ios-272-simulators). The validation build uses isolated fixtures, separate from the signed IPA.

The broad accessibility suite passed 17 checks and skipped two unsupported Dynamic Type audits. Two broader UI checks needed test changes. The Journal test tapped a number key through a covered footer. The corrected test uses the keyboard action and checks the exact receipt. The rest test now logs a prior set before repeating it. Both tests and the companion timer check passed together on rerun.

**Open issue outside Ask Marble.** On 117 and 118, when the latest entry is future-dated, Log Again creates a set at the current time and starts rest. The future entry stays first and the card does not show Undo for the newly logged set. Reproduce with the populated fixture before its 6:40 p.m. entry and the live clock. Confirm the saved set before repeating. The revised rest test covers chronological logging only. No product change was made for the future-date case.

The developer preview compiled with 25 tools. Integration Advisor still flags parameter counts for Log Set and Correct Logged Set and the stored Bar case. Physical Siri recognition, system-level conversational follow-ups, ChatGPT paste or attachment and the Extension Model remain unverified. No private journal was used.

## Ask Marble · 2.10 (117) · December 30, 2026

[Build 117 in TestFlight](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/b5d61c14-c477-4bd7-8dcd-ed03a48f74c2) is valid and in internal testing with test group A. The en-US notes match the repository. Strict TestFlight validation found zero errors, warnings or blockers. The signed archive used Xcode 27.0 and [main at e97deed](https://github.com/enzo-prism/marble/commit/e97deed49c02f67c8cf47ba6356b3f66dad6ed2d). The IPA SHA-256 is `7c5163f3ccca39d802dde6396aeeb3cb2bf117fb998bca86fd48eaf104dba8f2`. The four signatures, versions, private action authentication, both requested Siri phrases and absence of preview skills and test fixtures were verified in the exported app.

[Ask Marble](SiriAIPreview/README.md#ask-marble) answers questions about training in Progress, Shortcuts and Siri. The [ChatGPT handoff](INTEGRATIONS.md#analyze-with-chatgpt) uses a reviewed snapshot or a confirmed shortcut. The app has no persistent ChatGPT account link. Eligible users can connect Apple Health separately for workout summaries.

Local verification used Xcode 27.3 and iOS 27.2. Of 1,195 unit tests, 1,185 passed and 10 skipped. All 10 Progress snapshot cases, six focused UI checks and four installed-app intent tests passed. The validation app returned the exact squat single, the previous calendar month's leader and the logged set behind a record without creating another set.

The broader accessibility run passed 16 of 19 cases, with two unsupported Dynamic Type audits skipped. The remaining largest-text workout review case also failed on build 116. The test reversed its scroll before reaching Original text, and the image crop was too tight for Vision’s estimated bounds on Include Time. After adjusting the test scroll and the pixels captured around the labels, the unchanged recognition and bounds checks passed in both appearances on a focused rerun. This follow-up changes only tests and release documentation.

The separate Siri AI preview compiled. Integration Advisor flagged parameter counts on Check Rep Record, Log Set and Correct Logged Set and ambiguity in the Bar category. Physical Siri recognition, conversational follow-ups, real ChatGPT paste and file upload, and Extension Model execution remain unverified. No personal data was sent during testing.

## Progress overview quotes · 2.10 (116) · December 30, 2026

[Build 116](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/57660451-ced3-439f-9dee-2dccfb539eda) shipped internally from [5626b51](https://github.com/enzo-prism/marble/commit/5626b510de210b434c71c66643f743001882d5bb). It excluded Emily Dickinson from the Progress overview and kept the Daily Highlights catalog. Build 117 includes the change. Neither delivery changed the public App Store release.

## Training quotes · 2.10 (115) · December 29, 2026

[Build 115 in TestFlight](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/9b976e38-b535-43ca-9820-dd2c2a385ac7) is valid and in internal testing with test group A. The en-US notes match the repository. Strict validation found no errors, warnings or blockers. The release archive came from [main at e4dd4ac](https://github.com/enzo-prism/marble/commit/e4dd4acfe63f8790a9bb91680ec5a7233be86305). The exported IPA SHA-256 is `7596e51a83a29467c3fd45691bc356468f64c0153b4cf59a8a884a81188bee16`. All four signatures and versions passed verification, as did authentication for the private workout actions.

Progress and Daily Highlights share 50 new [training quotes](ATHLETE_QUOTES.md#training-quotes--build-115) from 29 people. Four previous quotes were removed. All 50 new IDs are present in the signed app. Even in Bold Text at 18 points, all 50 fit the 288-point overview. Snapshots use the first fitting quote to avoid changing the selected line whenever the catalog grows. The app still shuffles on launch and rotates every 12 seconds.

On iOS 27.2, 1,160 unit tests passed and 10 were skipped. Three Progress snapshot cases passed on iPhone 17 with Xcode 27.0 and 27.3. Seven focused UI and accessibility checks passed. On an additional iPhone 17e simulator, the same 16 snapshot variants differed from the reference images on builds 114 and 115. The overview accessibility audit, empty state and tap/swipe tests all passed there. The reference images were left unchanged. Physical device checks remain pending. This internal build leaves the public release unchanged.

## Today’s PRs on Progress · 2.10 (114) · December 28, 2026

[Build 114 in TestFlight](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/706619d2-c090-48d1-bc73-a2b9f42e36c2) is valid and in internal testing with test group A. The en-US notes match the repository. Strict validation reported zero errors and warnings. The signed archive came from [commit 64c9247](https://github.com/enzo-prism/marble/commit/64c9247dfc06afff5721ff49bec5373aa8ba0606) on main. The IPA SHA-256 is `dc0b0077b357bc4808407fa50bd8b75e149517d2c5e30b27477412298aba220e`. The iPhone app, Watch app, widget and Share extension passed signature and version checks. The exported private workout actions passed authentication checks.

The Progress overview marks an exercise with a small confetti PR badge for the local day when it earns a weight or rep record in the journal. The weight and date still describe the heaviest set. First sets and ties earn no badge.

Local checks passed on iOS 27.2 with 1,159 unit tests passing and 10 skipped, both overview snapshot cases, and six focused UI checks including light and dark accessibility audits. The UI checks used Xcode 27.3. The release archive used Xcode 27.0. The pinned iOS 27.0 runtime was unavailable for the full audit suite. Physical iPhone testing is pending. This internal build leaves the public release unchanged.

## Personal best dates · 2.10 (113) · December 26, 2026

[Build 113 in TestFlight](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/69b586c8-7f34-4bba-b03f-27eb152545f1) is valid and available to internal test group A. The en-US notes match the repository. Strict TestFlight validation reported zero errors, warnings or blocking issues. The release archive came from [commit f93cfbd](https://github.com/enzo-prism/marble/commit/f93cfbd867eb51c03aff59a8f08aed377c3c3e6a). The IPA SHA-256 is `104494bbda27247104aeeeba25f4d3896ec7dc0fe436986136da1a38571c5003`. The app, Watch app, widget and Share extension passed signature and version checks. The exported private workout actions passed authentication checks.

Progress shows the date beneath each best weight and adds the year for older records. The date comes from the same set as the weight. At equal weights, more reps win and the most recent set breaks a remaining tie. The overview keeps its rotating quote and the exercise history links.

The unit run passed 1,156 tests with 10 skips and zero failures. Both Progress overview snapshot cases passed. All six focused interface checks passed on iOS 27.2, including the light and dark accessibility audits. The pinned iOS 27.0 runtime was unavailable locally for the full interface and accessibility suites. Physical iPhone testing is pending. This internal update leaves the public app and production branch unchanged.

## Progress and set logging · 2.10 (112) · December 26, 2026

[Build 112 in TestFlight](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/0ac61898-6be5-4d75-9965-535d21eacbf6) is valid and available to internal test group A. The en-US notes match the repository. Strict TestFlight validation returned zero errors, warnings or blocking issues. The signed build came from local commit `a7f2546bed0c2324fae3a49312d38c09fad17463` on `codex/marble-haptics`. The IPA SHA-256 is `356d3dff91dacf6f7b4d28975b8e7a2eb0234c3c8659c8e256ca9f0e2914ca7e`. The iPhone app, Watch app, widget and Share extension passed signature and version checks. The exported private workout actions passed authentication checks.

This build retains the haptics from [build 111](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/d40d6432-b263-47b7-82ba-0165656382bc). Progress keeps automatically rotating quotes under the records and moves supporting detail off the overview. The logger keeps numbers and units together, adapts presets to the available width and gives long exercise names more room at large text sizes.

Before the version bump, 1,155 unit tests passed with 10 skips and 19 selected snapshot tests passed. Focused UI and accessibility checks passed on the available iOS 27.2 runtime. The complete UI and audit suites were not run on the pinned runtime. Physical iPhone testing is pending. No external beta, App Store submission or production branch change.

## Clearer logging and live workouts · 2.10 (110) · December 22, 2026

[Build 110 in TestFlight](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/929be292-73f2-4296-bb12-fc468bdae76f) is valid and available to internal test group A. The en-US notes match the repository. Strict validation returned zero errors, warnings and blocking issues. The signed source is `6ec6b7c0221bde734e98f3375ca6b39c343dad70` on main. The IPA SHA-256 is `ff8315a6b8728de4716c7b4640da9fc008ce05bcdedfaa60c37276b928af124f`. The iPhone app, Watch app, widget and Share extension passed signature and version checks.

This build comes from [PR 68](https://github.com/enzo-prism/marble/pull/68). It also brought 2.9 (109) to main, which was in TestFlight but had not been merged. No App Store submission and no change to the prod branch. The public app stays on 2.7.1 (92).

Tapping a logged set now opens it for editing. Repeat is a separate button with Undo beside it. The weekly plan can hold targets such as 3 × 8, and a live workout counts progress against them. The logger has one button for each save. Log groups sets by workout and exercise. A record needs an earlier result to beat. Progress rows open an exercise’s history. Finishing shows time, sets, volume and records.

Schema V11 adds `PlannedSetTarget`. Backup format is 5, and older backups still restore. No shipped entity changed. Simulator upgrades from 109 and from the public build 92 kept every logged set, its workout and exercise links, and every planned set. Photos, supplement entries, sprint details, body metrics and imported workouts had no rows in that test data. Saved workouts and training plans were also empty in the upgrade from 109.

The full unit run passed 1,152 of 1,162 tests with ten skipped and none failed. Later commits changed tests and docs only. The interface test classes touched by this work passed across several runs, most of them on earlier commits of this branch. All 380 changed or new reference screens were recorded and compared with the old ones. The main default-text accessibility audit passed.

Moving the date below the exercises in note review changed where Apple’s audit scrolls. Its contrast check can stall there while the app is idle, so the test retries from a nearby position with every control still visible. Predicted clipping is cleared only after the full label is read from the screen. Stalled audits can leave `testmanagerd` busy in the simulator. Restart it before a rerun.

Known limits: the Undo notice briefly covers part of Repeat. On iPhone SE at the largest text size, the pinned Log a set button covers part of the content behind it. The iPad reference screens at that size show a band across the toolbar that does not appear in the running app. Physical iPhone, Watch and VoiceOver checks are still needed before any public submission. Use [the phone checklist](TESTING.md).

## Set logging · 2.8 (108) · December 15, 2026

Internal phone-test candidate based on 107. No change to the production branch, public submission, SwiftData schema or backup format. See [the phone checklist](TESTING.md) for the tactile and VoiceOver pass. Device feedback and any change in how many sets people log remain unmeasured.

In build 107, the medium sheet put two history cards ahead of editable measurements. The small-screen baseline showed neither weight nor reps on first open. In build 108 both are visible at standard size. The primary action stays at the bottom. Load increments use 5 lb or 2.5 kg in the displayed units. Reps move one at a time, including beyond the slider range. A 600 ms guard rejects rapid repeat saves while leaving editing available.

The previous set and automatic rest pattern in [Hevy](https://www.hevyapp.com/hevy-tutorial/) and the [rest timer in Strong](https://help.strongapp.io/article/229-my-first-workout) informed the repeat flow. Marble keeps the just-saved result separate from editable numbers for the next set. The checkmark and rest countdown share the same area as Undo. This follows Apple’s guidance on [inline feedback](https://developer.apple.com/design/human-interface-guidelines/feedback) and [brief motion](https://developer.apple.com/design/human-interface-guidelines/motion). Each adjustment has a [44-point target](https://developer.apple.com/design/human-interface-guidelines/buttons). A regular save gets one impact and a personal record gets the system success pattern, following Apple’s guidance on [repeated haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics).

Keep the record card value-based. Undo exposed a SwiftData crash when a list cell tried to read a deleted record’s weight unit. The regression test runs four record-and-undo cycles, then checks the one surviving journal ID. Two consecutive simulator runs passed. Logging from the keyboard and undoing the only set in the journal also passed twice after guarding outgoing journal rows against detached models. Live saves take their timestamp when tapped so a long rest does not make the next entry appear historical. A time explicitly chosen in Details stays fixed.

## Workout review accessibility — 2.8 (106) · December 13, 2026

Build 106 supersedes 105 as the public release candidate. Main and prod reached 79e9936 after the original TestFlight handoff. The [build 105 CI run](https://github.com/enzo-prism/marble/actions/runs/49154835777) lost the Include Time switch in review and failed the largest-text picker test. The saved plan test timed out on one runner. It passed locally on both builds. The Air simulator also reported clipping on Save workout. The button title now wraps independently of the bookmark. The tests account for offscreen rows and measure the actual title when the system reports a contrast issue.

The build 106 unit run passed 1,128 tests with ten skips. All ten workout editor snapshots matched without recording new references. The focused review audit passed on iPhone 17 and iPhone Air, and the largest-text date, draft resume and time test passed on iPhone 17. These checks do not constitute release evidence. Verify the clean release manifest, upload receipt and owner’s physical iPhone signoff for the same commit and build before staging. Use [the saved workouts checklist](TESTING.md) for the device pass. Public distribution remains on 2.7.1 (92) at preparation.

## Saved workouts — 2.8 (105) · December 13, 2026

[Build 105 in TestFlight](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/31d85279-278f-4d9d-9f87-1c52d25b551e) is valid and in internal testing for test group A. The en-US notes match the repository. Strict validation returned zero errors, warnings and blocking issues. The signed source on `release/2.8-105` is `160e589c2b9bca2a134d299c0661fb3ded5f1b57`. The IPA SHA-256 is `71a2c03ccb5bfe99828cf048dbf18ebad8dd53ea0991cd36b922a91b336037c1`. The Mac used its existing local distribution profiles through an external build configuration. The iPhone, Watch, Share and widget signatures and versions passed verification.

The bookmark on Add opens Saved workouts and Copy workout prompt. Paste, File and shared text use [the documented plan format](WORKOUT_TEXT_ENTRY.md). Review and save happen on device. Active targets are separate from logged entries. Each confirmation records actual values and optional RPE in the existing journal. Saved workouts use additive schema V9 and backup format 3. Older backups still restore.

The final unit run had 1,128 passes and ten skips. All 72 snapshot cases passed across runs on the pinned iPhone 17, with all ten composer cases passing together on the final app source. The end-to-end simulator flow verified saving and reopening, edited reps and load, effort, rest, skipping, finishing and actual History. A populated V8 upgrade, repeated backup restore and a 26-set import passed. The saved workout accessibility audit passed in light and dark appearances. The full default-text audit and the focused review and set-entry reruns passed. Two audit cases skipped because the runtime did not support that Dynamic Type audit. The largest-text review and set-entry tests passed separately.

The [full release checks](https://github.com/enzo-prism/marble/actions/runs/49154842017) and [CI](https://github.com/enzo-prism/marble/actions/runs/49154835777) were running at handoff. Verify those results and complete [iPhone and VoiceOver acceptance](TESTING.md) before any public submission. This delivery changed main and internal TestFlight only. The production branch and public app were left alone.

## SF Pro and Dynamic Type — 2.8 (104) · December 11, 2026

[Build 104 in TestFlight](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/597a223a-647d-4fe7-9830-107a2a06fdcb) is valid and available to internal test group A. The en-US notes match the repository. Strict validation reported no issues. The source commit for the signed build on `release/2.8-104` is `f3b84576e61de0f25f73c5a77a676ed931cd19b4`. The IPA SHA-256 is `8554afdc1c53f7cb10bb93b42f031cdfff58fc08f0b0b8c6a04583f8600ec8d6`. The app, watch app and extensions passed signature and version checks.

Marble uses the native system face throughout. Standard body text and row titles start at 15 pt, supporting labels at 13 pt and captions at 12 pt. The quote uses SF Pro Italic, and Progress numbers use the same family. The History row stacks at XX Large. The workout review summary keeps a 17 pt heading for contrast. Watch and system controls retain platform sizing.

The final unit run passed 1,121 tests with ten skips. All 69 snapshot cases passed before the final Review and History changes. After those changes, all seven Composer cases and all four History cases passed again, with History isolated at standard and maximum size. The refresh changed 510 of 550 reference images. Nine distinct focused UI tests passed across the runs. The first Review contrast measurement was 2.65 to 1 in light mode. With the stronger summary heading the same test measured 21 to 1 in light mode and 17 to 1 in dark mode. The full local audit ran out of disk space during compilation. The focused reruns covered Add and Progress accessibility, review contrast, larger text, navigation, and quote gestures. The complete audit remains part of the release workflow.

The prod branch remains at build 101 and the public app remains on 2.7.1 (92). Check the [full release run](https://github.com/enzo-prism/marble/actions/runs/48945491041) and complete [physical iPhone and VoiceOver acceptance](TESTING.md) before public submission.

## Progress overview refinement — 2.8 (103) · December 11, 2026

[Build 103 in TestFlight](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/f0f5adf3-aef4-4782-9343-67fc09546e8c) is valid and available to internal test group A. The en-US notes match the repository. Strict validation reported no issues. The source commit for the signed build on `release/2.8-103` is `e96b76f5e17f0fa5af7f84a3b0bd967c35bffa96`. The exported IPA has SHA-256 `c3bc249afcde07cd1bdbe80f52740e8e68cf3ed0ad6f3d1a2df765bfae568ec6`. The iPhone app, Watch app, Share extension and widget passed signature and version checks.

The top five remain in lifetime set-count order. Spacing replaces the numbered column and dividers. Exercise names and best weights share a baseline, with dates directly below their weights. With larger text, records move below the exercise. Each accessibility label preserves the rank. Details, quote rotation and record calculations are unchanged.

Local checks passed with 1,120 unit tests and ten skips, ten Progress snapshot tests and five focused UI tests. These included native light and dark accessibility audits, the largest text size, an empty history, quote gestures, the first row’s accessible rank and a round trip to Details. Only the 24 populated and empty overview baselines changed.

The requested destinations were main and internal TestFlight. The prod branch remains on 101 and the public App Store remains on 2.7.1 (92). Check the [full release run](https://github.com/enzo-prism/marble/actions/runs/48942653994) and complete [physical iPhone and VoiceOver acceptance](TESTING.md) before public submission.

## Progress typography and spacing — 2.8 (102) · December 11, 2026

[Build 102 in TestFlight](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/0bf2d4b7-9e41-47df-8397-322f519d2437) is valid and available to internal test group A. The en-US notes match the repository. Strict validation reported no issues. The source commit for the signed build on `release/2.8-102` is `63cafa52499f791ef601e90cf5e8191b0fedcb80`. The exported IPA has SHA-256 `e430c45c9ddc382fa34b69043da5dba706db707371cd6dbe545e3e16e06ef257`. The iPhone app, Watch app, Share extension and widget passed signature and version checks.

The Progress overview gives long exercise names more space by removing the inset card. A single column heading labels the dated personal bests. Larger text moves the record below the name, and each accessible row still includes “Personal best”. The rotating quote uses a scaled italic serif. Lifetime rankings, Details, storage and quote timing are unchanged.

The build passed 1,120 unit tests with ten skips, ten Progress snapshot cases and five focused UI tests. Checks covered light and dark accessibility audits, the maximum text setting, an empty history, manual quote navigation and the round trip to Details. The simulator rendered the same compact and regular layouts with long names and different text sizes. The 24 refreshed baselines are limited to the populated and empty overview.

The requested destinations were main and internal TestFlight. The prod branch remains on 101 and the public App Store remains on 2.7.1 (92). Check the [full release run](https://github.com/enzo-prism/marble/actions/runs/48940945996) and complete [physical iPhone and VoiceOver acceptance](TESTING.md) before public submission.

## Progress overview — 2.8 (101) · December 11, 2026

[Build 101 in TestFlight](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/3c3b193d-56b3-4973-8037-271ede0e285f) is valid and available to internal test group A. The en-US notes match the repository. Strict TestFlight validation found zero issues. The signed source is `ef14918a1cc7327d9d06ea6761c589ee3aae3c9c` on `release/2.8-101`. The exported IPA has SHA-256 `d413519065fa746ebbbf5a0d601028a12a2c327d6e1e157981b50bf5385001b9`. The iPhone app, Watch app, widget and Share extension passed signature and build checks.

Keep the overview to Top Exercises, one rotating quote and one Details button. The five most logged eligible movements keep their lifetime PB weights, units and dates. The first-set comparison moved to Training in Details so a timed workout can no longer push the ranking down. The storage format remains V8.

The final source passed 1,120 unit tests with ten skips and all ten Progress snapshot tests. Simulator checks covered five ranked rows, the return from Details, an empty log, maximum text size, manual quote changes and accessibility in both appearances. One repeat audit timed out waiting for the ranking on launch. The isolated rerun passed. The simulator had opened on Add. The follow-up tests now tap Progress explicitly and passed for both appearances and an empty history. The quote advanced on an animated demo launch and stayed fixed with Reduce Motion.

Before public submission, check the [complete release run](https://github.com/enzo-prism/marble/actions/runs/48938899098) and record [physical iPhone and VoiceOver acceptance](TESTING.md) for this exact source. The public App Store remains on 2.7.1 (92).

## Workout notes and live training — 2.8 (100) · December 11, 2026

[Build 100 in TestFlight](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/3dc522b6-bdfc-47c6-baa8-e2b2991a07e5) is valid and available to internal group A. Strict TestFlight validation reported zero issues. The en-US tester notes match the repository. The frozen source at `release/2.8-100` is `60c25ed4770428680bfeeb02218ce0e408623a55`. The exported IPA has SHA-256 `68343379fed24ce7e5ebc2093ae34b1f268702ed9bff3805eb02d0ae6a6ad628`. The iPhone and Watch apps, widget and Share extension passed signature and version checks. Build 99 was reserved on a separate release branch.

Review shows the interpreted sets before asking whether to train or save. During a session the log button reflects edited values while the target stays visible. Finishing deletes a transient plan, so the session controls receive only its state. This fixed a simulator crash during the exit animation. The storage format remains V8.

The signed source passed 1,118 unit tests with ten skips, plus the eight snapshot cases covering Add and the workout composer. All 12 targeted simulator checks passed on iPhone 17 with iOS 27.0. They covered native Add audits in light and dark, the largest text setting, review contrast, clear and undo, sample isolation, changing a duplicate’s date, manual and accessory entry, training directly from notes, repeating a workout and timed sets. The review summary measured 21:1 contrast in light mode and 17:1 in dark mode. History held one seven-rep set after two skips, and two confirmed sets after a repeat with a six-rep edit.

[Full release checks](https://github.com/enzo-prism/marble/actions/runs/48873425622) track the five automated gates for this source. Before public submission, verify the complete results and record physical iPhone acceptance against this exact build using [the test plan](TESTING.md). The public App Store remains on 2.7.1 (92).

## Duplicate review on compact iPhones — 2.8 (98)

[Build 98 in TestFlight](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/3d3e9657-8194-4b4c-9628-8767d1d59418) is valid and available to internal group A. App Store Connect returned zero strict TestFlight validation issues. The en-US beta notes match the repository. The signed source, `e36ca1f0264f63d4333772588f7574813825feb1`, is on `release/2.8-98`. The uploaded IPA has SHA-256 `65aaa3d31f293f22c28432fdb2ca8bcba07f1d427bf349dca4f4edc7657bfc3d`.

The unit run passed with 1,118 passes and ten skips. On iPhone 17, the same-day duplicate and changed-date flow passed, along with training directly from a note and recording only the performed set. Supplementary checks on the same app source positioned the rest value below the pinned header on iPhone 17 Pro Max and explicitly set the widget baselines to their reference text size. All ten supplementary tests passed. The changes after the signed release ref affect tests and this document. [Full release checks](https://github.com/enzo-prism/marble/actions/runs/48757624836) and build 98 physical iPhone acceptance govern submission. The public version at upload was 2.7.1 (92).

Reviewing the same note twice on the same day shows the existing journal entry warning beside the workout summary. The save control reads “Already in your log.” Changing the training date rechecks the note and allows a new entry on that date. Same-day duplicate protection and the V8 storage schema carry forward.

## History review at largest text — 2.8 (97)

[Build 97](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/aa2d269c-fa16-4176-bc1d-258ca93ebeb4) is valid and in internal TestFlight group A. The en-US tester instructions match the repository and strict TestFlight validation reported zero issues. The signed source is `485f7030759f8ed749a6b38740f5992ad194caae` on `release/2.8-97`. The IPA SHA-256 is `b0d3e541361368e30acc24c7dabcab7e43fb131aaac4dceefde8432ac1c81841`. The four archived targets report 2.8 (97).

The exact-source unit gate passed with 1,118 passes and ten skips. The default-size workout review audit on iPhone 17 Pro Max passed in light and dark appearances. Across the final app changes, 1,183 unit and snapshot tests passed with ten skips. One exercise summary occupied a 400-by-52-point accessibility row. The rendered words in the captured light-mode screenshot measured 21:1. The contrast check now recognizes the words and checks each line when the row includes excess whitespace. The [complete release checks](https://github.com/enzo-prism/marble/actions/runs/48749507754) and physical iPhone acceptance apply to this source and build. The public release at upload was 2.7.1 (92).

The largest-text repeat test checks the sheet’s visible two-exercise, four-set review, scrolls to the editable title and requires that field to be reachable before saving. At this text size the summaries fill the first screen. Unrecognized note lines use a labelled, multiline correction field with a minimum 44-point hit target. Exercise names also wrap at large text sizes. A count-only exercise shows “Reps unspecified” followed by its set count. The review audit repositions identified text into the visible list before measuring its rendered contrast against the 4.5:1 threshold. Build 97 keeps the V8 storage schema.

## Verification follow-up — 2.8 (96)

[Build 96](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/ed02153e-f75f-4206-967f-380ec3e6ad9f) is valid, has verified en-US tester notes and is available to internal TestFlight group A. Strict TestFlight validation returned zero issues. The signed release source is `857ab5a0478aa986afd95c9ca7ce1d6aef3b5a46` on `release/2.8-96`. The uploaded IPA SHA-256 is `04f1957479d860dbfec4cd264b75228c6b0f35a0af6710ae2a3f639b8f055f98`.

All 65 non-History snapshot cases passed. The two separate History runs passed at default and largest text sizes. The three review accessibility cases passed. The exact-source unit gate passed. [Candidate checks](https://github.com/enzo-prism/marble/actions/runs/48737523306) track the complete suite. Public submission requires build 96 physical acceptance and the verified full gate manifest. The public version at upload was 2.7.1 (92).

Build 96 carries forward the build 95 app behavior and V8 storage format. The review summary now has a separate screenshot contrast test at default text size in both appearances. On iPhone 17 its rendered label measured 21:1 in light mode and 17:1 in dark mode. The native audit can scroll that label behind navigation, so the test repositions and measures the visible text whenever iOS flags it. The default Add tab reference now covers the shipped workout-note heading.

## Train from a note — 2.8 (95)

[Build 95](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/1981a56a-636c-4e7a-97d5-a17a86a18755) is valid and in internal TestFlight group A. The signed app, Watch app, widget and Share extension all report 2.8 (95). The release source is `b91a51ea4465c1057a6f43bc688cf74ba7535447` on `release/2.8-95`. The uploaded IPA has SHA-256 `1130c02da7c5e88ea9cd4a57eda88558725405fc80862950d7527c469a1deb24`. Apple’s strict TestFlight check returned zero issues after tester notes were verified.

The App Store 2.8 draft has revised metadata, reviewer instructions and three new iPhone screenshots. All three checksums matched the local assets, and five earlier iPhone screenshots kept their original placement IDs. Public production was 2.7.1 (92) at this verification. [Release checks](https://github.com/enzo-prism/marble/actions/runs/48731939754) and physical acceptance govern submission.

On Add, review “Bench Press 3x8 @ 135 lb” and choose Train from this note. Reduce the first set to seven reps, confirm it, skip the next two and finish. History should contain one seven-rep set. For “Plank 3x45s”, confirm becomes available after entering or timing today’s effort. Backup and restore preserve pending targets. Restoring an older backup after finishing preserves the completed state.

The build 95 simulator run covering the unit suite and timed note flow passed 1,119 tests with 10 skips. The Pro Max tested direct note training and the largest-text review. The three-set note in the test fixture ended with one confirmed seven-rep set. The upgrade from internal 94 preserved the original store identity, its seeded workout and all 40 exercises.

Build 95 introduces SwiftData V8. The release migration matrix includes internal build 94 and the public build 92 store. Use the build 95 release ref, upload receipt, gate manifest and physical-device acceptance record for production.


## 2.8 (94) — internal TestFlight, December 10, 2026

The frozen source is `release/2.8-94` at `4e3a1b63ad5af5ec29d80e52fa91d732074a38e1`. [Build 94 in App Store Connect](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/9a7b1ae5-542f-4dd1-99b5-2e3594f960c7) is valid and in internal testing with test group A. The en-US tester notes match the repository. The release Mac signed the iPhone, Widgets, Share and Watch targets with its existing distribution certificate. The signed IPA and build-specific receipt live in the December 10 task directory under `sign-build94/` and `marble/.asc/artifacts/upload-receipts/`, respectively.

The local unit and workout-journey run completed with 1,117 passes, ten skips and zero failures. The final four focused checks passed. Installing the candidate over public build 92 preserved the store identity, all 40 exercises, and the migration probe’s workout. The exact-source unit gate also passed. The complete checks are running in `candidate-evidence/` under the December 10 task directory. [Hosted release checks](https://github.com/enzo-prism/marble/actions/runs/48724557470) target the same SHA.

The US version 2.8 draft has verified metadata, App Review instructions and eight iPhone screenshots. The first three show entry, review and live training. The last five retain their previous asset IDs. The iPad and Watch sets carried forward. Public production is 2.7.1 (92). Build attachment, App Review submission and release await five passing gates and the physical-device signoff for build 94 described in CLOUD_RELEASE.md. The draft readiness check reports only the missing build attachment. If the ASC CLI’s stage dry run reports that error before attachment, verify the candidate, build and upload receipt first, attach this exact build to version `d3e6d9bf-f73a-4e3c-af64-fef4afeaf4ce`, and rerun strict staging validation.

## Workout imports — 2.7.1 (93), internal TestFlight (2026-11-29)

Build 93 adds dedicated Health, Garmin and Strava review, including local TCX activity import for Garmin and Strava. The standard build uses Apple Health for live sources and requires no service credentials. The journal schema remains V6. See `INTEGRATIONS.md` for supported data and duplicate handling, and `TESTING.md` for acceptance checks.

The [upload receipt](https://github.com/enzo-prism/marble/actions/runs/46293392140) identifies `c3ac7559572969f1274b8b7bed30f88f55426bb3` on `release/2.7.1-93`. [App Store Connect](https://appstoreconnect.apple.com/apps/6757725234/testflight/ios/ebef935c-cdd0-4c7d-a9de-c06dcc4d3e76) confirmed `VALID`, `IN_BETA_TESTING`, and access for internal test group A. The en-US notes matched the repository.

The unit suite ran 1,133 tests with 10 skips and zero failures. The simulator passed 32 import snapshot comparisons and import accessibility audits in light and dark mode. A manual test imported a synthetic 25 km ride dated 2024 through the Strava file picker and verified it in the journal. Opening it through Garmin flagged the matching journal entry. Live Health permissions and real account/device sync await physical-device acceptance.

All 47 full-suite snapshot groups passed on the release source. The full simulator UI run on the development candidate completed 82 cases with four skips and zero failures. Follow-up test changes on main fixed gesture targeting in accessibility audits and updated the snapshot-shard balance assertion. The default-text audits and release-tooling tests passed locally after those fixes.

## Suggested exercise icons — 2.7.1 (92), candidate

Build 92 adds on-device name-based emoji suggestions in New Exercise. The app continues to deploy to iOS 26 and use SwiftData V6. See `EXERCISE_LIBRARY.md` for the selection behavior and fallback. App Store Connect reported 2.7 live and 92 as the next available build on November 26.

## New Exercise — 2.7.1 (91), internal TestFlight (2026-11-26)

- Main and the frozen release branch `release/2.7.1-91` include app source `7bb57e2`.
  The editor uses a single tracking row and full-width chooser. The library and search
  entry points return the saved exercise to the current set.
- [Signed upload and receipt](https://github.com/enzo-prism/marble/actions/runs/45881945158)
  identify build `6f87556b-7e8b-4c0f-b64b-00f7a4484aa7` as `VALID` and
  `IN_BETA_TESTING` in internal test group A. The en-US tester notes match the repository.
- Local simulator checks passed across 1,128 unit cases (10 skipped), 24 editor snapshot
  comparisons, six exercise workflows, and the blank and named editor accessibility
  audits in both appearances. [Full release checks](https://github.com/enzo-prism/marble/actions/runs/45881313355)
  were running at delivery. Physical-device acceptance is open. Build 91 was distributed
  for internal testing only.

## Progress Details color system — 2.7.1 (90), internal TestFlight; App Store candidate (2026-11-25)

- **Main:** `136a4ac` replaces the Details palette with six role hues plus neutral grey
  (see README and AGENTS). `7099085` bumps every target to build 90. Schema unchanged (V6).
  **`release/2.7.1-90` is frozen at `7099085`.** It is the exact uploaded source. Build 90
  **supersedes build 89** as the App Store candidate.
- **TestFlight:** build 90 `047256a9-3e42-4a9e-a737-29eafd20f801`, version 2.7.1, `VALID`,
  internal `IN_BETA_TESTING`, auto-notify on, external `READY_FOR_BETA_SUBMISSION`.
  [Upload run 45686387420](https://github.com/enzo-prism/marble/actions/runs/45686387420)
  archived `7099085`.
- **Upload receipt** (outside the checkout):
  `/Users/enzo/Documents/Codex/2026-11-25/marble-2.7.1-90/receipt/upload-90-7099085196932da561af070528207e9efb6e0c84.json`
- **Gates, run locally on `136a4ac`'s source (Xcode 27.0, iPhone 17 / iOS 27.0 simulator):**
  - Unit: 1,128 tests, 10 skipped, 0 failures.
  - Snapshots: Trends groups re-recorded; every snapshot group verified.
  - UI: Trends smoke (5) and selection (3) tests, plus `test11DailyHighlights`. All passed.
  - `make audit`: everything passed except
    `testWorkoutNotesReviewAccessibility_LargestText`. It failed once ("Text clipped" on the
    Add `TextEntry.Title` field, which this change does not touch) and passed when re-run
    alone. That test family also fails intermittently on CI's macOS runner.
  - Not yet run: the full `make ui` suite, `make release-evidence`, `make migration-release`.
- **Before submitting:** the build 89 steps below still apply, but use build 90 and
  `release/2.7.1-90`. Submit with `--build 047256a9-3e42-4a9e-a737-29eafd20f801`, and get a
  device signoff for build 90.

## Progress Details refinement — 2.7.1 (89), internal TestFlight; App Store candidate (2026-11-25)

- **Main:** `d4f417a` refines Details against Apple's chart, typography, accessibility and
  writing guidance (see README). `c600f6a` bumps every target to build 89. Schema unchanged (V6).
  **`release/2.7.1-89` is frozen at `c600f6a`.** It is the exact uploaded source; verify the
  release from that branch, because later `[skip ci]` doc commits on main change HEAD.
- **TestFlight:** build 89 `6dd51455-0c72-4047-845b-7c090448d27d`, version 2.7.1, `VALID`,
  internal `IN_BETA_TESTING`, auto-notify on, external `READY_FOR_BETA_SUBMISSION`.
  [Upload run 45583569792](https://github.com/enzo-prism/marble/actions/runs/45583569792)
  archived `c600f6a`.
- **Upload receipt** (outside the checkout):
  `/Users/enzo/Documents/Codex/2026-11-25/marble-2.7.1-89/receipt/upload-89-c600f6a32a6e1a390e466041741cfe5d5259c745.json`
- **Gates, run locally on `d4f417a`'s app source (Xcode 27.0, iPhone 17 / iOS 27.0
  simulator):** all passed.
  - Unit: 1,126 tests, 10 skipped.
  - Snapshots: the Trends groups were re-recorded, then every snapshot group was verified.
  - UI: Trends smoke and selection tests, plus `test11DailyHighlights`.
  - `make audit`: 13 tests, 2 skipped as in the baseline.
  - Not yet run: the full `make ui` suite, `make release-evidence`, `make migration-release`.
- **App Store 2.7.1 (prepared, not created in ASC):**
  - Tracked metadata: `AppStore/metadata/version/2.7.1/en-US.json`.
  - Review notes: `AppStore/review/2.7.1.md`.
  - 2.7.1 is the first public release of the 2.7 (87) platform work. 2.7 (86) is live as
    `READY_FOR_DISTRIBUTION`.
  - Upload the prepared Watch screenshot (`AppStore/screenshots/2.7/watch/01-active-workout.png`,
    `APP_WATCH_SERIES_10`).
- **Before submitting:**
  1. Run `make release-evidence` on a clean checkout of `release/2.7.1-89`.
  2. Get the owner's physical-device `RELEASE_DEVICE_SIGNOFF` for build 89.
  3. With those, run `scripts/ci_appstore.sh submit --version 2.7.1 --build
     6dd51455-0c72-4047-845b-7c090448d27d --confirm`, setting `RELEASE_EVIDENCE_MANIFEST`,
     `RELEASE_DEVICE_SIGNOFF` and `RELEASE_UPLOAD_RECEIPT`.
  4. Set the review notes from `AppStore/review/2.7.1.md` before the submit.

## Progress Details redesign — 2.7.1 (88), internal TestFlight (2026-11-24)

- **Main:** `feature/progress-details-redesign`, fast-forwarded to `main`. Commits
  `2da80e0` (redesign), `50424de` (gate fixes and docs) and `548a010`
  (MARKETING_VERSION 2.7.1). No SwiftData schema change; still V6.
- **Why 2.7.1:** ASC readback shows **2.7 (86) `READY_FOR_SALE`**, so the 2.7 train is closed.
  The first upload as 2.7 (88), [run 45563346978](https://github.com/enzo-prism/marble/actions/runs/45563346978),
  was rejected with `90186 Invalid Pre-Release Train`; that build was never processed.
  All targets now use MARKETING_VERSION 2.7.1 and build 88. The 2.8 train stays free for
  PR 66. Tester notes for this build are in `AppStore/TESTFLIGHT_NOTES_2.7.1.txt`, and
  `AppStore/TESTFLIGHT_NOTES_2.7.txt` remains the record of build 87.
- **TestFlight:** build 88 `30b25c54-8254-457a-90c7-56ae1d935966`, version 2.7.1, `VALID`,
  internal `IN_BETA_TESTING`, auto-notify on, external `READY_FOR_BETA_SUBMISSION`. No
  external group was submitted. [Upload run 45564167038](https://github.com/enzo-prism/marble/actions/runs/45564167038)
  archived `548a010` and verified the What to Test notes. Its upload receipt is the
  `upload-receipt` artifact.
- **Gates run locally on Xcode 27.0, iPhone 17 / iOS 27.0 simulator:**
  - `make test` before the final Pulse-tile and test fixes: unit 1,121 (10 skipped) and
    all snapshot groups, all passed.
  - `make ui`: 81 tests, 4 skipped. Two failed:
    - `AppStoreScreenshotUITests.test11DailyHighlights` was fixed: it now scrolls to Daily
      Highlights, which sit below the new Pulse card.
    - `DraftResumeUITests.testDiscardedDraftDoesNotReturnAfterRelaunch` passed when re-run
      alone. It sits outside the changed code.
  - On the final app source: unit tests passed, Trends snapshots were re-recorded and
    verified, and Trends smoke/selection UI tests passed.
  - `make audit` passed: 13 tests, 2 skipped as in the baseline. The audit adds two narrow
    contrast rules, documented in TESTING.md: a pixel recheck of Pulse tile text, and
    ignoring Trends text under the top toolbar's glass.
  - `AddSetAccessibilityUITests` XXXL failed once in an earlier audit run and passed when
    re-run alone.
  - No release-evidence manifest, migration run or physical signoff was produced for 88.
- **Public App Store:** 2.7 (86). Build 87 never reached the store, so its Apple platform
  features ship to customers for the first time in 2.7.1. Before any 2.7.1 App Store
  submission, complete `make release-evidence`, `make migration-release` and physical
  `RELEASE_DEVICE_SIGNOFF` for build 88. Then create the 2.7.1 version with metadata.

## Apple platform release — 2.7 (87), internal TestFlight (2026-11-12)

- **Main:** PR 57 merged as `ffca7a0f585dc251757560d4e6bc418fbe1eece3`. Its complete tree
  `5290362b00e4da3408a58983b550f886ed5bb622` matches tested source
  `e39dae2fb7664038eddb70b969035349d99023d0`. Keep `release/apple-platform-2.7-87` immutable
  at that source for receipt/signoff verification. Feature and backup branches are preserved.
- **TestFlight:** build 87 `507e9170-c386-4994-b61f-491e48eb305d`, version 2.7,
  `VALID`, internal `IN_BETA_TESTING`, auto-notify enabled, external
  `READY_FOR_BETA_SUBMISSION`. Internal test group A already receives all builds;
  no external group was submitted. [Upload run 43211130545](https://github.com/enzo-prism/marble/actions/runs/43211130545)
  archived that exact source. The notes read back identically to `AppStore/TESTFLIGHT_NOTES_2.7.txt`.
- **Public App Store:** 2.6.1 (84). Pre-existing **2.7 (86)** is approved and still
  `PENDING_DEVELOPER_RELEASE`, release type `MANUAL`. It predates these improvements.
  Version ID `e65d1f38-6c84-4096-ba1b-5d7436f0f575`; its current attached build is
  `9430c497-7e8e-4235-b121-c319e463bdd4`. Do not release 86 as this work.
- **Authorization:** the owner authorized implementation, documentation, main/prod,
  TestFlight and App Store delivery on November 11 and reaffirmed proceeding on
  November 12. The latest build's App Store submission remains authorized, but the
  release verifier still requires actual exact-build manual signoff. It has not yet
  been supplied; no build-87 App Review submission has been made.
- **All five gates passed** on clean source `e39dae2fb7664038eddb70b969035349d99023d0`: unit 1,110
  (1,104 pass/six skips); snapshots 45 groups/65 cases; UI 81 (77 pass/four skips);
  accessibility 13 (11 pass/two unsupported-runtime skips); all three real-store
  migrations from 2.6.1 (84), 2.5 (77) and 2.4 (61). Zero failures. The complete
  manifest verifies 93 artifacts, with original per-gate records and matching hashes.
  The large-store checks are included. All remaining automated tests ran on this Mac Studio.
- **Evidence manifest:**
  `/Users/enzo/Documents/Codex/2026-11-11/analy-2/work/release87-parallel-e39dae2f/combined/manifest.json`
- **Verified upload receipt:**
  `/Users/enzo/Documents/Codex/2026-11-11/analy-2/outputs/marble-2.7-87-upload-receipt/upload-87-e39dae2fb7664038eddb70b969035349d99023d0.json`
  It binds source, version/build, ASC build ID, IPA digest, archive identity and run 43211130545.
- **Next:** the owner installs TestFlight 87 over the existing app, without uninstalling,
  and manually confirms launch, logging, draft resume, history repeat, accessibility
  and responsiveness. No further automated iPhone tests are authorized. Record only
  actual results in `RELEASE_DEVICE_SIGNOFF`; never infer physical acceptance from Simulator.
  Then run `verify_release_candidate.rb` on the frozen release branch with that signoff,
  the complete manifest and receipt before any App Store mutation. Remove the older
  pending approval, attach 87, stage tracked copy, upload the prepared native Watch
  screenshot, validate and submit. Freshly read ASC state before each mutation sequence.
- **App Review payload:** `AppStore/review/2.7.md`; localization in
  `AppStore/metadata/version/2.7/en-US.json`; native Watch screenshot in
  `AppStore/screenshots/2.7/watch/01-active-workout.png`. These are prepared for the
  resubmission, not proof they were uploaded. Existing review contact fields must be preserved.
- Stable signing/archive uses Xcode 27.0 (27A266a); deployment remains iOS 26.0.
  Both the [distribution dry run](https://github.com/enzo-prism/marble/actions/runs/43206083135)
  and final upload verified extracted authentication for private workout intents.
  Share profile `3HPT4NGH4P` and Watch profile `KSLXXWP9SN` use CI certificate `9M47KCWLU8`.
  Local distribution identity differs; use the verified CI path or matching local profiles.
- Physical-only microphone, sensor, long-background, locked-device and Watch acceptance
  remains qualified in `APPLE_PLATFORM_IMPLEMENTATION.md`. The actual Mac model meets
  unchanged quality thresholds, and native simulator Health/system-intent/keychain probes
  passed on identical app source. These do not establish physical iPhone performance.
- Before this upload, the production phone installation was a baseline development 2.7
  (86) preserving its journal/keychain. One precisely identified empty test session was
  removed through SwiftData; prior readback verified all other rows/store identity unchanged.
  Temporary inspection copies were purged. Restore distribution through TestFlight 87
  over the app; never uninstall. Validation is separate as `Prism.marble.validation`.
- The owner approved semantic color for dense Progress Details, retaining neutral
  overview/navigation, labels/shapes, data and accessibility. All 96 Progress references
  passed locally; do not overwrite them with older recorder artifacts.
- Custom Siri AI remains a separate 27.3 preview excluded from this public archive.
  Compiled skills, Siri Evaluations and actual preview conversations still require that SDK/hardware.

External state can change outside git, so always re-run the **Live state checks** before acting.

## 2.7 (build 85) on internal TestFlight (2026-10-30)

- **Source:** [PR #47](https://github.com/enzo-prism/marble/pull/47), which merges `main`
  (2.6.1 build 84, below) into PR #34's workout-intelligence branch. `MARKETING_VERSION` 2.7,
  `CURRENT_PROJECT_VERSION` 85 (`make asc-next-build` on 2026-10-30). Merged to `main` as
  `5edb94badea9ff3e7c2d00ce06a70faf8faac68d` at the owner's request, after PR #46 (release-check
  migration gate, `8460ab7`). PR #34 is marked merged through #47. Tester notes:
  `AppStore/TESTFLIGHT_NOTES_2.7.txt` (from `AppStore/testflight/2.7-candidate.md`).
- **TestFlight readback:** build 85 `4de0ef0f-7dc9-405e-8a6c-706b6658e309`, version 2.7,
  `VALID`, internal `IN_BETA_TESTING`, auto-notify on, external
  `READY_FOR_BETA_SUBMISSION` (no external group submitted). Uploaded by TestFlight workflow
  [41092535119](https://github.com/enzo-prism/marble/actions/runs/41092535119) from exact
  `main` `5edb94b`, with Xcode 26.6. What to Test notes read back from the build match
  `AppStore/TESTFLIGHT_NOTES_2.7.txt`. Internal **test group A** receives all builds.
- **Verification:** PR #47 CI passed on `c3a6fd7` (run 41071002566). Its first attempt failed
  only `testWorkoutNotesReviewAccessibility_DefaultText` (a contrast audit on the
  "Your workout" header, under the navigation bar) with app source identical to the last
  green run `ceaa6dd`; the rerun of that job passed. Treat a repeat as a real defect.
- **App Store:** no 2.7 version or submission. Draft text is in
  `AppStore/metadata/version/2.7/en-US.json`. 2.6.1 (84) is in App Review from tag
  `v2.6.1-84` (`080d834`); a fix for a 2.6.1 rejection must branch from that tag, not
  from `main`.
- **Composer snapshots:** 2.7's baselines, re-recorded and verified on the pinned toolchain
  (run 40976251491), replace the 2.6.1-era references from PR #50.
- **Still required before an App Store submission of 2.7:** `make release-evidence`, a live
  on-device model check of the Notes, prose and kg cases in the TestFlight notes,
  `make migration-release`, and physical-device signoff.

## 2.6.1 (build 84) submitted to App Review (2026-10-30)

- **Submission:** App Store version 2.6.1 `7cb21391-b238-4beb-9be0-bd6ba557c9b9` with build 84
  `cf9e94aa-187f-4bbb-859c-f2509644daa4` attached; review submission
  `b0ce529c-d8ad-4bc2-a369-aa3408be6a04` submitted 2026-10-30 13:17 UTC, `WAITING_FOR_REVIEW`.
  Release type is `AFTER_APPROVAL` (carried over from 2.6), and no phased release is
  configured, so approval puts 2.6.1 live for everyone.
- **Source:** build 84 was archived from `080d834`. `main` at `9714791` (after PR #50) has
  no app, widget or project changes since then; PRs #49 and #50 touched docs and snapshot
  references only.
- **Metadata:** `AppStore/metadata/version/2.6.1/en-US.json` was built from the live 2.6
  text (pulled with `asc metadata pull`), not from the tracked 2.6 file, which is older than
  what App Store Connect shows. Only What's New, promotional text, and the Top Exercises
  description line changed. Screenshots carried over from 2.6. Strict `asc validate`:
  0 errors, 0 warnings, 1 info (App Privacy publish state is not readable via the API; it
  was published for 2.6 and nothing changed).
- **How it was staged:** directly with `asc` 5.17.1 (`asc release stage --metadata-dir
  AppStore/metadata --strict-validate --confirm`, then `asc review submit`), not through
  `scripts/ci_appstore.sh`. That script passes `AppStore/metadata/version/<v>` to
  `--metadata-dir`; asc 5.17 rejects that and needs the metadata root (the workflows pin
  5.8.0). The release-evidence manifest and physical-device signoff for build 84 are not
  recorded, the same as for build 83.
- **After approval:** confirm `READY_FOR_DISTRIBUTION` with `asc versions list`, then
  update this file, README.md, CLOUD_RELEASE.md and ASC.md.

## 2.6.1 (build 84): lifetime Top Exercises, on internal TestFlight (2026-10-29)

- **TestFlight readback:** build 84 `cf9e94aa-187f-4bbb-859c-f2509644daa4`, version 2.6.1,
  `VALID` and `IN_BETA_TESTING`. Uploaded by TestFlight workflow
  [40990723459](https://github.com/enzo-prism/marble/actions/runs/40990723459) from exact
  `main` merge `080d83445ef5c91b64da0559b88177b0857a8dc9` (PR #48), with Xcode 26.6.
  The workflow verified the upload receipt (`upload-84-080d834….json` artifact), strict
  readiness, and What to Test notes matching `AppStore/TESTFLIGHT_NOTES_2.6.1.txt`.
  Internal **test group A** receives all builds; external groups were not submitted.
- **Verification:** PR #48 CI ran 989 unit tests with 0 failures (13 in
  `TrendsShareCardTests`) plus release tooling, migration, and navigation smoke checks. Its
  `Verify History and Composer snapshots` step failed on the same eight
  `WorkoutComposer` accessibility-size snapshots that fail on `main` at `01d3322`; not
  caused by this change. Physical-device signoff for 84 is not recorded.

- **Change:** the Progress overview **Top Exercises** card now always ranks the five
  most-logged exercises across the whole history and shows each one's lifetime heaviest
  set. Before, it read the range-scoped `entries` query, so ranking and PBs followed the
  Details range picker (30 days by default). `TrendsShareCard.lifetimeTopExercises(in:)`
  fetches every `SetEntry` once per data change (`TopExercisesSignature` memo in
  `TrendsView`); `range` is deliberately not part of that signature.
- **PB dates:** bests from an earlier calendar year show `MMM d, yyyy`
  (`Formatters.dayWithYear`); this year's keep `DateHelper.dayLabel`.
- **Version:** 2.6 is released, so its train is closed; this is 2.6.1 (84), separate from
  the draft 2.7 work in PR #47. No schema change (still V6).
- **Scope (at upload):** TestFlight only. The App Store submission followed on 2026-10-30;
  see the section above.

## 2.6 (build 83) is public (readback 2026-10-29)

- **Public App Store:** 2.6 version `96648678-f09f-453e-a534-d63b9cb2bce8` is
  `READY_FOR_DISTRIBUTION` with build 83 `81bbf2fe-1fdc-4f32-bae4-e2ded7b684dd`
  attached. Review submission `cfd710cc-0554-401e-8c2e-095c7ee49bf6` (submitted
  2026-10-04 16:56 PDT) is `COMPLETE`. Phased release is not configured.
- **Shipped source:** `8d46a09815776b0a35d68326b22772487a4cfe0f`, the head of
  `fix/release-hardening-2.6` (PR #45). TestFlight workflow
  [37231788266](https://github.com/enzo-prism/marble/actions/runs/37231788266)
  checked out that exact SHA, archived build 83 (2.6), and discovered upload
  `81bbf2fe-1fdc-4f32-bae4-e2ded7b684dd`. PR #45 was merged to `main` after release
  so `main` contains the shipped source again; tag `v2.6-83` marks the shipped commit.
- **Not recorded in git:** physical-device signoff and the final five-gate evidence
  manifest for build 83. Do not cite build 83 as having passed those gates.
- **Release checks history:** scheduled runs tested `21bf511` until #45 merged and failed
  `test11DailyHighlights`: its pinned `2026-07-16T04:30Z` is 9:30 PM only in Pacific
  time, so UTC runners were outside the Daily Highlights window. `476dc16` (#45) pins
  9:30 PM in the simulator timezone; on `8d46a09` (run 37231157543) unit, snapshot, UI
  and accessibility passed. Migration failed there only because no Simulator was
  booted; `test_previous_release_migration.sh` now falls back to `sim_destination.sh`,
  and the job timeout is raised so the real migration builds fit.
- **Next build:** use `make asc-next-build` (latest uploaded is 83).

The section below records the pre-upload state of the hardening work and is historical.

## Pre-upload candidate state (2026-10-04, historical)

- **Local candidate:** 2.6 (83), still under validation at the time. It had not been
  uploaded, merged to main, or released publicly as part of this hardening work.
- **Public App Store (then):** 2.5 (77), build `20b9fd0a-d15d-45b0-b063-237efd6b1430`.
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

### Current release tooling

Release workflows pin ASC 5.8.0. `make asc-status BUILD_ID=<uuid>` reads the
exact build and its app, pre-release version, and beta-detail relationships.
Do not use the aggregate `asc status` dashboard as a release gate. Build numbers
are selected app-wide by `make asc-next-build`; the latest verified next number
was 83. `make asc-testflight-validate BUILD_ID=<uuid>` uses strict validation.

`make migration-release` tests both current production 2.5 (77), source
`80396c19481739184aaca00e5f175512b7a92ded`, and older 2.4 (61), source
`9e8346f6cad4683991a78fbaf223baaf01e9f068`. Build-77 source provenance is its
versioned source/CI and upload timing; a historical upload receipt was not found.
Each migration run records its source and checks the baseline app's version/build.

App Store staging uses `--build-id`, tracked metadata under
`AppStore/metadata/version/2.6`, and `--strict-validate`. Stage and submit dry runs
against build 82 passed; readiness checks requiring an existing 2.6 version were
deferred. The production verifier still requires all five gates, an exact-source
upload receipt, and real device signoff. Follow
[the 2.6 device checklist](AppStore/PHYSICAL_DEVICE_CHECKLIST_2.6.md).

## Archived release records

The dated sections below preserve their original observations. They are not
current instructions or evidence that build 83 passed the same checks.

## 2.6 (build 82) VALID on internal TestFlight (2026-09-27)

Build 82 is build 81 plus the Apple Intelligence improvements (#41) and the Xcode
26.x build fix (#43). App Store state is unchanged from the 2.6 (81) section below:
2.5 is live, there is no 2.6 App Store version, and the train is still 2.6.

What changed since build 81 (no schema change, still V6):
- **Parser and model calls:**
  - Weights written without a unit use the user's preferred unit on the model path
    and on scan. Before, both assumed lb.
  - Only transient model errors are retried. A 10-minute circuit breaker stops
    calling the model after asset or unknown failures.
  - Locale and context-window checks run before any model call.
  - Prewarm now warms the pass that runs first.
  - A new `ModelEscalationPolicy` sends implausible "complete" deterministic
    parses to the model (e.g. `Bench 225x5x3` read as 225 sets). Clean notation
    skips the model, in the composer and on scan.
- **Arbiter:**
  - Exercise names and units are checked against the source text.
  - Spelled-out set counts count as evidence, and invented exercises and sets
    are penalized.
  - When the model's draft wins, notes and RPE from the other draft are kept.
  - Drafts now record `interpretedByModel` (optional, so saved drafts still
    decode).
- **Composer:**
  - A Stop button appears while reading.
  - The review screen says "Read with Apple Intelligence — check the numbers"
    when the model's draft won.
  - Unread lines stay visible when the deterministic draft wins.
  - Failure messages explain the cause.
- **Training Insights:**
  - Sentences with numbers not in the facts are dropped, and health advice is
    blocked.
  - Text is stable (greedy sampling, cached per month) and capped at 2–3
    sentences.
  - Volume uses the preferred unit, including on the Coaching card.
  - The footer says when Apple Intelligence wrote the text.

Toolchain trap (#43): release and CI builds are pinned to **Xcode 26.6** (iOS 26.5
SDK). #41 was developed and tested on local Xcode 27, and it used symbols that
exist only in the iOS 27 SDK: `GenerationOptions(samplingMode:)`,
`LanguageModelError`, `SystemLanguageModel.Error`, `LanguageModelSession.Error` and
`GeneratedContent.ParsingError`. The first build-82 upload run (`36369370407`)
therefore failed at archive; nothing was uploaded. Those symbols now sit behind
`#if compiler(>=6.4)`. Before merging FoundationModels API changes, run the
release dry run on the branch: `gh workflow run release-testflight.yml --ref
<branch> -f confirm=publish -f dry_run=true`. It passed for #43 as run
`36370170710`.

Upload evidence:
- **Source:** `main` at `4515fe5` (#43 on top of #41 and #42, the build bump).
- **Workflow:** `release-testflight.yml` run `36370477313`, which succeeded; its
  `upload-receipt` artifact is preserved.
- **ASC build:** `2da4ad84-097f-4f5d-83e8-b4257edef403`, 2.6 (82), `VALID`.
  Internal `IN_BETA_TESTING` with auto-notify on; external
  `READY_FOR_BETA_SUBMISSION`.

Validation:
- **`make unit` (local Xcode 27):** 964 tests with 6 skips. The only failure was
  an existing retry-concurrency test that now takes the deterministic path; its
  input was switched to prose and its class then passed 52/52. The full suite was
  not re-run after that fix.
- **Apple Intelligence quality:** measured with a macOS harness that compiles the
  real parsing sources against the host's on-device model. The iOS 26.5
  simulator on this macOS 27 host reports the model `.available`, but every call
  fails for missing model assets, so the XCTest live eval can't run here.
  Results over 114 cases, one run each:

  | | Before | After |
  |---|---|---|
  | Overall | 70.2% | 74.6% |
  | Notation | 33/34 | 34/34 |
  | New hard corpus | 54.9% | 60.6% |
  | Mean latency | 4.0 s | 1.9 s |
  | p50 latency | 3.5 s | ~0 s (clean notation skips the model) |

  The Mac model may differ from an iPhone's.
- **Not run:** the UI and snapshot suites (#41 adds a Stop button, the provenance
  and model-issue captions, and changes the Coaching card's volume text for lb
  users, so Trends snapshot baselines may need a deliberate re-record);
  `make release-evidence`; device signoff.

Before any 2.6 App Store step, do the checks listed in the build 81 section, plus
these on hardware:
- Dictate a workout in plain sentences.
- Paste `Bench 225x5x3`.
- As a kg user, enter a weight without a unit.
- Tap Stop while a workout is being read.
- Open the Monthly Report twice; the insights must match, and the volume unit
  must be correct.

## 2.6 (build 81) VALID on internal TestFlight (2026-09-26)

**App Store 2.5 is released.** Live checks on 2026-09-26 show version 2.5
`READY_FOR_SALE` / `READY_FOR_DISTRIBUTION`, with a manual release type and no phased
release attached. The release record says build 77 shipped on 2026-09-23; the API
link was not re-read. **This supersedes the 2.5 plan below.** Builds 77, 78, 79 and 80
are no longer candidates, and nothing needs to be withdrawn. A released version
closes its train to new uploads, so the working train is now **2.6** (#39).

What changed since build 80 (all on `main`, no schema change, still V6):
- **Data integrity (#37):**
  - Deleting an exercise now also deletes its `SprintVariant` rows. A one-time V2
    sweep heals existing stores. Backups skip orphaned variants on export and drop
    them on restore, so files exported by affected builds restore again.
  - Apple Health import excludes workouts Marble exported itself. Before, each
    exported session came back as a duplicate "Strength" entry labeled Apple Watch.
  - Comma lists of loads (`185,205,225`) are no longer merged into one number.
- **Import dates and times (#38):**
  - Dates are the local day at the reference time of day. They were 12:00 UTC:
    5 AM Pacific, and the next day from UTC+12 eastward.
  - Year-less dates are never in the future.
  - Rep notation is no longer read as a date (`135x10/10/10`, `Pull-ups 10/8`,
    `Run 3/4 mile`).
  - The model path resolves weekdays, "last Tuesday", "N days ago" and ISO
    timestamps.
  - Imported sets are stamped chronologically, so Repeat Workout no longer reverses
    them. The Journal now lists imported workouts newest-first, like manually
    logged ones.
  - No date or session end time is saved in the future.

Upload evidence:
- **Source:** `main` at `1545832` (merge of #39 on top of #37 and #38).
- **Workflow:** `release-testflight.yml` run `36268181823`, `confirm=publish`. It
  succeeded and its `upload-receipt` artifact is preserved.
- **ASC build:** `0f968345-e621-4781-89d1-3aa5f8abd4ce`, 2.6 (81), `VALID`.
  Internal `IN_BETA_TESTING` with auto-notify on; external
  `READY_FOR_BETA_SUBMISSION`.

Validation before upload (local, Xcode 27):
- **`make unit`:** 890 tests, 5 skips, zero failures. Includes the new
  `ImportDateTimeZoneTests`, which runs in six time zones; the rest of the suite
  runs in GMT.
- **`make ui`:** 72 tests with zero assertion failures. The runner crashed once on
  launch after a simulator reset and xcodebuild retried.
- **`make snapshot`:** every group except `WorkoutHistorySnapshotTests` passed.
  History failed the same 8 comparisons on unchanged `main`, so the failure is an
  environment issue on local Xcode 27, not these changes.
- **Hosted CI:** PR #37's only failure was the intermittent
  `testHistoryAndRecoveryAccessibilityAudit_DefaultText`; a re-run was requested.
  #37 and #38 were merged by owner decision before hosted CI finished.

Not done for this build:
- `make release-evidence` (the five-gate manifest) was not run for `1545832`.
- There is no device signoff.
- There is no App Store 2.6 version, review submission, or external beta.

Before any 2.6 App Store step, do the following:
1. Run the gated release chain for the exact source.
2. Confirm on hardware:
   - A dated paste (e.g. `9/26 Push`) lands on the right day at a sensible time.
   - With Health export and auto-import both on, no duplicate appears.
   - Repeat Workout keeps the exercise order.
   - Deleting a sprint exercise with a plan, then backing up and restoring, works.

## 2.5 (build 80) VALID on TestFlight; App Review pending device signoff (2026-09-19)

> Superseded: 2.5 was released on 2026-09-23 (see the 2.6 section above). The plan in
> this section no longer applies.

Build 80 retains build 78's production app behavior and assets, including 25 new
athlete quotes and single-line filtering. The submission package has detailed
metadata, reviewer instructions, and nine genuine iPhone/iPad screenshots per
family: Add, History, Repeat, Review, Log, Progress, Highlights, Calendar, Backups.
Both ASC size/format checks passed with zero errors or warnings.

Build 79 is VALID and available in TestFlight, but its full release preflight
failed History accessibility snapshots. The earlier reference-only refresh was
insufficient: native search fields could use a cached font derived from the
system category despite the snapshot hierarchy's accessibility-size override.
The correction runs History's default and accessibility variants in separate
launches with matching actual simulator text sizes, restores the prior setting,
and preserves every variant and the 98% precision threshold. Refreshed references
show real native rendering rather than a hierarchy-only trait simulation.
Composer date-picker reference corrections are retained. The audit harness also
restores the prior release branch's one-time retry for an empty XCTest framework
timeout (exact accessibility-audit domain/code -56); reported issues and repeated
errors still fail normally. Build79 CI passed units, interactions, migration,
release tooling, and navigation, but failed the History snapshots and timed out
on the History detail accessibility audit. No production code,
data/schema, or privacy changes are introduced by this release preparation.

Exact uploaded/tested source: `ebea8e8a8fc8ff675c05a225f0514b169c35970c`.
ASC build: `ccbce04d-5fe7-491c-96c7-c415fbb5f3e3`, `VALID` and
`IN_BETA_TESTING`, with verified testing notes. App and widget both report 2.5 (80),
and deep/strict signature verification passed. The immutable upload receipt
records the IPA hash and source identity.

All five local release gates passed in one clean exact-source run:
- Unit: 874 tests, 5 skips, zero failures.
- Full snapshot suite: 43 groups, including separate real system text sizes for History.
- UI: 73 tests, zero failures.
- Accessibility: 10 tests, 2 unsupported-runtime skips, zero failures.
- Shipped-store migration: passed from `9e8346f6cad4683991a78fbaf223baaf01e9f068`,
  preserving 40 exercises.
The generated manifest verified all 58 artifacts. A separate full accessibility
run also passed. History/Composer comparisons passed two consecutive runs and
passed hosted CI on Xcode 26.6 as well as local Xcode 27.

GitHub run 35483870839 attempt 1 passed every stage except the History/recovery
audit entry: automation's Log-tab tap was interrupted, leaving Add selected,
and the expected History button was therefore absent. No accessibility audit
had started. Attempt 2 is running against the same commit; do not claim CI is
fully green until its fresh result is checked.

The production verifier currently stops at `Physical-device signoff required`.
The owner's affirmative build 78 feedback is preserved for 78 only; exact-build 80
hardware confirmation is pending. Do not manufacture or carry forward passing
checks to another build. The clean release worktree remains pinned at the
uploaded source for the final verifier and `ci_appstore.sh submit` call.

Existing App Store 2.5 build 77 remains `PENDING_DEVELOPER_RELEASE`, held for manual
release. Public version remains 2.4. No new review submission or public release
has occurred. Once the build 80 device checks are confirmed, verify the candidate,
withdraw the approved old candidate, apply the reviewed metadata and 18 screenshots,
attach build 80, validate, and submit. Re-read ASC state before mutation.

## 2.5 (build 78) VALID on TestFlight (2026-09-19)

Adds 25 sourced athlete quotes (131 total); see `ATHLETE_QUOTES.md` for exact
wording and sources. Progress and Daily Highlights both skip quotes that cannot
fit their actual width at the current scaled italic font, including Bold Text.
No wrapping, shrinking, or truncation; the counter reflects the eligible pool.

Validation: 874 unit tests, 5 skipped, zero failures; all 8 Trends snapshots and
5 quote/Progress interaction tests pass. Accessibility audit: 10 tests, 2 runtime
Dynamic Type skips, zero failures. All 25 new quotes fit 250 points at standard
caption size, including Bold Text; larger text filters the pool. No schema change.

ASC readback before upload: build 77 is VALID; next build number is 78. App Store
2.5 is PENDING_DEVELOPER_RELEASE; this TestFlight upload does not release it.
Signed archive/export/upload succeeded from exact main source
`4ea0d05621e511906b2e7ccbc125ef35d8d4f7dc`. App and widget both report 2.5 (78).
ASC build `7c3be94a-d36c-4a7a-89e0-a324c7678247` is `VALID` and
`IN_BETA_TESTING`, with `autoNotifyEnabled: true`. Internal test group A has
access to all builds. What to Test notes were verified by API readback. An
immutable local upload receipt records the source SHA and IPA SHA-256 under
`.asc/artifacts/upload-receipts/`. GitHub CI remains running at release readback;
the completed local checks above are the validation evidence for this upload.

## 2.5 (build 76) VALID on TestFlight (2026-09-06)

The Progress overview only rotates through complete quotes that fit one line at
its actual content width and scaled caption font, including Bold Text. Quotes
never shrink or truncate; if none fit, the decorative footer is empty. Authors
remain centered below. The Daily Highlights card keeps its full wrapping pool.
Quote swipes now take priority over button taps, so right swipe goes backward
instead of also triggering the next-quote action. No schema changes.

Validation: 871 unit tests, 5 skipped, zero failures; empty/populated Progress
snapshots intentionally refreshed and verified; Daily Highlights snapshots passed.
All 5 Progress UI tests passed, including tap/left swipe/right swipe and the
largest-text Details control. Signed 2.5 (76) archive/export succeeded.
Full accessibility audit passed: 10 tests, 2 runtime Dynamic Type skips, zero
failures. Code commit `9153598` is on main. ASC build
`4d4a9aa5-eff3-48fe-afbc-b932dc79be6a` is `VALID`, `IN_BETA_TESTING`, with
automatic notifications enabled; internal "test group A" has access to all builds.
What to Test notes verified by readback.

## 2.5 (build 75) VALID on TestFlight (2026-09-06)

Progress overview Top Exercises now excludes exercises without a usable weight PR
and its performed date before applying the five-row limit. Every row requires a
PR summary; no dash-only rows. Frequency and alphabetical ranking remain unchanged.
Empty-state copy explains the weighted-set requirement. No schema changes.

Validation: unit suite 868 tests, 5 skipped, 0 failures; all Progress snapshots
passed after intentionally recording empty/populated overview baselines; widget
snapshots passed. `make audit`: 10 tests, 2 runtime Dynamic Type skips, 0 failures.
The full snapshot run passed every group except WorkoutHistory's 8 large-text
comparisons; all 8 reproduced on clean unchanged `origin/main` (2af6112).
Release archive/export/upload succeeded for 2.5 (75), code commit `eba364c`.
ASC build `c36adcd6-a121-45f2-bd95-98b07e752682` is `VALID`,
`internalBuildState: IN_BETA_TESTING`, `autoNotifyEnabled: true`. Existing internal
"test group A" has access to all builds. What to Test notes verified by readback.

## 2.5 (build 74) VALID on TestFlight (2026-09-05)

**2.5 build 74** (buildId `0d9bfbf8-351d-4160-ab46-cdec4036098f`, `VALID`) ships the
Daily Highlights quote upgrade: the pool grows 45 → 106 (61 validated extension
entries, every text ≤140 chars, https sources, max 3/author; q123/q147/q148 dropped
as duplicates/truncations, q121/q126/q127 replaced in place with verbatim PD texts).
The full-pool per-launch session shuffle replaces the 3-per-day cohorts, with the
stable bundled order kept under tests/snapshots. Tap advances, a horizontal swipe
moves back/forward through the pool, and the counter reads N of 106; the Progress
overview footer reuses the same session order and engine. Docs updated
(`DAILY_HIGHLIGHTS.md` schedule section, README Progress/Daily Highlights bullets).
Direct foreground publish via `make asc-publish-testflight` ("test group A" already
receives all builds, so group assignment was skipped). No schema change (still V6).
Gates observed: `make asc-next-build` 73 → 74, Release archive/export/upload
succeeded, ASC processing `VALID`; audit pass on the same code tree beforehand:
`typecheck-tests` BUILD SUCCEEDED, unit 865 tests with 0 failures, Trends snapshots
re-recorded and green.

## 2.5 (build 73) VALID on TestFlight (2026-09-05)

**2.5 build 73** (buildId `da51a176-88e3-4c73-ba88-e654e55ae9da`, `VALID`) trims the
Progress overview to the Top Exercises card + centered quote footer: the This Week
status section (`ProgressOverviewView` + overview memo/signature) is fully removed
(`ProgressDetailHeading` survives in its own file for Details), UI tests now wait
on `Trends.TopExercises`, and Trends empty/populated snapshots are re-recorded.
Staged foreground publish (asc-archive → asc-export → builds upload); "test group
A" auto-receives. No schema change (still V6). Gates observed before push:
`TrendsShareCardTests` 7/7, Trends empty/populated snapshots green,
`typecheck-tests` BUILD SUCCEEDED.

## 2.5 (build 72) VALID on TestFlight (2026-09-05)

**2.5 build 72** (buildId `66423604-10ad-4c19-ab01-df7368a39e5c`, `VALID`) reorders the
Progress overview: rotating training-quote footer first, then the Top Exercises
card, then the This Week status (footer separator padding removed now that it
opens the screen). Staged foreground publish (asc-archive → asc-export → builds
upload); "test group A" auto-receives. No schema change (still V6). Gates observed
before push: `TrendsShareCardTests` 7/7, `typecheck-tests` BUILD SUCCEEDED.

## 2.5 (build 71) VALID on TestFlight (2026-09-05)

**2.5 build 71** (buildId `31bb6714-8be7-4e9a-9c9d-8aa592436596`, `VALID`) removes Share
from the Progress Top Exercises card (no `ShareLink` button, text export, or share
IDs; card ID is now `Trends.TopExercises`) following the Daily Highlights precedent
(build 43 also removed its Share/export control). Staged foreground publish
(asc-archive → asc-export → builds upload); "test group A" auto-receives. No schema
change (still V6). Gates observed before push: `TrendsShareCardTests` 7/7,
`typecheck-tests` BUILD SUCCEEDED.

## 2.5 (build 70) VALID on TestFlight (2026-09-05)

**2.5 build 70** (buildId `cabc1bb6-bc79-40ff-b06e-df69d98e1841`, `VALID`) carries the
Progress overview wave: shareable Top Exercises card first (top 5 most-logged
exercises, PR weight + date only, `ShareLink` text export), simplified from the
earlier reps-and-sets layout, plus a quiet centered rotating training-quote footer
reusing the Daily Highlights quote schedule/engine (`ProgressQuoteFooter`). Staged
foreground publish (asc-archive → asc-export → builds upload); "test group A"
auto-receives. No schema change (still V6). Gates observed before push:
`TrendsShareCardTests` 8/8, `DailyHighlightsTests` 15/15, `typecheck-tests`
BUILD SUCCEEDED.

## Build 67 validation follow-up — September 5, 2026

Build 66 source `fb1baca9e0d954025b4806446d75c9eaa8c7ecc9` merged through PR #32.
PR CI `33949349236` and main CI `33950718543` passed. Upload `33950444971`
completed; ASC build `00767c60-05df-4d83-a62d-c89ad935b18e` is VALID and internal
IN_BETA_TESTING, with verified notes and strict readiness clear.

Full release run `33950718385` completed with failures; its 53-artifact manifest
passed integrity verification. Unit, 68 UI tests, and accessibility (two skips)
passed. Eight Composer largest-text snapshot comparisons failed. Migration reached
and read the retained candidate store, then failed because the runner lacked `rg`.
Build 67 addresses the Composer date layout and uses portable grep for migration
checks. Composer snapshots now run in PR CI; full checks reserve upload time.

Follow-up validation run `33969909543` passed 853 unit tests (five skips),
History and Composer snapshot comparisons, release tooling, and navigation smoke.
It also produced the reviewed timing references: eight accessibility-size layout
updates and four default Review images with the explicitly pinned fixture locale.
Temporary snapshot recording has been removed; final comparisons remain required.
The run failed on a native-switch wrapper tap, a decorative emoji contrast report,
and a missing booted simulator before migration. The follow-up corrects test
interaction/setup and scopes the verified decorative report to History set rows.
Physical VoiceOver testing remains required; automation hierarchy is not signoff.

Build 67 validation and upload are pending. Production remains 2.4 build 61.
Owner hardware acceptance has not been performed; no simulator result substitutes
for it. Earlier records below are historical and do not establish release readiness.

## Build 66 follow-up — September 5, 2026

Build 65 (`61e67bda1dc29b8aa2ecf690b8df8d7bbc405bcf`) uploaded successfully in
workflow `33948097701`; ASC build `f2bb9e04-9c78-4b0d-977a-d576839cdf69` is
VALID / internal IN_BETA_TESTING, and What to Test readback plus strict readiness
passed. Its final CI `33948095134` passed History snapshot comparisons and all
four History UI tests, but failed the accessibility audit on decorative leg emoji
under the set-row accessibility label. Unit/tooling/navigation steps were skipped
following that failure. Prior passing checks do not override this result.

Build 66 tightens set-row accessibility semantics. Final validation, upload, merge,
and owner hardware acceptance remain pending. Keep builds 64 and 65 internal.
The following build-65 preparation record is retained as historical context.

## Current release snapshot — verified September 4–5, 2026

- Approved scope: complete the reliability, draft recovery, history/repeat, performance,
  and release-quality work; merge main; publish TestFlight and production when gates pass.
- PR #32 branch `feature/reliability-history-release` contains uploaded candidate
  **2.5 (64)**, source `d3364db57ba5e7c9b39ca1ac21e9616735f527d9`, based on
  main `ac25a24`. Schema V6 is unchanged. **Build 65 is in progress** to correct
  History contrast and clipped text in empty and detail states. Its final source SHA,
  full validation, and upload are pending; build-64 evidence does not sign off build 65.
- ASC production remains **2.4 build 61**: version
  `a368547f-2331-4856-a064-8357f21ea9e2` is `READY_FOR_DISTRIBUTION`, attached
  build `bbea8736-b964-4175-8c9c-b140ebcea4c1`; review submission
  `ce4a0d8a-f5ea-4d1e-9463-03937e467343` is `COMPLETE`.
  US storefront release date is September 2, 2026. No public 2.5 release occurred.
- Latest verified uploaded build is **2.5 (64)**,
  `9c965892-fc3f-4eb1-bf88-f93826b8436d`: `VALID`, internal `IN_BETA_TESTING`.
  TestFlight workflow `33938114946` succeeded for exact source `d3364db…`.
  The en-US What to Test note matched readback, and strict TestFlight validation
  returned zero errors, warnings, or blockers. Keep this build internal while the
  accessibility failures are corrected. No external beta invitations or Beta App
  Review submission have been made for this candidate.
- Build-64 automated evidence: **853 unit tests with five skips**, all **42 snapshot
  groups**, and **66 UI tests** passed. The full accessibility gate **failed** on
  History empty-state contrast/clipping; subsequent focused work also identified
  History detail issues. Two Dynamic Type audit cases were skipped because the
  simulator runtime did not support that audit. Other passing tests do not erase
  these failures or substitute for the skipped audit coverage.
- Migration checks from shipped **2.4 build 61** and older **2.3 build 56** to
  build-64 source passed. They verified retained fixture data and persistent-store
  identity; this is simulator evidence, not physical-device acceptance.
- An iPhone is paired. Developer Mode was last confirmed **disabled**; the owner
  is enabling it, but successful reinspection and physical acceptance remain pending.
  Bind the final build-65 SHA, uploaded binary receipt, and actual installed build in
  `AppStore/PHYSICAL_DEVICE_CHECKLIST_2.5.md` before acceptance testing.
- Production gates require clean-source five-suite evidence, a source-bound upload
  receipt, and verified physical-device signoff. Final build-65 gates are incomplete.
- Build-65 app checks passed in CI `33945284132`: standard History/recovery
  accessibility, all four History UI tests (including largest text), 853 unit tests
  with five skips, release-tool checks, and navigation smoke. That historical run
  failed its snapshot harness. The corrected mounted harness recorded all 32
  History variants in `33947468260`; reviewed baselines intentionally replace
  stale/partial captures and reflect the contrast and wrapping changes. It waits
  for stable native frames and rejects blank captures. Normal CI compares these
  baselines; recording is no longer part of CI. Final candidate checks remain pending.
- CI toolchain is pinned to Xcode 26.6 (17F113), iOS 26.5, ASC 4.11.0.
  App Store mutations use workflow dispatch with `evidence_run_id`, `upload_run_id`,
  and `device_signoff`. Unsupported submit/release tags were removed.

The following dated build sections are historical. In particular, their old
WAITING_FOR_REVIEW and public-2.3 statements are not current ASC status.

---

## Archived snapshot — build 63 upload (superseded September 4)

All states in this section describe the earlier upload, not current production.

- **Current candidate:** exact GitHub `main` source
  `cbeb6d2f7131c14ab1327ff07e703f812a6fc754` is uploaded as 2.4 build 63.

- **Public App Store (US storefront verified 2026-08-24):** 2.3 build 56 is live. Its shipped application source is PR #19
  merge `c0cef9e2d19ee8589585bdfe082ab4af8cdec7bb` (Train / Log / Progress IA).
- **App identity:** App Store Connect app `6757725234`, bundle ID `Prism.marble`.
- **Canonical release source:** `origin/main`
  `cbeb6d2f7131c14ab1327ff07e703f812a6fc754` is the exact source uploaded as
  2.4 build 63. PR CI `33344445695` and exact-main CI `33350786978` passed.
- **TestFlight:** 2.4 build 63 (`15fc9492-9fa6-487c-aa8c-271f5aefc867`) is
  `VALID` and `IN_BETA_TESTING` in internal **test group A**. Its external state
  is `READY_FOR_BETA_SUBMISSION`; external beta was not requested. TestFlight workflow
  `33351130547` archived, signed, exported, uploaded, and processed the exact main SHA.
  Strict validation is 0 errors, 0 warnings, 0 blockers, and 0 informational findings.
- **App Review:** 2.4 build 61 is `WAITING_FOR_REVIEW`; submission
  `ce4a0d8a-f5ea-4d1e-9463-03937e467343` was created 2026-08-24 at
  13:16:27 PDT. The superseded build 60 submission
  `5bd874ad-3619-4521-9231-fa45ee18a4b0` was canceled and is `COMPLETE`.
- **Release boundary:** 2.4 uses manual release. Do not cancel the submission,
  upload or attach a replacement, or issue the final public release without the
  required explicit approval and a fresh review-state check. Public App Store 2.3
  remains live; `WAITING_FOR_REVIEW` is not production release.

---

## Historical 2.4 build 63 — internal TestFlight upload

**Exact uploaded GitHub `main` source:**
`cbeb6d2f7131c14ab1327ff07e703f812a6fc754`

**App Store Connect build ID / state:**
`15fc9492-9fa6-487c-aa8c-271f5aefc867` — `VALID`, internal
`IN_BETA_TESTING`, external `READY_FOR_BETA_SUBMISSION`

**GitHub evidence:** PR #31 candidate `d14350a4e8b0e5bcd3b4e26bfd24d4cae888df7f`
passed CI `33344445695`; byte-identical merge source `cbeb6d2` passed exact-main
CI `33350786978` with 824 tests executed, 1 intentional skip, and 0 failures.
TestFlight workflow `33351130547` passed.

**TestFlight validation:** 0 errors, 0 warnings, 0 blockers, 0 informational findings.
The en-US What to Test note is attached through localization
`72d21275-c2ea-4d9a-b0c3-cf39f21ec4b5`. Internal **test group A** receives all builds.

**App Review boundary:** 2.4 build 61 remains attached to submission
`ce4a0d8a-f5ea-4d1e-9463-03937e467343`, which is still `WAITING_FOR_REVIEW`
under manual release. Build 63 was not attached, external Beta App Review was not
triggered, and no public release action was taken.

- Keeps the build-62 whitespace-first Progress overview while deferring charts,
  records, reports, body metrics, and supplement analytics until Details opens.
- Debounces live workout preview parsing off the main actor, cooperatively cancels
  stale work, and keeps stable row identity during rapid typing.
- Prevents relative-date prose from creating phantom workouts and keeps unreadable
  multi-workout blocks visible and blocking until reviewed, avoiding silent loss.
- Uses context-save invalidation so deleting older history refreshes Progress caches.
- Local final snapshot/UI/accessibility/migration evidence remains incomplete after
  actual host `ENOSPC`; do not use this internal build as public-release evidence.
  Canonical acceptance copy is `AppStore/testflight/2.4-build-63.md`.

---

## 2.4 build 62 — prior internal TestFlight candidate

**Exact uploaded GitHub `main` source:**
`bfcb9a5b3924e7e4e433c8d9f04c8432d71f9bbe`

**App Store Connect build ID / state:**
`c7bf290e-388d-4761-b7a0-8c1987ecd2d7` — `VALID`, internal
`IN_BETA_TESTING`, external `READY_FOR_BETA_SUBMISSION`

**GitHub evidence:** exact-main CI `33100185442` passed; TestFlight workflow
`33100988181` passed from tag
`publish/testflight/20260827T175640Z-bfcb9a5`.

**TestFlight validation:** 0 errors, 0 warnings, 0 blockers, 0 informational findings.
The en-US What to Test note is attached through localization
`24af7075-656c-4f6a-b3d6-6c3bac08abb4`. Internal **test group A** receives all builds.

**App Review boundary:** the existing 2.4 build 61 submission
`ce4a0d8a-f5ea-4d1e-9463-03937e467343` remains `WAITING_FOR_REVIEW` under manual
release. Build 62 was not attached to App Review, external Beta App Review was not
triggered, and no public release action was taken.

- Replaces the dense default Progress page with a quiet weekly status and a single
  Details action, preserving generous whitespace across iPhone and iPad.
- Organizes weekly goals, daily highlights, training analytics, reports, body metrics,
  habits, supplements, and milestones in the detailed view.
- Adds focused Progress navigation, accessibility, smoke, screenshot, and snapshot
  coverage across light/dark, Larger Text, iPhone SE, regular iPhone, and iPad layouts.
- Automated evidence before release: 812 unit tests passed with 1 intentional skip;
  all 8 focused Progress snapshots, 4 Progress smoke UI tests, accessibility execution,
  and 10 App Store screenshot flows passed. No SwiftData schema change (still V6).
- Canonical internal acceptance copy is `AppStore/testflight/2.4-build-62.md`.

---

## Historical 2.4 build 61 — App Review submission (now production)

**Exact uploaded GitHub `main` source:**
`9e8346f6cad4683991a78fbaf223baaf01e9f068`

**App Store Connect build ID / state:**
`bbea8736-b964-4175-8c9c-b140ebcea4c1` — `VALID`, internal
`IN_BETA_TESTING`, external `READY_FOR_BETA_SUBMISSION`

**GitHub evidence:** exact-main CI `32771324947` passed; TestFlight workflow
`32772039189` passed.

**TestFlight validation:** 0 errors, 0 warnings, 0 blockers, 0 informational findings.
The en-US What to Test note is attached. Internal **test group A** receives all builds.

**App Review at submission time:** submission `ce4a0d8a-f5ea-4d1e-9463-03937e467343` is
`WAITING_FOR_REVIEW` with build 61 attached. Release type is `MANUAL`.

- Refines the AI-first Add task hierarchy while preserving the persistent Start/open workout
  action, deterministic parser fallback, review-before-save, draft recovery, and exact exercise
  identity.
- Uses adaptive monochrome surfaces for light, dark, Increased Contrast, and Reduced
  Transparency appearances; Progress series and status cues no longer depend on color alone.
- Simplifies Calendar and Add Set actions, restores 44-point targets, and keeps controls usable
  at maximum Larger Text.
- Adds iPad portrait and landscape snapshots for Add, Calendar, and populated Progress. Those
  baselines exposed and fixed reused SwiftUI grid identities that hid the first calendar week
  in landscape.
- Adds compact-width iPhone landscape Calendar snapshots and caps height to the readable grid
  width, preventing a wide 852-point proposal from creating a roughly 920-point month view.
- Fixes the adaptive-color actor-isolation runtime trap and the snapshot record path that could
  accept a run without overwriting stale PNGs.
- No SwiftData schema change (still V6). Canonical internal acceptance copy is
  `AppStore/testflight/2.4-build-61.md`.

Replacement completed: build 60 submission `5bd874ad-3619-4521-9231-fa45ee18a4b0`
is `COMPLETE`; build 61 is attached and submitted. Release remains manual; do not issue a
public release command without a separate approval and fresh review-state check.

---

## 2.4 build 60 — fixed internal TestFlight replacement candidate

**Exact uploaded GitHub `main` source:**
`b287d7238494799818db5947524a5cc05b9c8a9c`

**App Store Connect build ID / state:**
`ef651ca3-451f-468b-903a-1239bcf6dc39` — `VALID`, internal
`IN_BETA_TESTING`, external `READY_FOR_BETA_SUBMISSION`

**GitHub evidence:** exact-main CI `32704746418` passed; TestFlight workflow
`32705379775` passed.

**TestFlight validation:** 0 errors, 0 warnings, 0 blockers, 0 informational
findings. Internal **test group A** has all-build access.

**Historical App Review checkpoint:** build 60 submission
`5bd874ad-3619-4521-9231-fa45ee18a4b0` and the earlier build 59 submission
`2233970e-2288-4bf4-a52f-8bc5c47f639a` are both canceled / `COMPLETE` after later
replacements. Neither was publicly released.

- Restores a persistent **Start or open workout** toolbar action on the default
  Add tab. It opens the workout sheet even when no session exists, so starting a
  workout no longer depends on an active-session accessory already being present.
  Existing workout deep links use the same reachable surface.
- PR celebration resolves the exact library exercise UUID approved during review.
  An explicit create-new exercise stays independent even when another exercise has
  the same name, preventing a false personal-record celebration against unrelated
  history.
- Regression coverage and local verification are named in `TESTING.md`.
  Exact-main CI and exact-binary archive/sign/export/upload/processing passed.
  Physical-device acceptance and soak remain separate. No SwiftData schema change
  (still V6).
- `AppStore/testflight/2.4-build-60.md` is the canonical internal test plan.

Build 60 promotion to GitHub `main`, internal TestFlight, and App Review completed.
The old build 59 submission was canceled; build 60 was attached, revalidated, and
submitted under a new review submission. Never describe build 60 as public until
review approval, a later manual release, and storefront readback prove it.

---

## 2.4 AI-first Add — build 59 promotion

**Application feature source:** `c8200e219b47e44d26720d164cd568f395392f6f`

**Exact uploaded main SHA:** `eead033f7d454180c61f1e49d7d66a233927c3c8`

**App Store Connect build ID / state:**
`3235fff4-515a-40db-9239-41338ec34ead` — `VALID`, internal
`IN_BETA_TESTING`, external `READY_FOR_BETA_SUBMISSION`

**GitHub evidence:** PR #27 merge `eead033`; exact-main CI run `32700219443`
passed; TestFlight run `32700683071` passed in 5m48s.

**Historical App Review disposition:** submission
`2233970e-2288-4bf4-a52f-8bc5c47f639a` was canceled and is `COMPLETE`; build 60
now owns the active 2.4 review submission. Release type remains manual.

- Add replaces Train as the default tab: **Add / Log / Progress**.
- Paste/type supports prose, notation, multi-day Notes, TXT, Hevy CSV, and Strong
  CSV. Apple Intelligence structures prose on supported devices; deterministic
  parsing is the notation fast path and fallback.
- Structured review, exact exercise identity, explicit create-new behavior,
  unresolved-line retry, draft recovery, Shortcut handoff, and active-workout
  accessory behavior are covered in `AppStore/testflight/2.4-build-59.md`.
- Automated evidence: 808 unit methods; all 49 snapshot methods passed earlier in
  the feature branch, with all 5 directly affected methods refreshed and replayed;
  55 unaffected UI flows passed plus the corrected Accessibility XXXL Add case;
  final accessibility gate 5 passed / 1 runtime-unsupported skip / 0 failures.
- No SwiftData schema change (still V6).

Promotion completed 2026-08-24: docs and application source merged to `main`,
exact-main CI passed, that SHA was uploaded as build 59, ASC processing reached
`VALID`, the en-US TestFlight note was applied, canonical metadata was staged,
build 59 was attached to App Store version 2.4, strict readiness passed with no
blockers, and 2.4 was submitted for review. Public release remains a separate
post-approval action.

---

## 2.4 Bulk import honesty — TestFlight VALID (build 57)

**On `main` (PR #24 merge `df05585`, 2026-08-20).** `MARKETING_VERSION = 2.4`,
`CURRENT_PROJECT_VERSION = 57`. Apple closed the **2.3** train: uploading another
2.3 IPA fails `ITMS-90062` / `ITMS-90186`. Build 57 is the first 2.4 TestFlight.

**2.4 build 57 is `VALID`** (2026-08-20, buildId
`a8f9716a-5b39-4013-a795-181344ff54a6`, Actions run `32335409907`, tag
`publish/testflight/20260820T052323Z-df05585`). Internal **test group A**
auto-receives; do not assign the build to it.

**2.3 has already been publicly released.** Its binary is Train/Log/Progress IA, not
this import wave; do not try to release it again or treat it as proof that 2.4 shipped.
**Do not submit 2.4 App Review** unless the user explicitly asks. The staged 2.4
draft is intentionally stopped at `PREPARE_FOR_SUBMISSION`.

What this wave is (on top of PR #23):

- Hevy `set_index` reset → two exercise blocks (same name, original order).
- EU/Android Strong CSV: `;` delimiter, `Weight (kg)`, decimal commas.
- Strong `Distance` is km or mi from preferred weight unit, not metres.
- `superset_id` tagged onto set notes. Strong `(Barbell)` suffixes stripped
  after grouping, so barbell and dumbbell variants stay two exercises.
- Typed/scanned `RPE 8` / `rpe9` / `@RPE 8`; `Day 1` / `Session 2` paste splits
  and those labels become titles, not phantom exercises.
- Hevy `failure` rows with 0 reps (or no load) stay in the draft.
- Weak library matches default to **create new** (suggestions remain).
- Scan N==1 uses `ExerciseMatcher`; review shows rest / RPE / notes and
  discloses that blank RPE saves as 8. Scan review can reorder exercises.
- Scan re-import copy matches skip behavior. Journal origin **Paste or Type**.
- No schema change (still V6).

CI: `CI / unit-tests` green on merge SHA (`800` tests, 1 skipped, 0 failures;
run `32334810598`).

```bash
make cloud-preflight
make cloud-status
# already uploaded: do not re-run make cloud-testflight unless replacing the binary
# do not: make cloud-appstore-release VERSION=2.3
# do not: make cloud-appstore-submit VERSION=2.4   unless explicitly asked
```

---

## 2.3 Bulk import fidelity — on `main` (PR #23 merge `cbd5116`, 2026-08-20)

**On `main` historically.** Marketing version moved **2.3 → 2.4** after Apple
rejected 2.3/57 (`ITMS-90186`). **2.3 build 56 is now live on the App Store**;
that binary is the Train/Log/Progress IA, **not** the CSV fidelity / honesty waves.

What PR #23 added:

- Hevy CSV: skip warmup sets, map RPE → difficulty, compose notes,
  keep session `endedAt` / ledger `durationSeconds` from `end_time` or Strong `Duration`.
- Multi-page scan OCR; N>1 dated sessions hand off to **Paste or Type**.
- Batch review shows library / new / weak matches; unique new-exercise counts.
- File picker is `.txt` / `.csv` only (no JSON workout schema).
- No schema change (still V6).

CI: `CI / unit-tests` green on merge SHA (`774` tests, 1 skipped, 0 failures;
run `32330557151`).

---

## 2.3 Train / Log / Progress IA — on `main` (PR #19 merge `c0cef9e`, 2026-08-16)

**On `main`.** That wave kept marketing version **2.3**. Working tree is now
**2.4** / build 57 because Apple closed the 2.3 train. This IA first shipped as **2.3
build 56 `VALID`** (2026-08-16, buildId `9d4830c6-e713-40c1-a60a-33c13951a9ce`).
The App Store 2.3 version is now public. It does not include the later bulk-import
fidelity / honesty waves, which remain on the 2.4 train.

What this wave is:

- Tab bar: **Train / Log / Progress**. Calendar and Supplements are Log modes
  (`LogModePicker`, identifiers `Tab.Calendar` / `Tab.Supplements`). Default tab is Train.
- Planned row with history: `SetLogging.repeatLatest` (no sheet). Log Set sheet is
  `.medium` + `.large` and morphs from the primary `+`.
- Session tab-bar accessory when a workout is live; rest pill still wins.
- Lock Screen rectangular widget copy drops the streak at `streakWeeks >= 10`.
- No schema change (still V6). No App Store review submit in this wave.

**Historical note:** this section originally warned against releasing 2.2 as a stand-in.
The decision is closed: the IA shipped publicly as 2.3 build 56.

**Upload from a Cloud Agent** (Linux cannot `xcodebuild`; see `CLOUD_RELEASE.md`):

```bash
make cloud-preflight
make cloud-testflight
# do not submit or release 2.3 unless explicitly asked — that binary is IA-only
# relative to later import waves. Working upload is 2.4 / 57.
```

That dispatches GitHub Actions `macos-26` for archive/export/upload. It needs the
one-time GitHub Actions secrets from `scripts/bootstrap_github_release_secrets.sh`.

**Upload from a Mac with Xcode 26 + iOS 26 runtime + ASC keys:**

```bash
git fetch origin && git checkout main && git pull
make asc-auth && make asc-doctor && make asc-version && make asc-next-build
make asc-archive
ASC_EXPORT_OPTIONS=$PWD/.asc/ExportOptions.plist make asc-export
# then asc builds upload of .asc/artifacts/marble.ipa — staged foreground, do not
# background make asc-publish-testflight. "test group A" auto-receives.
```

After Apple processing (`VALID`), update this file with the buildId.

## Historical build/release chronology (not current state)

### ✅ 2.3 (build 55) VALID on TestFlight (2026-08-05)

**2.3 build 55** (buildId `d4d59691-076e-4663-9084-44475372af1b`, uploaded 2026-08-05,
`VALID`) is the first build on the **2.3 train** and the first TestFlight build carrying
BOTH Typed Workout waves below (the app-export paste wave merged 2026-08-05 morning but
its publish never landed — build 54 was still the latest processed build). Staged
foreground publish (asc-archive → asc-export → builds upload); "test group A"
auto-receives. **2.2 is `READY_FOR_DISTRIBUTION` (approved, manual release pending) —
that closed the 2.2 train: the first build-55 upload failed processing with
ITMS-90186/90062 (new builds must carry a higher version string than the approved one),
so `MARKETING_VERSION` moved 2.2 → 2.3 and `ASC_APPSTORE_VERSION` follows. No schema
change since V6.**

## `main` wave after build 54 (2026-08-05) — Typed Workout order/progress/delight

**On `main` (merge `a4b9451`, PR #16, commit `afc2498`), first shipped in build 55.**
From direct user feedback on the Typed Workout feature:

- **Saved order matches review order** — imported sets all shared one `performedAt`
  and the journal sorts only by it, so tied rows came back scrambled.
  `WorkoutScanImporter` now spaces sets by a millisecond ordinal cascade (first
  reviewed set = newest), so the newest-first journal reproduces the exact review
  order. The cascade steps forward from the effective date (a date-only midnight pick
  never spills into the previous day) and explicit per-set times still win. Scan
  imports gain the same ordering.
- **Staged progress for preview generation** — `WorkoutScanParsing` gained a defaulted
  staged-parse variant reporting `WorkoutParseStage` (notation pass → each Apple
  Intelligence pass → finalizing); the processing step is a determinate bar with stage
  label + percent, timer-eased toward the current stage anchor.
- **UX accelerators + delight** — system `PasteButton` in the input step (no
  paste-permission prompt, no programmatic clipboard reads); exercise reorder controls
  in review (draft order is import order, so they fix saved order too); the imported
  screen shows total volume (Σ weight × reps in the user's preferred unit) and
  celebrates beaten PRs via `PersonalRecords.projectedBadge`, computed pre-import.
- **Parser coverage** — rep ladders/pyramids ("225x5/3/1", "5/3/1 @ 225", "3x10-8-6" →
  one set per rung); tempo notation stripped as noise (fixes the corruption where
  "3x5 tempo 31x1" became sets of 3 lb and 31 lb); round/circuit headers ("3 rounds:",
  "Circuit 1", "three rounds:") consumed as structure, counted headers multiplying the
  following movements' sets. Prose-tier corpus boundary unchanged.

No schema change (still V6). Unit suite **706 tests** green.

## `main` wave after build 54 (2026-08-05) — app-export paste + zero silent loss

**On `main` (merge `2dfd2d8`, PR #15, commit `622bb25`), first shipped in build 55.**
Hevy ("Set 1: 60 kg x 10") and Strong exports paste correctly with weight and reps;
Notes-style blocks (name line, then "185 x 8" per set) import; headers like
"Exercise: Bench Press (Barbell)" clean up. Zero silent loss: every line the parser
can't read is surfaced in review with inline edit + re-parse; "1,025 lb" no longer
becomes 1 lb; AMRAP/failure keep their set count; EMOM expands; prose is flagged for
review instead of mangled; "yesterday" sets the date; emoji/unspaced names parse
clean. The input step marks each line recognized/not per keystroke (live deterministic
feedback), and unitless weights default to the user's preferredWeightUnit instead of
hardcoded lb. 682 unit tests green at merge.

## ✅ 2.2 (build 51) VALID on TestFlight (2026-07-29)

**2.2 build 51** (buildId `23d8691a-09cf-455a-b773-6fce32498ed3`, uploaded 2026-07-29,
`VALID`, `internalBuildState: IN_BETA_TESTING`) is the first build containing the
**free-text workout import wave** (see below) on top of everything in build 50. Published
in stages — `make asc-archive` → `make asc-export` → `asc builds upload` — because the
one-shot `make asc-publish-testflight` was killed when backgrounded (the known harness
quirk); the staged foreground path works. The pinned `.asc/ExportOptions.plist` profiles
still sign fine. "test group A" has `hasAccessToAllBuilds: true`, so internal testers
receive builds automatically — manual group assignment is unnecessary and the API
rejects it ("Builds cannot be assigned to this internal group"). **2.2 (build 48)
remains the build in App Review.** No schema change since V6.

## ✅ 2.2 (build 50) VALID on TestFlight (2026-07-28)

Both waves below shipped to TestFlight as **2.2 build 50** (buildId
`e3bb38dd-9719-4268-8587-59c92f53f3dc`, uploaded 2026-07-28 17:40 PDT, `VALID`,
internal group "test group A" receives it automatically). Published via
`make asc-publish-testflight` with `.asc/ExportOptions.plist` (the pinned build-48
profiles still sign fine). **2.2 (build 48) remains the build in App Review — build 50
does not replace it.** First TestFlight build containing schema V6; the
migration-release gate passed before upload.

## `main` waves in build 50 (2026-07-28)

`main` carries two waves, both in build 50; build 49 on TestFlight has neither:

1. **The sprint V6 feature wave** (commit `7c014a6`) — **this one bumps the SwiftData
   schema to `MarbleSchemaV6`** (purely additive: `SprintVariant` + `SprintRepDetail`, no
   migration stage, same V2–V5 pattern). Tenths-precision sprint timing + stopwatch,
   multiple sprint plans per exercise (legacy `SprintPrescription` kept as a synced
   mirror), sequence rollup, fastest-time PR trail, Trends sprint charts, progression
   nudges. See `SPRINT_WORKOUTS.md`. **Release gates already run on this working tree:**
   `make migration-release` PASSED against the pinned previous Release (`96736a1` store
   opens intact, exercises preserved=40); 560 unit tests green including
   `SchemaV6MigrationTests`; sprint + core AddSet UI flows green. Before the next
   submission also run `make audit` and re-record any Trends snapshot baselines the new
   Sprints section needs (`make snapshot-record`, with the change noted).
2. **A 10-fix reliability pass** (commit `9eea3da`) — full-codebase bug audit: backup
   restore integrity, number-field input corruption, a Set Details delete crash pattern,
   the inert Control Center control, seeding durability, notification races — see README →
   Current state for the full list — plus the `MARBLE_SEED_DEMO_FIXTURES` demo-recording
   seed hook.

## ✅ 2.2 (build 52) VALID on TestFlight (2026-07-30)

**2.2 build 52** (buildId `8551570a-9675-4d19-946f-6badd31458b5`, uploaded 2026-07-30,
`VALID`, `internalBuildState: IN_BETA_TESTING`, auto-notify on) is the first build
containing the **on-device parsing quality overhaul** (next section) on top of build
51's free-text import wave. Published via the staged foreground flow (asc-archive →
asc-export → builds upload); "test group A" auto-receives. **2.2 (build 48) remains
the build in App Review.** No schema change since V6.

## ✅ 2.2 (build 53) VALID on TestFlight (2026-07-30)

**2.2 build 53** (buildId `b3db3359-1645-4081-b229-3cf95b22bf7c`, uploaded 2026-07-30,
`VALID`, `internalBuildState: IN_BETA_TESTING`, auto-notify on) is the first build
containing the **free-form notation parsing wave** (next section) — eval 25/25.
Staged foreground publish; "test group A" auto-receives. **2.2 (build 48) remains the
build in App Review.** No schema change since V6.

## ✅ 2.2 (build 54) VALID on TestFlight (2026-07-30)

**2.2 build 54** (buildId `fe58f7a6-70d4-448a-a3df-b90d7971d338`, uploaded 2026-07-30
12:45 PT, `VALID`) is the first build containing the **import review timing wave**
(next section). Staged foreground publish (asc-archive → asc-export → builds upload);
"test group A" auto-receives. **2.2 (build 48) remains the build in App Review.**
No schema change since V6.

## `main` wave after build 53 (2026-07-30) — import review timing & dismissal protection

**On `main` (commit `18e599a`), first shipped in build 54.** Adds date & time control to both import
review screens (Scan + Typed Workout) plus HIG sheet-dismissal protection:

- **Workout-level date & time** — the inline `DatePicker` row is replaced by a shared
  `ImportDateSection` (`ImportTimingViews.swift`): compact date picker capped at "now",
  an "Include Time" toggle that progressively reveals a compact time picker.
- **Per-set override** — new `ParsedSetDraft.performedAt: Date?` (nil = inherit the
  workout date). `ImportSetTimingRows` wraps each set row: context menu + mirrored
  leading swipe action activate/remove an override, revealing an indented date+time
  sub-row and a timestamp caption on divergent sets. Because `.swipeActions` suppresses
  the `.onDelete`-synthesized Delete, an explicit trailing destructive Delete (and a
  "Delete Set" menu item) is re-added. `addSet` templates copy `performedAt`; the
  importer stamps `SetEntry.performedAt` per set (`set.performedAt ?? workoutDate`) and
  the `ImportedWorkout` ledger date is the earliest *effective* set date. No parser
  populates per-set `performedAt` — it is a manual review-screen affordance only.
- **Discard protection** — both sheets use `.interactiveDismissDisabled` + a
  "Discard this import?" confirmation dialog (`ExerciseEditorView` pattern). Scan guards
  a reviewed draft with content; Typed Workout also guards non-empty typed text in
  input/processing; the imported phase never blocks.

No schema change (still V6). 648 unit tests green, `make audit` green.

## `main` wave after build 52 (2026-07-30) — free-form notation parsing

**On `main` (commit `bc934e6`), first shipped in build 53.** Driven by a real user note (pole-vault
session) that build 52 mangled — "4 × 20-meter accelerations at 85–90%" became 20 reps.
The deterministic parser learned: hyphenated units ("20-meter"/"20-pound"), en/em-dash
rep ranges ("8–10" → lower bound), intensity percentages as noise, distance B-values
("4x20m" → 4 distance sets), spec-first lines (name after the numbers), "N by M",
single/double/triple rep words, word weight units (pound/kilogram), leading name-filler
stripping ("worked up to … on bench" → "Bench"), and a bare-number weight/reps sanity
threshold. `WorkoutDraftArbiter` scoring gained colon-duration tokens ("1:30" → 90) and
a coverage component (a draft must *explain* the text's numbers, not just avoid
inventing any). FM instructions gained distance-vs-reps, intensity, and
session-total-vs-per-set rules; the structured pass now retries once like the rewrite
pass. **Eval: 25/25 (100%), two consecutive runs** (corpus grew to 16 notation + 9
prose; five-by-five, worked-up-to-a-double, and goblet-squats re-tiered to notation now
that the deterministic parser nails them). 645 unit tests green. No schema change.

## `main` wave after build 51 (2026-07-29) — on-device parsing quality overhaul

**On `main` (commit `1468a1a`), first shipped in build 52.** Rebuilds the FoundationModels parsing
pipeline that both Typed Workout and Scan use, after the live eval measured the old
design at 50% on a 24-case corpus (now 88%):

- **Doctrine restored (model reads, code computes):** the `@Generable` schema now emits
  `setCount` + per-exercise values (Optionals, `.anyOf` units, `.range` counts) and code
  expands the sets — the old schema needed N identical array elements for "NxM" and the
  ~3B model reliably emitted one. Date text is extracted by the model but resolved in
  code (relative words + `HandwrittenWorkoutParser.explicitDate`).
- **`WorkoutDraftArbiter`** (new, pure): the deterministic parser always runs; model
  drafts win only when they score higher against the source text (set-count agreement
  with NxM tokens, unit-aware numeric fidelity incl. spelled numbers, distinct-name
  presence). Notation input now always keeps its exact deterministic parse (12/12).
- **Second model pass:** prose is also rewritten into gym notation lines
  (`rewriteInstructions` → `GeneratedNotation`) and parsed deterministically —
  transliteration beats 12-field extraction on the small model.
- **Guardrail refusals:** default guardrails refuse benign gym prose ("May contain
  sensitive content"); sessions now use
  `SystemLanguageModel(guardrails: .permissiveContentTransformations)`, avoid
  copy/verbatim phrasing in instructions (an anti-regurgitation refusal trigger), and
  retry once — refusals are intermittent. Greedy sampling everywhere; prewarm on sheet
  appear.
- **Eval harness:** 24-case corpus (`WorkoutParseEvalCorpus`) with notation cases pinned
  against the deterministic parser in CI, and an opt-in live-model eval
  (`TEST_RUNNER_MARBLE_FM_EVAL=1 make only TEST=MarbleTests/FoundationModelsLiveEvalTests`,
  needs Apple Silicon + Apple Intelligence) asserting ≥80% pass rate — currently 88%,
  remaining failures are ambiguous prose + intermittent refusals.

## `main` wave after build 50 (2026-07-29) — free-text workout import

**On `main` (commit `112afa9`), first shipped in build 51.** Adds the "Typed Workout" bulk-import path:
`ImportSource.textEntry`, `WorkoutTextEntryView`/`ViewModel` (paste free text → on-device
parse via the existing FoundationModels/deterministic parsers → review with per-exercise
library matching → journal), the new pure `ExerciseMatcher` (aliases + typo-tolerant
token matching), rest-notation parsing ("rest 90s", "90s rest", rest-only lines) with
`ParsedSetDraft.restSeconds` flowing into `SetEntry.restAfterSeconds`, and a
source-parameterised `WorkoutScanImporter`. **No schema change** (V6 untouched — new
enum case is a raw string; no new `@Model`). Unit suite green (594 tests incl. new
`ExerciseMatcherTests`, `WorkoutTextEntryViewModelTests`,
`HandwrittenWorkoutParserRestTests`).

---

## ✅ RESOLVED — the App Group archiving blocker is gone (2026-07-21)

**The two portal steps are no longer required.** 2.2 originally shared the widget snapshot
through an App Group (`group.Prism.marble`), which failed `GatherProvisioningInputs` on both
targets:

```
error: Provisioning profile "Prism marble App Store HealthKit 2026-06-18-2015"
       doesn't support the group.Prism.marble App Group. (in target 'marble')
error: Provisioning profile "Prism marble MarbleWidgets App Store 2026-06-22 build 23"
       doesn't support the group.Prism.marble App Group. (in target 'MarbleWidgets')
```

That group could not be created programmatically — there is no App Groups resource in the
App Store Connect API (`GET /v1/appGroups` → 404 `NOT_FOUND`), `bundleIdCapabilities` has no
setting key for naming a group, and `asc web auth` needs an interactive Apple ID + 2FA.

**The snapshot now travels through a keychain access group instead.** Both existing App Store
profiles already grant a team-wide keychain wildcard — decoded from the live API:

- `Prism marble App Store HealthKit 2026-06-18-2015` → `keychain-access-groups = ['L49MKXGVM4.*', 'com.apple.token']`
- `Prism marble MarbleWidgets App Store 2026-06-22 build 23` → `keychain-access-groups = ['L49MKXGVM4.*', 'com.apple.token']`

So the group `L49MKXGVM4.Prism.marble.shared` is already covered: **no portal capability, no
profile regeneration, no change to the two pinned `PROVISIONING_PROFILE_SPECIFIER` names.**

What changed in the repo:

- `marble.entitlements` — dropped `com.apple.security.application-groups`; HealthKit kept;
  `keychain-access-groups` is a **two-element array whose order is load-bearing**:
  ```xml
  <array>
      <string>$(AppIdentifierPrefix)Prism.marble</string>
      <string>$(AppIdentifierPrefix)Prism.marble.shared</string>
  </array>
  ```
  ⚠️ The **first** entry is the default access group for any keychain write that does not
  name one. `KeychainTokenStore` (Strava OAuth) does not name one, so `Prism.marble` must
  stay first — reordering the array or dropping the first entry silently relocates existing
  users' Strava tokens and logs them out. The `.shared` group carries only the widget
  snapshot, which always names its group explicitly.
- `MarbleWidgets/MarbleWidgets.entitlements` — `keychain-access-groups` is its only content,
  and there it *is* a single entry: `$(AppIdentifierPrefix)Prism.marble.shared`.
- `marble/Shared/SharedDefaults.swift` — `SharedDefaults.suite` is `UserDefaults.standard`
  again, plus a new `SharedKeychain` type that owns the snapshot item
  (`kSecClassGenericPassword`, service `marble.widget.weeklyGoalSnapshot`, accessible
  `AfterFirstUnlockThisDeviceOnly` so Lock Screen families still render).
- `marble/Shared/WeeklyGoalWidgetState.swift` — `publish()` / `loadPublished()` replace
  `save(to:)` / `load(from:)`; staleness and placeholder behaviour are unchanged.

The preferences that used to live in the suite (weekly target, reminder flag, weight unit,
onboarding flag) never needed cross-process sharing: the widget reads only the snapshot, and
the weekly target is baked into that snapshot by `WeeklyGoalWidgetPublisher`. Do not restore
the App Group without a new requirement the keychain snapshot genuinely cannot satisfy.

> ✅ **Verified end to end 2026-07-23: 2.2 (build 47) is on TestFlight and `VALID`**
> (buildId `83f4e8ca-a4cf-41ac-8080-4f8703851a42`, uploaded 08:03 PDT). Archive, export,
> IPA integrity, signing, entitlements (keychain group order verified off the archive), and
> internal distribution passed. Build 47 is the Apple-best-practices build (PR #12).

### The release sequence used for builds 41–47

Use the **existing** `.asc/ExportOptions.plist` — it already maps both bundle IDs to the two
pinned profiles and sets `signingCertificate = Apple Distribution`. A bare export options file
without a `provisioningProfiles` map fails with *"requires a provisioning profile with the
HealthKit feature"*, because manual signing will not infer profiles from the archive.

```sh
make asc-archive
ASC_EXPORT_OPTIONS=$PWD/.asc/ExportOptions.plist make asc-export
asc publish testflight --ipa "$PWD/.asc/artifacts/marble.ipa" --app 6757725234 --group "test group A" --wait
```

Shipped entitlements, read back off the signed archive with `codesign -d --entitlements`:
`marble.app` → `['L49MKXGVM4.Prism.marble', 'L49MKXGVM4.Prism.marble.shared']`,
`MarbleWidgets.appex` → `['L49MKXGVM4.Prism.marble.shared']`, no app-groups key anywhere.

On the **simulator**, keychain access groups are not enforced and `SecItem*` can return
`errSecMissingEntitlement`; every call degrades to "no snapshot", so the widget shows its
neutral "Open Marble" card rather than crashing. CI and `make unit` are unaffected — no unit
test touches the real keychain.

## Archived release state (2026-07-25; not current)

- **2.2 (build 49)** — **on TestFlight, `VALID`**. App Store Connect build ID
  `5fe06de0-fc7a-4829-b4d7-a5f6f15d7f31`, uploaded 2026-07-25 from `main` at
  `4443297` (PR #14). Went to the all-build internal group `test group A` (the group is
  configured to receive every build, so `asc` skipped an explicit assignment).
  **It is NOT attached to the in-review version** — build 48's submission is untouched.
  Archive, export, and processing all passed; the two pinned profiles
  (`Prism marble App Store build 48 2026-07-24` / `… MarbleWidgets …`) were reused unchanged,
  as were both entitlement files.
  Build 49 = build 48 plus: editable/deletable weigh-ins, the Settings **Body** section
  (DOTS picker + quick weight entry), Calendar weight-on-day, monthly-report bodyweight facts,
  immediate Spotlight/Siri refresh for import-created exercises, **deployment target 26.2 →
  26.0**, the **Swift 6 language mode** (app + widget + unit/snapshot targets), `UndoableIntent`,
  and the four closed test gaps (onboarding flow, Settings flow, widget snapshots, V4→V5
  recovery). 519 unit tests, snapshots re-recorded and green, `make audit` green, CI green.
- **2.2 (build 48)** — **submitted and `WAITING_FOR_REVIEW`**. App Store Connect build ID
  `ad513fbe-123e-438c-8030-7982af86e198`; review submission ID
  `0e7f361e-2ac6-484d-b1a3-34ae9869da91`; submitted 2026-07-24 at 15:24 PDT.
  The signed archive and exported IPA passed validation, the processed build is `VALID`,
  and the version remains configured for **manual release** after approval. App Store
  metadata, review notes, and all 30 iPhone/iPad screenshots were synced before submission.
- **2.1 (build 40)** — **LIVE on the App Store**, released 2026-07-21 via
  `asc versions release --version-id 59f2e4c7-1c4b-49b3-a5d3-265ca6da74b1 --confirm`;
  state moved `PENDING_DEVELOPER_RELEASE` → `READY_FOR_SALE` in the API. It carries the
  sessions / sprint-prescription / Exercise-Library / JSON-backup work from builds 35-39.
  **No phased release was configured** (`appStoreVersionPhasedRelease` was null), so it went
  to 100% of users at once — worth creating one *before* releasing next time, since 2.1 was
  the first production build to run the V2→V4 migrations.
- **2.2 (build 47)** — superseded submission candidate; still **on TestFlight, `VALID`** (buildId
  `83f4e8ca-a4cf-41ac-8080-4f8703851a42`, uploaded 2026-07-23 at 08:03 PDT). The internal group
  `test group A` (`514a95e2-28fc-436b-b624-9aaec2963adc`) has access to all builds.
  Build 48 replaced it for App Review. It is build 46 plus the merged Apple-best-practices work
  (PR #12): intents refresh the widget/reminder/Spotlight, complete JSON backup with an
  exhaustiveness guard, Live Activity staleDate + rest-complete notification, TipKit tips
  attached, widget privacy manifest, Audio Graph chart descriptors, Smart Stack relevance +
  quick-log widget link, scoped-query performance pass, and the full `.foregroundStyle`
  migration. Unit suite 505/505, CI green, accessibility audit passed. The 2.2 defect list in
  `ROADMAP.md` is now mostly resolved — re-read it before writing release notes; the on-device
  checklist walk in `TESTING.md` is still the gate before App Review submission.
- **2.0 (build 34)** — superseded by 2.1. Its review is closed; nothing about it is live
  state any more.
- **Working project version: `MARKETING_VERSION = 2.2`, `CURRENT_PROJECT_VERSION = 48`.**
  Build 48 is the submitted candidate. Re-run `make asc-next-build` before any later upload;
  the next valid build number is expected to be 49.

---

## Build history (what each build carried)

- **Build 49:** the known-gap closure build (PR #14, merged 2026-07-25). Five items from a
  source review of build 48. The user-facing one: **a weigh-in can be corrected** —
  `BodyMetricEntryView`'s edit path had exactly one caller and it passed `nil`, so a typo was
  permanent and skewed every DOTS score. Also: DOTS coefficients and quick weight entry in
  Settings, Calendar weight-on-day, monthly-report bodyweight facts, and
  `ExerciseSpotlightIndex.refreshAfterLibraryChange()` from all three import paths (driven by a
  new `WorkoutImporter.Summary.createdExercises`, counted after the save). Engineering:
  deployment target dropped 26.2 → 26.0 (build 48 excluded 26.0/26.1 devices for one API, now
  behind `#available(iOS 26.1, *)`), Swift 6 language mode everywhere except `MarbleUITests`,
  `UndoableIntent` on both set-logging intents, dead glass helpers removed. Tests: onboarding
  and Settings UI flows, a widget snapshot suite for all five families (the layouts moved to
  `marble/Shared/WeeklyGoalWidgetViews.swift`), and a V4→V5 case through the recovery
  container. Two defects were caught by the new tests and fixed in the same build: the widget's
  quick-log Link rendered in system blue, and an unbounded `@Query` for weigh-ins hung the
  Trends render. `@Dependency` for intents was tried and reverted (it traps outside the system
  perform flow).

- **Build 47:** the Apple-best-practices build (PR #12, merged 2026-07-23). Closes the
  "wired up but inert" 2.2 defects: Siri/shortcut-logged sets now refresh the Weekly Goal
  widget, weekly-goal reminder, and Spotlight before the intent returns; backup restore does
  the same; TipKit tips finally present (scan, coaching, PR feed); deleted exercises leave
  Spotlight immediately. Backup JSON now carries ImportedWorkout, ProgressMediaAttachment
  metadata, and CustomNotification with a schema-exhaustiveness guard test. Rest-timer Live
  Activity gained staleDate, a rest-complete local notification (nothing fired at zero
  before), Always-On dimming, a live minimal presentation, and the small activity family.
  New: Audio Graph descriptors on all Trends charts, Smart Stack relevance scoring +
  `PredictableIntent` donation, a quick-log link on the medium widget, `marble://quicklog`,
  the widget extension's own privacy manifest, and the scoped-query performance pass
  (history-token freshness probe, bounded picker query, batched maintenance sweeps).
  Mechanical: `.foregroundColor` fully migrated to `.foregroundStyle`; failure paths use a
  semantic error haptic. Unit suite 505/505 locally and in CI; accessibility audit passed.
- **Build 46:** Daily Highlights motivation is now a quiet footer. The dedicated
  divider, quote icon, “Evening Note” label, serif emphasis, and pagination pills were removed
  in favor of secondary italic copy with a compact author and position line. Rotation, manual
  advancement, the 44-point target, Dynamic Type, VoiceOver, and Reduce Motion behavior remain
  intact. The 460-test unit suite passed locally and in GitHub CI `29976114363`; the focused
  snapshot comparison, quote interaction flow, and focused light/dark accessibility audits
  passed locally. Archive/export, IPA verification, and internal TestFlight processing passed.
- **Build 45:** Daily Highlights now follows Marble's monochrome content system: solid card
  surfaces, gray borders and dividers, compact date treatment, grayscale achievement icons,
  and a stronger result-first hierarchy with no gold or decorative gradients. Quote rotation,
  schedule behavior, screenshot-friendly composition, Dynamic Type, VoiceOver, and Reduce
  Motion behavior are preserved. All **460** unit tests, eight focused snapshots, the time-
  window/quote interaction flow, and both focused accessibility audits passed; GitHub CI
  `29974031009` passed; signed app/widget archive and export passed before TestFlight reached
  `VALID` and `IN_BETA_TESTING`.
- **Build 44:** Performance pass: Trends reuses one full-history PR derivation; Exercise
  Picker derives its recent/favorite/all sections in one memoized pass; launch orphan
  maintenance is gated once per app version; Workout fetches at most one active and five
  completed sessions; and the Daily Highlights minute timeline is isolated to its leaf view.
  All **460** unit tests passed locally and in GitHub CI (`29972031799`); the signed app and
  widget archive/export passed before TestFlight processing reached `VALID` and
  `IN_BETA_TESTING`.
- **Build 43:** Daily Highlights now uses a premium achievement-specific accent treatment,
  removes its Share/export control, and presents three rotating quotes selected from a
  sourced 45-quote public-domain catalog. Automatic quote motion stops under Reduce Motion,
  VoiceOver, and UI testing. All 455 unit tests, the eight focused snapshots, the interaction
  flow, the 5,000-entry benchmark, and both light/dark accessibility audits pass.
- **Build 42:** Daily Highlights adds a local-only, configurable end-of-day celebration in
  Trends with truthful lift/run/PR derivation and a 1080 × 1350 ShareLink export. Rest timer
  reconciliation enforces at most one Live Activity across relaunches and rapid logs. Log
  Again adds subtle best-weight, matched-distance run-time, or bodyweight-rep context.
  Focused logic, performance, snapshots, UI flow, and light/dark accessibility audits pass.
- **Build 39:** Journal and Quick Log show every sprint rep's saved exact/ranged target
  with accessible green check / red x / neutral unscored feedback. Set Details compares the
  recorded result with the frozen per-rep goal and explains the outcome. Additive
  `MarbleSchemaV4`, legacy backfill provenance, backup/restore validation, duplicate/undo/
  intent support, and migration coverage preserve history when an exercise goal changes.
  Commit `3e6d4b6`. Shipped to users in 2.1.
- **Build 38:** the Exercise Library and editor are redesigned end to end. Search, category
  filters, favorites, stable compact summaries, create-from-search, and first-library empty
  states make discovery clear. Explicit tracking types reveal only relevant fields; edits
  remain drafts until Save; validation, dirty-dismissal protection, logged/planned-workout
  impact warnings, and final delete dependency checks protect user data. Sprint is a direct
  type with distance, repeats, exact/ranged target time, and one recovery control.
- **Build 37:** reusable sprint prescriptions add fixed distance, 1–50 repeats,
  an exact or ranged whole-second target time, prescribed recovery, per-rep RPE/rest logging,
  live goal feedback, and summaries across exercise selection and workout planning. The new
  `SprintPrescription` model is additive `MarbleSchemaV3`; backup/restore supports it while
  retaining compatibility with older JSON.
- **Build 36** fixed the build-35 launch crash for stores created
  by earlier releases. The additive V2 schema now uses SwiftData's automatic lightweight
  migration instead of the redundant explicit stage that resolved both endpoints to the
  V2 checksum. It retains first-class workout sessions, focused Trends, JSON backup/restore,
  safer recovery, visible persistence errors, and true Apple Health session bounds.
- **Build 32 baseline:** a performance pass
  for all supported iPhones (A13 floor): range-scoped Trends `@Query`s (thin `TrendsView`
  shell + `TrendsContentView` init-built predicates — the documented dynamic-query
  pattern; "All" stays unbounded by design), day-scoped `ProgressMediaSection` query,
  one-row `updatedAt` freshness probes (`LatestUpdateQueries` + new `updatedAt` indexes
  on SetEntry/SupplementEntry/ProgressMediaAttachment — additive, lightweight migration)
  replacing the per-frame O(n) signature reduces, and Journal-style memoization for
  Supplements grouping. Equivalence test proves scoping is behavior-identical; 3
  `measure()` tripwires (`DerivationPerformanceTests`) pin the 5k-row derivation costs.
  Unit suite = **182 tests**. Deliberately NOT changed: Journal/Calendar full-history
  queries (behavior), chart mark construction (pre-bucketed small N), launch path
  (already deferred).
- **Build 31 baseline:** a workout-import
  overhaul on top of build 30: enriched `ImportedWorkout` ledger (kind/origin/source app/
  device/distance/duration/calories/avg+max HR/elevation/indoor — all additive optional
  fields, lightweight migration) with `SetEntry.importedWorkout` linkage; provenance
  badges in the journal (`ImportedOriginBadge`) + read-only "Imported Workout" section in
  set detail; `ImportedWorkoutDetailView` (stats grid + live HR sparkline, gated ≥8 points
  because Garmin bridges HR sparsely); `HealthAutoImportService` (opt-in foreground
  auto-import via persisted `HKQueryAnchor`, anchor advances only after save); HealthKit
  authorization fixed to `getRequestStatusForAuthorization` (old code misread write-side
  sharing status); parallel per-workout HR enrichment (was serial), max-HR/elevation/
  indoor/source-app/device captured; expanded `activityKind` mapping; Load menu with
  30/90/365-day lookbacks + zero-result Settings guidance; Garmin card with live bridge
  status, numbered setup steps, `gcm-ciq://` deep link (App Store fallback); import
  history section in the hub. Unit suite = **178 tests** (new
  `HealthAutoImportServiceTests`, importer link/detail tests, metadata-parsing tests);
  `ImportFlowUITests` grew to 3 flows; populated fixture seeds a Garmin run so audits
  walk the new UI. **Gotcha reconfirmed:** container `accessibilityIdentifier` clobbers
  child identifiers (Import.GarminBridge moved off the VStack onto the header row).
- **Build 30 baseline:** an iOS 26 design/UX polish pass on top of build 29: an **in-app rest-timer pill** (`tabViewBottomAccessory`,
  observable `RestActivityController.activeRest`, `RestTimerPillView`, End button) so the
  rest countdown is finally visible *inside* the app (the Live Activity mirrors it as
  before); the Journal Import sheet zoom-morphs out of its toolbar button
  (`matchedTransitionSource` on the ToolbarItem — item-level, NOT on the button, which
  corrupts toolbar accessibility); `ToolbarSpacer(.fixed)` separates the primary "+" into
  its own glass capsule on Journal/Trends/Supplements; Add Set gains a Cancel button
  (`.cancellationAction`, Save is `.confirmationAction`); a haptics pass
  (`MarbleHaptics.selection()` on preset chips / trend range / calendar day; Supplements
  quick-add/delete/undo now haptic + explicit `saveOrRollback` with failure toasts).
  Unit suite = **168 tests** (new `RestActivityControllerTests` state-machine coverage);
  new `RestTimerPillUITests` (launches with a real `now` + `MARBLE_ENABLE_REST_PILL`).
- **Host testing caveat (2026-07-01):** two `JournalFlowUITests` cases
  (`testDualDumbbell…`, `testSprint…`) fail on this Mac **on clean main too** (keyboard
  Return-key AX flake in `dismissKeyboardIfPresent`); environmental, not a release gate.
  Everything else in `make ui` + `make audit` is green.
- **Previous baseline:** build 29 added the **personal-records (PR)** feature on top of
  build 28. New pure engine
  `marble/Components/PersonalRecords.swift` computes, all-time and weight/reps-only: a trail
  of every record-setting set (each badged in the Journal + quick-log card), the heaviest and
  most-reps bests (each shown as its full weight × reps combo), and the usual working range.
  The logging screen (`AddSetView`) gains a "Personal best" target card and a live "New PR!"
  banner the moment the entry beats a record (`projectedBadge`), plus a celebratory haptic
  (`MarbleHaptics.celebrate()`). Weight records are unit-normalized (lb/kg) before comparison.
  Build 28 (perf/iOS 26 pass, `RenderMemo`, `@Observable` migration, handwritten workout scan)
  remains underneath. `origin/release/1.9` may still point at the older 1.9 build 20 baseline.
- **Why the 2.1 train existed (historical, resolved):** App Store 2.0 was attached to build
  34 and its `whatsNew` described exactly that build's Trends coaching layer, so builds 35–39
  could not ship under the 2.0 string. They shipped as **2.1**, which released 2026-07-21.
  The question was closed at the time; the current train is now 2.4.
- **Build/test health (2026-07-22):** Xcode 26.6 / iOS 26.5 simulator. Build 46's full
  **460-test** unit suite, focused Daily Highlights snapshot, quote interaction flow, and
  focused light/dark accessibility audits passed locally; CI `29976114363` passed. Build 46's
  Release archive/export and TestFlight processing also passed.
  The build-42 focused
  logic, performance, snapshot, UI, and light/dark accessibility gates **passed**. The prior
  full-suite baseline remains: `make unit` **passed**
  and `make audit` **passed**. `make ui` was **39 passed / 1 failed**; the failure,
  `AppStoreScreenshotUITests.test07TrainingCalendar`, is **proven pre-existing** — it fails
  identically on a clean `origin/main` worktree on this host (`UICalendarView` render timing)
  and is not a release gate. Suite sizes counted from source: `Tests/Unit/` = 51 files / 53
  classes / **460 test methods**; `Tests/UI/` = 17 files / **49 test methods**. Do not
  hand-edit these numbers forward — see `TESTING.md`. Snapshot baselines remain
  host-sensitive; the unchanged Journal surface still produces the known local mismatch.
- **Live Activity wiring:** `MarbleWidgets` is now a real app-extension target embedded in
  the app, `NSSupportsLiveActivities = YES` is set on the app target, and
  `RestTimerAttributes.swift` is shared into the widget target.

---

## What 1.9 contained (vs shipped 1.8) — historical

Features:
- Workout import hub (`marble/Features/Import/`) — Marble as a UI layer over fragmented
  workout sources. **Apple Health** is the universal bridge (Apple Watch, Garmin, and any
  app that syncs to HealthKit), with each workout labeled by its true origin. **Strava** is
  a direct official OAuth 2.0 connector (appears once Strava API keys are set in Info.plist).
  **Garmin** flows in through Apple Health (Garmin Connect → Apple Health), surfaced with a
  "Garmin" badge and an in-app explainer. See "Workout import" below before shipping.
- Progress media crop-editing polish.

Hardening added on top (commit `3612df5`):
- Explicit SwiftData `VersionedSchema` + migration plan (`Persistence/MarbleSchema.swift`).
  The container now self-recovers from a failed migration (backs the store up to
  `*.corrupt`, recreates, in-memory fallback) instead of `fatalError`-crashing on launch.
- `ImportedWorkout` gained a DB-level unique `deduplicationKey`.
- Removed HealthKit force-unwraps; Garmin skips activities with no id/date.
- Swift 6 readiness: value types SwiftData serializes are `nonisolated`
  (the target uses `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`).
- `PrivacyInfo.xcprivacy` added (no tracking/collection; UserDefaults + file-timestamp reasons).
- GitHub Actions CI runs the unit suite on PRs/release pushes (`.github/workflows/ci.yml`).
- New import unit tests (`ImportProviderMappingTests`, `ImportViewModelTests`).
- Workout import hub: Strava OAuth connector (`Strava/StravaClient`, `Strava/StravaProvider`,
  `OAuth/`), Apple Health origin detection (`HealthKitWorkoutProvider.originName`), and a
  Garmin-via-Health explainer. Unit tests in `ImportProviderMappingTests`.

Build 24 hardening:
- Import reliability: source fetch/import re-entry guards, injected import handlers for
  failure tests, batch-level duplicate skipping, and HealthKit sample fetches with no
  artificial 50-workout cap.
- First-run and logging UX: empty Journal start checklist, Add Set "Save + Next",
  split-plan session context, and safer keyboard-visible save controls.
- Visual/test stability: calendar top spacing, refreshed Journal empty + Calendar month
  snapshot baselines, `ExerciseEditor.List` accessibility targeting, max-notification
  footer scrolling, and widget `Info.plist` verification in Makefile test targets.

---

## Workout import — read before shipping

Marble is positioned as a UI layer over fragmented workout sources. All paths are
**ToS-aligned and need no backend**:

- **Apple Health (live, always on):** the universal bridge. One HealthKit query surfaces
  Apple Watch, Garmin, Strava, Wahoo, etc.; `HealthKitWorkoutProvider.originName(...)` reads
  the HK source/device metadata and labels each workout by brand.
- **Garmin (via Apple Health):** the sanctioned route. The user enables Garmin Connect →
  Apple Health (one-time, in Garmin's app); Garmin workouts then appear in the Apple Health
  list with a "Garmin" badge. The Import screen has an explainer + "Open Garmin Connect"
  button. We deliberately **do not** touch Garmin's servers (no reverse-engineered login).
- **Strava (direct, official OAuth 2.0):** `ASWebAuthenticationSession` → code → token
  exchange → bearer, Keychain-stored with auto-refresh; pulls `athlete/activities`
  summaries. Hidden until a developer sets `StravaClientID` / `StravaClientSecret` /
  `StravaRedirectURI` in Info.plist (and an Authorization Callback Domain matching the
  redirect URI's host in the Strava API app). The redirect scheme needs **no**
  `CFBundleURLTypes` entry — `ASWebAuthenticationSession` claims it transiently.
  - Caveat: Strava's token exchange uses `client_secret`. Shipping it in-app is the common
    indie compromise; for production consider a tiny token-exchange proxy and point
    `StravaRedirectURI` / exchange at it.

What's verified: the app and the full unit suite build green on Xcode 26.5 / iOS 26.5 (see
`TESTING.md` for current counts); Strava mapping,
sport-type classification, date parsing, HealthKit origin detection, Strava credential
resolution (env vars → Info.plist), import re-entry, failure handling, and duplicate-batch
skipping are unit-tested; the handwritten-scan parser/importer plus a real Vision-OCR
integration test (`WorkoutTextRecognizerIntegrationTests`) cover the photo-scan pipeline;
`ImportFlowUITests` and `ScanFlowUITests` open the import hub from the Journal and check that
Apple Health, the Garmin bridge, and the Scan capture screen render and dismiss.
What needs a live pass: the Strava OAuth round-trip + real `athlete/activities` JSON (needs
real Strava API keys + account), Garmin→Health labeling against a real Garmin source, and
on-device HealthKit average-HR enrichment.

Note: Apple Health carries workout **summaries** (type, distance, duration, calories, HR —
Marble now reads average HR per workout and adds it to the imported note), not per-set
strength detail (weight×reps). Lift-level data would require Garmin's official Activity API
(FIT files) + a backend — out of scope for this no-backend build.

---

## Signing history: HealthKit upload blocker resolved

The earlier Release archive failed at **code signing**. The blocker path was:

1. **Pending Apple Developer Program License Agreement (PLA).** All provisioning operations
   — Xcode automatic signing AND the `asc` / App Store Connect API — are blocked
   account-wide with:
   > "PLA Update available… Account Holder, **Lorenzo Quaid Sison**, must agree to the
   > latest Program License Agreement."

   **No CLI can accept this.** Apple does not expose PLA acceptance through the App Store
   Connect API (verified: `asc agreements` only covers EULA territories; `asc web` has no
   agreements flow). It must be accepted by the Account Holder signing in at
   <https://developer.apple.com/account>. **Do this first** — nothing else can proceed
   until it clears.

2. **HealthKit signing not provisioned.** 1.9 added the `com.apple.developer.healthkit`
   entitlement (`marble.entitlements`), but no provisioning profile includes it, and this
   Mac's Xcode has no Apple ID account configured for automatic signing. The
   "Apple Distribution: Lorenzo Quaid Sison (L49MKXGVM4)" certificate *is* in the keychain.

**Resolution used for build 22**:

```bash
make asc-publish-testflight \
  ASC_EXPORT_OPTIONS=/absolute/path/to/.asc/ExportOptions.plist \
  ASC_TESTFLIGHT_GROUP="test group A" \
  ASC_TESTFLIGHT_FLAGS="--archive-xcodebuild-flag=CODE_SIGN_STYLE=Manual --archive-xcodebuild-flag=DEVELOPMENT_TEAM=L49MKXGVM4 --archive-xcodebuild-flag=CODE_SIGN_IDENTITY=Apple\\ Distribution --archive-xcodebuild-flag=PROVISIONING_PROFILE_SPECIFIER=Prism\\ marble\\ App\\ Store\\ HealthKit\\ 2026-06-18-2015 --notify"
```

The first automatic-signing attempt still tried the stale wildcard profile and failed:

```text
Provisioning profile "iOS Team Provisioning Profile: *" doesn't include the HealthKit capability.
```

Manual archive signing selected:

```text
Signing Identity: Apple Distribution: Lorenzo Quaid Sison (L49MKXGVM4)
Provisioning Profile: Prism marble App Store HealthKit 2026-06-18-2015
```

For the next TestFlight upload, either keep passing the manual signing flags above or pin
Release signing in `marble.xcodeproj/project.pbxproj` before archiving.

Because the Live Activity widget is now embedded, export signing also needs a provisioning
profile for `Prism.marble.MarbleWidgets`.

**Build 48 signing refresh (2026-07-24):** the older active profiles above were tied to a
distribution certificate whose private key is not installed on this Mac. Two replacement
App Store profiles were created with the installed Apple Distribution certificate
`9M47KCWLU8` and are now pinned in the project and both export-options files:

- `Prism marble App Store build 48 2026-07-24` (`G545NTS973`)
- `Prism marble MarbleWidgets App Store build 48 2026-07-24` (`JF52GQ2SSV`)

**Resolution used for build 23**:
- ASC Bundle ID `Prism.marble.MarbleWidgets` exists (`4L93LB6CMY`).
- ASC App Store profile `Prism marble MarbleWidgets App Store 2026-06-22 build 23`
  exists (`S668TD2D5G`) and is installed locally.
- `.asc/ExportOptions.plist` maps both `Prism.marble` and `Prism.marble.MarbleWidgets`.
- Release signing is pinned per target in `marble.xcodeproj/project.pbxproj`.

At that historical signing check, `make asc-next-build` reported **48**. This is not
the next build number today; always query ASC again before choosing a number.

Historical planned command, kept for context:

```bash
make asc-publish-testflight \
  ASC_EXPORT_OPTIONS=/absolute/path/to/.asc/ExportOptions.plist \
  ASC_TESTFLIGHT_GROUP="test group A" \
  ASC_TESTFLIGHT_FLAGS="--initial-build-number 20"
```

Notes:
- Before the 2026-06-21 upload, 1.9 had no uploaded builds, so the planned command used
  `--initial-build-number 20` to keep build numbers monotonic with the 1.8 train.
- "test group A" is the **internal** TestFlight group (no Beta App Review needed).
- Uploading 1.9 build 29 did **not** submit App Review.
- Build 29 TestFlight notes should use the phone checklist: Personal Records PR badges,
  "Personal best" add-set card, live "New PR!" cue + haptic, launch, rest timer Live
  Activity/widget, Apple Health import, Garmin-via-Health labeling, journal/split logging,
  Trends summary readability, and Strava hidden unless configured.

---

## Historical release decisions (2026-08-24; superseded September 4)

- 2.3 build 56 was public at the 2026-08-24 US storefront verification. Do not invoke another
  release operation for it without fresh live checks.
- 2.4 build 61 is `VALID` and `IN_BETA_TESTING` in internal **test group A**.
  Its external state is `READY_FOR_BETA_SUBMISSION`; external beta review was not requested.
- The AI-first Add release replaces Train with Add / Log / Progress. Its feature
  source is `c8200e2`; exact uploaded merge source is `eead033`.
- App Store version 2.4 is `WAITING_FOR_REVIEW` with build 61 under submission
  `ce4a0d8a-...`. Superseded build 60 submission `5bd874ad-...` is `COMPLETE`.
  Do not confuse submitted with approved or publicly live.
- Build 61 is the current App Review candidate. Its exact source is `9e8346f` and ASC
  build is `bbea8736-...`; it replaced build 60 in review, not public production.
- App Review notes, screenshots, privacy, declarations, usage metrics, migration, and
  physical-device evidence remain distinct from binary processing and submission state.
- The user explicitly approved docs, GitHub `main`, production, and TestFlight
  promotion on 2026-08-24. Preserve exact-SHA provenance and complete live readback.
- Keep App Store submission and public release as distinct states even within that approval.

## Historical 2.2 release decisions (archived; not current)

**2.2 build 48 is waiting for App Review; build 49 is on TestFlight only.** Build 49 does
**not** replace the submission — it was uploaded as a normal TestFlight build while 48 sits in
review. Do not attach 49 to the in-review version or cancel the submission unless review finds
a blocker. If review *does* reject 48, 49 is the natural replacement (it is 48 plus the
known-gap closures below, all verified locally).

Before manually releasing an approved build:

- The local App Store submission gate in `TESTING.md` passed using dedicated iPhone and iPad
  simulators, focused integration tests, deep-link checks, archive inspection, and live
  App Store Connect validation. Keep the hardware-only Apple integration pass as an optional
  check before manual public release, not as a submission blocker.
- **The known gaps are closed in build 49** (`ROADMAP.md` → Known gaps / next up): weigh-ins
  are editable and deletable, the DOTS coefficient picker and quick weight entry live in
  Settings, and import-created exercises reach Spotlight and the Siri phrases immediately.
  **Build 48 — the build in review — still has all three defects**, so keep them out of 2.2
  release notes unless 49 becomes the shipped build.
- ~~**Configure a phased release before releasing this time.**~~ **Done** — verified
  `appStoreVersionPhasedRelease.configured = true` on 2026-07-24 (`make asc-status`, progress
  0/7). 2.1 shipped to 100% at once because it was null. 2.2 carries the V5 migration and the first
  widget surface — both are exactly what phased rollout exists for.
- **Strava posture is unchanged: ship with Strava _unconfigured_.** Leave
  `StravaClientID` / `StravaClientSecret` / `StravaRedirectURI` out of the build so only the
  fully-verified **Apple Health + Garmin-via-Health** paths go out. Strava stays hidden
  unless keys are set, so this is the default — **no code change required**. Promote it only
  after (a) a live OAuth round-trip with real keys and (b) a decision on the in-binary
  `client_secret` (see "Workout import"). Rationale: Strava is the only import path that is
  network-facing, ships a secret, and is unverified end-to-end.
- Keep manual public release a separate, explicitly approved step. Re-check review state and
  phased-release configuration before releasing an approved build.

To release an **approved** version (the step that was missing from the docs until 2.1):

```sh
asc versions release --version-id <appStoreVersion id> --confirm
```

That is what moved 2.1 from `PENDING_DEVELOPER_RELEASE` to `READY_FOR_SALE` in the API.

---

## Cleanup branches (local unless someone pushes them)

- `feature/progress-media-polish` — now **merged into 1.9** (commit `d986bce`); branch kept
  for reference.
- `feature/empire-gamification-refresh` — Empire gamification rework, **not** in 1.9.
- `backup/empire-gamification-dirty-20260617-105344` — full dirty empire worktree as one WIP
  commit; rescue/source branch only.
- `backup/main-stale-20260617-105344` — old stale local `main` before it was reset.

Do not delete/rewrite `backup/*` or `feature/*` branches without an explicit request.

---

## Release rules
- Do not cancel an in-flight App Store review by default.
- Merge `9e8346f` is the exact binary source for production 2.4 build 61.
  The September 4 ASC readback is `READY_FOR_DISTRIBUTION`; its review submission
  `ce4a0d8a-...` is `COMPLETE`. Build 64 is the latest verified uploaded build.
- PR #32 is preparing corrected 2.5 (65); final SHA and upload are pending.
  Build 64 remains internal with known accessibility failures. Bind final suite results, upload receipt, and
  physical-device signoff to the final source commit and actual installed build.
  Review submission, approval, and public storefront availability are separate states.
- **Never delete a branch without pushing it first.** Every local-only branch was archived to
  `origin` on 2026-07-14. Note `feature/empire-gamification-refresh` is the **only** ref that
  holds the Empire source — the branches named `empire-gamification` and
  `backup/empire-gamification-dirty-*` contain **zero** Empire files (commit `4e68df5`
  deleted the feature). A cleanup that keeps the "backup" and drops the "refresh" branch
  destroys the feature while appearing to preserve it.
- Do not bump builds, upload binaries, or submit for review without explicit user approval.
- Never reuse stale `.asc` archives/IPAs — `make asc-publish-*` regenerates them.
- Keep generated artifacts under `.asc/`, which is ignored — **except**
  `.asc/ExportOptions.plist` and `.asc/UploadExportOptions.plist`, which are deliberately
  tracked (`.gitignore` ignores `.asc/*` and negates those two). They carry the
  `provisioningProfiles` map without which export fails on a fresh clone.

---

## Live state checks — RUN THESE before acting

```bash
git fetch --all --prune
git status --short --branch
git branch -vv
make asc-version      # reconcile branch version/build; current train is 2.6 (82 uploaded 2026-09-27)
make asc-status
make asc-builds
make asc-next-build   # query fresh; never reuse a historical expected build number
```
