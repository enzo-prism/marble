import XCTest

final class JournalFlowUITests: MarbleUITestCase {
    func testExerciseLibraryHeadersRemainVisibleAtLargestAccessibilityText() {
        launchApp(
            contentSizeCategory: UIContentSizeCategory.accessibilityExtraExtraExtraLarge.rawValue,
            fixtureMode: "populated"
        )
        navigateToTab(.journal)
        openAddSet()

        let exercisePicker = app.buttons["AddSet.ExercisePicker"]
        waitFor(exercisePicker, timeout: 8)
        exercisePicker.tap()
        let pickerList = waitForIdentifier("ExercisePicker.List", timeout: 8)

        let recent = app.staticTexts["Recent"]
        let allExercises = app.staticTexts["All Exercises"]
        waitFor(recent, timeout: 8)
        XCTAssertGreaterThan(recent.frame.height, 0)
        if !allExercises.waitForExistence(timeout: 2) {
            scrollToElement(allExercises, in: pickerList, maxSwipes: 14)
        }
        waitFor(allExercises, timeout: 8)
        XCTAssertGreaterThan(allExercises.frame.height, 0)

        let manage = app.buttons["ExercisePicker.Manage"]
        waitFor(manage, timeout: 8)
        forceTap(manage)
        waitForIdentifier("ManageExercises.List", timeout: 8)
        let exerciseCount = app.staticTexts
            .matching(NSPredicate(format: "label MATCHES %@", "^[0-9]+ Exercises?$"))
            .firstMatch
        waitFor(exerciseCount, timeout: 8)
        XCTAssertGreaterThan(exerciseCount.frame.height, 0)
    }

    func testExerciseLibrarySupportsLargestAccessibilityText() {
        launchApp(
            contentSizeCategory: UIContentSizeCategory.accessibilityExtraExtraExtraLarge.rawValue,
            fixtureMode: "empty"
        )
        navigateToTab(.journal)
        openAddSet()

        let exercisePicker = app.buttons["AddSet.ExercisePicker"]
        waitFor(exercisePicker)
        exercisePicker.tap()
        waitForIdentifier("ExercisePicker.List", timeout: 8)
        let manage = app.buttons["ExercisePicker.Manage"]
        let create = app.buttons["ExercisePicker.Create"]
        waitFor(manage)
        waitFor(create)
        XCTAssertTrue(manage.isHittable)
        XCTAssertTrue(create.isHittable)

        forceTap(create)
        waitForIdentifier("ExerciseEditor.List", timeout: 8)
        let name = app.textFields["ExerciseEditor.Name"]
        waitFor(name)
        XCTAssertTrue(name.isHittable)
        XCTAssertFalse(app.buttons["ExerciseEditor.Save"].isEnabled)

        let tracking = app.buttons["ExerciseEditor.TrackingType"]
        scrollToElement(tracking, in: app.collectionViews.firstMatch)
        forceTap(tracking)
        let timed = app.buttons["ExerciseEditor.Template.timed"]
        scrollToElement(timed, in: app.collectionViews.firstMatch, maxSwipes: 18)
        forceTap(timed)
        waitFor(tracking)
        XCTAssertTrue(tracking.label.contains("Timed"))
    }

    func testEmptyJournalShowsStartChecklistActions() {
        launchApp(fixtureMode: "empty")
        navigateToTab(.journal)

        let checklist = waitForIdentifier("Journal.StartChecklist", timeout: 8)
        XCTAssertTrue(checklist.exists)
        _ = waitForIdentifier("Journal.StartChecklist.LogSet")
        _ = waitForIdentifier("Journal.StartChecklist.Import")
        _ = waitForIdentifier("Journal.StartChecklist.CreateSplit")
    }

    func testLogTwoSetsFromAddAndUndoOnlyTheSecond() {
        launchApp(appearance: .dark, fixtureMode: "empty",
                  nowISO8601: "",
                  extraEnvironment: ["MARBLE_ENABLE_REST_PILL": "1"])
        forceTap(waitForIdentifier("WorkoutEntry.LogSet"))
        selectExercise(identifier: "BenchPress")
        let weight = revealAddSetTextInput("AddSet.Weight")
        clearAndType(weight, text: "135")
        dismissKeyboardIfPresent()
        let log = app.buttons["AddSet.SaveAndNext"]
        XCTAssertTrue(log.isHittable)
        takeScreenshot("BeforeLogging")
        log.doubleTap()
        let receipt = waitForIdentifier("AddSet.Logged")
        XCTAssertTrue(receipt.label.contains("Set 1"), receipt.label)
        XCTAssertTrue(receipt.label.contains("135 lb × 10"), receipt.label)
        XCTAssertTrue(waitForIdentifier("AddSet.RestRemaining").exists)
        takeScreenshot("FirstSetLogged")
        forceTap(waitForIdentifier("AddSet.Weight.Increase"))
        forceTap(waitForIdentifier("AddSet.Reps.Decrease"))
        XCTAssertTrue(receipt.label.contains("135 lb × 10"), "Editing must not change the previous set.")
        forceTap(log)
        XCTAssertTrue(receipt.label.contains("Set 2"), receipt.label)
        XCTAssertTrue(receipt.label.contains("140 lb × 9"), receipt.label)
        takeScreenshot("NextSetLogged")
        forceTap(waitForIdentifier("AddSet.Undo"))
        XCTAssertTrue(receipt.waitForNonExistence(timeout: 4))
        XCTAssertFalse(app.buttons["AddSet.Undo"].exists)
        XCTAssertEqual(weight.value as? String, "140")
        // Exercise cell reuse. The personal-best card may still be drawing
        // the previous record when SwiftData detaches the deleted entry.
        for _ in 0..<3 {
            log.tap()
            XCTAssertTrue(receipt.waitForExistence(timeout: 4))
            XCTAssertTrue(receipt.label.contains("Set 2"), receipt.label)
            XCTAssertTrue(receipt.label.contains("140 lb × 9"), receipt.label)
            app.buttons["AddSet.Undo"].tap()
            XCTAssertTrue(receipt.waitForNonExistence(timeout: 4))
            XCTAssertTrue(app.buttons["AddSet.Weight.Decrease"].isHittable)
        }
        let done = app.navigationBars.buttons["AddSet.Done"]
        XCTAssertEqual(done.label, "Done")
        forceTap(done)
        navigateToTab(.journal)
        let rows = setRows(in: waitForIdentifier("Journal.List"))
        // The NavigationLink and the label both expose the same entry ID.
        let identifiers = Set(rows.allElementsBoundByIndex.map(\.identifier))
        XCTAssertEqual(identifiers.count, 1, "\(identifiers)")
        XCTAssertTrue(rows.firstMatch.label.contains("135"), rows.firstMatch.label)
        takeScreenshot("JournalAfterUndo")
    }

    func testSaveAndNextKeepsLoggerOpen() {
        launchApp(fixtureMode: "empty")
        navigateToTab(.journal)

        openAddSet()
        selectExercise(identifier: "BenchPress")

        let weightField = revealAddSetTextInput("AddSet.Weight")
        clearAndType(weightField, text: "135")
        dismissKeyboardIfPresent()

        setReps(5)

        let saveAndNext = app.buttons["AddSet.SaveAndNext"]
        if !saveAndNext.waitForExistence(timeout: 2) {
            app.swipeUp()
        }
        forceTap(saveAndNext, timeout: 6)

        waitFor(app.navigationBars["Log Set"], timeout: 6)
        XCTAssertTrue(app.buttons["AddSet.SaveAndNext"].exists)

        dismissSheet()
    }

    func testAddEditDuplicateDeleteSet() {
        step("Launch and open Journal tab") {
            launchApp(fixtureMode: "empty")
            navigateToTab(.journal)
        }

        step("Add a new set") {
            openAddSet()
            selectExercise(identifier: "BenchPress")

            let weightField = revealAddSetTextInput("AddSet.Weight")
            clearAndType(weightField, text: "185")
            dismissKeyboardIfPresent()

            let reps = revealAddSetTextInput("AddSet.Reps")
            clearAndType(reps, text: "5")
            XCTAssertEqual(reps.value as? String, "5")
            // The numeric keyboard can cover the footer even after XCTest
            // reports a successful Done tap. Log via its visible toolbar.
            let logButton = app.buttons["Keyboard.LogSet"]
            waitFor(logButton, timeout: 6)
            XCTAssertTrue(logButton.isHittable)
            logButton.tap()
            let logSetNav = app.navigationBars["Log Set"]
            let receipt = waitForIdentifier("AddSet.Logged")
            XCTAssertTrue(receipt.label.contains("185 lb × 5"), receipt.label)
            dismissSheet()
            waitForDisappearance(logSetNav, timeout: 6)
            _ = waitForIdentifier("Journal.List", timeout: 8)
        }

        step("Edit the latest set") {
            let list = waitForIdentifier("Journal.List", timeout: 8)
            let rows = setRows(in: list)
            let latestRow = rows.element(boundBy: 0)
            waitFor(latestRow, timeout: 8)
            forceTap(latestRow)
            if !app.navigationBars["Set Details"].waitForExistence(timeout: 3) {
                forceTap(latestRow)
            }
            waitFor(app.navigationBars["Set Details"], timeout: 6)
            let detailWeight = textInput("SetDetail.Weight")
            if !detailWeight.waitForExistence(timeout: 4) {
                app.swipeUp()
            }
            waitFor(detailWeight, timeout: 6)
            clearAndType(detailWeight, text: "190")

            let detailReps = textInput("SetDetail.Reps")
            if !detailReps.waitForExistence(timeout: 4) {
                app.swipeUp()
            }
            waitFor(detailReps, timeout: 6)
            clearAndType(detailReps, text: "6")

            let backButton = app.navigationBars.buttons.element(boundBy: 0)
            waitFor(backButton)
            backButton.tap()

            _ = waitForIdentifier("Journal.List", timeout: 8)
            let updatedList = waitForIdentifier("Journal.List", timeout: 8)
            let updatedRows = setRows(in: updatedList)
            let latestUpdatedRow = updatedRows.element(boundBy: 0)
            waitFor(latestUpdatedRow, timeout: 8)
            forceTap(latestUpdatedRow)
            waitFor(app.navigationBars["Set Details"], timeout: 6)
            let verifyWeight = textInput("SetDetail.Weight")
            if !verifyWeight.waitForExistence(timeout: 4) {
                app.swipeUp()
            }
            waitFor(verifyWeight, timeout: 6)
            XCTAssertEqual(verifyWeight.value as? String, "190")
            let verifyReps = textInput("SetDetail.Reps")
            if !verifyReps.waitForExistence(timeout: 4) {
                app.swipeUp()
            }
            waitFor(verifyReps, timeout: 6)
            XCTAssertEqual(verifyReps.value as? String, "6")
            let backAgain = app.navigationBars.buttons.element(boundBy: 0)
            waitFor(backAgain)
            backAgain.tap()
        }

        step("Duplicate the latest set") {
            let listAfterEdit = waitForIdentifier("Journal.List", timeout: 8)
            let updatedRows = setRows(in: listAfterEdit)
            let updatedRow = updatedRows.element(boundBy: 0)
            waitFor(updatedRow, timeout: 8)
            updatedRow.swipeRight()
            let duplicateButton = app.buttons["Duplicate"]
            waitFor(duplicateButton)
            duplicateButton.tap()

            let listAfterDuplicate = waitForIdentifier("Journal.List", timeout: 8)
            let duplicatedRows = setRows(in: listAfterDuplicate)
            let secondRow = duplicatedRows.element(boundBy: 1)
            waitFor(secondRow, timeout: 8)
        }

        step("Delete and undo") {
            let list = waitForIdentifier("Journal.List", timeout: 8)
            let rows = setRows(in: list)
            let firstRow = rows.element(boundBy: 0)
            waitFor(firstRow, timeout: 8)
            firstRow.swipeLeft()
            let deleteButton = app.buttons["Delete"]
            waitFor(deleteButton)
            deleteButton.tap()

            _ = waitForIdentifier("Toast", timeout: 5)
            let undoButton = app.buttons["Undo"]
            if undoButton.exists {
                undoButton.tap()
                let listAfterUndo = waitForIdentifier("Journal.List", timeout: 8)
                let rowsAfterUndo = setRows(in: listAfterUndo)
                XCTAssertTrue(rowsAfterUndo.element(boundBy: 1).waitForExistence(timeout: 6))
            }
        }
    }

    func testRunUnitsPresetsAndDurationStaySeparate() {
        launchApp(appearance: .dark, fixtureMode: "empty", extraEnvironment: ["MARBLE_INITIAL_TAB": "journal"])
        openAddSet()
        selectExercise(identifier: "Run")
        let distance = waitForIdentifier("AddSet.Distance")
        let unit = waitForIdentifier("AddSet.DistanceUnit")
        XCTAssertGreaterThanOrEqual(unit.frame.minX - distance.frame.maxX, 8)
        forceTap(unit)
        let meters = app.buttons["Meters"].firstMatch
        waitFor(meters)
        forceTap(meters)
        forceTap(waitForIdentifier("AddSet.DistancePreset.100"))
        let presets = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "AddSet.DistancePreset."))
        XCTAssertEqual(presets.count, 5)
        for button in presets.allElementsBoundByIndex {
            XCTAssertTrue(app.windows.firstMatch.frame.contains(button.frame))
            XCTAssertGreaterThanOrEqual(button.frame.width, 44)
        }
        let hours = waitForIdentifier("DurationPicker.Hours")
        forceTap(hours)
        let hour = app.buttons["1h"].firstMatch
        waitFor(hour)
        forceTap(hour)
        let minutes = waitForIdentifier("DurationPicker.Minutes")
        let seconds = waitForIdentifier("DurationPicker.Seconds")
        XCTAssertEqual(hours.value as? String, "1")
        XCTAssertEqual(hours.frame.height, minutes.frame.height, accuracy: 1)
        XCTAssertEqual(minutes.frame.height, seconds.frame.height, accuracy: 1)
        XCTAssertFalse(minutes.frame.intersects(seconds.frame))
        takeScreenshot("RunDistanceAndDuration")
        forceTap(revealAddSetSaveButton())
        waitForIdentifier("AddSet.Logged")
    }

    func testAddDurationSetDoesNotCrash() {
        step("Launch and open Journal tab") {
            launchApp(fixtureMode: "empty")
            navigateToTab(.journal)
        }

        step("Add a duration set") {
            openAddSet()
            selectExercise(identifier: "Plank")

            let saveButton = revealAddSetSaveButton()
            forceTap(saveButton)

            if app.navigationBars["Log Set"].exists {
                dismissSheet()
            }
            waitForDisappearance(app.navigationBars["Log Set"], timeout: 6)

            let list = waitForIdentifier("Journal.List", timeout: 8)
            let rows = setRows(in: list)
            XCTAssertTrue(rows.element(boundBy: 0).exists)
        }
    }

    func testAddSetAfterExerciseDeletionDoesNotCrash() {
        step("Launch and open Journal tab") {
            launchApp(fixtureMode: "empty")
            navigateToTab(.journal)
        }

        step("Create and delete an exercise while Add Set is open") {
            openAddSet()

            let exercisePicker = app.buttons["AddSet.ExercisePicker"]
            waitFor(exercisePicker)
            exercisePicker.tap()

            let manage = app.buttons["ExercisePicker.Manage"]
            waitFor(manage)
            manage.tap()

            let addExercise = app.buttons["ManageExercises.Add"]
            waitFor(addExercise)
            addExercise.tap()

            let nameField = app.textFields["ExerciseEditor.Name"]
            waitFor(nameField)
            nameField.tap()
            clearAndType(nameField, text: "Temp Move")

            selectExerciseTemplate("ExerciseEditor.Template.bodyweight")

            let saveExercise = app.buttons["ExerciseEditor.Save"]
            waitFor(saveExercise)
            saveExercise.tap()

            waitFor(app.navigationBars["Log Set"])
            let createdName = exercisePicker.value as? String
            XCTAssertTrue(createdName?.hasPrefix("Temp Move") == true)
            let exercisePickerAgain = app.buttons["AddSet.ExercisePicker"]
            waitFor(exercisePickerAgain)
            exercisePickerAgain.tap()
            waitFor(manage)
            manage.tap()

            let manageList = waitForIdentifier("ManageExercises.List", timeout: 6)
            let tempCell = manageList.cells.containing(.staticText, identifier: createdName ?? "Temp Move").firstMatch
            scrollToElement(tempCell, in: manageList)
            waitFor(tempCell, timeout: 6)
            forceTap(tempCell)

            let editorList = waitForIdentifier("ExerciseEditor.List", timeout: 6)
            let deleteButton = app.buttons["ExerciseEditor.Delete"]
            scrollToElement(deleteButton, in: editorList, maxSwipes: 12)
            forceTap(deleteButton)

            let confirmDelete = app.buttons.matching(identifier: "ExerciseEditor.Delete.Confirm").firstMatch
            waitFor(confirmDelete)
            forceTap(confirmDelete)

            let backToExercises = app.buttons["ManageExercises.Done"]
            waitFor(backToExercises)
            backToExercises.tap()
            let backToAddSet = app.navigationBars.buttons.element(boundBy: 0)
            waitFor(backToAddSet)
            backToAddSet.tap()

            let removedAlert = app.alerts["Exercise Removed"]
            if removedAlert.waitForExistence(timeout: 3) {
                let okButton = removedAlert.buttons
                    .matching(identifier: "AddSet.MissingExercise.OK")
                    .firstMatch
                forceTap(okButton)
            }

            XCTAssertTrue(app.navigationBars["Log Set"].exists)
        }
    }

    func testCreateExerciseFromPickerSearchAndUseItImmediately() {
        step("Launch and open Journal tab") {
            launchApp(fixtureMode: "empty")
            navigateToTab(.journal)
        }

        step("Create a new exercise directly from the picker search flow") {
            openAddSet()

            let exercisePicker = app.buttons["AddSet.ExercisePicker"]
            waitFor(exercisePicker)
            exercisePicker.tap()

            let searchField = app.searchFields.firstMatch
            waitFor(searchField, timeout: 4)
            searchField.tap()
            searchField.typeText("Ring Row")

            let createButton = app.buttons["ExercisePicker.CreateFromSearch"]
            waitFor(createButton)
            forceTap(createButton)

            let nameField = app.textFields["ExerciseEditor.Name"]
            waitFor(nameField)
            XCTAssertEqual(nameField.value as? String, "Ring Row")

            let suggested = app.buttons["ExerciseEditor.SuggestedIcon.🦍"]
            waitFor(suggested)
            forceTap(suggested)
            XCTAssertTrue(suggested.isSelected)
            selectExerciseTemplate("ExerciseEditor.Template.weightedBodyweight")

            let saveExercise = app.buttons["ExerciseEditor.Save"]
            waitFor(saveExercise)
            forceTap(saveExercise)
        }

        step("Use the new exercise with the expected logging fields") {
            waitFor(app.navigationBars["Log Set"], timeout: 6)

            let exercisePicker = app.buttons["AddSet.ExercisePicker"]
            waitFor(exercisePicker)
            XCTAssertEqual(exercisePicker.value as? String, "Ring Row")

            let addedLoadToggle = app.switches["AddSet.AddedLoad"]
            scrollToElement(addedLoadToggle, in: waitForIdentifier("AddSet.List"))
            waitFor(addedLoadToggle)
            setReps(8)

            let saveButton = revealAddSetSaveButton()
            forceTap(saveButton)
            if app.navigationBars["Log Set"].exists {
                dismissSheet()
            }
            waitForDisappearance(app.navigationBars["Log Set"], timeout: 6)

            let list = waitForIdentifier("Journal.List", timeout: 8)
            XCTAssertTrue(setRows(in: list).element(boundBy: 0).exists)
        }
    }

    func testEditExistingExerciseCanSwitchToEmojiIcon() {
        step("Launch and open Journal tab") {
            launchApp(fixtureMode: "populated")
            navigateToTab(.journal)
        }

        step("Open Bench Press in exercise management") {
            openAddSet()

            let exercisePicker = app.buttons["AddSet.ExercisePicker"]
            waitFor(exercisePicker)
            exercisePicker.tap()

            let manage = app.buttons["ExercisePicker.Manage"]
            waitFor(manage)
            manage.tap()

            let manageList = waitForIdentifier("ManageExercises.List", timeout: 6)
            let benchPressRow = app.buttons["ManageExercises.Row.BenchPress"]
            scrollToElement(benchPressRow, in: manageList)
            waitFor(benchPressRow, timeout: 6)
            forceTap(benchPressRow)
        }

        step("Change the icon to an emoji and save") {
            let editorNavigation = app.navigationBars["Edit Exercise"]
            waitFor(editorNavigation, timeout: 6)

            expandExerciseEditorAdvanced()
            let iconMode = app.segmentedControls["ExerciseEditor.IconMode"]
            waitFor(iconMode)
            iconMode.buttons["Emoji"].tap()

            let firstEmojiSuggestion = app.buttons["ExerciseEditor.EmojiSuggestion.0"]
            scrollToElement(firstEmojiSuggestion, in: waitForIdentifier("ExerciseEditor.List"))
            forceTap(firstEmojiSuggestion)
            let emojiField = app.textFields["ExerciseEditor.CustomEmoji"]
            waitFor(emojiField)
            XCTAssertFalse((emojiField.value as? String ?? "").isEmpty)

            let saveExercise = app.buttons["ExerciseEditor.Save"]
            waitFor(saveExercise)
            saveExercise.tap()
            waitForDisappearance(editorNavigation, timeout: 6)
        }

        step("Confirm saving returns to the logger with the edited exercise selected") {
            let exercisePicker = app.buttons["AddSet.ExercisePicker"]
            waitFor(exercisePicker, timeout: 6)
            XCTAssertTrue(exercisePicker.label.localizedCaseInsensitiveContains("Bench Press"))
        }
    }

    func testDualDumbbellExerciseStoresTotalLoadButKeepsPerHandEditing() {
        step("Launch and open Journal tab") {
            launchApp(fixtureMode: "empty")
            navigateToTab(.journal)
        }

        step("Create a dual dumbbell exercise from the picker") {
            openAddSet()

            let exercisePicker = app.buttons["AddSet.ExercisePicker"]
            waitFor(exercisePicker)
            exercisePicker.tap()

            let searchField = app.searchFields.firstMatch
            waitFor(searchField, timeout: 4)
            searchField.tap()
            searchField.typeText("DB Incline Press")

            let createButton = app.buttons["ExercisePicker.CreateFromSearch"]
            waitFor(createButton)
            forceTap(createButton)

            selectExerciseTemplate("ExerciseEditor.Template.dualDumbbell")

            let saveExercise = app.buttons["ExerciseEditor.Save"]
            waitFor(saveExercise)
            forceTap(saveExercise)
        }

        step("Log a set using one dumbbell weight") {
            waitFor(app.navigationBars["Log Set"], timeout: 6)

            let weightField = revealAddSetTextInput("AddSet.Weight")
            clearAndType(weightField, text: "25")
            dismissKeyboardIfPresent()

            setReps(8)

            let saveButton = revealAddSetSaveButton()
            forceTap(saveButton)
            if app.navigationBars["Log Set"].exists {
                dismissSheet()
            }
            waitForDisappearance(app.navigationBars["Log Set"], timeout: 6)
        }

        step("Confirm the journal and edit flow reflect per-hand input correctly") {
            let list = waitForIdentifier("Journal.List", timeout: 8)
            let rows = setRows(in: list)
            let latestRow = rows.element(boundBy: 0)
            waitFor(latestRow, timeout: 8)
            let rowLabel = latestRow.label as String
            XCTAssertTrue(
                rowLabel.contains("25 ") && rowLabel.contains("each (50 ") && rowLabel.contains(" total)"),
                "Dual-dumbbell rows must preserve per-hand input and expose the doubled total in any selected unit"
            )

            forceTap(latestRow)
            waitFor(app.navigationBars["Set Details"], timeout: 6)

            let detailWeight = textInput("SetDetail.Weight")
            waitFor(detailWeight)
            XCTAssertEqual(detailWeight.value as? String, "25")
        }
    }

    func testSprintExerciseShowsDistanceAndDurationLogging() {
        step("Launch and open Journal tab") {
            launchApp(appearance: .dark, fixtureMode: "empty")
            navigateToTab(.journal)
        }

        step("Create a sprint-style exercise from the picker") {
            openAddSet()

            let exercisePicker = app.buttons["AddSet.ExercisePicker"]
            waitFor(exercisePicker)
            exercisePicker.tap()

            let searchField = app.searchFields.firstMatch
            waitFor(searchField, timeout: 4)
            searchField.tap()
            searchField.typeText("Track Sprint")

            let createButton = app.buttons["ExercisePicker.CreateFromSearch"]
            waitFor(createButton)
            forceTap(createButton)

            selectExerciseTemplate("ExerciseEditor.Template.sprint")

            let rangeMode = app.buttons["Range"]
            let editorList = waitForIdentifier("ExerciseEditor.List", timeout: 6)
            scrollToElement(rangeMode, in: editorList)
            waitFor(rangeMode)
            rangeMode.tap()

            let saveExercise = app.buttons["ExerciseEditor.Save"]
            waitFor(saveExercise)
            forceTap(saveExercise)
        }

        step("Log a sprint with distance and time") {
            waitFor(app.navigationBars["Log Set"], timeout: 6)

            let prescription = app.descendants(matching: .any)
                .matching(identifier: "AddSet.Sprint.Prescription").firstMatch
            waitFor(prescription)
            let prescribedDistance = app.descendants(matching: .any)
                .matching(identifier: "AddSet.Sprint.Distance").firstMatch
            waitFor(prescribedDistance)

            // V6: sprint time is a tenths-precision decimal field, not the
            // h/m/s duration menus.
            let timeField = textInput("AddSet.Sprint.Time")
            waitFor(timeField)
            timeField.tap()
            timeField.typeText("20")
            dismissKeyboardIfPresent()

            let saveButton = revealAddSetSaveButton()
            forceTap(saveButton)
            if app.navigationBars["Log Set"].exists {
                dismissSheet()
            }
            waitForDisappearance(app.navigationBars["Log Set"], timeout: 6)
        }

        step("Confirm the saved set still exposes distance and duration") {
            let list = waitForIdentifier("Journal.List", timeout: 8)
            let rows = setRows(in: list)
            let latestRow = rows.element(boundBy: 0)
            waitFor(latestRow, timeout: 8)
            XCTAssertTrue((latestRow.label as String).contains("60 m"))
            XCTAssertTrue((latestRow.label as String).contains("Goal hit"))
            // The tenths detail renders the precise target and time.
            XCTAssertTrue((latestRow.label as String).contains("Target 19.0–21.0s"))
            XCTAssertTrue((latestRow.label as String).contains("20.0s"))
            takeScreenshot("Sprint range goal hit in Journal")

            forceTap(latestRow)
            waitFor(app.navigationBars["Set Details"], timeout: 6)

            let sprintResult = app.descendants(matching: .any)
                .matching(identifier: "SetDetail.SprintGoalResult").firstMatch
            waitFor(sprintResult)
            XCTAssertTrue((sprintResult.label as String).contains("Goal hit"))
            XCTAssertTrue((sprintResult.label as String).contains("inside your target range"))
            takeScreenshot("Sprint range goal hit details")

            let detailDistance = textInput("SetDetail.Distance")
            waitFor(detailDistance)
            XCTAssertEqual(detailDistance.value as? String, "60")

            // A tenths-detailed rep edits as decimal seconds in Set Details.
            let detailTime = textInput("SetDetail.Sprint.Time")
            waitFor(detailTime)
            // This field is narrow (96 pt), so `clearAndType`'s far-right
            // caret tap lands on the styled padding and resigns focus. One
            // tap at dx 0.8 stays inside the text area, focuses with the
            // caret after the short value, and the deletes clear it.
            let caretTap = detailTime.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5))
            caretTap.tap()
            if !app.keyboards.firstMatch.waitForExistence(timeout: 2) {
                caretTap.tap()
                _ = app.keyboards.firstMatch.waitForExistence(timeout: 3)
            }
            let currentTime = (detailTime.value as? String) ?? ""
            detailTime.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: currentTime.count + 2))
            detailTime.typeText("25")
            let missedResult = app.descendants(matching: .any).matching(
                NSPredicate(format: "identifier == %@ AND label CONTAINS %@", "SetDetail.SprintGoalResult", "Goal missed")
            ).firstMatch
            waitFor(missedResult)
            XCTAssertTrue(
                (missedResult.label as String).contains("4 seconds slower"),
                "Unexpected result label: \(missedResult.label)"
            )
            takeScreenshot("Sprint range goal missed details")
        }
    }

    func testPersonalRecordBadgeAppearsInJournalHistory() {
        // This history gets heavier week by week. A first-ever set earns no
        // badge, so the small fixture has nothing to celebrate.
        step("Launch a journal with progress") {
            launchApp(fixtureMode: "screenshots", nowISO8601: "2026-07-15T18:00:00.000Z")
            navigateToTab(.journal)
        }

        step("A personal-record set is badged in the history") {
            let list = waitForIdentifier("Journal.List", timeout: 8)
            let prRow = list.descendants(matching: .any)
                .matching(NSPredicate(format: "label CONTAINS[c] %@", "personal record")).firstMatch
            scrollToElement(prRow, in: list)
            XCTAssertTrue(prRow.waitForExistence(timeout: 4), "A set that beat an earlier one must be badged")
        }
    }

    func testPersonalBestCardAndLivePRWhileLogging() {
        step("Launch populated journal") {
            launchApp(fixtureMode: "populated")
            navigateToTab(.journal)
        }

        step("Opening an exercise with history shows the personal-best target card") {
            openAddSet()
            selectExercise(identifier: "BenchPress")

            let card = app.descendants(matching: .any).matching(identifier: "AddSet.PersonalBest").firstMatch
            XCTAssertTrue(card.waitForExistence(timeout: 6), "Personal best card should appear for an exercise with history")
            let heaviest = app.descendants(matching: .any).matching(identifier: "AddSet.PersonalBest.Heaviest").firstMatch
            XCTAssertTrue(heaviest.waitForExistence(timeout: 4), "Heaviest best should be shown")
        }

        step("Entering a heavier weight lights up the live PR banner") {
            let weightField = revealAddSetTextInput("AddSet.Weight")
            clearAndType(weightField, text: "225")
            dismissKeyboardIfPresent()

            let liveBanner = app.descendants(matching: .any).matching(identifier: "AddSet.LivePR").firstMatch
            XCTAssertTrue(liveBanner.waitForExistence(timeout: 4), "Live PR banner should appear when the entry beats the record")
        }
    }

    private func selectExerciseTemplate(_ identifier: String, file: StaticString = #file, line: UInt = #line) {
        dismissKeyboardIfPresent()
        let tracking = app.buttons["ExerciseEditor.TrackingType"]
        forceTap(tracking, file: file, line: line)
        let template = app.buttons[identifier]
        if !template.isHittable {
            scrollToElement(template, in: app.collectionViews.firstMatch, maxSwipes: 8)
        }
        forceTap(template, timeout: 6, file: file, line: line)
    }

    private func expandExerciseEditorAdvanced(file: StaticString = #file, line: UInt = #line) {
        let advanced = app.buttons["ExerciseEditor.Advanced"]
        if !advanced.waitForExistence(timeout: 2) {
            dismissKeyboardIfPresent()
            let editorList = app.descendants(matching: .any).matching(identifier: "ExerciseEditor.List").firstMatch
            let container = editorList.exists ? editorList : app.collectionViews.firstMatch
            scrollToElement(advanced, in: container, maxSwipes: 12)
        }
        forceTap(advanced, timeout: 6, file: file, line: line)

        let iconMode = app.segmentedControls["ExerciseEditor.IconMode"]
        if !iconMode.waitForExistence(timeout: 2) {
            let editorList = app.descendants(matching: .any).matching(identifier: "ExerciseEditor.List").firstMatch
            let container = editorList.exists ? editorList : app.collectionViews.firstMatch
            scrollToElement(iconMode, in: container, maxSwipes: 8)
        }
    }
}
