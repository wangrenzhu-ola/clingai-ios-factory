import XCTest

final class Walkthrough: XCTestCase {
    func testCreateBoard() {
        let app = XCUIApplication()
        app.launch()
        app.staticTexts["New board"].tap()
        let name = app.textFields.element(boundBy: 0)
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.tap()
        name.typeText("Pine 2x6")
        app.buttons["Save board"].tap()
        XCTAssertTrue(app.staticTexts["Pine 2x6"].waitForExistence(timeout: 6))
        sleep(2)
    }

    func testShowFeet() {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["Feet"].tap()
        XCTAssertTrue(app.staticTexts["Dressed size"].waitForExistence(timeout: 6))
        sleep(8)
    }

    func testShowFinish() {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["Finish"].tap()
        XCTAssertTrue(app.staticTexts["Waste allowance"].waitForExistence(timeout: 6))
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
