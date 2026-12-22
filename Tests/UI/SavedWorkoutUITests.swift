import XCTest

final class SavedWorkoutUITests: MarbleUITestCase {
    func testSaveOpenEditRestAndFinish() {
        // The countdown uses the system clock. Leave it running across the import.
        launchApp(fixtureMode: "empty", nowISO8601: "",
                  extraEnvironment: ["MARBLE_ENABLE_REST_PILL": "1"])
        forceTap(waitForIdentifier("Saved.Open", timeout: 10))
        takeScreenshot("SavedEmpty")
        forceTap(waitForIdentifier("Saved.Done"))
        clearAndType(waitForIdentifier("TextEntry.Editor"), text: """
        Marble: Monday power
        Front squat | 2x3 | 145 lb | 180s | Elbows up
        Romanian deadlift | 1x5 | 95 lb | 120s | Soft knees
        """)
        forceTap(waitForIdentifier("TextEntry.Keyboard.Done"))
        forceTap(waitForIdentifier("TextEntry.Preview"))
        XCTAssertTrue(waitForIdentifier("Saved.Summary").label.contains("3 sets"))
        takeScreenshot("Preview")
        forceTap(waitForIdentifier("Saved.Save"))
        waitFor(waitForIdentifier("Saved.Start"))
        takeScreenshot("SavedDetail")
        app.navigationBars.buttons.firstMatch.tap()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "Saved.Row."))
        waitFor(rows.firstMatch)
        XCTAssertEqual(rows.count, 1)
        takeScreenshot("SavedLibrary")
        forceTap(rows.firstMatch)
        forceTap(waitForIdentifier("Saved.Start"))
        XCTAssertTrue(waitForIdentifier("Training.Progress", timeout: 12).label.contains("0 sets logged"))
        XCTAssertTrue(waitForIdentifier("Training.Target").label.contains("145"))
        XCTAssertTrue(waitForIdentifier("Training.Rest").label.contains("180 seconds"))
        XCTAssertTrue(waitForIdentifier("Training.Position").label.contains("1 of 2"))
        takeScreenshot("FirstSet")
        forceTap(waitForIdentifier("Training.Edit"))
        clearAndType(app.textFields["Training.Weight"], text: "135")
        forceTap(waitForIdentifier("Training.Keyboard.Done"))
        clearAndType(app.textFields["Training.RepsInput"], text: "2")
        forceTap(waitForIdentifier("Training.Keyboard.Done"))
        forceTap(waitForIdentifier("Training.Effort"))
        forceTap(app.buttons["Training.Effort.8"])
        takeScreenshot("Edited")
        let log = waitForIdentifier("Training.Confirm")
        XCTAssertTrue(log.label.contains("135 lb × 2"), log.label)
        forceTap(log)
        XCTAssertTrue(waitForIdentifier("Training.Progress").label.contains("1 set logged"))
        XCTAssertTrue(waitForIdentifier("Training.Target").label.contains("145"))
        takeScreenshot("Resting")
        let endRest = waitForIdentifier("RestPill.End")
        forceTap(endRest)
        XCTAssertTrue(endRest.waitForNonExistence(timeout: 5))
        forceTap(waitForIdentifier("Training.Skip"))
        XCTAssertTrue(waitForIdentifier("Training.Target").label.contains("95"))
        forceTap(waitForIdentifier("Training.Skip"))
        let finish = waitForIdentifier("Workout.Finish")
        scrollToElement(finish, in: app)
        forceTap(finish)
        forceTap(waitForIdentifier("Workout.Finish.Confirm"))
        let recent = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "Workout.Recent.")).firstMatch
        forceTap(recent)
        let entries = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "History.Set."))
        XCTAssertEqual(entries.count, 1)
        XCTAssertTrue(entries.firstMatch.label.contains("135 lb × 2"), entries.firstMatch.label)
        XCTAssertTrue(entries.firstMatch.label.contains("RPE 8"), entries.firstMatch.label)
        takeScreenshot("Recorded")
    }
}
