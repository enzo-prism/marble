import XCTest

/// Exercises the in-app rest pill (the tab-bar bottom accessory). The pill is
/// disabled during UI tests by default so it can't overlay unrelated flows;
/// these tests opt back in via `MARBLE_ENABLE_REST_PILL`.
///
/// Launches with a *real* `now`: the pill's countdown and auto-end run on the
/// wall clock, so the frozen test date would make every rest start expired.
final class RestTimerPillUITests: MarbleUITestCase {
    func testUndoRepeatedSetClearsItsExtendedRest() {
        // The populated fixture includes a 6:40 PM set. Earlier in the day
        // repeating that future entry cannot make the new set the latest.
        // Log a real prior set, end its rest, then repeat it on the live clock.
        launchApp(fixtureMode: "empty", nowISO8601: "", extraEnvironment: ["MARBLE_ENABLE_REST_PILL": "1"])
        forceTap(waitForIdentifier("WorkoutEntry.LogSet"))
        selectExercise(identifier: "BenchPress")
        clearAndType(revealAddSetTextInput("AddSet.Weight"), text: "135")
        waitForIdentifier("Keyboard.LogSet").tap()
        let receipt = waitForIdentifier("AddSet.Logged")
        XCTAssertTrue(receipt.label.contains("135 lb × 10"), receipt.label)
        forceTap(waitForIdentifier("AddSet.Done"))
        navigateToTab(.journal)
        let end = waitForIdentifier("RestPill.End")
        forceTap(end)
        waitForDisappearance(end, timeout: 6)
        forceTap(waitForIdentifier("Journal.QuickLog.LogAgain"))
        let notice = waitForIdentifier("SetLog.Notice")
        XCTAssertTrue(notice.label.contains("Set logged"))
        let extend = waitForIdentifier("RestPill.Extend")
        takeScreenshot("RepeatedSet")
        forceTap(extend)
        forceTap(waitForIdentifier("SetLog.Undo"))
        waitForDisappearance(notice, timeout: 4)
        waitForDisappearance(extend, timeout: 4)
        XCTAssertFalse(app.buttons["RestPill.End"].exists)
    }

    func testRestPillAppearsOnLogAgainAndEndsOnTap() {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        launchApp(
            nowISO8601: formatter.string(from: Date()),
            extraEnvironment: ["MARBLE_ENABLE_REST_PILL": "1"]
        )
        navigateToTab(.journal)

        step("Log the latest set again to start its 60 s rest timer") {
            let logAgain = waitForIdentifier("Journal.QuickLog.LogAgain", timeout: 8)
            forceTap(logAgain)
        }

        let pill = app.descendants(matching: .any).matching(identifier: "RestPill").firstMatch
        step("The rest pill appears above the tab bar") {
            waitFor(pill, timeout: 6)
        }

        step("Ending the rest dismisses the pill") {
            let endButton = app.buttons["RestPill.End"]
            waitFor(endButton)
            forceTap(endButton)
            waitForDisappearance(pill, timeout: 6)
        }
    }
}
