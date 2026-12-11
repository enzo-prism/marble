import Foundation
import StoreKit
import UIKit

/// Decides whether Marble may ask the system for an App Store review.
///
/// Local-only: a date and a couple of counters in `UserDefaults`. Nothing
/// is sent anywhere, and there is no custom rate-us UI — the system dialog
/// is the only prompt. Call only after a real success. Never from launch.
nonisolated enum ReviewPrompt {
    nonisolated enum Event: Equatable {
        /// A workout session that was finished with at least one set.
        case finishedWorkout
        /// An imported workout that actually saved sets.
        case importedWorkout
        /// A set that beat an existing personal record (not the first-ever set).
        case personalRecord
    }

    /// 45 days between system review requests. Apple also rate-limits the
    /// dialog; this keeps Marble from asking on every success in between.
    nonisolated static let cooldown: TimeInterval = 45 * 24 * 60 * 60

    nonisolated enum Key {
        static let lastRequestAt = "reviewPrompt.lastRequestAt"
        static let firstSuccess = "reviewPrompt.firstSuccess"
    }

    static func shouldRequest(firstSuccess: Date?, lastRequestAt: Date?, now: Date,
                              calendar: Calendar = .current) -> Bool {
        guard let firstSuccess, calendar.startOfDay(for: now) > calendar.startOfDay(for: firstSuccess) else {
            return false
        }
        return lastRequestAt.map { now.timeIntervalSince($0) >= cooldown } ?? true
    }

    @MainActor
    static func consider(after event: Event, defaults: UserDefaults = .standard,
                         now: Date = AppEnvironment.now, isUITesting: Bool = TestHooks.isUITesting) {
        guard !isUITesting, !isRunningInXCTest else { return }
        let first = defaults.object(forKey: Key.firstSuccess) as? Date
        if first == nil {
            defaults.set(now, forKey: Key.firstSuccess)
            return
        }
        guard shouldRequest(firstSuccess: first, lastRequestAt: defaults.object(forKey: Key.lastRequestAt) as? Date,
                            now: now), requestSystemReview() else { return }
        defaults.set(now, forKey: Key.lastRequestAt)
    }

    /// `AppStore.requestReview(in:)` needs a foreground scene. Siri finish
    /// and headless tests have none — returning false leaves the cooldown
    /// unstamped so a later in-app success can still ask.
    @MainActor
    @discardableResult
    static func requestSystemReview() -> Bool {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive })
                ?? scenes.first else {
            return false
        }
        AppStore.requestReview(in: scene)
        return true
    }

    /// The test bundle is loaded in-process with the app host. Asking during
    /// `make unit` would present Apple's dialog over the suite.
    private static var isRunningInXCTest: Bool {
        NSClassFromString("XCTestCase") != nil
    }
}
