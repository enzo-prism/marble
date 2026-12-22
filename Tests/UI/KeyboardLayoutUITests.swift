import XCTest

final class KeyboardLayoutUITests: MarbleUITestCase {
    func testKeyboardLogsOneSetAndUndoReturnsToAnEmptyJournal() {
        launchApp(fixtureMode: "empty", extraEnvironment: ["MARBLE_INITIAL_TAB": "journal"])
        openAddSet()
        selectExercise(identifier: "BenchPress")
        clearAndType(revealAddSetTextInput("AddSet.Weight"), text: "135")
        let action = waitForIdentifier("Keyboard.LogSet", timeout: 8)
        XCTAssertTrue(action.isHittable)
        action.tap()
        XCTAssertTrue(waitForIdentifier("AddSet.Logged").label.contains("135 lb"))
        app.buttons["AddSet.Undo"].tap()
        XCTAssertTrue(app.buttons["AddSet.Undo"].waitForNonExistence(timeout: 4))
        let cancel = app.navigationBars.buttons["AddSet.Cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 4))
        cancel.tap()
        XCTAssertTrue(waitForIdentifier("Journal.StartChecklist", timeout: 8).exists)
    }

    func testAddSetKeyboardLayout() {
        launchApp(fixtureMode: "empty")
        navigateToTab(.journal)

        openAddSet()
        selectExercise(identifier: "BenchPress")

        let weightField = revealAddSetTextInput("AddSet.Weight")
        weightField.tap()
        XCTAssertTrue(app.keyboards.element.exists)
        XCTAssertTrue(app.navigationBars.buttons["AddSet.Cancel"].exists)

        takeScreenshot("AddSet_KeyboardVisible")

        dismissKeyboardIfPresent()

        let list = addSetListContainer()
        let notesField = textInput("AddSet.Notes")
        scrollToElement(notesField, in: list)
        waitFor(notesField)
        notesField.tap()
        XCTAssertTrue(app.keyboards.element.exists)
        takeScreenshot("AddSet_NotesKeyboardVisible")
    }
}
