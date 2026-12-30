import Foundation
import SwiftUI
import UIKit

/// `nonisolated` because SwiftData model initialisers default their date
/// parameters to it, and those run off the main actor (a hard error under the
/// Swift 6 language mode).
nonisolated enum AppEnvironment {
    static var now: Date { TestHooks.now }
}

nonisolated enum TestHooks {
    enum FixtureMode: String {
        case populated
        case empty
        case screenshots
    }

    /// Test-only clock override. `nonisolated(unsafe)` because the whole point
    /// is that any context — a `@MainActor` view, a nonisolated model
    /// initialiser, a snapshot test's `setUp` — reads the same "now". Only tests
    /// ever write it, and they do so before the code under test runs.
    nonisolated(unsafe) static var overrideNow: Date?

    static let isUITesting: Bool = environmentFlag("MARBLE_UI_TESTING")
    /// Unit and snapshot test hosts do not set `MARBLE_UI_TESTING`, but they
    /// still must not read or mutate a real composer draft between test runs.
    static let isXCTestProcess: Bool = environmentValue("XCTestConfigurationFilePath") != nil
    static let disableAnimations: Bool = environmentFlag("MARBLE_DISABLE_ANIMATIONS") || isUITesting
    static let forcedColorScheme: ColorScheme? = TestHooks.parseColorScheme(environmentValue("MARBLE_FORCE_COLOR_SCHEME"))
    static let forcedDynamicType: ContentSizeCategory? = TestHooks.parseContentSize(environmentValue("MARBLE_FORCE_DYNAMIC_TYPE"))
    static let forceReduceTransparency: Bool = environmentFlag("MARBLE_FORCE_REDUCE_TRANSPARENCY")
    static let isAccessibilityAudit: Bool = environmentFlag("MARBLE_A11Y_AUDIT")
    /// Keeps deterministic UI-test seeding while hiding controls that exist
    /// only to drive automated tests from App Store screenshot captures.
    static let isAppStoreScreenshotting: Bool = environmentFlag("MARBLE_APP_STORE_SCREENSHOTS")
    static let fixtureMode: FixtureMode = FixtureMode(rawValue: (environmentValue("MARBLE_FIXTURE_MODE") ?? "populated").lowercased()) ?? .populated

    /// Bridges the system Reduce Motion accessibility setting with a test hook.
    /// Read live (not at launch) so accessibility audits see the production
    /// value and tests can force a static variant via `MARBLE_REDUCE_MOTION=1`.
    static var reduceDecorativeMotion: Bool {
        environmentFlag("MARBLE_REDUCE_MOTION") || UIAccessibility.isReduceMotionEnabled
    }
    static let calendarTestDay: String? = environmentValue("MARBLE_TEST_CALENDAR_DAY")?.lowercased()
    static let notificationAuthorizationStatus: String? = environmentValue("MARBLE_NOTIFICATION_AUTHORIZATION")
    static let initialTab: String? = environmentValue("MARBLE_INITIAL_TAB")?.lowercased()
    static let openQuickLogAtLaunch: Bool = environmentFlag("MARBLE_OPEN_QUICK_LOG")
    /// Seeds the App Store screenshots fixture on a normal (non-UI-testing) launch,
    /// for demo recordings that need animations, haptic paths, and no test chrome.
    /// DEBUG-only at the seeding site; the fixture clears the store before seeding.
    static let seedDemoFixtures: Bool = environmentFlag("MARBLE_SEED_DEMO_FIXTURES")
    /// Rest surfaces (the tab-bar rest pill) stay hidden during UI tests so they
    /// can't overlay unrelated flows; the dedicated rest-pill test opts back in.
    static let enableRestPillInUITests: Bool = environmentFlag("MARBLE_ENABLE_REST_PILL")
    /// First-run onboarding never presents under UI testing (it would block all
    /// 36 existing flows, which launch against a fresh store); the dedicated
    /// onboarding test opts back in.
    static let forceOnboarding: Bool = environmentFlag("MARBLE_FORCE_ONBOARDING")

    static var now: Date {
        if let overrideNow { return overrideNow }
        if let envNow = environmentValue("MARBLE_NOW_ISO8601"), let date = parseISO8601(envNow) {
            return date
        }
        return Date()
    }

    static var resetDatabase: Bool {
        guard !usesPersistentIntentTestStore else { return false }
        guard isUITesting || environmentFlag("MARBLE_RESET_DB") else { return false }
        #if DEBUG
        return true
        #else
        return false
        #endif
    }

    static var usesPersistentIntentTestStore: Bool {
        #if DEBUG
        return Bundle.main.object(forInfoDictionaryKey: "MarbleBundleSuffix") as? String == ".validation"
            && UserDefaults.standard.bool(forKey: "marble.validation.persistentIntentStore")
        #else
        return false
        #endif
    }

    static var useInMemoryStore: Bool {
        isUITesting && !usesPersistentIntentTestStore
    }

    @MainActor static func applyGlobalSettings() {
        #if DEBUG
        if Bundle.main.object(forInfoDictionaryKey: "MarbleBundleSuffix") as? String == ".validation",
           environmentFlag("MARBLE_DEVICE_KEEP_AWAKE") {
            // Temporary foreground assertion for explicitly opted-in device
            // validation. Ending/backgrounding this app restores normal lock behavior.
            UIApplication.shared.isIdleTimerDisabled = true
        }
        if isUITesting, Bundle.main.object(forInfoDictionaryKey: "MarbleBundleSuffix") as? String == ".validation" {
            // System tests must attach the same isolated store to the SwiftUI
            // scene and the intents before either creates its first context.
            UserDefaults.standard.set(environmentFlag("MARBLE_SYSTEM_INTENTS"),
                                      forKey: "marble.validation.persistentIntentStore")
        }
        #endif
        if isUITesting, resetDatabase {
            // A fresh store is a first run: the unit and goal were never asked.
            SharedDefaults.suite.removeObject(forKey: SharedDefaults.Key.preferredWeightUnit)
            SharedDefaults.suite.removeObject(forKey: SharedDefaults.Key.weeklySessionTarget)
        }
        if disableAnimations {
            UIView.setAnimationsEnabled(false)
        }
    }

    private static func environmentValue(_ key: String) -> String? {
        ProcessInfo.processInfo.environment[key]
    }

    private static func environmentFlag(_ key: String) -> Bool {
        environmentValue(key) == "1"
    }

    private static func parseISO8601(_ value: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: value) {
            return date
        }
        let fallback = ISO8601DateFormatter()
        return fallback.date(from: value)
    }

    private static func parseColorScheme(_ value: String?) -> ColorScheme? {
        switch value?.lowercased() {
        case "light":
            return .light
        case "dark":
            return .dark
        case "system", nil:
            return nil
        default:
            return nil
        }
    }

    private static func parseContentSize(_ value: String?) -> ContentSizeCategory? {
        guard let value else { return nil }
        switch value {
        case UIContentSizeCategory.extraSmall.rawValue:
            return .extraSmall
        case UIContentSizeCategory.small.rawValue:
            return .small
        case UIContentSizeCategory.medium.rawValue:
            return .medium
        case UIContentSizeCategory.large.rawValue:
            return .large
        case UIContentSizeCategory.extraLarge.rawValue:
            return .extraLarge
        case UIContentSizeCategory.extraExtraLarge.rawValue:
            return .extraExtraLarge
        case UIContentSizeCategory.extraExtraExtraLarge.rawValue:
            return .extraExtraExtraLarge
        case UIContentSizeCategory.accessibilityMedium.rawValue:
            return .accessibilityMedium
        case UIContentSizeCategory.accessibilityLarge.rawValue:
            return .accessibilityLarge
        case UIContentSizeCategory.accessibilityExtraLarge.rawValue:
            return .accessibilityExtraLarge
        case UIContentSizeCategory.accessibilityExtraExtraLarge.rawValue:
            return .accessibilityExtraExtraLarge
        case UIContentSizeCategory.accessibilityExtraExtraExtraLarge.rawValue:
            return .accessibilityExtraExtraExtraLarge
        default:
            return nil
        }
    }
}

extension View {
    func applyTestOverrides() -> some View {
        modifier(TestOverridesModifier(
            colorScheme: TestHooks.forcedColorScheme,
            sizeCategory: TestHooks.forcedDynamicType,
            disableAnimations: TestHooks.disableAnimations,
            reduceTransparency: TestHooks.forceReduceTransparency
        ))
    }
}

private struct TestOverridesModifier: ViewModifier {
    let colorScheme: ColorScheme?
    let sizeCategory: ContentSizeCategory?
    let disableAnimations: Bool
    let reduceTransparency: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        let base = content.preferredColorScheme(colorScheme)
        let transparencyAdjusted = reduceTransparency
            ? AnyView(base.environment(\.marbleReduceTransparencyOverride, true))
            : AnyView(base)
        if let sizeCategory {
            if disableAnimations {
                transparencyAdjusted
                    .environment(\.sizeCategory, sizeCategory)
                    .transaction { transaction in
                        transaction.disablesAnimations = true
                    }
            } else {
                transparencyAdjusted.environment(\.sizeCategory, sizeCategory)
            }
        } else {
            if disableAnimations {
                transparencyAdjusted.transaction { transaction in
                    transaction.disablesAnimations = true
                }
            } else {
                transparencyAdjusted
            }
        }
    }
}
