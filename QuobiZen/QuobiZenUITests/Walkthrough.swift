import XCTest

final class BinderyWalkthroughTests: XCTestCase {
    private func launchClean() -> XCUIApplication {
        let app = XCUIApplication()
        app.launch()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let alert = springboard.alerts.firstMatch
        if alert.waitForExistence(timeout: 2.5) {
            if alert.buttons["Ask App Not to Track"].exists {
                alert.buttons["Ask App Not to Track"].tap()
            } else if alert.buttons["Allow"].exists {
                alert.buttons["Allow"].tap()
            } else if alert.buttons.element(boundBy: 0).exists {
                alert.buttons.element(boundBy: 0).tap()
            }
        }
        return app
    }

    private func attachShot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testCreateBook() {
        let app = launchClean()
        XCTAssertTrue(app.buttons["dock-books"].waitForExistence(timeout: 6))
        attachShot("01-books")

        let newBook = app.buttons["New book"]
        XCTAssertTrue(newBook.waitForExistence(timeout: 6))
        newBook.tap()

        let name = app.textFields.element(boundBy: 0)
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.tap()
        name.typeText("Field notes")
        if app.keyboards.buttons["Return"].waitForExistence(timeout: 2) {
            app.keyboards.buttons["Return"].tap()
        }
        app.swipeUp()
        app.swipeUp()
        attachShot("06-editor-bottom")

        let save = app.buttons["Save book"]
        XCTAssertTrue(save.waitForExistence(timeout: 4))
        save.tap()
        XCTAssertTrue(app.staticTexts["Field notes"].waitForExistence(timeout: 6))
    }

    func testBookDetailHidesDock() {
        let app = launchClean()
        let openText = app.staticTexts["Open"].firstMatch
        XCTAssertTrue(openText.waitForExistence(timeout: 6))
        openText.tap()
        XCTAssertTrue(app.staticTexts["Spec Sheet"].waitForExistence(timeout: 6))
        XCTAssertFalse(app.buttons["dock-books"].exists, "Floating dock should be hidden on pushed BookDetailView")
        attachShot("05-book-detail")
    }

    func testShowSheets() {
        let app = launchClean()
        let sheetsTab = app.buttons["dock-sheets"]
        XCTAssertTrue(sheetsTab.waitForExistence(timeout: 6))
        sheetsTab.tap()
        XCTAssertTrue(app.staticTexts["Sheets"].waitForExistence(timeout: 6))
        attachShot("02-sheets")
    }

    func testShowBoards() {
        let app = launchClean()
        let boardsTab = app.buttons["dock-boards"]
        XCTAssertTrue(boardsTab.waitForExistence(timeout: 6))
        boardsTab.tap()
        XCTAssertTrue(app.staticTexts["Boards"].waitForExistence(timeout: 6))
        attachShot("03-boards")
    }

    func testShowBenchAndMore() {
        let app = launchClean()
        let benchTab = app.buttons["dock-bench"]
        XCTAssertTrue(benchTab.waitForExistence(timeout: 6))
        benchTab.tap()
        let sightBench = app.staticTexts["Launch Sight & Fold Bench"]
        XCTAssertTrue(sightBench.waitForExistence(timeout: 6))
        XCTAssertFalse(app.staticTexts["90.0°"].exists, "Hardcoded fake 90.0° gauge should be removed")
        attachShot("04-bench")

        let moreButton = app.buttons["More and Settings"]
        XCTAssertTrue(moreButton.waitForExistence(timeout: 6))
        moreButton.tap()
        let manualExists = app.staticTexts["Manual"].waitForExistence(timeout: 6)
            || app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Manual")).firstMatch.waitForExistence(timeout: 2)
        XCTAssertTrue(manualExists)
        XCTAssertFalse(app.buttons["dock-books"].exists, "Floating dock should be hidden on pushed BenchMoreScreen")
        XCTAssertFalse(app.staticTexts["Bindery Studio"].exists, "Duplicate Bindery Studio loop link should be removed")
        attachShot("07-more")
    }

    func testCaptureFiveAppStoreShots() {
        let app = launchClean()
        XCTAssertTrue(app.buttons["dock-books"].waitForExistence(timeout: 6))
        sleep(1)
        attachShot("01-books-ai-home")

        // 2. Ask QuobiZen AI with live answer + AI-Generated badge
        let aiNavButton = app.buttons["books-ai-entry"]
        XCTAssertTrue(aiNavButton.waitForExistence(timeout: 6), "Top AI button should exist on Books")
        aiNavButton.tap()
        XCTAssertTrue(app.staticTexts["QuobiZen AI"].waitForExistence(timeout: 6))

        let quickChip = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Will 3 folds crack")).firstMatch
        if quickChip.waitForExistence(timeout: 4) {
            quickChip.tap()
        }
        let allowCloudAI = app.buttons["Allow Cloud AI"]
        if allowCloudAI.waitForExistence(timeout: 3) {
            allowCloudAI.tap()
        }
        let aiBadge = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "AI-Generated")).firstMatch
        XCTAssertTrue(aiBadge.waitForExistence(timeout: 25), "AI-Generated badge should appear in assistant")
        sleep(2)
        attachShot("02-ai-assistant")

        // Back to Books
        let backBtn = app.buttons["Back"].firstMatch
        XCTAssertTrue(backBtn.waitForExistence(timeout: 5))
        backBtn.tap()
        XCTAssertTrue(app.buttons["dock-books"].waitForExistence(timeout: 6))

        // 3. Book Spec Sheet + AI Bench Critique live audit (framed cleanly)
        let openText = app.staticTexts["Open"].firstMatch
        XCTAssertTrue(openText.waitForExistence(timeout: 6))
        openText.tap()
        XCTAssertTrue(app.staticTexts["Spec Sheet"].waitForExistence(timeout: 6))
        let start1 = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
        let end1 = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.36))
        start1.press(forDuration: 0.05, thenDragTo: end1)
        sleep(1)

        let runCritiqueBtn = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Run AI Critique")).firstMatch
        XCTAssertTrue(runCritiqueBtn.waitForExistence(timeout: 6))
        runCritiqueBtn.tap()
        let allowCritiqueAI = app.buttons["Allow Cloud AI"]
        if allowCritiqueAI.waitForExistence(timeout: 3) {
            allowCritiqueAI.tap()
        }
        let detailBadge = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "AI-Generated")).firstMatch
        XCTAssertTrue(detailBadge.waitForExistence(timeout: 25), "AI-Generated badge should appear in critique")
        sleep(1)
        let start2 = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.68))
        let end2 = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.48))
        start2.press(forDuration: 0.05, thenDragTo: end2)
        sleep(1)
        attachShot("03-book-detail-ai-critique")

        // Back to Books
        let backBtn2 = app.buttons["Back"].firstMatch
        XCTAssertTrue(backBtn2.waitForExistence(timeout: 5))
        backBtn2.tap()
        XCTAssertTrue(app.buttons["dock-books"].waitForExistence(timeout: 6))

        // 4. Sheets Fold Calculator
        app.buttons["dock-sheets"].tap()
        XCTAssertTrue(app.staticTexts["Sheets"].waitForExistence(timeout: 6))
        sleep(1)
        attachShot("04-sheets-folds-calc")

        // 5. Bench Studio with Ask QuobiZen AI entry card
        app.buttons["dock-bench"].tap()
        XCTAssertTrue(app.staticTexts["Bench"].waitForExistence(timeout: 6))
        sleep(1)
        attachShot("05-bench-ai-studio")
    }

    func testCaptureShot02AI() {
        let app = launchClean()
        let aiNavButton = app.buttons["books-ai-entry"]
        XCTAssertTrue(aiNavButton.waitForExistence(timeout: 8), "Top AI button should exist on Books")
        aiNavButton.tap()
        XCTAssertTrue(app.staticTexts["QuobiZen AI"].waitForExistence(timeout: 6))

        let quickChip = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Will 3 folds crack")).firstMatch
        XCTAssertTrue(quickChip.waitForExistence(timeout: 6))
        quickChip.tap()

        let allowAI = app.buttons["Allow Cloud AI"]
        if allowAI.waitForExistence(timeout: 3) {
            allowAI.tap()
        }

        let aiBadge = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "AI-Generated")).firstMatch
        XCTAssertTrue(aiBadge.waitForExistence(timeout: 25), "AI-Generated badge should appear in assistant")
        sleep(2)
        attachShot("02-ai-assistant")
    }

    func testCaptureShot03Critique() {
        let app = launchClean()
        let openText = app.staticTexts["Open"].firstMatch
        XCTAssertTrue(openText.waitForExistence(timeout: 6))
        openText.tap()
        XCTAssertTrue(app.staticTexts["Spec Sheet"].waitForExistence(timeout: 6))

        let start1 = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
        let end1 = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.36))
        start1.press(forDuration: 0.05, thenDragTo: end1)
        sleep(1)

        let runCritiqueBtn = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Run AI Critique")).firstMatch
        XCTAssertTrue(runCritiqueBtn.waitForExistence(timeout: 6))
        runCritiqueBtn.tap()

        let allowAI = app.buttons["Allow Cloud AI"]
        if allowAI.waitForExistence(timeout: 3) {
            allowAI.tap()
        }

        let detailBadge = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "AI-Generated")).firstMatch
        XCTAssertTrue(detailBadge.waitForExistence(timeout: 25), "AI-Generated badge should appear in critique")
        sleep(1)
        let start2 = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.66))
        let end2 = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.48))
        start2.press(forDuration: 0.05, thenDragTo: end2)
        sleep(1)
        attachShot("03-book-detail-ai-critique")
    }
}
