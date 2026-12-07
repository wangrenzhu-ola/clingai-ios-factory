import XCTest

final class Walkthrough: XCTestCase {
    func testCreatePot() {
        let app = XCUIApplication()
        app.launch()
        app.staticTexts["New pot"].tap()
        let name = app.textFields.element(boundBy: 0)
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.tap()
        name.typeText("Soup bowl")
        app.buttons["Save pot"].tap()
        XCTAssertTrue(app.staticTexts["Soup bowl"].waitForExistence(timeout: 6))
        sleep(2)
    }

    func testShowShrink() {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["Shrink"].tap()
        XCTAssertTrue(app.staticTexts["Size to throw"].waitForExistence(timeout: 6))
        sleep(8)
    }

    func testShowClay() {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["Clay"].tap()
        XCTAssertTrue(app.staticTexts["Open wall"].waitForExistence(timeout: 6))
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
