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

        let heading = app.staticTexts["AddSet.LastTimeHeading"]
        scrollToElement(heading, in: addSetListContainer())
        XCTAssertTrue(try isAddSetHistoryHeadingFullyDrawn(),
                      "The full Last time heading must be drawn inside its bounds at XXXL.")
        takeScreenshot("AddSet_A11y_HistoryHeading")

        for identifier in ["AddSet.LastTime.Value.Weight", "AddSet.LastTime.Value.Rest", "AddSet.LastTime.LoggedAt"] {
            let text = app.staticTexts[identifier]
            let list = addSetListContainer()
            scrollToElement(text, in: list, maxSwipes: 20)
            // The two-line timestamp can be hittable with only its first
            // line above the tab bar's accessibility frame. Move the whole
            // label into the viewport before checking the rendered glyphs.
            let bottom = list.frame.minY + list.frame.height * 0.78
            if text.exists, text.frame.maxY > bottom {
                let start = list.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.75))
                let distance = min(list.frame.height * 0.35, text.frame.maxY - bottom + 24)
                start.press(forDuration: 0, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -distance)),
                            withVelocity: .slow, thenHoldForDuration: 0.25)
            }
            // The pinned section header can cover the top of a hittable label.
            // Bring the entire value below it before reading the pixels.
            let heading = app.staticTexts["AddSet.LastTimeHeading"]
            for _ in 0..<4 where heading.exists && text.exists && heading.frame.maxY + 4 > text.frame.minY {
                let start = list.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.45))
                let distance = min(list.frame.height * 0.3, heading.frame.maxY + 24 - text.frame.minY)
                start.press(forDuration: 0, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)),
                            withVelocity: .slow, thenHoldForDuration: 0.25)
            }
            XCTAssertTrue(try isAddSetHistoryTextFullyDrawn(identifier: identifier),
                          "The complete \(identifier) text must be drawn inside its bounds at XXXL.")
            takeScreenshot("AddSet_A11y_\(identifier)")
        }

        let saveAndNext = app.buttons["AddSet.SaveAndNext"]
        let toolbarSave = app.navigationBars.buttons["AddSet.Save"]

        let list = addSetListContainer()
        scrollToElement(saveAndNext, in: list, maxSwipes: 20)
        waitFor(saveAndNext, timeout: 8)
        XCTAssertTrue(saveAndNext.isHittable)

        waitFor(toolbarSave, timeout: 8)
        XCTAssertTrue(toolbarSave.isHittable)
        takeScreenshot("AddSet_A11y_SaveActions")

        let cancel = app.navigationBars.buttons["AddSet.Cancel"]
        waitFor(cancel, timeout: 8)
        XCTAssertTrue(cancel.isHittable)
        XCTAssertEqual(cancel.label, "Cancel")
        for (identifier, title) in [("AddSet.Cancel", "Cancel"), ("AddSet.Save", "Save")] {
            XCTAssertTrue(try isNativeToolbarTitleFullyDrawn(identifier: identifier, title: title),
                          "The full native \(title) title must be drawn inside its bounds at XXXL.")
        }
        forceTap(cancel)
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 8))
    }
}
