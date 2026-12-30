// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  UITestHelpers.swift
//  WorkoutUITests
//
//  Steps shared by the UI test classes.
//

import XCTest

/// The phone's region for this run, whatever the simulator is set to. It decides the unit a new
/// install starts in. Canada unless UITEST_REGION says en_US; pass it to xcodebuild as
/// TEST_RUNNER_UITEST_REGION=en_US.
enum Region: String {
    case canada = "en_CA"
    case unitedStates = "en_US"

    static let current: Region = {
        let name = ProcessInfo.processInfo.environment["UITEST_REGION"] ?? Region.canada.rawValue
        guard let region = Region(rawValue: name) else { fatalError("Unknown UITEST_REGION \(name)") }
        return region
    }()

    /// The unit a new install starts in: "kg" or "lbs".
    var unit: String { self == .canada ? "kg" : "lbs" }
}

/// Looks right away, then about every 0.1 s, until `condition` holds or `timeout` passes. XCTest's
/// own waits sleep a full second before their first look, even when there's nothing to wait for.
@MainActor
func waitUntil(within timeout: TimeInterval, _ condition: () -> Bool) -> Bool {
    let deadline = Date(timeIntervalSinceNow: timeout)
    while !condition() {
        guard Date() < deadline else { return false }
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
    }
    return true
}

@MainActor
extension XCUIElement {
    func appears(within timeout: TimeInterval) -> Bool { waitUntil(within: timeout) { exists } }
    func disappears(within timeout: TimeInterval) -> Bool { waitUntil(within: timeout) { !exists } }
    func takesFocus(within timeout: TimeInterval) -> Bool {
        waitUntil(within: timeout) { value(forKey: "hasKeyboardFocus") as? Bool == true }
    }

    /// Taps once the element has stopped moving. The page slides up as the keyboard opens, and a
    /// tap aimed at the old spot lands on something else.
    func tapWhenStill() {
        var last = CGRect.null
        _ = waitUntil(within: 5) {
            defer { last = frame }
            return frame == last
        }
        tap()
    }
}

@MainActor
extension XCTestCase {
    /// Launches the app with an empty store, as a phone in this run's region. Every test starts here.
    @discardableResult
    func launchApp(arguments: [String] = [], environment: [String: String] = [:]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", Region.current.rawValue] + arguments
        app.launchEnvironment = environment
        app.launch()
        return app
    }

    /// Opens the current set's weight, replaces it with `weight`, and closes the keyboard.
    func setWeightOfCurrentSet(_ app: XCUIApplication, to weight: String, file: StaticString = #filePath, line: UInt = #line) {
        let current = app.descendants(matching: .any)["currentSetWeight"]
        XCTAssertTrue(current.appears(within: 5), "Expected a current set to edit", file: file, line: line)
        current.tap()
        let field = app.textFields["setWeightInput"]
        XCTAssertTrue(field.appears(within: 3))
        XCTAssertTrue(field.takesFocus(within: 3), "The weight field should take focus")
        let length = (field.value as? String)?.count ?? 0
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: length + 2) + weight)
        app.staticTexts["setsHeader"].tapWhenStill()
        // Closing takes about a second, but one look at the screen can take 2 s on CI.
        XCTAssertTrue(app.keyboards.firstMatch.disappears(within: 10), "Tapping outside should close the number pad")
    }

    /// On an exercise's tracking screen: logs set 1 (typing a weight if none is planned) and
    /// skips the rest timer.
    func logFirstSet(_ app: XCUIApplication) {
        let logSet = app.buttons["Log Set"]
        XCTAssertTrue(logSet.appears(within: 5))
        if !logSet.isEnabled {
            app.staticTexts["currentSetWeight"].tap()
            let weight = app.textFields["setWeightInput"]
            XCTAssertTrue(weight.appears(within: 2))
            weight.tap()
            weight.typeText("60")
        }
        logSet.tap()
        if app.buttons["Skip"].appears(within: 3) { app.buttons["Skip"].tap() }
    }

    func finishAndSave(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["Finish Workout"].appears(within: 5))
        app.buttons["Finish Workout"].tap()
        XCTAssertTrue(app.buttons["Save Workout"].appears(within: 5))
        app.buttons["Save Workout"].tap()
        // The workout screen shows a confirmation, then slides away; taps are ignored until then.
        XCTAssertTrue(waitUntil(within: 10) { app.tabBars.buttons["Workout"].isHittable }, "Saving returns to the tabs")
    }

    /// The first element whose accessibility label contains every one of `parts`.
    func element(_ app: XCUIApplication, labelContaining parts: String...) -> XCUIElement {
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: parts.map { NSPredicate(format: "label CONTAINS %@", $0) })
        return app.descendants(matching: .any).matching(predicate).firstMatch
    }

    /// Loads the seeded "Push Day A" template into the blank plan via the empty state's
    /// Load Template button, leaving the staging view ready to start.
    func loadPushDayA(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["Load Template"].appears(within: 5), "Expected the blank plan with a Load Template button")
        app.buttons["Load Template"].tap()
        XCTAssertTrue(app.staticTexts["Push Day A"].appears(within: 5))
        app.staticTexts["Push Day A"].tap()
        XCTAssertTrue(app.buttons["Start Workout"].appears(within: 5), "Expected Push Day A loaded and ready to start")
    }
}
