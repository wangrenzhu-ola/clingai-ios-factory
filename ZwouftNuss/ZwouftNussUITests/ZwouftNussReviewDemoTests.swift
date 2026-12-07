import XCTest

/// App Review demo — no Privacy policy screen.
final class ZwouftNussReviewDemoTests: XCTestCase {
  private var app: XCUIApplication!

  override func setUpWithError() throws {
    continueAfterFailure = false
    app = XCUIApplication()
    app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
    app.launch()
  }

  func testAppReviewDemo() throws {
    XCTAssertTrue(app.navigationBars["Hearth"].waitForExistence(timeout: 10))
    XCTAssertTrue(
      app.staticTexts["Your home, room by room"].waitForExistence(timeout: 8)
    )
    wait(0.4)
    ReviewDemoRecordSignals.markRecordingStart()

    app.buttons["Add first room"].tap()
    wait(0.4)

    let roomField = app.textFields["Room name"]
    XCTAssertTrue(roomField.waitForExistence(timeout: 3))
    roomField.tap()
    roomField.typeText("Living room")
    app.buttons["Save"].tap()
    wait(0.6)

    XCTAssertTrue(app.buttons["Add first piece"].waitForExistence(timeout: 3))
    app.buttons["Add first piece"].tap()
    wait(0.4)

    let title = app.textFields["Title"]
    XCTAssertTrue(title.waitForExistence(timeout: 3))
    title.tap()
    title.typeText("Sofa")
    let width = app.textFields["Width"]
    if width.waitForExistence(timeout: 2) {
      width.tap()
      width.typeText("200")
    }
    app.buttons["Save"].tap()
    wait(0.6)

    app.tabBars.buttons["Hearth"].tap()
    wait(0.5)
    app.tabBars.buttons["Rooms"].tap()
    wait(0.5)
    app.staticTexts["Living room"].firstMatch.tap()
    wait(0.5)
    app.navigationBars.buttons.element(boundBy: 0).tap()
    wait(0.3)

    app.tabBars.buttons["Pieces"].tap()
    wait(0.5)

    app.tabBars.buttons["Nook"].tap()
    wait(0.4)
    app.buttons["About ZwouftNuss"].tap()
    wait(0.8)
    app.navigationBars.buttons.element(boundBy: 0).tap()
    wait(0.4)

    app.tabBars.buttons["Hearth"].tap()
    XCTAssertTrue(app.navigationBars["Hearth"].waitForExistence(timeout: 3))
    wait(1.0)
    app.activate()
    ReviewDemoRecordSignals.markRecordingStop()
    wait(4.0)
  }

  private func wait(_ seconds: TimeInterval) {
    Thread.sleep(forTimeInterval: seconds)
  }
}
