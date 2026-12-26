import XCTest

final class TrendsSmokeUITests: MarbleUITestCase {
    func testDailyHighlightsAppearOnlyInTheCelebrationWindowAndOpenSettings() {
        launchApp(
            fixtureMode: "populated",
            nowISO8601: MarbleUITestCase.fixtureNowISO8601(hour: 21)
        )
        navigateToTab(.trends)
        revealDetailedTrends()

        let highlights = waitForIdentifier("Trends.DailyHighlights", timeout: 10)
        XCTAssertTrue(highlights.exists)
        waitForIdentifier("Trends.DailyHighlights.Achievement.0", timeout: 8)

        let quote = app.buttons["Trends.DailyHighlights.Quote"]
        waitFor(quote, timeout: 8)
        XCTAssertTrue(quote.label.contains("Daily motivation"))
        XCTAssertTrue((quote.value as? String)?.contains("Quote 1 of ") == true)

        let firstQuote = quote.value as? String
        // The Pulse card above can push the highlights below the fold; a
        // coordinate tap on an off-screen element dispatches nothing.
        scrollToElement(quote, in: app.scrollViews["Trends.Scroll"])
        forceTap(quote)
        let quoteChanged = expectation(
            for: NSPredicate(format: "value != %@", firstQuote ?? ""),
            evaluatedWith: quote
        )
        wait(for: [quoteChanged], timeout: 3)

        let removedShare = app.descendants(matching: .any)
            .matching(identifier: "Trends.DailyHighlights.Share")
            .firstMatch
        XCTAssertFalse(removedShare.exists)

        let customize = waitForIdentifier("Trends.DailyHighlights.Customize", timeout: 8)
        scrollToElement(customize, in: app.scrollViews["Trends.Scroll"])
        forceTap(customize)
        waitForIdentifier("DailyHighlights.Enabled", timeout: 8)
        waitForIdentifier("DailyHighlights.Start", timeout: 8)
        waitForIdentifier("DailyHighlights.End", timeout: 8)
        forceTap(waitForIdentifier("DailyHighlights.Done", timeout: 8))

        launchApp(
            fixtureMode: "populated",
            nowISO8601: MarbleUITestCase.fixtureNowISO8601(hour: 12)
        )
        navigateToTab(.trends)
        revealDetailedTrends()

        let hiddenHighlights = app.descendants(matching: .any)
            .matching(identifier: "Trends.DailyHighlights")
            .firstMatch
        XCTAssertFalse(hiddenHighlights.waitForExistence(timeout: 3))
    }

    func testDetailsToggleSupportsLargestAccessibilityText() {
        launchApp(
            contentSizeCategory: UIContentSizeCategory.accessibilityExtraExtraExtraLarge.rawValue,
            fixtureMode: "populated"
        )
        navigateToTab(.trends)

        let toggle = app.descendants(matching: .any).matching(identifier: "Trends.Details.Toggle").firstMatch
        waitFor(toggle, timeout: 8)
        XCTAssertTrue(toggle.isHittable)
        takeScreenshot("ProgressLargest")
        XCTAssertEqual(toggle.label, "Details")
        XCTAssertGreaterThanOrEqual(toggle.frame.width, 44, "The Details action should retain comfortable horizontal reach")
        XCTAssertGreaterThanOrEqual(
            toggle.frame.height,
            36,
            "System navigation controls expose a 36-point visual frame while the navigation bar supplies the full hit region"
        )
    }

    func testOverviewShortQuotesStillSupportTapAndSwipe() {
        launchApp(fixtureMode: "populated")
        navigateToTab(.trends)
        let quote = app.buttons["Trends.Overview.Quote"]
        scrollToElement(quote, in: app)
        waitFor(quote, timeout: 8)
        let first = quote.value as? String
        XCTAssertNotNil(first)
        forceTap(quote)
        let changed = expectation(for: NSPredicate(format: "value != %@", first ?? ""), evaluatedWith: quote)
        wait(for: [changed], timeout: 3)
        let second = quote.value as? String
        quote.swipeLeft()
        let swiped = expectation(for: NSPredicate(format: "value != %@", second ?? ""), evaluatedWith: quote)
        wait(for: [swiped], timeout: 3)
        quote.swipeRight()
        let returned = expectation(for: NSPredicate(format: "value == %@", second ?? ""), evaluatedWith: quote)
        wait(for: [returned], timeout: 3)
    }

    func testLargestRangeAndActiveSessionRemainReadable() {
        launchApp(contentSizeCategory: UIContentSizeCategory.accessibilityExtraExtraExtraLarge.rawValue,
                  fixtureMode: "screenshots", extraEnvironment: ["MARBLE_ENABLE_REST_PILL": "1"])
        navigateToTab(.trends)
        forceTap(waitForIdentifier("Trends.Details.Toggle"))
        let range = waitForIdentifier("Trends.Range")
        XCTAssertTrue(range.isHittable)
        XCTAssertEqual(range.value as? String, "30 days")
        let resume = waitForIdentifier("SessionPill")
        XCTAssertTrue(resume.label.contains("Resume workout"))
        takeScreenshot("LargeRangeAndResume")
        forceTap(range)
        forceTap(app.buttons["7 days"])
        XCTAssertEqual(waitForIdentifier("Trends.Range").value as? String, "7 days")
        tapBottomAccessory(resume)
        waitForIdentifier("Workout.List")
    }

    func testProgressOverviewKeepsDetailedDataOutOfTheDefaultState() {
        launchApp(appearance: .dark, fixtureMode: "screenshots",
                  nowISO8601: "2026-07-15T18:00:00.000Z")
        navigateToTab(.trends)

        let top = waitForIdentifier("Trends.TopExercises", timeout: 8)
        let quote = app.buttons["Trends.Overview.Quote"]
        waitFor(quote, timeout: 8)
        XCTAssertLessThanOrEqual(top.frame.maxY, quote.frame.minY)
        XCTAssertFalse(app.staticTexts["Trends.WeeklyGoal"].exists)
        XCTAssertFalse(app.staticTexts["Top Exercises"].exists)
        XCTAssertFalse(app.staticTexts["Personal best"].exists)
        let comparison = app.descendants(matching: .any).matching(identifier: "Trends.FirstSetComparison").firstMatch
        XCTAssertFalse(comparison.exists)
        let rows = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "Trends.TopExercise."))
        XCTAssertEqual(rows.count, 5)
        let first = waitForIdentifier("Trends.TopExercise.1")
        XCTAssertEqual(first.label, "1. Bench Press")
        XCTAssertTrue((first.value as? String)?.contains("210 lb") == true)
        XCTAssertTrue((first.value as? String)?.contains("Personal best") == true)
        let best = first.value as? String
        takeScreenshot("ProgressOverview")
        let details = waitForIdentifier("Trends.Details.Toggle", timeout: 8)
        XCTAssertTrue(details.isHittable)
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "Trends.Range").firstMatch.exists)
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "Trends.DailyHighlights").firstMatch.exists)
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "Trends.Focus").firstMatch.exists)

        forceTap(details)
        waitForIdentifier("Trends.Range", timeout: 8)
        let overview = waitForIdentifier("Trends.Details.Overview", timeout: 8)
        waitFor(comparison, timeout: 8)
        XCTAssertFalse(quote.exists)
        forceTap(overview)
        waitFor(quote, timeout: 8)
        XCTAssertFalse(comparison.exists)
        XCTAssertEqual(first.value as? String, best)
    }

    func testEmptyProgressKeepsQuoteAndDetails() {
        launchApp(fixtureMode: "empty")
        navigateToTab(.trends)
        waitForIdentifier("Trends.TopExercises", timeout: 8)
        let log = waitForIdentifier("Trends.Overview.LogSet")
        XCTAssertTrue(log.isHittable)
        XCTAssertTrue(app.buttons["Trends.Overview.Quote"].isHittable)
        takeScreenshot("ProgressEmpty")
        forceTap(log)
        waitFor(app.navigationBars["Log Set"])
        dismissSheet()
        forceTap(waitForIdentifier("Trends.Details.Toggle"))
        waitForIdentifier("Trends.EmptyState", timeout: 8)
    }

    func testTrendsChartsRender() {
        launchApp(fixtureMode: "populated")
        navigateToTab(.trends)
        revealDetailedTrends()

        assertTrendSummaryMetrics()

        let consistencyChart = chartElement("Trends.ConsistencyChart")
        waitFor(consistencyChart)
        let volumeChart = chartElement("Trends.VolumeChart")
        waitFor(volumeChart)

        let supplementsChart = chartElement("Trends.SupplementsChart")
        if !supplementsChart.exists {
            let scrollView = app.scrollViews["Trends.Scroll"]
            for _ in 0..<3 {
                if scrollView.exists {
                    scrollView.swipeUp()
                } else {
                    app.swipeUp()
                }
                if supplementsChart.exists {
                    break
                }
            }
        }
        waitFor(supplementsChart)

        // The lifter-analytics sections sit between the volume chart and the
        // supplements section; by the time the scroll reached supplements they
        // have rendered at least once, so existence checks are stable here.
        assertChartReachable("Trends.MuscleGroupsChart")
        assertChartReachable("Trends.RepRangesChart")
        assertChartReachable("Trends.EffortChart")

        let prCards = app.otherElements["Trends.PRCards"]
        if !prCards.exists {
            let scrollView = app.scrollViews["Trends.Scroll"]
            for _ in 0..<2 {
                if scrollView.exists {
                    scrollView.swipeUp()
                } else {
                    app.swipeUp()
                }
                if prCards.exists {
                    break
                }
            }
        }
        waitFor(prCards, timeout: 6)

        let rangePicker = app.segmentedControls["Trends.Range"]
        if rangePicker.exists {
            let sevenDay = rangePicker.buttons["7D"]
            waitFor(sevenDay)
            sevenDay.tap()
            XCTAssertTrue(sevenDay.isSelected)
        }

        let exerciseFilterButton = app.buttons["Trends.ExerciseSearchButton"]
        waitFor(exerciseFilterButton)
        forceTap(exerciseFilterButton)

        let searchField = app.searchFields["Search exercises"]
        waitFor(searchField)
        searchField.tap()
        searchField.typeText("Bench")

        let benchOption = waitForIdentifier("Trends.ExerciseSearch.Row.BenchPress", timeout: 6)
        forceTap(benchOption)
        XCTAssertEqual(exerciseFilterButton.value as? String, "Bench Press")
        XCTAssertTrue(chartElement("Trends.ConsistencyChart").exists)

        // With a weight+reps exercise selected, the estimated-1RM section
        // renders below Progress (fixture Bench Press sets are ≤ 12 reps).
        assertChartReachable("Trends.StrengthChart")

        forceTap(exerciseFilterButton)
        let allExercisesOption = waitForIdentifier("Trends.ExerciseSearch.All", timeout: 6)
        forceTap(allExercisesOption)
        XCTAssertEqual(exerciseFilterButton.value as? String, "All Exercises")

        let supplementPicker = app.buttons["Trends.SupplementFilter"]
        if supplementPicker.exists {
            supplementPicker.tap()
            let creatineOption = app.buttons["Creatine"].firstMatch
            if creatineOption.exists {
                creatineOption.tap()
            }
            let pickerValue = supplementPicker.value as? String
            XCTAssertEqual(pickerValue, "Creatine")
        }

        XCTAssertTrue(chartElement("Trends.ConsistencyChart").exists)
    }

    private func assertTrendSummaryMetrics(file: StaticString = #file, line: UInt = #line) {
        let summary = waitForIdentifier("Trends.Summary", timeout: 8, file: file, line: line)
        let sets = waitForIdentifier("Trends.SummaryMetric.Sets", timeout: 6, file: file, line: line)
        let bestWeek = waitForIdentifier("Trends.SummaryMetric.BestWeek", timeout: 6, file: file, line: line)
        let supplements = waitForIdentifier("Trends.SummaryMetric.Supplements", timeout: 6, file: file, line: line)

        XCTAssertTrue(sets.label.contains("Sets"), file: file, line: line)
        XCTAssertTrue(bestWeek.label.contains("Best Week"), file: file, line: line)
        XCTAssertTrue(supplements.label.contains("Supplements"), file: file, line: line)
        XCTAssertFalse(supplements.label.contains("-"), file: file, line: line)
        XCTAssertGreaterThanOrEqual(supplements.frame.minX, summary.frame.minX - 1, file: file, line: line)
        XCTAssertLessThanOrEqual(supplements.frame.maxX, summary.frame.maxX + 1, file: file, line: line)
    }

    private func chartElement(_ identifier: String) -> XCUIElement {
        let legacyChartElement = app.otherElements[identifier]
        if legacyChartElement.exists {
            return legacyChartElement
        }
        return app.buttons[identifier]
    }

    /// Finds a chart anywhere in the hierarchy, scrolling down a few times if
    /// it hasn't been materialized yet.
    private func assertChartReachable(_ identifier: String, file: StaticString = #file, line: UInt = #line) {
        let element = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
        if !element.exists {
            let scrollView = app.scrollViews["Trends.Scroll"]
            for _ in 0..<4 {
                if scrollView.exists {
                    scrollView.swipeUp()
                } else {
                    app.swipeUp()
                }
                if element.exists {
                    break
                }
            }
        }
        XCTAssertTrue(element.waitForExistence(timeout: 6), "Missing chart \(identifier)", file: file, line: line)
    }

    func testTopExerciseOpensItsProgressAndCloses() {
        launchApp(fixtureMode: "screenshots", nowISO8601: "2026-07-15T18:00:00.000Z")
        navigateToTab(.trends)
        forceTap(waitForIdentifier("Trends.TopExercise.1", timeout: 8))
        let done = waitForIdentifier("ExerciseProgress.Done", timeout: 8)
        XCTAssertTrue(app.staticTexts["Bench Press"].firstMatch.exists || app.navigationBars["Bench Press"].exists)
        takeScreenshot("ExerciseProgressFromOverview")
        forceTap(done)
        waitForIdentifier("Trends.TopExercise.1", timeout: 8)
    }

    func testDetailsJumpLinksReachMilestones() {
        launchApp(fixtureMode: "screenshots", nowISO8601: "2026-07-15T18:00:00.000Z")
        navigateToTab(.trends)
        revealDetailedTrends()
        let chip = waitForIdentifier("Trends.Jump.milestones", timeout: 8)
        XCTAssertTrue(chip.isHittable)
        takeScreenshot("DetailsJumpLinks")
        forceTap(chip)
        let away = expectation(for: NSPredicate(format: "isHittable == false"), evaluatedWith: chip)
        wait(for: [away], timeout: 5)
        takeScreenshot("DetailsMilestones")
    }
}
