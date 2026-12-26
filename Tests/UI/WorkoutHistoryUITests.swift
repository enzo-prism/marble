import XCTest

final class WorkoutHistoryUITests: MarbleUITestCase {
    func testTrainDirectlyFromNoteLogsOnlyTheActualSet() {
        launchApp(fixtureMode: "empty", extraEnvironment: ["MARBLE_DRAFT_NAMESPACE": UUID().uuidString])
        let editor = waitForIdentifier("TextEntry.Editor", timeout: 8)
        takeScreenshot("DefaultAdd")
        clearAndType(editor, text: "Bench Press 3x8 @ 135 lb")
        forceTap(waitForIdentifier("TextEntry.Keyboard.Done", timeout: 8))
        takeScreenshot("PlanNoteInput")
        forceTap(waitForIdentifier("TextEntry.Preview", timeout: 8))
        let start = waitForIdentifier("TextEntry.TrainFromNote", timeout: 20)
        takeScreenshot("PlanNoteReview")
        forceTap(start)
        let confirm = waitForIdentifier("Training.Confirm", timeout: 12)
        let reps = app.steppers["Training.Reps"]
        waitFor(reps, timeout: 8)
        reps.buttons["Training.Reps-Decrement"].tap()
        XCTAssertTrue(waitForIdentifier("Training.Progress").label.contains("0 sets logged"))
        XCTAssertTrue(waitForIdentifier("Training.Next").label.contains("Bench Press"))
        XCTAssertTrue(confirm.label.contains("135 lb × 7"))
        takeScreenshot("NotePlanFirstSet")
        forceTap(confirm)
        XCTAssertTrue(waitForIdentifier("Training.Logged").label.contains("135 lb × 7"))
        takeScreenshot("ConfirmedActualSet")
        let skip = app.buttons["Training.Skip"]
        forceTap(skip)
        let progress = waitForIdentifier("Training.Progress")
        XCTAssertTrue(progress.label.contains("Set 3 of 3"))
        XCTAssertTrue(progress.label.contains("1 skipped"))
        takeScreenshot("SkippedTarget")
        forceTap(waitForIdentifier("Training.Undo"))
        XCTAssertTrue(progress.label.contains("Set 2 of 3"))
        XCTAssertFalse(progress.label.contains("skipped"))
        forceTap(skip)
        forceTap(skip)
        XCTAssertTrue(waitForIdentifier("Training.Progress").label.contains("1 set logged"))
        XCTAssertTrue(waitForIdentifier("Training.End").exists)
        takeScreenshot("EndOfPlan")
        let finish = waitForIdentifier("Workout.Finish", timeout: 8)
        scrollToElement(finish, in: app)
        forceTap(finish)
        forceTap(waitForIdentifier("Workout.Finish.Confirm", timeout: 8))
        XCTAssertTrue(waitForIdentifier("Workout.Receipt.Count").label.contains("1 of 3 sets logged"))
        forceTap(waitForIdentifier("Workout.SaveOriginal"))
        waitForIdentifier("Workout.OriginalSaved")
        takeScreenshot("WorkoutReceipt")
        let recent = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "Workout.Recent."))
        XCTAssertEqual(recent.count, 1)
        forceTap(recent.firstMatch)
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "History.Set."))
        XCTAssertEqual(rows.count, 1)
        XCTAssertTrue(rows.firstMatch.label.contains("× 7"))
        XCTAssertTrue(waitForIdentifier("History.TrainAgain").label.contains("1 set"))
        let original = waitForIdentifier("History.TrainOriginal")
        XCTAssertTrue(original.label.contains("3 sets"))
        takeScreenshot("OriginalOrActual")
        forceTap(original)
        XCTAssertTrue(waitForIdentifier("Training.Progress").label.contains("Set 1 of 3"))
        XCTAssertTrue(waitForIdentifier("Training.Target").label.contains("× 8"))
    }

    func testTimedNoteRequiresTodaysMeasurement() {
        launchApp(fixtureMode: "empty", extraEnvironment: ["MARBLE_DRAFT_NAMESPACE": UUID().uuidString])
        clearAndType(waitForIdentifier("TextEntry.Editor", timeout: 8), text: "Plank 3x45s")
        forceTap(waitForIdentifier("TextEntry.Keyboard.Done", timeout: 8))
        forceTap(waitForIdentifier("TextEntry.Preview", timeout: 8))
        forceTap(waitForIdentifier("TextEntry.TrainFromNote", timeout: 20))
        let confirm = waitForIdentifier("Training.Confirm", timeout: 12)
        XCTAssertFalse(confirm.isEnabled)
        takeScreenshot("TimedSet")
        let time = app.textFields["Training.Time"]
        time.tap()
        time.typeText("32")
        forceTap(waitForIdentifier("Training.Keyboard.Done", timeout: 8))
        XCTAssertTrue(confirm.isEnabled)
        forceTap(confirm)
        XCTAssertTrue(waitForIdentifier("Training.Confirm", timeout: 8).exists)
        XCTAssertFalse(confirm.isEnabled)
        XCTAssertTrue(app.buttons["Training.Undo"].exists)
    }

    func testNoteToNextWorkoutRecordsOnlyConfirmedSets() {
        launchApp(fixtureMode: "empty", nowISO8601: "2026-12-10T18:00:00Z",
                  extraEnvironment: ["MARBLE_DRAFT_NAMESPACE": UUID().uuidString])
        navigateToTab(.addWorkout)
        let editor = app.textViews["TextEntry.Editor"]
        clearAndType(editor, text: "Yesterday\nBench Press 3x8 @ 135 lb")
        forceTap(waitForIdentifier("TextEntry.Keyboard.Done", timeout: 8))
        takeScreenshot("2.8-note")
        forceTap(waitForIdentifier("TextEntry.Preview", timeout: 8))
        let save = waitForIdentifier("TextEntry.Import", timeout: 20)
        takeScreenshot("2.8-review")
        forceTap(save)
        let another = waitForIdentifier("TextEntry.Imported.AddAnother", timeout: 12)
        takeScreenshot("Saved")
        forceTap(another)
        takeScreenshot("Returning")
        forceTap(waitForIdentifier("History.TrainAgain", timeout: 8))
        let confirm = waitForIdentifier("Training.Confirm", timeout: 12)
        takeScreenshot("2.8-train")
        forceTap(confirm)
        forceTap(app.buttons["Training.Edit"])
        let reps = app.textFields["Training.RepsInput"]
        clearAndType(reps, text: "6")
        takeScreenshot("EditedSet")
        forceTap(waitForIdentifier("Training.Keyboard.Done", timeout: 8))
        forceTap(waitForIdentifier("Training.Confirm", timeout: 8))
        forceTap(app.buttons["Training.Skip"])
        XCTAssertFalse(app.buttons["Training.Confirm"].exists)
        let finish = waitForIdentifier("Workout.Finish", timeout: 8)
        scrollToElement(finish, in: app)
        forceTap(finish)
        forceTap(waitForIdentifier("Workout.Finish.Confirm", timeout: 8))
        let completed = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "Workout.Recent.", "2 sets")).firstMatch
        waitFor(completed, timeout: 10)
        forceTap(completed)
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "History.Set."))
        XCTAssertEqual(rows.count, 2)
        XCTAssertTrue(rows.allElementsBoundByIndex.contains { $0.label.contains("6") })
    }

    func testRepeatWorkoutSupportsLargestAccessibilityText() {
        for appearance in [MarbleAppearance.light, MarbleAppearance.dark] {
            launchApp(
                appearance: appearance,
                contentSizeCategory: UIContentSizeCategory.accessibilityExtraExtraExtraLarge.rawValue,
                fixtureMode: "screenshots",
                extraEnvironment: ["MARBLE_DRAFT_NAMESPACE": UUID().uuidString]
            )
            navigateToTab(.addWorkout)
            forceTap(waitForIdentifier("Workout.Open", timeout: 8))
            let finish = app.descendants(matching: .any).matching(identifier: "Workout.Finish").firstMatch
            scrollToElement(finish, in: app)
            forceTap(finish)
            confirmFinishWorkout()
            let recent = app.descendants(matching: .any)
                .matching(NSPredicate(format: "identifier BEGINSWITH 'Workout.Recent.'")).firstMatch
            scrollToElement(recent, in: app)
            forceTap(recent)
            let repeatButton = waitForIdentifier("History.Repeat", timeout: 8)
            scrollToElement(repeatButton, in: app)
            XCTAssertTrue(repeatButton.isEnabled)
            XCTAssertTrue(repeatButton.isHittable)
            XCTAssertGreaterThanOrEqual(repeatButton.frame.height, 44)
            XCTAssertGreaterThan(repeatButton.frame.width, 100)
            takeScreenshot("History_Repeat_XXXL_\(appearance.envValue)")
            repeatButton.tap()
            let summary = waitForIdentifier("TextEntry.ReviewSummary", timeout: 8)
            XCTAssertEqual(summary.label, "2 exercises · 4 sets")
            let title = app.descendants(matching: .any).matching(identifier: "TextEntry.Title").firstMatch
            scrollDownInSteps(to: title)
            XCTAssertTrue(title.isHittable)
            XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "TextEntry.Imported").firstMatch.exists,
                           "Opening a repeat at largest text must still wait for confirmation")
        }
    }

    func testEmptyHistorySupportsLargestAccessibilityText() {
        for appearance in [MarbleAppearance.light, MarbleAppearance.dark] {
            launchApp(
                appearance: appearance,
                contentSizeCategory: UIContentSizeCategory.accessibilityExtraExtraExtraLarge.rawValue,
                fixtureMode: "empty",
                extraEnvironment: ["MARBLE_INITIAL_TAB": "journal"]
            )
            forceTap(waitForIdentifier("Journal.WorkoutHistory", timeout: 8))
            let title = app.staticTexts["No completed sessions"]
            waitFor(title, timeout: 8)
            XCTAssertTrue(title.isHittable, "Empty History must show its explanation at largest text")
            takeScreenshot("History_Empty_XXXL_\(appearance.envValue)")
        }
    }

    func testCompletedSessionOpensEditableRepeatWithoutSaving() {
        launchApp(fixtureMode: "screenshots", extraEnvironment: ["MARBLE_ENABLE_REST_PILL": "1"])
        navigateToTab(.addWorkout)
        tapBottomAccessory(waitForIdentifier("SessionPill", timeout: 8))
        forceTap(waitForIdentifier("Workout.Finish", timeout: 8))
        confirmFinishWorkout()
        let recent = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'Workout.Recent.'")).firstMatch
        waitFor(recent)
        forceTap(recent)
        let repeatButton = waitForIdentifier("History.Repeat", timeout: 8)
        XCTAssertTrue(repeatButton.isEnabled)
        forceTap(repeatButton)
        let title = waitForIdentifier("TextEntry.Title", timeout: 8)
        XCTAssertTrue(title.exists, "Repeat must open structured review without reparsing history")
        let originalTitle = title.value as? String ?? ""
        XCTAssertFalse(originalTitle.isEmpty)
        forceTap(title)
        title.typeText(" Copy")
        let importButton = waitForIdentifier("TextEntry.Import", timeout: 8)
        XCTAssertTrue(importButton.isEnabled)
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "TextEntry.Imported").firstMatch.exists,
                       "Repeating must wait for explicit approval before saving")
        scrollToElement(importButton, in: app)
        forceTap(importButton)
        waitForIdentifier("TextEntry.Imported", timeout: 12)
        forceTap(waitForIdentifier("TextEntry.ImportedDone", timeout: 8))
        XCTAssertTrue(app.navigationBars[originalTitle].waitForExistence(timeout: 8),
                      "Saving the edited copy must leave the original session title unchanged")
    }

    func testEmptyHistoryDateFilterRemainsAccessible() {
        launchApp(fixtureMode: "empty")
        navigateToTab(.journal)
        forceTap(waitForIdentifier("Journal.WorkoutHistory", timeout: 8))
        forceTap(waitForIdentifier("History.FilterDate", timeout: 8))
        XCTAssertTrue(waitForIdentifier("History.Date", timeout: 8).exists)
        forceTap(waitForIdentifier("History.FilterDate"))
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "History.Date").firstMatch.exists)
    }
}
