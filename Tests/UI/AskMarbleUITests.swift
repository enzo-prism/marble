import XCTest

final class AskMarbleUITests: MarbleUITestCase {
    func testRepRangeNoMatchAndOpenWinningSet() {
        launchApp(fixtureMode: "populated")
        navigateToTab(.trends)
        revealDetailedTrends()
        app.buttons["Trends.Ask"].tap()
        let result = waitForIdentifier("TrainingAnswer.Result", timeout: 8)
        takeScreenshot("AskMarble-Record")
        XCTAssertTrue(result.label.contains("185"), result.label)
        forceTap(waitForIdentifier("Ask.Reps.eightToTwelve"))
        let missing = expectation(for: NSPredicate(format: "label CONTAINS 'No weighted'"), evaluatedWith: result)
        wait(for: [missing], timeout: 4)
        XCTAssertFalse(app.buttons["Ask.Source"].exists)
        forceTap(waitForIdentifier("Ask.Reps.five"))
        forceTap(waitForIdentifier("Ask.Source"))
        waitForIdentifier("TrainingSet.Row")
        XCTAssertFalse(app.staticTexts["Felt strong"].exists)
        takeScreenshot("AskMarble-Source")
    }

    func testChangeQuestionAtLargestTextSize() {
        launchApp(contentSizeCategory: UIContentSizeCategory.accessibilityExtraExtraExtraLarge.rawValue,
                  fixtureMode: "populated")
        navigateToTab(.trends)
        revealDetailedTrends()
        app.buttons["Trends.Ask"].tap()
        let menu = waitForIdentifier("Ask.Question")
        forceTap(menu)
        let last = app.buttons["Last time"].firstMatch
        waitFor(last, timeout: 6)
        last.tap()
        let result = waitForIdentifier("TrainingAnswer.Result", timeout: 8)
        XCTAssertTrue(result.label.contains("last logged day"), result.label)
        XCTAssertTrue(result.label.contains("185"), result.label)
        XCTAssertFalse(app.buttons["Ask.Reps.five"].exists)
        takeScreenshot("AskMarble-LargeText")
    }

    func testTypedRankingReviewAndCancelSharing() {
        launchApp(fixtureMode: "populated")
        navigateToTab(.trends)
        revealDetailedTrends()
        app.buttons["Trends.Ask"].tap()
        let question = waitForIdentifier("Ask.Text")
        question.tap()
        question.typeText("What was my most repeated exercise last 30 days?")
        forceTap(waitForIdentifier("Ask.Submit"))
        let result = waitForIdentifier("TrainingAnswer.Result")
        XCTAssertTrue(result.label.lowercased().contains("set"), result.label)
        takeScreenshot("AskMarble-Ranking")
        forceTap(waitForIdentifier("Ask.Analysis"))
        waitForIdentifier("Analysis.Save")
        takeScreenshot("AskMarble-Analysis")
        forceTap(waitForIdentifier("Analysis.Copy"))
        waitFor(app.staticTexts["Copy workout data?"])
        app.buttons["Cancel"].firstMatch.tap()
        forceTap(waitForIdentifier("Analysis.Review"))
        waitForIdentifier("Analysis.Preview")
        XCTAssertFalse(app.staticTexts["Felt strong"].exists)
        takeScreenshot("AskMarble-Preview")
    }

    func testEmptyHistoryAndWeeklyGoal() {
        launchApp(appearance: .dark, fixtureMode: "empty")
        navigateToTab(.trends)
        revealDetailedTrends()
        app.buttons["Trends.Ask"].tap()
        let result = waitForIdentifier("TrainingAnswer.Result")
        XCTAssertTrue(result.label.contains("0 of"), result.label)
        takeScreenshot("AskMarble-Empty")
        app.buttons["Ask.Done"].tap()
        waitForIdentifier("Trends.Ask")
    }
}
