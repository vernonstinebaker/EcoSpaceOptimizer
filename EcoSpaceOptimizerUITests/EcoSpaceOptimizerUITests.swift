//
//  EcoSpaceOptimizerUITests.swift
//  EcoSpaceOptimizerUITests
//
//  UI smoke tests covering core navigation and room optimization flow.
//

import XCTest

final class EcoSpaceOptimizerUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testCoreTabNavigationAndOptimizeFlow() throws {
        let app = XCUIApplication()
        app.launch()

        // Studio tab opens immediately with Optimize Space button
        let optimizeButton = app.buttons["Optimize Space"]
        XCTAssertTrue(optimizeButton.waitForExistence(timeout: 8))

        // Switch across tabs
        app.tabBars.buttons["Catalog"].tap()
        XCTAssertTrue(app.navigationBars["Catalog"].waitForExistence(timeout: 4))

        app.tabBars.buttons["Scan"].tap()
        XCTAssertTrue(app.navigationBars["Scan"].waitForExistence(timeout: 4))

        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 4))

        app.tabBars.buttons["Studio"].tap()
        optimizeButton.tap()
        XCTAssertTrue(app.navigationBars["Optimized Layouts"].waitForExistence(timeout: 5))
    }
}
