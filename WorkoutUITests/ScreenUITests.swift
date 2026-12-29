// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  ScreenUITests.swift
//  WorkoutUITests
//
//  The screens around the workout itself: History, Progress, Settings, Exercises and Recovery,
//  plus the largest text size and VoiceOver labels.
//

import XCTest

@MainActor
final class ScreenUITests: XCTestCase {
    private var app: XCUIApplication!
    /// The unit this run's region starts in.
    private let unit = Region.current.unit

    override func setUp() async throws {
        continueAfterFailure = false
        app = launchApp()
    }

    // MARK: - History and Progress

    func testASavedWorkoutShowsInHistoryAndProgress() throws {
        openTab("History")
        XCTAssertTrue(app.staticTexts["No Workouts Yet"].waitForExistence(timeout: 5))

        openTab("Workout")
        startBenchPress()
        setWeightOfCurrentSet(app, to: "60")
        logFirstSet(app)
        logFirstSet(app)
        saveWorkoutFromTracking()

        openTab("History")
        expect("2, Total Sets")
        expect("960 \(unit), Volume")
        let row = app.buttons["historySessionRow"]
        XCTAssertTrue(row.label.contains("Push Day A") && row.label.contains("960 \(unit)"), "got \(row.label)")
        row.tap()
        XCTAssertTrue(app.navigationBars["Push Day A"].waitForExistence(timeout: 5))
        expect("Best: 60 \(unit) × 8")
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label == %@", "60 \(unit)")).count, 2, "One row for each logged set")
        back()

        app.buttons["progressButton"].tap()
        expect("960 \(unit), Volume")
        expect("1w, Streak")
        expect("Chest, 960 \(unit)")
        app.buttons["Select Exercise"].firstMatch.tap()
        let bench = element(app, labelContaining: "Barbell Bench Press")
        XCTAssertTrue(bench.waitForExistence(timeout: 5), "The logged exercise is offered for the strength trend")
        bench.tap()
        XCTAssertTrue(app.buttons["Barbell Bench Press"].waitForExistence(timeout: 5), "The strength trend shows the picked exercise")
        scrollTo(app.staticTexts["60 \(unit) × 8"])
    }

    // MARK: - Settings

    func testANewInstallStartsInItsRegionsUnit() throws {
        openTab("Settings")
        let expected = Region.current == .canada ? "Kilograms (kg)" : "Pounds (lbs)"
        XCTAssertTrue(element(app, labelContaining: expected).waitForExistence(timeout: 5), "\(Region.current) should start in \(expected)")
    }

    func testSwitchingUnitsConvertsLoggedWeights() throws {
        // 60 in the region's unit, read back in the other one.
        let (from, to, volume, best, lastSet) = Region.current == .canada
            ? ("Kilograms (kg)", "Pounds (lbs)", "1.1k lbs, Volume", "Best: 132.3 lbs × 8", "132.3×8")
            : ("Pounds (lbs)", "Kilograms (kg)", "218 kg, Volume", "Best: 27.2 kg × 8", "27.2×8")

        startBenchPress()
        setWeightOfCurrentSet(app, to: "60")
        logFirstSet(app)
        saveWorkoutFromTracking()

        openTab("Settings")
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", from)).firstMatch.tap()
        app.buttons[to].tap()

        openTab("History")
        expect(volume)
        app.buttons["historySessionRow"].tap()
        expect(best)
        XCTAssertFalse(element(app, labelContaining: " \(unit)").exists, "Nothing should still be in \(unit)")

        // The next workout shows the last one in the new unit too.
        openTab("Workout")
        startBenchPress()
        XCTAssertTrue(app.staticTexts[lastSet].waitForExistence(timeout: 5), "The last session's sets are converted")
    }

    func testThePlateCalculatorUsesThePlatesAndBarFromSettings() throws {
        // One plate switched off, and a target the plates left can't quite reach.
        let (plateOff, lighterBar, target, shown) = Region.current == .canada
            ? ("20 kg", "17.5 kg", "101", ["101 kg", "100 kg", "Bar: 20 kg", "25 kg", "15 kg", "Nearest loadable weight is 100 kg"])
            : ("45 lbs", "40 lbs", "136", ["136 lbs", "135 lbs", "Bar: 45 lbs", "35 lbs", "10 lbs", "Nearest loadable weight is 135 lbs"])

        openTab("Settings")
        app.staticTexts["Plate Setup"].tap()
        let plate = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", plateOff)).firstMatch
        XCTAssertTrue(plate.waitForExistence(timeout: 5))
        plate.tap()
        app.steppers.buttons["Decrement"].firstMatch.tap()
        expect(lighterBar)
        app.steppers.buttons["Increment"].firstMatch.tap()

        openTab("Workout")
        startBenchPress()
        setWeightOfCurrentSet(app, to: target)
        app.buttons["plateCalculatorButton"].tap()
        XCTAssertTrue(app.navigationBars["Plate Calculator"].waitForExistence(timeout: 5))
        for label in shown {
            XCTAssertTrue(app.staticTexts[label].exists, "\(label) should show")
        }
        XCTAssertFalse(app.staticTexts[plateOff].exists, "The \(plateOff) plate is switched off")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Log Set"].waitForExistence(timeout: 5))
    }

    func testTheDefaultRestTimeAppliesToAnExerciseAddedDuringAWorkout() throws {
        openTab("Settings")
        app.buttons["restTimeField"].tap()
        let wheel = app.pickerWheels.firstMatch
        XCTAssertTrue(wheel.waitForExistence(timeout: 5))
        wheel.adjust(toPickerWheelValue: "0:45")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap()
        XCTAssertTrue(wheel.waitForNonExistence(timeout: 5))
        XCTAssertEqual(app.buttons["restTimeField"].label, "0:45")

        openTab("Workout")
        loadPushDayA(app)
        app.buttons["Start Workout"].tap()
        XCTAssertTrue(app.buttons["Finish Workout"].waitForExistence(timeout: 5))
        // The staging view under the workout has an Add Exercise button too.
        app.buttons.matching(identifier: "Add Exercise").allElementsBoundByIndex.last(where: \.isHittable)?.tap()
        let search = app.textFields["Search exercises"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Atlas Stones")
        app.staticTexts["Atlas Stones"].firstMatch.tap()
        let added = app.buttons.matching(identifier: "activeWorkoutExerciseRow").matching(NSPredicate(format: "label CONTAINS 'Atlas Stones'")).firstMatch
        XCTAssertTrue(added.waitForExistence(timeout: 5))
        scrollTo(added)
        added.tap()
        XCTAssertTrue(app.buttons["restTimeField"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["restTimeField"].label.contains("0:45"), "got \(app.buttons["restTimeField"].label)")
    }

    /// The permission is the simulator's, not the app's: it can already be allowed or denied by
    /// an earlier run, and a test can't reset it. Either way the screen has to say so.
    func testTheDailyReminderTurnsOnOrSaysWhyItCannot() throws {
        openTab("Settings")
        app.staticTexts["Workout Reminders"].tap()
        let toggle = app.switches.firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        XCTAssertEqual(toggle.value as? String, "0")
        XCTAssertFalse(app.datePickers.firstMatch.exists, "No time to pick while reminders are off")

        toggle.tap()
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons["Allow"]
        if allow.waitForExistence(timeout: 3) { allow.tap() }

        let denied = app.alerts["Notifications Disabled"]
        if denied.waitForExistence(timeout: 3) {
            denied.buttons["Cancel"].tap()
            XCTAssertEqual(toggle.value as? String, "0", "Reminders stay off without permission")
        } else {
            XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout: 5), "Turning reminders on shows their time")
            toggle.tap()
            XCTAssertTrue(app.datePickers.firstMatch.waitForNonExistence(timeout: 5))
        }
    }

    /// Up to the system's share sheet; the backup itself is unit tested.
    func testExportOffersTheBackupFile() throws {
        openTab("Settings")
        scrollTo(app.staticTexts["Export & Import"])
        app.staticTexts["Export & Import"].tap()
        expect("Exports all 0 completed workouts")

        app.buttons["Export Workout Data"].tap()
        XCTAssertTrue(element(app, labelContaining: "workout-export").waitForExistence(timeout: 15), "The share sheet should offer the backup file")
    }

    func testImportOpensTheFilePickerAndCancellingIsNotAnError() throws {
        openTab("Settings")
        scrollTo(app.staticTexts["Export & Import"])
        app.staticTexts["Export & Import"].tap()
        app.buttons["Import from File"].tap()
        let cancel = app.buttons["Cancel"].firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 15), "Import should open the file picker")
        cancel.tap()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.alerts.firstMatch.exists, "Cancelling isn't an error")
        XCTAssertTrue(app.buttons["Import from File"].isHittable)
    }

    // MARK: - During a workout

    func testTheMiniBarFollowsAWorkoutAcrossTabsAndReopensIt() throws {
        loadPushDayA(app)
        app.buttons["Start Workout"].tap()
        app.buttons["Minimize Workout"].tap()

        openTab("Recovery")
        let miniBar = app.buttons["activeWorkoutMiniBar"]
        XCTAssertTrue(miniBar.waitForExistence(timeout: 5))
        XCTAssertTrue(miniBar.label.contains("Push Day A"), "got \(miniBar.label)")
        scrollTo(app.buttons["Muscle Groups"])
        app.buttons["Muscle Groups"].tap()
        XCTAssertTrue(app.navigationBars["Muscle Groups"].waitForExistence(timeout: 5), "The mini-bar shouldn't cover the Muscle Groups row")

        miniBar.tap()
        XCTAssertTrue(app.buttons["Finish Workout"].waitForExistence(timeout: 5), "The mini-bar reopens the workout")
    }

    func testANoteCanBeAddedBeforeSaving() throws {
        startBenchPress()
        logFirstSet(app)
        back()
        app.buttons["Finish Workout"].tap()
        let addNote = app.buttons["Add a note"]
        XCTAssertTrue(addNote.waitForExistence(timeout: 5))
        scrollTo(addNote)
        addNote.tap()
        XCTAssertTrue(app.textViews.firstMatch.waitForExistence(timeout: 5))
        app.textViews.firstMatch.typeText("Felt strong")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Felt strong"].waitForExistence(timeout: 5), "The note shows once it's closed")
        app.buttons["Save Workout"].tap()
        XCTAssertTrue(app.buttons["Load Template"].waitForExistence(timeout: 10))
    }

    // MARK: - Exercises

    func testExercisesCanBeFilteredAndAnImportedOneOpens() throws {
        openTab("Exercises")
        let filter = app.buttons["exerciseFilterMenu"]
        XCTAssertTrue(filter.waitForExistence(timeout: 5))
        filter.tap()
        app.buttons["Muscle Group"].tap()
        // Abductors is new with the full import, near the end of a long menu.
        let abductors = app.buttons["Abductors"]
        for _ in 0..<4 where !(abductors.exists && abductors.isHittable) { app.collectionViews.firstMatch.swipeUp() }
        abductors.tap()
        XCTAssertTrue(element(app, labelContaining: "Thigh Abductor").waitForExistence(timeout: 5))
        XCTAssertFalse(element(app, labelContaining: "Ab Crunch Machine").exists, "Exercises for other muscles are filtered out")
        XCTAssertEqual(filter.label, "Filters, active")
        filter.tap()
        app.buttons["Clear Filters"].tap()
        XCTAssertTrue(element(app, labelContaining: "Ab Crunch Machine").waitForExistence(timeout: 5))

        let search = app.textFields["Search exercises..."]
        search.tap()
        search.typeText("Atlas Stones")
        app.staticTexts["Atlas Stones"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Atlas Stones"].waitForExistence(timeout: 5))
        expect("Strongman exercise targeting lower back.")
        expect("Begin with the atlas stone between your feet.")

        app.buttons["exerciseHistoryButton"].tap()
        XCTAssertTrue(app.staticTexts["No History Yet"].waitForExistence(timeout: 5))
    }

    func testAnExercisesHistoryListsItsSessions() throws {
        startBenchPress()
        setWeightOfCurrentSet(app, to: "60")
        logFirstSet(app)
        saveWorkoutFromTracking()

        openTab("Exercises")
        let search = app.textFields["Search exercises..."]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Barbell Bench Press")
        app.staticTexts["Barbell Bench Press"].firstMatch.tap()
        app.buttons["exerciseHistoryButton"].tap()
        XCTAssertTrue(app.staticTexts["60×8"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["≈76 \(unit) 1RM"].exists, "60 × 8 is an estimated 76 for one rep")
    }

    // MARK: - Recovery

    func testSwipingTheBodyMapShowsTheBack() throws {
        openTab("Recovery")
        let chest = app.buttons["Chest, Left"]
        XCTAssertTrue(chest.waitForExistence(timeout: 5))
        swipeBodyMap()
        XCTAssertTrue(app.staticTexts["Back"].waitForExistence(timeout: 5))
        let hamstrings = app.buttons["Hamstring, Left"].exists ? app.buttons["Hamstring, Left"] : app.buttons["Hamstrings, Left"]
        XCTAssertTrue(hamstrings.waitForExistence(timeout: 5), "The back shows the hamstrings")
        hamstrings.tap()
        expect("Hamstrings, · 100% · recovered")
        swipeBodyMap()
        XCTAssertTrue(chest.waitForExistence(timeout: 5), "Swiping again returns to the front")
    }

    // MARK: - Accessibility

    func testEveryTabWorksAtTheLargestTextSize() throws {
        app.terminate()
        app = launchApp(arguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])

        startBenchPress()
        logFirstSet(app)
        XCTAssertTrue(app.buttons["Log Set"].isHittable)
        saveWorkoutFromTracking()

        openTab("Recovery")
        XCTAssertTrue(app.buttons["Muscle Groups"].waitForExistence(timeout: 5))
        scrollTo(app.buttons["Muscle Groups"])
        app.buttons["Muscle Groups"].tap()
        XCTAssertTrue(app.navigationBars["Muscle Groups"].waitForExistence(timeout: 5))
        scrollTo(app.staticTexts["Quadriceps"])

        openTab("History")
        scrollTo(app.buttons["historySessionRow"])
        app.buttons["historySessionRow"].tap()
        XCTAssertTrue(app.navigationBars["Push Day A"].waitForExistence(timeout: 5))
        scrollTo(element(app, labelContaining: "Best:", "× 8"))

        openTab("Exercises")
        XCTAssertTrue(app.textFields["Search exercises..."].isHittable)
        openTab("Settings")
        scrollTo(app.staticTexts["Export & Import"])
    }

    func testVoiceOverReadsSetsAndNamesEveryControl() throws {
        for tab in ["Workout", "Recovery", "History", "Exercises", "Settings"] {
            openTab(tab)
            try auditLabels()
        }

        openTab("Workout")
        startBenchPress()
        setWeightOfCurrentSet(app, to: "60")
        logFirstSet(app)
        let logged = app.buttons["completedSetRow"]
        XCTAssertTrue(logged.waitForExistence(timeout: 5))
        XCTAssertTrue(logged.label.contains("60") && logged.label.contains("8"), "A logged set reads as one item with its weight and reps; got \(logged.label)")
        let next = app.buttons.matching(identifier: "futureSetRow").firstMatch
        XCTAssertTrue(next.label.contains("60") && next.label.contains("8"), "got \(next.label)")
        try auditLabels()
    }

    // MARK: - Steps

    private func openTab(_ name: String) {
        let tab = app.tabBars.buttons[name]
        // Scrolling down shrinks the tab bar; scrolling back up brings the tabs back.
        for _ in 0..<3 where !(tab.waitForExistence(timeout: 2) && tab.isHittable) { app.swipeDown() }
        tab.tap()
    }

    /// Every control on screen has a label VoiceOver can read. The audit also flags the app's
    /// version number ("0.2.2") as unreadable; that one is fine.
    private func auditLabels() throws {
        try app.performAccessibilityAudit(for: .sufficientElementDescription) { issue in
            issue.element?.label.range(of: #"^[0-9.]+$"#, options: .regularExpression) != nil
        }
    }

    private func back() {
        app.navigationBars.buttons.firstMatch.tap()
    }

    // MARK: - App closed mid-workout

    @MainActor
    func testReopeningTheAppGoesStraightBackIntoTheWorkout() throws {
        closeTheAppMidWorkout(resumeWithin: nil)
        XCTAssertTrue(app.buttons["Finish Workout"].waitForExistence(timeout: 10), "The workout reopens by itself")
        app.buttons.matching(identifier: "activeWorkoutExerciseRow").firstMatch.tap()
        let header = app.staticTexts["setsHeader"]
        XCTAssertTrue(header.waitForExistence(timeout: 5))
        XCTAssertTrue(header.label.contains("1/4"), "The logged set is still there; got \(header.label)")
        app.navigationBars.buttons.firstMatch.tap()
        finishAndSave(app)
        XCTAssertTrue(app.buttons["Finish Workout"].waitForNonExistence(timeout: 10))
    }

    @MainActor
    func testReopeningTheAppMuchLaterAsksAndCanSaveWhatWasLogged() throws {
        closeTheAppMidWorkout(resumeWithin: "0")
        let alert = app.alerts["Pick up where you left off?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        XCTAssertTrue(alert.buttons["Resume"].exists && alert.buttons["Discard"].exists)
        XCTAssertFalse(alert.buttons["Cancel"].exists, "Every button decides what happens to the workout")
        alert.buttons["Save What I Logged"].tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: 5))
        openTab("History")
        XCTAssertTrue(app.buttons["historySessionRow"].waitForExistence(timeout: 5), "The logged set is saved as a workout")

        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["Load Template"].waitForExistence(timeout: 10), "It opens on a blank plan")
        XCTAssertFalse(alert.exists, "A saved workout isn't offered again")
    }

    /// Logs one set of Push Day A, closes the app and opens it again with the same store.
    @MainActor
    private func closeTheAppMidWorkout(resumeWithin: String?) {
        var environment = ["UITEST_STORE": "resume-\(UUID().uuidString).store"]
        environment["UITEST_RESUME_WITHIN"] = resumeWithin
        app = launchApp(environment: environment)
        startBenchPress()
        logFirstSet(app)
        app.terminate()
        app.launch()
    }

    /// The new set copies the last row, not the template's plan for the exercise.
    @MainActor
    func testAddingASetDuringAWorkoutCopiesTheLastRow() throws {
        startBenchPress()
        let future = app.buttons.matching(identifier: "futureSetRow")
        XCTAssertTrue(future.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(future.count, 3)
        future.element(boundBy: 2).tap()
        replaceText(of: app.textFields["setWeightInput"], with: "52.5")
        app.textFields["setRepsInput"].tap()
        replaceText(of: app.textFields["setRepsInput"], with: "6")
        app.staticTexts["setsHeader"].tap()

        scrollTo(app.buttons["addSetButton"])
        app.buttons["addSetButton"].tap()
        let added = app.buttons.matching(NSPredicate(format: "identifier == 'futureSetRow' AND label BEGINSWITH '5'")).firstMatch
        XCTAssertTrue(added.waitForExistence(timeout: 5), "Set 5 is added")
        XCTAssertTrue(added.label.contains("52.5") && added.label.contains("6"), "It copies set 4; got \(added.label)")
    }

    /// Tapping a weight or reps selects it, so typing replaces the old value.
    @MainActor
    func testTappingAWeightOrRepsSelectsItsText() throws {
        startBenchPress()
        app.descendants(matching: .any)["currentSetWeight"].tap()
        let weight = app.textFields["setWeightInput"], reps = app.textFields["setRepsInput"]
        typeOver(weight, "55")
        reps.tap()
        typeOver(reps, "12")
        weight.tap()
        typeOver(weight, "57.5")
    }

    @MainActor
    func testTappingAWeightInTheTemplateEditorSelectsItsText() throws {
        app.buttons["Templates"].tap()
        app.buttons["Manage Templates"].tap()
        app.staticTexts["Push Day A"].firstMatch.tap()
        let bench = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Barbell Bench Press'")).firstMatch
        XCTAssertTrue(bench.waitForExistence(timeout: 5))
        bench.tap()
        let weight = app.textFields.matching(identifier: "templateSetWeightField").firstMatch
        XCTAssertTrue(weight.waitForExistence(timeout: 5))
        weight.tap()
        typeOver(weight, "55")
    }

    /// Types into the field that was just tapped, without deleting anything first.
    @MainActor
    private func typeOver(_ field: XCUIElement, _ text: String, line: UInt = #line) {
        waitForFocus(field, line: line)
        field.typeText(text)
        // The value is read with its unit: "55 kg".
        let value = field.value as? String ?? ""
        XCTAssertTrue(value == text || value.hasPrefix(text + " "), "Typing \(text) replaces the old value; got \(value)", line: line)
    }

    /// Clears the field and types `text`.
    @MainActor
    private func replaceText(of field: XCUIElement, with text: String, line: UInt = #line) {
        waitForFocus(field, line: line)
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 8) + text)
    }

    @MainActor
    private func waitForFocus(_ field: XCUIElement, line: UInt) {
        XCTAssertTrue(field.waitForExistence(timeout: 5), line: line)
        let focused = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hasKeyboardFocus == true"), object: field)
        XCTAssertEqual(XCTWaiter().wait(for: [focused], timeout: 10), .completed, "The field takes focus", line: line)
    }

    /// Names long enough to wrap used to push the last card out of the list, cutting it in half.
    @MainActor
    func testLongExerciseNamesDontCutOffTheLastCard() throws {
        let app = launchApp()
        let names = ["Cable Hammer Curls - Rope Attachment", "Seated Dumbbell Palms-Up Wrist Curl",
                     "Seated Dumbbell Palms-Down Wrist Curl", "Palms-Down Dumbbell Wrist Curl Over A Bench"]
        app.buttons["Templates"].tap()
        app.buttons["Manage Templates"].tap()
        app.buttons["Add Template"].tap()
        let addInEditor = app.buttons["addExerciseInTemplateEditor"]
        for name in names {
            XCTAssertTrue(addInEditor.waitForExistence(timeout: 5))
            addInEditor.tap()
            let search = app.textFields["Search exercises"]
            XCTAssertTrue(search.waitForExistence(timeout: 5))
            search.tap()
            search.typeText(name)
            app.staticTexts[name].firstMatch.tap()
            XCTAssertTrue(search.waitForNonExistence(timeout: 5))
        }
        assertLastCard(names[3], isAbove: addInEditor, in: app)

        app.textFields["Template Name"].tap()
        app.textFields["Template Name"].typeText("Long Names")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["Long Names"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Long Names"].waitForExistence(timeout: 5))
        app.staticTexts["Long Names"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Start Workout"].waitForExistence(timeout: 5))
        assertLastCard(names[3], isAbove: app.buttons["Add Exercise"], in: app)
    }

    /// Scrolls to the end, then checks the card ends above the Add Exercise button after it.
    @MainActor
    private func assertLastCard(_ name: String, isAbove add: XCUIElement, in app: XCUIApplication, line: UInt = #line) {
        app.swipeUp()
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5) && add.waitForExistence(timeout: 5), line: line)
        XCTAssertTrue(card.isHittable && add.isHittable, "Both can be reached", line: line)
        // The rows touch, so allow a point of rounding.
        XCTAssertLessThanOrEqual(card.frame.maxY, add.frame.minY + 1, "The last card is cut off", line: line)
    }

    /// Starts Push Day A and opens its first exercise (4 sets of 8, planned at 40 kg).
    private func startBenchPress() {
        loadPushDayA(app)
        app.buttons["Start Workout"].tap()
        let row = app.buttons.matching(identifier: "activeWorkoutExerciseRow").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
    }

    private func saveWorkoutFromTracking() {
        back()
        finishAndSave(app)
        XCTAssertTrue(app.buttons["Load Template"].waitForExistence(timeout: 10), "Saving should return to the blank plan")
    }

    private func expect(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element(app, labelContaining: text).waitForExistence(timeout: 5), "\(text) should show", file: file, line: line)
    }

    private func scrollTo(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        for _ in 0..<8 where !(element.exists && element.isHittable) { app.swipeUp() }
        XCTAssertTrue(element.exists && element.isHittable, "\(element) should be reachable by scrolling", file: file, line: line)
    }

    private func swipeBodyMap() {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.45))
        start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.45)))
    }
}
