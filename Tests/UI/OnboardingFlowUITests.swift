import XCTest

/// The onboarding test Phase 1E promised and 2.2 shipped without: the
/// `MARBLE_FORCE_ONBOARDING` hook existed in the app and had no references in
/// `Tests/` outside the screenshot capture, so nothing verified that first run
/// actually presents and hands over to the app.
///
/// Onboarding is force-enabled here because it is suppressed under UI testing by
/// default — it would otherwise block every other flow, which launch against a
/// fresh store.
final class OnboardingFlowUITests: MarbleUITestCase {
    private func launchOnboarding() {
        launchApp(
            fixtureMode: "empty",
            extraEnvironment: ["MARBLE_FORCE_ONBOARDING": "1"]
        )
    }

    private func waitForMainApp() {
        waitForDisappearance(app.buttons["Onboarding.Done"], timeout: 10)
        // SwiftUI can drop tab-item identifiers after a full-screen cover
        // dismisses. The actual Log button remains visible and tappable.
        let journal = app.tabBars.buttons.matching(NSPredicate(
            format: "identifier == %@ OR label == %@", "Tab.Journal", "Log"
        )).firstMatch
        waitFor(journal, timeout: 10)
        XCTAssertTrue(journal.isHittable)
    }

    func testWelcomeIsOneScreenAndHandsOverToTheApp() {
        launchOnboarding()
        waitForIdentifier("Onboarding.Done", timeout: 10)
        XCTAssertFalse(app.buttons["Onboarding.Continue"].exists)
        forceTap(app.buttons["Onboarding.Done"])
        // A tappable app tab plus the dismissed cover proves the gate let go.
        waitForMainApp()
    }

    /// The unit is asked where it matters, and only once.
    func testWeightUnitIsAskedAtTheFirstWeightedSetAndReachesSettings() {
        launchOnboarding()
        forceTap(waitForIdentifier("Onboarding.Done", timeout: 10))
        waitForMainApp()

        navigateToTab(.addWorkout)
        forceTap(waitForIdentifier("WorkoutEntry.LogSet", timeout: 8))
        selectExercise(identifier: "BenchPress")
        let kg = waitForIdentifier("AddSet.UnitQuestion.kg", timeout: 8)
        takeScreenshot("UnitQuestion")
        forceTap(kg)
        XCTAssertTrue(kg.waitForNonExistence(timeout: 4), "The question disappears once it is answered")
        XCTAssertEqual(waitForIdentifier("AddSet.WeightUnit").value as? String, "kg")
        forceTap(waitForIdentifier("AddSet.Cancel"))

        openAddToolbarAction("Workout.Settings")
        let settingsUnit = waitForIdentifier("Settings.WeightUnit", timeout: 8)
        XCTAssertTrue(
            settingsUnit.buttons["kg"].isSelected,
            "Settings must show the unit chosen in the logger: both read the same key"
        )
    }
}
