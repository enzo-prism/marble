import XCTest

final class WorkoutFlowUITests: MarbleUITestCase {
    func testSampleSurvivesClearAndUndoWithoutBecomingRealHistory() {
        launchApp(appearance: .dark, fixtureMode: "empty")
        let sample = waitForIdentifier("WorkoutEntry.Example.Strength", timeout: 10)
        takeScreenshot("SamplesDark")
        forceTap(sample)
        XCTAssertTrue(waitForIdentifier("WorkoutEntry.ExampleNotice").exists)
        forceTap(waitForIdentifier("TextEntry.Clear"))
        forceTap(waitForIdentifier("TextEntry.UndoClear"))
        XCTAssertTrue(waitForIdentifier("WorkoutEntry.ExampleNotice").exists)
        forceTap(waitForIdentifier("TextEntry.Preview"))
        let finish = waitForIdentifier("TextEntry.Import", timeout: 20)
        XCTAssertEqual(finish.label, "Finish example")
        XCTAssertFalse(app.buttons["TextEntry.TrainFromNote"].exists)
        takeScreenshot("SampleReviewDark")
        forceTap(finish)
        navigateToTab(.journal)
        XCTAssertTrue(waitForIdentifier("Journal.StartChecklist").exists)
    }

    func testStartWorkoutReachableFromDefaultAddTab() {
        launchApp(fixtureMode: "empty")
        navigateToTab(.addWorkout)

        forceTap(waitForIdentifier("Workout.Open"))
        waitForIdentifier("Workout.List", timeout: 8)
        forceTap(waitForIdentifier("Workout.Start"))
        waitForIdentifier("Workout.Finish", timeout: 8)
    }

    func testAddWorkoutSupportsLargestAccessibilityText() {
        launchApp(
            contentSizeCategory: UIContentSizeCategory.accessibilityExtraExtraExtraLarge.rawValue,
            fixtureMode: "populated"
        )
        navigateToTab(.addWorkout)

        let editor = app.textViews["TextEntry.Editor"]
        waitFor(editor, timeout: 8)
        XCTAssertTrue(editor.isHittable)
        takeScreenshot("AddLargeText")
        XCTAssertGreaterThan(editor.frame.height, 180, "The primary editor must remain useful at accessibility sizes")
        XCTAssertTrue(waitForIdentifier("WorkoutEntry.LogSet", timeout: 8).isHittable)
    }

    func testWorkoutTextCanBeClearedWithoutSelectingEditorText() {
        launchApp(fixtureMode: "empty")
        navigateToTab(.addWorkout)

        let editor = app.textViews["TextEntry.Editor"]
        waitFor(editor, timeout: 8)
        editor.tap()
        editor.typeText("Bench press 3x8 @ 185 lb")

        let clear = waitForIdentifier("TextEntry.Clear", timeout: 8)
        XCTAssertTrue(clear.isHittable)
        forceTap(clear)

        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        // Empty UITextView exposes a nil accessibility value on the device's
        // iOS 27.2 build. Check the empty state and the return of the direct logging action.
        XCTAssertEqual(editor.value as? String ?? "", "", "Clear should empty the workout draft in one explicit action.")
        XCTAssertFalse(app.buttons["TextEntry.Clear"].exists)
        dismissKeyboardIfPresent()
        XCTAssertTrue(waitForIdentifier("WorkoutEntry.LogSet", timeout: 8).isHittable)
    }

    func testActiveWorkoutAccessoryOpensAndFinishesWorkout() {
        launchApp(
            fixtureMode: "screenshots",
            extraEnvironment: ["MARBLE_ENABLE_REST_PILL": "1"]
        )
        navigateToTab(.addWorkout)

        tapBottomAccessory(waitForIdentifier("SessionPill", timeout: 8))
        waitForIdentifier("Workout.List", timeout: 8)
        let workoutSet = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'Workout.Set.'"))
            .firstMatch
        waitFor(workoutSet, timeout: 8)

        forceTap(waitForIdentifier("Workout.AddSet", timeout: 8))
        waitForIdentifier("AddSet.List", timeout: 8)
        forceTap(waitForIdentifier("AddSet.Cancel", timeout: 8))
        waitForIdentifier("Workout.List", timeout: 8)

        forceTap(waitForIdentifier("Workout.Finish"))

        confirmFinishWorkout()
        waitForIdentifier("Workout.Start")
        let recent = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'Workout.Recent.'")).firstMatch
        waitFor(recent)
    }

    func testDataManagementOpensFromWorkout() {
        launchApp(fixtureMode: "populated")
        navigateToTab(.addWorkout)

        openAddToolbarAction("Workout.Settings")
        // 2.2 moved Data & Backups behind the new Settings screen, below the
        // fold of a lazy List — it isn't in the tree until we scroll to it.
        scrollToElement(app.descendants(matching: .any).matching(identifier: "Settings.Data").firstMatch, in: app)
        forceTap(waitForIdentifier("Settings.Data", timeout: 10))
        waitForIdentifier("Data.Summary", timeout: 15)
        waitForIdentifier("Data.Export")
        waitForIdentifier("Data.Restore")
    }

    /// A tap on a logged set used to save a duplicate. It opens the set now,
    /// and only Repeat logs another, with Undo right there.
    func testTappingALoggedSetEditsAndOnlyRepeatLogsAnother() {
        launchApp(fixtureMode: "screenshots", extraEnvironment: ["MARBLE_ENABLE_REST_PILL": "1"])
        navigateToTab(.addWorkout)
        tapBottomAccessory(waitForIdentifier("SessionPill", timeout: 8))
        waitForIdentifier("Workout.List", timeout: 8)

        let sets = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'Workout.Set.'"))
        waitFor(sets.firstMatch, timeout: 8)
        scrollToElement(sets.firstMatch, in: app)
        let before = sets.count
        forceTap(sets.firstMatch)
        let details = app.navigationBars["Set Details"]
        waitFor(details, timeout: 8)
        details.buttons.firstMatch.tap()
        waitForIdentifier("Workout.List", timeout: 8)
        XCTAssertEqual(sets.count, before, "Opening a set must not log one")

        let repeatButton = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'Workout.Repeat.'")).firstMatch
        scrollToElement(repeatButton, in: app)
        forceTap(repeatButton)
        let undo = waitForIdentifier("SetLog.Undo", timeout: 5)
        XCTAssertEqual(sets.count, before + 1)
        takeScreenshot("RepeatWithUndo")
        forceTap(undo)
        let restored = expectation(for: NSPredicate(format: "count == %d", before), evaluatedWith: sets)
        wait(for: [restored], timeout: 5)
    }

    /// The goal is asked once, after the first finished workout.
    func testFirstFinishedWorkoutAsksForAWeeklyGoal() {
        launchApp(fixtureMode: "empty")
        navigateToTab(.addWorkout)
        forceTap(waitForIdentifier("Workout.Open"))
        forceTap(waitForIdentifier("Workout.Start", timeout: 8))
        forceTap(waitForIdentifier("Workout.AddSet", timeout: 8))
        selectExercise(identifier: "PushUps")
        setReps(10)
        forceTap(revealAddSetSaveButton())
        dismissSheet()
        forceTap(waitForIdentifier("Workout.Finish", timeout: 8))
        confirmFinishWorkout()

        let save = waitForIdentifier("Workout.WeeklyGoal.Save", timeout: 8)
        scrollToElement(save, in: app)
        takeScreenshot("FirstReceiptGoal")
        forceTap(save)
        waitForIdentifier("Workout.WeeklyGoal.Saved", timeout: 5)
    }
}
