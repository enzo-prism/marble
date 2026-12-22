import AppIntents
import Foundation
#if !WIDGET_EXTENSION
import SwiftData
#endif

// MARK: - Dual-target intents
//
// **This file must be a member of BOTH targets:** the `marble` app (which owns the state these
// intents mutate) and the `MarbleWidgets` extension (which needs the *types* visible so it can
// build `Button(intent:)` / `ControlWidgetButton(action:)`). Same arrangement as
// `marble/Features/RestTimer/RestTimerAttributes.swift` — see MarbleWidgets/SETUP.md.
//
// The widget extension cannot see any app-only symbol (`RestActivityController`,
// `Notification.Name.marbleOpenQuickLog`, SwiftData models, `TestHooks`, …). The widget target
// defines `WIDGET_EXTENSION` in `SWIFT_ACTIVE_COMPILATION_CONDITIONS`, so **every** app-only
// reference below lives inside `#if !WIDGET_EXTENSION`, and the file's top-level imports are
// limited to `AppIntents` + `Foundation`, which both targets have.
//
// `LiveActivityIntent` is what makes the rest buttons work: unlike a plain `AppIntent` invoked
// from a widget, it is performed **in the app's process**, so it can reach the live
// `RestActivityController.shared` state machine and the running `Activity`.

/// Adds 30 seconds to the running rest timer, from the Live Activity's "+30s" button.
///
/// Repeated taps accumulate because the controller extends from the *current* end date rather
/// than from now (see `RestActivityController.extendedEnd(from:by:now:)`).
struct ExtendRestIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Extend Rest"
    static let description = IntentDescription("Adds 30 seconds to the running rest timer.")

    /// The exact ActivityKit card that rendered the button. Without this identity, a button
    /// on an old duplicate can accidentally extend a newer timer after the app relaunches.
    /// The description matters now that Siri can call this: empty means the current timer,
    /// and a guessed identifier would make the call a no-op.
    @Parameter(
        title: "Activity ID",
        description: "Internal to the rest timer's Live Activity buttons. Always leave this empty; empty means the current rest timer."
    )
    var activityID: String?

    /// One tap's worth of extra rest. Kept here so the button label and the applied amount
    /// can never drift apart.
    static let extensionSeconds: TimeInterval = 30

    init() {}

    init(activityID: String) {
        self.activityID = activityID
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        await WorkoutActivityController.recoverRest()
        RestActivityController.shared.extend(by: Self.extensionSeconds, activityID: activityID)
        await RestActivityController.shared.waitForPendingLiveActivityOperation()
        await WorkoutActivityController.refresh()
        #endif
        return .result()
    }
}

/// Ends the running rest timer immediately, from the Live Activity's "End" button.
struct EndRestIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "End Rest"
    static let description = IntentDescription("Ends the running rest timer and dismisses it.")

    /// Identifies the card being ended so an obsolete duplicate cannot cancel the current rest.
    @Parameter(
        title: "Activity ID",
        description: "Internal to the rest timer's Live Activity buttons. Always leave this empty; empty means the current rest timer."
    )
    var activityID: String?

    init() {}

    init(activityID: String) {
        self.activityID = activityID
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        RestActivityController.shared.cancelRest(activityID: activityID)
        await RestActivityController.shared.waitForPendingLiveActivityOperation()
        await WorkoutActivityController.refresh()
        #endif
        return .result()
    }
}

/// Opens Marble straight to the set logger.
///
/// Deliberately a near-duplicate of the app-only `OpenQuickLogIntent`: a `ControlWidget` lives
/// in the extension and can only reference intent types the *extension* compiles, so the
/// Control Center / Lock Screen / Action button entry point needs its own shared type.
struct OpenQuickLogControlIntent: AppIntent {
    static let title: LocalizedStringResource = "Log a Set"
    static let description = IntentDescription("Opens Marble straight to the set logger.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult & OpensIntent {
        // A plain `AppIntent` fired from a ControlWidget performs in the
        // *extension* process (unlike `LiveActivityIntent` above), so an
        // in-process `NotificationCenter` post can never reach the app —
        // `openAppWhenRun` foregrounded Marble but the logger never presented.
        // Route through the same `marble://quicklog` deep link the medium
        // widget uses; `ContentView.onOpenURL` opens the sheet.
        .result(opensIntent: OpenURLIntent(MarbleURLs.url("quicklog")))
    }
}

/// These parameters identify the rendered control. They are never populated
/// from free text or untrusted display metrics. Revalidate in the app process.
struct PlannedSetActivityIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Confirm or Undo Planned Set"
    static var isDiscoverable: Bool { false }
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }

    @Parameter(title: "Session") var session: String
    @Parameter(title: "Target") var target: String
    @Parameter(title: "Revision") var revision: String
    @Parameter(title: "Undo") var undo: Bool

    init() {}
    init(session: UUID, target: UUID, revision: UUID, undo: Bool) {
        self.session = session.uuidString
        self.target = target.uuidString
        self.revision = revision.uuidString
        self.undo = undo
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        let context = try AppIntentsSupport.resolvedContainer().mainContext
        guard let sessionID = UUID(uuidString: session), let targetID = UUID(uuidString: target),
              let token = UUID(uuidString: revision) else { throw GuidedWorkout.Failure.changed }
        if undo { await WorkoutActivityController.recoverRest() }
        do {
            try GuidedWorkout.perform(sessionID: sessionID, targetID: targetID, revision: token,
                                      requestID: token, undo: undo, in: context)
        } catch {
            await WorkoutActivityController.refresh()
            throw error
        }
        await AppIntentsSupport.refreshSystemSurfaces(modelContext: context)
        #endif
        return .result()
    }
}

/// A stale control must never change a later set's rest, even in the same workout.
struct WorkoutRestActivityIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Adjust Workout Rest"
    static var isDiscoverable: Bool { false }
    @Parameter(title: "Session") var session: String
    @Parameter(title: "Deadline") var deadline: Double
    @Parameter(title: "Extend") var extend: Bool

    init() {}
    init(session: UUID, deadline: Date, extend: Bool) {
        self.session = session.uuidString
        self.deadline = deadline.timeIntervalSinceReferenceDate
        self.extend = extend
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        let context = try AppIntentsSupport.resolvedContainer().mainContext
        guard let id = UUID(uuidString: session) else { throw GuidedWorkout.Failure.changed }
        await WorkoutActivityController.recoverRest()
        WorkoutActivityController.adjustRest(sessionID: id, deadline: Date(timeIntervalSinceReferenceDate: deadline),
                                             extend: extend, in: context)
        await WorkoutActivityController.refresh()
        #endif
        return .result()
    }
}
