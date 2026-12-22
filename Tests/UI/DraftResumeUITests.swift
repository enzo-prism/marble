import XCTest

final class DraftResumeUITests: MarbleUITestCase {
    func testLargestTextDateAndTimeControlsRemainReachable() throws {
        let category = UIContentSizeCategory.accessibilityExtraExtraExtraLarge.rawValue
        for appearance in [MarbleAppearance.light, MarbleAppearance.dark] {
            let environment = ["MARBLE_DRAFT_NAMESPACE": UUID().uuidString]
            launchApp(
                appearance: appearance, contentSizeCategory: category,
                fixtureMode: "empty", extraEnvironment: environment
            )
            let editor = waitForIdentifier("TextEntry.Editor", timeout: 8)
            editor.tap()
            editor.typeText("Yesterday: Push\nBench Press 1x8 @ 185 lb")
            dismissKeyboardIfPresent()
            let preview = app.descendants(matching: .any).matching(identifier: "TextEntry.Preview").firstMatch
            scrollToElement(preview, in: app)
            forceTap(preview)
            _ = waitForIdentifier("TextEntry.ReviewSummary", timeout: 15)

            let date = app.datePickers["TextEntry.Date"]
            approachTimingRow(date)
            waitFor(date, timeout: 10)
            revealAboveSave(date, label: app.staticTexts["Date"].firstMatch)
            let dateLabel = app.staticTexts["Date"].firstMatch
            waitFor(dateLabel)
            XCTAssertTrue(dateLabel.isHittable, "The date label must remain visible at largest text")
            XCTAssertTrue(date.isEnabled)
            XCTAssertTrue(date.isHittable)
            XCTAssertFalse(dateLabel.frame.intersects(date.frame), "The date control must not cover its label")
            // The native compact DatePicker exposes its displayed date on its
            // child button; the DatePicker container itself has an empty value.
            let dateButton = date.buttons.firstMatch
            waitFor(dateButton)
            XCTAssertTrue(dateButton.isHittable)
            let reviewedDate = try XCTUnwrap(dateButton.value as? String)
            XCTAssertFalse(reviewedDate.isEmpty)
            takeScreenshot("Composer_Date_XXXL_\(appearance.envValue)")
            dateButton.tap()
            takeScreenshot("Composer_DatePicker_Open_XXXL_\(appearance.envValue)")

            // Opening the native picker must not change the parsed workout date.
            // Relaunch also closes its popover without relying on system button
            // titles, calendar formatting, or a hard-coded dismissal coordinate.
            XCUIDevice.shared.press(.home)
            app.terminate()
            launchApp(
                appearance: appearance, contentSizeCategory: category,
                fixtureMode: "empty", resetDB: false, extraEnvironment: environment
            )
            let resume = app.buttons["WorkoutEntry.Draft.Resume"]
            scrollToElement(resume, in: app)
            forceTap(resume)
            let restoredDate = app.datePickers["TextEntry.Date"]
            approachTimingRow(restoredDate)
            waitFor(restoredDate, timeout: 10)
            revealAboveSave(restoredDate, label: app.staticTexts["Date"].firstMatch)
            let restoredDateButton = restoredDate.buttons.firstMatch
            waitFor(restoredDateButton)
            XCTAssertEqual(restoredDateButton.value as? String, reviewedDate)

            let includeTime = app.switches["TextEntry.IncludeTime"]
            approachTimingRow(includeTime)
            waitFor(includeTime)
            // A multiline switch wrapper can be hittable while its native
            // control is behind the navigation bar after an automatic scroll.
            revealAboveSave(includeTime, label: includeTime)
            XCTAssertTrue(includeTime.isHittable)
            XCTAssertEqual(includeTime.value as? String, "0")
            // SwiftUI exposes the whole multiline label as a Switch wrapper.
            // Its center is outside the native switch, so tap that child directly.
            let nativeSwitch = includeTime.switches.firstMatch
            waitFor(nativeSwitch)
            forceTap(nativeSwitch)
            let enabled = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "value == '1'"), object: includeTime
            )
            XCTAssertEqual(XCTWaiter.wait(for: [enabled], timeout: 5), .completed)
            XCTAssertEqual(includeTime.value as? String, "1")
            // Inspect the switch while its lazy row is visible. Revealing the
            // full picker can legitimately scroll that row out of the tree.
            // On the CI iPhone 17 the picker entered the tree with only its
            // top 14 pt visible. Move the newly inserted row into view before
            // querying its native frame, using the already visible switch.
            let list = app.collectionViews.firstMatch
            let offset = includeTime.frame.maxY - list.frame.midY
            if offset > list.frame.height * 0.1 {
                let start = list.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.76))
                start.press(forDuration: 0,
                            thenDragTo: start.withOffset(CGVector(dx: 0, dy: -offset)),
                            withVelocity: .slow, thenHoldForDuration: 0.3)
            }
            let time = app.datePickers["TextEntry.Time"]
            approachTimingRow(time)
            waitFor(time, timeout: 8)
            revealAboveSave(time, label: app.staticTexts["Time"].firstMatch)
            let timeLabel = app.staticTexts["Time"].firstMatch
            waitFor(timeLabel)
            XCTAssertTrue(timeLabel.isHittable, "The time label must remain visible at largest text")
            XCTAssertTrue(time.isEnabled)
            XCTAssertTrue(time.isHittable)
            XCTAssertFalse(timeLabel.frame.intersects(time.frame), "The time control must not cover its label")
            takeScreenshot("Composer_Time_XXXL_\(appearance.envValue)")
            time.tap()
            takeScreenshot("Composer_TimePicker_Open_XXXL_\(appearance.envValue)")
        }
    }

    // These rows are visited in document order, from the top of each review.
    // Stop as soon as List materializes the row. A second full swipe for a
    // partly visible picker can skip past it and unload it again at XXXL.
    private func approachTimingRow(_ element: XCUIElement) {
        let list = app.collectionViews.firstMatch
        waitFor(list)
        for _ in 0..<20 {
            if element.exists { return }
            let start = list.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.76))
            start.press(forDuration: 0,
                        thenDragTo: start.withOffset(CGVector(dx: 0, dy: -list.frame.height * 0.32)),
                        withVelocity: .slow, thenHoldForDuration: 0.3)
        }
    }

    private func revealAboveSave(_ element: XCUIElement, label: XCUIElement) {
        let save = app.buttons["TextEntry.Import"]
        let list = app.collectionViews.firstMatch
        let navigation = app.navigationBars.firstMatch
        func bounds() -> CGRect {
            label.exists ? element.frame.union(label.frame) : element.frame
        }
        for _ in 0..<10 {
            let top = max(list.frame.minY, navigation.frame.maxY) + 12
            let bottom = min(list.frame.maxY, save.frame.minY) - 12
            let frame = bounds()
            if frame.minY >= top && frame.maxY <= bottom { break }
            // A full swipe can overshoot a compact Date/Time row at XXXL.
            // Correct in either direction, using short, measured drags so both
            // the label and complete native value fit inside the viewport.
            // Aim at the center, not the last visible pixel. A small corrective
            // drag near the scroll indicator can jump back to the previous row.
            let delta = frame.midY - (top + bottom) / 2
            let requested = delta / list.frame.height
            // Keep the drag larger than touch slop; a few-pixel movement can
            // be interpreted as a tap on the content instead of a scroll.
            let fraction = requested < 0
                ? max(-0.32, min(-0.10, requested))
                : min(0.32, max(0.10, requested))
            let start = list.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.58))
            start.press(forDuration: 0,
                       thenDragTo: start.withOffset(CGVector(dx: 0, dy: -fraction * list.frame.height)),
                       withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        XCTAssertGreaterThanOrEqual(bounds().minY, max(list.frame.minY, navigation.frame.maxY) + 8,
                                    "The label and picker must remain below navigation")
        XCTAssertLessThanOrEqual(bounds().maxY, min(list.frame.maxY, save.frame.minY) - 8,
                                 "The entire closed picker must fit above the save action")
    }

    func testLargeTextRecoveryActionsRemainReachable() {
        let environment = ["MARBLE_DRAFT_NAMESPACE": UUID().uuidString]
        launchApp(fixtureMode: "empty", extraEnvironment: environment)
        let editor = app.textViews["TextEntry.Editor"]
        waitFor(editor, timeout: 8)
        editor.tap()
        editor.typeText("Bench Press 3x8")
        XCUIDevice.shared.press(.home)
        app.terminate()
        launchApp(
            appearance: .dark,
            contentSizeCategory: UIContentSizeCategory.accessibilityExtraExtraExtraLarge.rawValue,
            fixtureMode: "empty", resetDB: false, extraEnvironment: environment
        )
        let resume = app.buttons["WorkoutEntry.Draft.Resume"]
        scrollToElement(resume, in: app)
        waitFor(resume, timeout: 8)
        forceTap(resume)
        XCTAssertTrue(waitForIdentifier("TextEntry.Editor", timeout: 8).exists)
    }

    func testReviewedWeightAndDateSurviveTermination() throws {
        let environment = ["MARBLE_DRAFT_NAMESPACE": UUID().uuidString]
        launchApp(fixtureMode: "empty", extraEnvironment: environment)
        let editor = app.textViews["TextEntry.Editor"]
        waitFor(editor, timeout: 8)
        editor.tap()
        editor.typeText("Yesterday: Push\nBench Press 1x8 @ 185 lb")
        dismissKeyboardIfPresent()
        forceTap(waitForIdentifier("TextEntry.Preview", timeout: 8))
        // One line per exercise; tapping it opens the fields.
        let exercise = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'TextEntry.ExerciseSummary.'")).firstMatch
        waitFor(exercise, timeout: 10)
        let date = app.descendants(matching: .any).matching(identifier: "TextEntry.Date").firstMatch
        scrollToElement(date, in: app.collectionViews.firstMatch)
        waitFor(date, timeout: 10)
        let dateButton = date.buttons.firstMatch
        waitFor(dateButton)
        let reviewedDate = try XCTUnwrap(dateButton.value as? String)
        XCTAssertFalse(reviewedDate.isEmpty)
        scrollToElement(exercise, in: app.collectionViews.firstMatch)
        forceTap(exercise)
        let weight = app.textFields.matching(NSPredicate(format: "identifier BEGINSWITH 'TextEntry.Set.Weight.'")).firstMatch
        scrollToElement(weight, in: app.collectionViews.firstMatch)
        waitFor(weight, timeout: 8)
        clearAndType(weight, text: "195")
        let weightID = weight.identifier
        dismissKeyboardIfPresent()
        // Backgrounding flushes pending edits before the termination boundary.
        XCUIDevice.shared.press(.home)
        app.terminate()
        launchApp(fixtureMode: "empty", resetDB: false, extraEnvironment: environment)
        forceTap(waitForIdentifier("WorkoutEntry.Draft.Resume", timeout: 10))
        let restoredDate = app.descendants(matching: .any).matching(identifier: "TextEntry.Date").firstMatch
        scrollToElement(restoredDate, in: app.collectionViews.firstMatch)
        waitFor(restoredDate, timeout: 8)
        XCTAssertEqual(restoredDate.buttons.firstMatch.value as? String, reviewedDate)
        scrollToElement(exercise, in: app.collectionViews.firstMatch)
        forceTap(exercise)
        let restoredWeight = app.textFields[weightID]
        scrollToElement(restoredWeight, in: app.collectionViews.firstMatch)
        XCTAssertEqual(restoredWeight.value as? String, "195")
    }

    func testDiscardedDraftDoesNotReturnAfterRelaunch() {
        let environment = ["MARBLE_DRAFT_NAMESPACE": UUID().uuidString]
        launchApp(fixtureMode: "empty", extraEnvironment: environment)
        let editor = app.textViews["TextEntry.Editor"]
        waitFor(editor, timeout: 8)
        editor.tap()
        editor.typeText("Bench Press 3x8")
        XCUIDevice.shared.press(.home)
        app.terminate()
        launchApp(fixtureMode: "empty", resetDB: false, extraEnvironment: environment)
        forceTap(waitForIdentifier("WorkoutEntry.Draft.Discard", timeout: 10))
        forceTap(app.buttons.matching(identifier: "WorkoutEntry.Draft.ConfirmDiscard").firstMatch)
        XCUIDevice.shared.press(.home)
        app.terminate()
        launchApp(fixtureMode: "empty", resetDB: false, extraEnvironment: environment)
        XCTAssertTrue(waitForIdentifier("TextEntry.Editor", timeout: 8).exists)
        XCTAssertFalse(app.buttons["WorkoutEntry.Draft.Resume"].exists)
    }
}
