import XCTest

final class LaunchTests: XCTestCase {
    @MainActor func testANewDrawingOpensInNormalMode() {
        let app = XCUIApplication()
        app.launchArguments = ["-ApplePersistenceIgnoreState", "YES"]
        app.launch()
        let window = app.windows["Untitled"]
        XCTAssertTrue(window.waitForExistence(timeout: 5))
        XCTAssertEqual(window.staticTexts.matching(NSPredicate(format: "value BEGINSWITH 'NORMAL'")).count, 1)
    }
}
