import XCTest

final class QBWalkthrough: XCTestCase {
    func testCreateTune() {
        let app = XCUIApplication()
        app.launch()
        app.staticTexts["New tune"].tap()
        let name = app.textFields.element(boundBy: 0)
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.tap()
        name.typeText("Etude")
        app.buttons["Save tune"].tap()
        XCTAssertTrue(app.staticTexts["Etude"].waitForExistence(timeout: 6))
        sleep(2)
    }

    func testShowTempo() {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["Tempo"].tap()
        XCTAssertTrue(app.staticTexts["Tempo change"].waitForExistence(timeout: 6))
        sleep(8)
    }

    func testShowTime() {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["Time"].tap()
        XCTAssertTrue(app.staticTexts["Repeats"].waitForExistence(timeout: 6))
        sleep(8)
    }

    func testShowMore() {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["More"].tap()
        XCTAssertTrue(app.staticTexts["Manual"].waitForExistence(timeout: 6))
        sleep(8)
    }
}
