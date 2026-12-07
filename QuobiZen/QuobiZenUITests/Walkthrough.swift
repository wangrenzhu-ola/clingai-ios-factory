import XCTest

final class Walkthrough: XCTestCase {
    func testCreateBook() {
        let app = XCUIApplication()
        app.launch()
        app.staticTexts["New book"].tap()
        let name = app.textFields.element(boundBy: 0)
        XCTAssertTrue(name.waitForExistence(timeout: 6))
        name.tap()
        name.typeText("Field notes")
        if app.keyboards.buttons["Return"].waitForExistence(timeout: 2) {
            app.keyboards.buttons["Return"].tap()
        }
        let save = app.buttons["Save book"]
        XCTAssertTrue(save.waitForExistence(timeout: 4))
        save.tap()
        XCTAssertTrue(app.staticTexts["Field notes"].waitForExistence(timeout: 6))
        sleep(2)
    }

    func testShowSheets() {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["Sheets"].tap()
        XCTAssertTrue(app.staticTexts["Spine"].waitForExistence(timeout: 6))
        sleep(8)
    }

    func testShowBoards() {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["Boards"].tap()
        XCTAssertTrue(app.staticTexts["Case cloth"].waitForExistence(timeout: 6))
        sleep(8)
    }

    func testShowStudio() {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["Studio"].tap()
        XCTAssertTrue(app.staticTexts["Bindery Studio"].waitForExistence(timeout: 6))
        sleep(2)
    }

    func testShowMore() {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["More"].tap()
        XCTAssertTrue(app.staticTexts["Manual"].waitForExistence(timeout: 6))
        sleep(8)
    }
}
