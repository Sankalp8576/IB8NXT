import XCTest

final class IB8NXTUITests: XCTestCase {
    @MainActor
    func testVisitSurvivesRelaunch() throws {
        let app = XCUIApplication()
        app.launch()
        let shop = "Market " + UUID().uuidString.prefix(6)
        app.buttons["Log visit"].tap()
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        app.textFields["Shop name"].tap()
        app.textFields["Shop name"].typeText(String(shop))
        app.descendants(matching: .any)["Shop closed"].firstMatch.tap()
        app.buttons["Save"].tap()
        let row = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", String(shop))).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        XCTAssertTrue(row.waitForExistence(timeout: 5))
    }
}
