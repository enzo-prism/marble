import XCTest

final class AddSetAccessibilityUITests: MarbleUITestCase {
    func testExercisePickerAndSaveActionsRemainUsableAtLargestAccessibilityText() throws {
        launchApp(
            contentSizeCategory: UIContentSizeCategory.accessibilityExtraExtraExtraLarge.rawValue,
            fixtureMode: "populated",
            extraEnvironment: ["MARBLE_INITIAL_TAB": "journal"]
        )
        openAddSet()
        selectExercise(identifier: "BenchPress")

        let picker = app.buttons["AddSet.ExercisePicker"]
        waitFor(picker, timeout: 8)
        XCTAssertTrue(picker.isHittable)
        XCTAssertEqual(picker.label, "Exercise, Bench Press")
        XCTAssertEqual(picker.value as? String, "Bench Press")
        takeScreenshot("AddSet_A11y_ExerciseRow")

        let history = app.staticTexts["AddSet.LastTime"]
        scrollToElement(history, in: addSetListContainer(), maxSwipes: 20)
        XCTAssertTrue(history.label.contains("185"), history.label)
        XCTAssertTrue(try isAddSetHistoryFullyDrawn(),
                      "The full last time line must be drawn inside its bounds at XXXL.")
        takeScreenshot("AddSet_A11y_LastTime")

        let saveAndNext = app.buttons["AddSet.SaveAndNext"]

        let list = addSetListContainer()
        scrollToElement(saveAndNext, in: list, maxSwipes: 20)
        waitFor(saveAndNext, timeout: 8)
        XCTAssertTrue(saveAndNext.isHittable)
        takeScreenshot("AddSet_A11y_SaveActions")

        let cancel = app.navigationBars.buttons["AddSet.Cancel"]
        waitFor(cancel, timeout: 8)
        XCTAssertTrue(cancel.isHittable)
        XCTAssertEqual(cancel.label, "Cancel")
        XCTAssertTrue(try isNativeToolbarTitleFullyDrawn(identifier: "AddSet.Cancel", title: "Cancel"),
                      "The full native Cancel title must be drawn inside its bounds at XXXL.")
        forceTap(cancel)
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 8))
    }
}
