// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  WalkthroughUITests.swift
//  WorkoutUITests
//
//  A scripted tour of the whole app: every screen and every control, with a screenshot and
//  an accessibility audit at each step. It exists to catch what unit and UI tests don't:
//  dead buttons, clipped text, misalignment, inconsistent wording.
//
//  Local only. Skipped unless WALKTHROUGH=1 reaches the test runner, which `make walkthrough`
//  arranges. Coverage map: WorkoutUITests/WALKTHROUGH.md.
//
//  Failures don't stop the run (continueAfterFailure = true): the point is to see everything
//  that's wrong in one pass. Audit issues are logged, not failed, and land in audit.txt.
//

import XCTest

final class WalkthroughUITests: XCTestCase {

    private var app: XCUIApplication!
    private var step = 0
    private var section = ""
    private var pass = ""
    private var auditLog: [String] = []
    private var auditEnabled = true

    private static let templateName = "Walkthrough Day"
    private static let bench = "Barbell Bench Press"
    private static let dbBench = "Dumbbell Bench Press"
    private static let squat = "Barbell Squat"

    override func setUpWithError() throws {
        try XCTSkipUnless(
            ProcessInfo.processInfo.environment["WALKTHROUGH"] == "1",
            "Walkthrough runs only via `make walkthrough`"
        )
        continueAfterFailure = true
    }

    override func tearDownWithError() throws {
        let log = auditLog.isEmpty ? "No accessibility audit issues.\n" : auditLog.joined(separator: "\n") + "\n"
        let attachment = XCTAttachment(string: log)
        attachment.name = "audit \(pass)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    // MARK: - Passes

    /// The full journey: every screen, every control, starting from a fresh install.
    @MainActor
    func test1_FullJourney() throws {
        pass = "journey"
        launch()

        freshInstall()
        templates()
        schedule()
        stagingEdits()
        workout()
        history()
        recovery()
        exerciseLibrary()
        settings()
        secondUnitWorkout()
        cancelAndDiscardPaths()
    }

    /// Every screen again at the largest accessibility text size.
    @MainActor
    func test2_LargestText() throws {
        pass = "largest-text"
        launch(args: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        tour()
    }

    // MARK: - Journey sections

    private func freshInstall() {
        section = "Fresh install"
        expect(app.buttons["Load Template"], "blank plan on first launch")
        snap("Workout tab, blank plan")
        tab("Recovery"); snap("Recovery, nothing logged")
        swipeUpAndSnap("Recovery, scrolled")
        tab("History"); snap("History, empty")
        tap(app.buttons, "progressButton", "Progress toolbar button")
        snap("Progress, empty")
        back()
        tab("Exercises"); snap("Exercise library")
        tab("Settings"); snap("Settings")
        swipeUpAndSnap("Settings, scrolled")
    }

    private func templates() {
        section = "Templates"
        tab("Workout")
        tap(app.buttons, "Templates", "Templates toolbar button")
        snap("Load Template sheet")
        tap(app.buttons, "Manage Templates", "Manage Templates row")
        snap("Manage Templates")
        tap(app.buttons, "Add Template", "Add Template (+)")
        snap("New Template, empty")
        assertEnabled(navButton("Save"), false, "Save with no name and no exercises")

        let name = app.textFields["Template Name"]
        tap(name, "Template Name field")
        type(name, Self.templateName)
        let desc = app.textFields["Description (optional)"]
        tap(desc, "Description field")
        type(desc, "Created by the walkthrough")
        assertEnabled(navButton("Save"), false, "Save until an exercise is added")

        tap(app.buttons, "addExerciseInTemplateEditor", "Add Exercise in template editor")
        snap("Exercise picker")
        let search = app.textFields["Search exercises"]
        tap(search, "picker search field")
        type(search, "zzzz")
        snap("Exercise picker, no results")
        clear(search)
        type(search, "bench press")
        snap("Exercise picker, search results")
        tap(app.staticTexts, Self.bench, "\(Self.bench) in picker")

        tap(app.buttons, "addExerciseInTemplateEditor", "Add Exercise again")
        let search2 = app.textFields["Search exercises"]
        tap(search2, "picker search field")
        type(search2, Self.dbBench)
        tap(app.staticTexts.matching(NSPredicate(format: "label == %@", Self.dbBench)).firstMatch, "\(Self.dbBench) in picker")
        snap("New Template, two exercises")

        // Set editor for the first exercise: weights, add/delete a set, rest time.
        tap(app.staticTexts, Self.bench, "\(Self.bench) row in template editor")
        snap("Template exercise editor")
        swipeUpAndSnap("Template exercise editor, scrolled")
        let weights = app.textFields.matching(identifier: "templateSetWeightField")
        let before = weights.count
        tap(app.buttons, "addSetButton", "Add Set")
        XCTAssertEqual(weights.count, before + 1, "Add Set should add one row")
        snap("Template exercise editor, set added")
        swipeLeft(weights.element(boundBy: max(0, weights.count - 1)))
        snap("Template exercise editor, swipe on a set", audit: false)
        tapDelete("swipe Delete on set row")
        XCTAssertEqual(weights.count, before, "Delete should remove the row")

        tap(app.buttons, "restTimeField", "rest time field")
        snap("Rest time popover")
        let wheel = app.pickerWheels.firstMatch
        if expect(wheel, "rest time wheel") { wheel.adjust(toPickerWheelValue: "0:20") }
        dismissPopover()
        XCTAssertTrue(app.buttons["restTimeField"].label.contains("0:20"), "Rest field should show 0:20: \(app.buttons["restTimeField"].label)")
        snap("Template exercise editor, rest 0:20")
        // Typed last: the number pad has no Done key and can't be dismissed (a review issue), so
        // on small screens it would cover Add Set and the rest field for the rest of this sheet.
        if expect(weights.firstMatch, "set weight field") {
            clear(weights.firstMatch)
            type(weights.firstMatch, "60")
            snap("Template exercise editor, typing a weight", audit: false)
        }
        tap(navButton("Done"), "Done in set editor")

        // Second exercise: open and cancel, so its weight stays 0.
        tap(app.staticTexts, Self.dbBench, "\(Self.dbBench) row in template editor")
        tap(navButton("Cancel"), "Cancel in set editor")

        tap(navButton("Save"), "Save template")
        expect(app.staticTexts[Self.templateName], "new template listed in Manage Templates")
        snap("Manage Templates, with new template")

        let row = rowButton(Self.templateName)
        swipeLeft(row)
        snap("Manage Templates, swipe on template", audit: false)
        tapDelete("swipe Delete on template")
        snap("Delete template alert")
        tap(app.alerts.buttons["Cancel"], "Cancel delete")
        expect(app.staticTexts[Self.templateName], "template survives cancelled delete")

        tap(rowButton(Self.templateName), "template row opens editor")
        snap("Edit Template")
        tap(app.navigationBars["Edit Template"].buttons["Cancel"], "Cancel Edit Template")

        XCTAssertFalse(app.navigationBars["Manage Templates"].buttons["Cancel"].exists,
                       "Manage Templates is pushed inside Load Template: Back only, no Cancel")
        back()
        expect(app.navigationBars["Load Template"], "Back returns to Load Template")
        snap("Back from Manage Templates")
        tap(app.navigationBars["Load Template"].buttons["Cancel"], "Cancel Load Template sheet")
        expect(app.buttons["Load Template"], "back on the blank plan")
    }

    private func schedule() {
        section = "Schedule"
        tap(app.buttons, "Workout Settings", "Workout Settings toolbar button")
        snap("Workout Settings")
        tap(app.staticTexts, "Weekly Schedule", "Weekly Schedule row")
        snap("Weekly Schedule, nothing assigned")
        let today = app.buttons["weekdayRow-\(Calendar.current.component(.weekday, from: Date()))"]
        tap(today, "today's weekday row")
        snap("Assign Template sheet")
        tap(app.staticTexts, Self.templateName, "assign \(Self.templateName)")
        snap("Weekly Schedule, today assigned")
        back()
        snap("Workout Settings, schedule summary")
        back()
        expect(app.buttons["Start Workout"], "today's template auto-loads")
        snap("Workout tab, today's template loaded")
    }

    private func stagingEdits() {
        section = "Staging"
        tap(rowButton(Self.bench), "staged exercise row")
        snap("Staged exercise editor")
        tap(navButton("Cancel"), "Cancel staged exercise editor")

        tap(app.buttons, "Add Exercise", "Add Exercise on staging")
        pick(Self.squat)
        expect(app.staticTexts[Self.squat], "added exercise appears in plan")
        snap("Staging, exercise added")
        swipeLeft(rowButton(Self.squat))
        snap("Staging, swipe on exercise", audit: false)
        tapDelete("swipe Delete on staged exercise")

        tap(app.buttons, "Templates", "Templates toolbar button")
        tap(app.staticTexts, "Push Day A", "Push Day A while a plan is staged")
        snap("Replace plan alert")
        tap(app.alerts.buttons["Cancel"], "Cancel replacing the plan")
        expect(app.staticTexts[Self.templateName], "plan unchanged after Cancel")
    }

    private func workout() {
        section = "Workout"
        tap(app.buttons, "Start Workout", "Start Workout")
        expect(app.buttons["Finish Workout"], "active workout screen")
        snap("Active workout")

        tap(app.buttons, "Minimize Workout", "Minimize")
        snap("Minimized, staging")
        XCTAssertFalse(app.buttons["Start Workout"].exists, "Start Workout must hide while a workout is active")
        tab("History"); snap("Minimized, mini bar on another tab")
        tab("Workout")
        tap(app.buttons, "activeWorkoutMiniBar", "mini bar")
        expect(app.buttons["Finish Workout"], "mini bar reopens the workout")

        tap(app.buttons, "Add Exercise", "Add Exercise during workout")
        pick(Self.squat)
        snap("Active workout, exercise added")
        let rows = app.buttons.matching(identifier: "activeWorkoutExerciseRow")
        swipeLeft(rows.element(boundBy: max(0, rows.count - 1)))
        snap("Active workout, swipe on exercise", audit: false)
        tapDelete("swipe Delete during workout")

        // Exercise 1: planned weight, 3 sets, 20 s rest.
        tap(rows.element(boundBy: 0), "first exercise row")
        snap("Tracking, first set")
        swipeUpAndSnap("Tracking, scrolled")
        app.swipeDown()
        tap(app.buttons, "exerciseInfoButton", "exercise info button")
        snap("Exercise detail from tracking")
        back()
        tap(app.buttons, "plateCalculatorButton", "plate calculator button")
        snap("Plate calculator")
        tap(navButton("Done"), "Done in plate calculator")

        tap(app.buttons, "Log Set", "Log Set")
        expect(app.buttons["Skip"], "rest timer after a set")
        snap("Rest timer", audit: false)   // an audit can outlast the 20 s rest
        tap(app.buttons, "+10s", "+10s")
        tap(app.buttons, "−10s", "−10s")
        snap("Rest timer, adjusted", audit: false)
        skipRestIfShowing()

        tap(app.buttons, "Log Set", "Log Set")
        let skip = app.buttons["Skip"]
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: skip)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 30), .completed, "20 s rest timer should run out by itself")
        snap("Rest timer finished")

        let completed = app.buttons.matching(identifier: "completedSetRow")
        tap(completed.element(boundBy: 0), "completed set 1")
        // Edits save as typed: no Update/Cancel. Tapping outside the fields closes the keyboard.
        let w = app.textFields["setWeightInput"]
        if expect(w, "tapping a completed set opens its fields") {
            expect(app.buttons["Log Set"], "Log Set stays above the keyboard while editing")
            snap("Editing set 1, keyboard up")
            clear(w); type(w, "62.5")
            tap(app.staticTexts["setsHeader"], "tap outside the fields")
            let closed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: app.keyboards.firstMatch)
            XCTAssertEqual(XCTWaiter().wait(for: [closed], timeout: 3), .completed, "tapping outside closes the keyboard")
            XCTAssertTrue(completed.element(boundBy: 0).label.contains("62.5"), "set 1 keeps the typed weight")
            snap("Set 1 updated")
        } else {
            snap("Tapping a completed set did nothing")
        }

        tap(app.buttons, "addSetButton", "Add Set during workout")
        snap("Extra set added")
        let future = app.descendants(matching: .any).matching(identifier: "futureSetRow")
        if future.count == 0 { app.swipeUp() }
        if future.count > 0 {
            swipeLeft(future.element(boundBy: future.count - 1))
            tapDelete("swipe Delete on extra set")
        } else {
            XCTFail("No future set row to swipe")
        }

        tap(app.staticTexts, "currentSetReps", "current set reps cell")
        let r = app.textFields["setRepsInput"]
        if expect(r, "reps input") {
            clear(r); type(r, "8")
        }
        snap("Typing reps", audit: false)
        tap(app.buttons, "Log Set", "Log Set")
        expect(app.staticTexts["All sets complete!"], "all-complete banner")
        snap("All sets complete")
        tap(app.buttons, "Done", "Done after all sets")
        snap("Active workout, first exercise done")

        // Exercise 2: no planned weight, so Log Set starts disabled.
        tap(rows.element(boundBy: 1), "second exercise row")
        snap("Tracking, no planned weight")
        assertEnabled(app.buttons["Log Set"], false, "Log Set at 0 weight")
        assertEnabled(app.buttons["plateCalculatorButton"], false, "plate calculator at 0 weight")
        tap(app.staticTexts, "currentSetWeight", "current set weight cell")
        let w2 = app.textFields["setWeightInput"]
        if expect(w2, "weight input") { clear(w2); type(w2, "20") }
        tap(app.buttons, "Log Set", "Log Set 1 on second exercise")
        skipRestIfShowing()
        back()
        snap("Active workout, partly done")

        tap(app.buttons, "Cancel Workout", "Cancel Workout (x)")
        snap("Cancel workout dialog")
        dismissDialog("Keep Going")

        tap(app.buttons, "Finish Workout", "Finish Workout")
        expect(app.buttons["Save Workout"], "summary screen")
        snap("Summary")
        swipeUpAndSnap("Summary, scrolled")
        tap(app.buttons, "Add a note", "Add a note")
        app.typeText("Felt strong")
        snap("Summary, writing a note", audit: false)
        tap(app.buttons, "Done", "Done with note")
        snap("Summary, with note")
        tap(app.buttons, "Discard", "Discard")
        snap("Discard dialog")
        dismissDialog("Keep")
        tap(app.buttons, "Save Workout", "Save Workout")
        if expect(app.staticTexts["Workout Complete!"], "save confirmation") {
            snap("Saved confirmation", audit: false)
        }
        let saved = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: app.staticTexts["Workout Complete!"])
        _ = XCTWaiter().wait(for: [saved], timeout: 15)
        expect(app.staticTexts["doneTodayMessage"], "Workout tab says today's workout is done")
        XCTAssertFalse(app.buttons["Start Workout"].exists, "today's plan must not reload after saving")
        snap("Workout tab after saving")
    }

    private func history() {
        section = "History"
        tab("History")
        snap("History with one workout")
        tap(app.buttons["historySessionRow"].firstMatch, "history row")
        snap("History detail")
        swipeUpAndSnap("History detail, scrolled")
        back()

        tap(app.buttons, "progressButton", "Progress toolbar button")
        snap("Progress")
        tap(app.buttons, "Select Exercise", "Strength Trend exercise picker")
        snap("Select Exercise sheet")
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", Self.bench)).firstMatch, "pick \(Self.bench)")
        snap("Progress, strength trend")
        tap(app.buttons, "4 Weeks", "Volume by Muscle period menu")
        snap("Period menu")
        tap(app.buttons, "This Week", "This Week")
        snap("Progress, this week")
        swipeUpAndSnap("Progress, scrolled")
        swipeUpAndSnap("Progress, bottom")
        back()
    }

    private func recovery() {
        section = "Recovery"
        tab("Recovery")
        snap("Recovery after a workout")
        swipeUpAndSnap("Recovery, muscle list")
        tap(app.staticTexts, "Chest", "Chest row")
        snap("Recovery, Chest selected")
        tap(app.staticTexts, "Chest", "Chest row again (deselect)")
    }

    private func exerciseLibrary() {
        section = "Exercises"
        tab("Exercises")
        let search = app.textFields["Search exercises..."]
        tap(search, "library search field")
        type(search, "curl")
        snap("Library, search 'curl'")
        clear(search)
        type(search, "zzzz")
        snap("Library, no results")
        clear(search)
        dismissKeyboard()

        let filter = app.buttons["exerciseFilterMenu"]
        tap(filter, "filter menu")
        snap("Filter menu")
        tap(app.buttons, "Muscle Group", "Muscle Group submenu")
        snap("Muscle Group submenu")
        tap(app.buttons, "Chest", "Chest filter")
        snap("Library, Chest filter")
        tap(filter, "filter menu")
        tap(app.buttons, "Difficulty", "Difficulty submenu")
        snap("Difficulty submenu")
        tap(app.buttons, "Beginner", "Beginner filter")
        snap("Library, Chest + Beginner")
        tap(filter, "filter menu")
        snap("Filter menu with active filters")
        tap(app.buttons, "Clear Filters", "Clear Filters")

        tap(search, "library search field")
        type(search, Self.bench)
        dismissKeyboard()
        tap(app.staticTexts, Self.bench, "\(Self.bench) in library")
        snap("Exercise detail")
        swipeUpAndSnap("Exercise detail, scrolled")
        tap(app.buttons, "+ Add to Template", "+ Add to Template")
        expect(app.navigationBars["Add to Template"], "Add to Template sheet")
        snap("Add to Template sheet")
        tap(app.staticTexts, Self.templateName, "template in Add to Template sheet")
        expect(app.staticTexts["addedToTemplateConfirmation"], "confirmation after adding to a template")
        snap("Added to template", audit: false)   // the confirmation fades after 2 s
        tap(app.buttons, "exerciseHistoryButton", "exercise history button")
        snap("Exercise history, with data")
        back(); back()

        clear(search)
        type(search, Self.squat)
        dismissKeyboard()
        tap(app.staticTexts, Self.squat, "\(Self.squat) in library")
        tap(app.buttons, "exerciseHistoryButton", "exercise history button")
        snap("Exercise history, empty")
        back(); back()
        clear(search)
        dismissKeyboard()
    }

    private func settings() {
        section = "Settings"
        tab("Settings")
        let unit = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Kilograms' OR label CONTAINS 'Pounds'")).firstMatch
        let wasKg = unit.waitForExistence(timeout: 5) && unit.label.contains("Kilograms")
        tap(unit, "Weight Unit picker")
        snap("Weight Unit menu")
        tap(app.buttons, wasKg ? "Pounds (lbs)" : "Kilograms (kg)", "switch weight unit")
        snap("Settings, unit switched")

        tap(app.staticTexts, "Plate Setup", "Plate Setup row")
        snap("Plate Setup")
        tap(app.steppers.buttons["Increment"].firstMatch, "barbell weight +")
        tap(app.steppers.buttons["Decrement"].firstMatch, "barbell weight −")
        let firstPlate = app.buttons.matching(NSPredicate(format: "label CONTAINS 'kg' OR label CONTAINS 'lbs'")).firstMatch
        tap(firstPlate, "toggle a plate off")
        snap("Plate Setup, a plate off")
        tap(firstPlate, "toggle the plate back on")
        swipeUpAndSnap("Plate Setup, scrolled")
        back()

        tap(app.buttons, "restTimeField", "default rest field")
        snap("Default rest popover")
        let wheel = app.pickerWheels.firstMatch
        if expect(wheel, "default rest wheel") { wheel.adjust(toPickerWheelValue: "2:00") }
        dismissPopover()
        snap("Settings, default rest 2:00")

        tap(app.staticTexts, "Workout Reminders", "Workout Reminders row")
        snap("Notifications, off")
        tap(app.switches.firstMatch, "Daily Reminder toggle")
        allowSystemAlert()
        if expect(app.datePickers.firstMatch, "Reminder Time appears once enabled") {
            snap("Notifications, on")
            app.datePickers.firstMatch.tap()
            snap("Reminder time picker")
            dismissPopover()
        }
        tap(app.switches.firstMatch, "Daily Reminder toggle off")
        back()

        swipeUpAndSnap("Settings, scrolled")
        tap(app.staticTexts, "Export & Import", "Export & Import row")
        snap("Data Management")
        tap(app.buttons, "Export Workout Data", "Export Workout Data")
        sleep(4)
        snap("Export share sheet", audit: false)
        closeSystemSheet()
        tap(app.buttons, "Import from File", "Import from File")
        sleep(4)
        snap("Import file picker", audit: false)
        closeSystemSheet()
        snap("Data Management after system sheets")
        back()
    }

    /// A second workout after switching units: last-session banner, plate calculator and
    /// summary must all show the new unit.
    private func secondUnitWorkout() {
        section = "Other unit"
        tab("Workout")
        if !app.buttons["Start Workout"].exists { loadTemplate(Self.templateName) }
        tap(app.buttons, "Start Workout", "Start Workout")
        tap(app.buttons.matching(identifier: "activeWorkoutExerciseRow").element(boundBy: 0), "first exercise row")
        snap("Tracking with last-session banner, other unit")
        tap(app.buttons, "plateCalculatorButton", "plate calculator")
        snap("Plate calculator, other unit")
        tap(navButton("Done"), "Done in plate calculator")
        tap(app.buttons, "Log Set", "Log Set")
        skipRestIfShowing()
        back()
        tap(app.buttons, "Finish Workout", "Finish Workout")
        snap("Summary, other unit")
        tap(app.buttons, "Save Workout", "Save Workout")
        _ = app.buttons["Load Template"].waitForExistence(timeout: 15) || app.buttons["Start Workout"].waitForExistence(timeout: 1)

        tab("History")
        snap("History, two workouts, other unit")
        tap(app.buttons["historySessionRow"].firstMatch, "latest history row")
        snap("History detail, other unit")
        back()
        tap(app.buttons.matching(identifier: "historySessionRow").element(boundBy: 1), "older history row")
        snap("Older history detail, other unit")
        back()
    }

    private func cancelAndDiscardPaths() {
        section = "Cancel & discard"
        tab("Workout")
        if !app.buttons["Start Workout"].exists { loadTemplate("Push Day A") }
        tap(app.buttons, "Start Workout", "Start Workout")
        tap(app.buttons, "Cancel Workout", "Cancel Workout (x)")
        tap(app.buttons.matching(NSPredicate(format: "label == 'Cancel Workout'")).element(boundBy: 1), "confirm Cancel Workout")
        snap("Workout tab after cancelling")

        if !app.buttons["Start Workout"].exists { loadTemplate("Push Day A") }
        tap(app.buttons, "Start Workout", "Start Workout")
        tap(app.buttons, "Finish Workout", "Finish Workout with nothing logged")
        snap("Summary, nothing logged")
        tap(app.buttons, "Discard", "Discard")
        tap(app.buttons, "Discard Workout", "confirm Discard Workout")
        snap("Workout tab after discarding")
        tab("History")
        snap("History after cancel and discard")
    }

    // MARK: - Tour (read-only revisit of every screen, for appearance passes)

    private func tour() {
        quickWorkout()
        section = "Tour"

        tab("Workout")
        snap("Workout tab")
        tap(app.buttons, "Templates", "Templates")
        snap("Load Template sheet")
        tap(app.buttons, "Manage Templates", "Manage Templates")
        tap(rowButton("Push Day A"), "Push Day A")
        snap("Edit Template")
        tap(app.staticTexts, Self.bench, "bench row")
        snap("Template exercise editor")
        swipeUpAndSnap("Template exercise editor, scrolled")
        tap(navButton("Cancel"), "Cancel set editor")
        tap(app.navigationBars["Edit Template"].buttons["Cancel"], "Cancel Edit Template")
        back()
        tap(app.navigationBars["Load Template"].buttons["Cancel"], "Cancel Load")
        tap(app.buttons, "Workout Settings", "Workout Settings")
        snap("Workout Settings")
        tap(app.staticTexts, "Weekly Schedule", "Weekly Schedule")
        snap("Weekly Schedule")
        back(); back()

        if !app.buttons["Start Workout"].exists { loadTemplate("Push Day A") }
        tap(app.buttons, "Start Workout", "Start Workout")
        snap("Active workout")
        tap(app.buttons.matching(identifier: "activeWorkoutExerciseRow").element(boundBy: 0), "first exercise")
        snap("Tracking")
        tap(app.buttons, "Log Set", "Log Set")
        snap("Rest timer")
        skipRestIfShowing()
        tap(app.buttons, "plateCalculatorButton", "plate calculator")
        snap("Plate calculator")
        tap(navButton("Done"), "Done")
        back()
        tap(app.buttons, "Minimize Workout", "Minimize")
        snap("Mini bar")
        tap(app.buttons, "activeWorkoutMiniBar", "mini bar")
        tap(app.buttons, "Finish Workout", "Finish")
        snap("Summary")
        swipeUpAndSnap("Summary, scrolled")
        tap(app.buttons, "Discard", "Discard")
        tap(app.buttons, "Discard Workout", "confirm discard")

        tab("Recovery")
        snap("Recovery")
        swipeUpAndSnap("Recovery, scrolled")
        tab("History")
        snap("History")
        tap(app.buttons["historySessionRow"].firstMatch, "history row")
        snap("History detail")
        back()
        tap(app.buttons, "progressButton", "Progress")
        snap("Progress")
        swipeUpAndSnap("Progress, scrolled")
        swipeUpAndSnap("Progress, bottom")
        back()
        tab("Exercises")
        snap("Exercise library")
        let search = app.textFields["Search exercises..."]
        tap(search, "search")
        type(search, Self.bench)
        dismissKeyboard()
        tap(app.staticTexts, Self.bench, "bench")
        snap("Exercise detail")
        swipeUpAndSnap("Exercise detail, scrolled")
        tap(app.buttons, "exerciseHistoryButton", "exercise history")
        snap("Exercise history")
        back(); back()
        clear(search)
        dismissKeyboard()
        tab("Settings")
        snap("Settings")
        swipeUpAndSnap("Settings, scrolled")
        tap(app.staticTexts, "Plate Setup", "Plate Setup")
        snap("Plate Setup")
        back()
        tap(app.staticTexts, "Workout Reminders", "Notifications")
        snap("Notifications")
        back()
        tap(app.staticTexts, "Export & Import", "Export & Import")
        snap("Data Management")
        back()
        app.swipeDown()
    }

    /// Logs one set of Push Day A and saves, so History, Recovery and Progress have data.
    private func quickWorkout() {
        let s = section
        section = "Setup"
        tab("Workout")
        if !app.buttons["Start Workout"].exists { loadTemplate("Push Day A") }
        tap(app.buttons, "Start Workout", "Start Workout")
        tap(app.buttons.matching(identifier: "activeWorkoutExerciseRow").element(boundBy: 0), "first exercise")
        tap(app.buttons, "Log Set", "Log Set")
        skipRestIfShowing()
        back()
        tap(app.buttons, "Finish Workout", "Finish")
        tap(app.buttons, "Save Workout", "Save")
        _ = app.buttons["Load Template"].waitForExistence(timeout: 15)
        section = s
    }

    // MARK: - Helpers

    private func launch(args: [String] = []) {
        app = XCUIApplication()
        app.launchArguments = ["--ui-testing"] + args
        app.launchEnvironment["UITEST_SAVE_CONFIRMATION_DELAY"] = "3"
        app.launch()
    }

    /// Screenshot plus (by default) an accessibility audit of what's on screen.
    private func snap(_ name: String, audit: Bool = true) {
        step += 1
        let title = String(format: "%03d", step) + " · \(section) · \(name)"
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = title
        shot.lifetime = .keepAlways
        add(shot)
        guard audit, auditEnabled else { return }
        do {
            try app.performAccessibilityAudit(for: .all) { issue in
                var who = "?"
                if let el = issue.element, el.exists {
                    who = "\(el.elementType.rawValue)" + (el.label.isEmpty ? "" : " '\(el.label)'")
                        + (el.identifier.isEmpty ? "" : " #\(el.identifier)")
                }
                self.auditLog.append("\(title)\n    [\(Self.auditName(issue.auditType))] \(issue.compactDescription) — element \(who)")
                return true
            }
        } catch {
            auditLog.append("\(title)\n    audit failed: \(error)")
        }
    }

    private static func auditName(_ type: XCUIAccessibilityAuditType) -> String {
        let names: [(XCUIAccessibilityAuditType, String)] = [
            (.contrast, "contrast"), (.elementDetection, "element detection"), (.hitRegion, "hit region"),
            (.sufficientElementDescription, "description"), (.dynamicType, "dynamic type"),
            (.textClipped, "text clipped"), (.trait, "trait"),
        ]
        return names.filter { type.contains($0.0) }.map(\.1).joined(separator: ",")
    }

    private func swipeUpAndSnap(_ name: String) {
        app.swipeUp()
        snap(name)
    }

    @discardableResult
    private func expect(_ element: XCUIElement, _ what: String, timeout: TimeInterval = 6) -> Bool {
        let found = element.waitForExistence(timeout: timeout)
        if !found { XCTFail("[\(section)] missing: \(what)") }
        return found
    }

    /// Taps the control named `key` (identifier or label) in `query`. When several match —
    /// a same-named control on a covered screen under a sheet or full-screen cover — it taps
    /// the one actually on screen. Never reads properties of an ambiguous query, which aborts
    /// the test.
    private func tap(_ query: XCUIElementQuery, _ key: String, _ what: String) {
        let matches = query.matching(NSPredicate(format: "identifier == %@ OR label == %@", key, key))
        guard expect(matches.firstMatch, what) else { return }
        var candidates = matches.allElementsBoundByIndex
        for swipe in [{ self.app.swipeUp() }, { self.app.swipeDown() }, { self.app.swipeDown() }]
            where !candidates.contains(where: { $0.isHittable }) {
            swipe()   // scroll it into view before giving up
            candidates = matches.allElementsBoundByIndex
        }
        if let target = candidates.last(where: { $0.isHittable }) {
            target.tap()
        } else {
            XCTFail("[\(section)] not tappable: \(what)")
            snap("NOT TAPPABLE — \(what)", audit: false)
        }
    }

    /// Taps a specific element (already unique: firstMatch, boundBy, a scoped query).
    private func tap(_ element: XCUIElement, _ what: String) {
        guard expect(element, what) else { return }
        if !element.isHittable { app.swipeUp() }
        if element.isHittable {
            element.tap()
        } else {
            XCTFail("[\(section)] not tappable: \(what)")
            snap("NOT TAPPABLE — \(what)", audit: false)
        }
    }

    private func assertEnabled(_ element: XCUIElement, _ enabled: Bool, _ what: String) {
        guard expect(element, what) else { return }
        XCTAssertEqual(element.isEnabled, enabled, "[\(section)] \(what) should be \(enabled ? "enabled" : "disabled")")
    }

    private func tab(_ name: String) {
        let button = app.tabBars.buttons[name]
        // The tab bar minimises while scrolling down (tabBarMinimizeBehavior); scroll back up
        // to bring the tabs back.
        if !button.exists || !button.isHittable {
            app.swipeDown()
            app.swipeDown()
        }
        // Still minimised (e.g. already scrolled to the top, or on a pushed screen): the tab bar
        // shrinks to one bubble showing the current tab, and tapping that bubble expands it.
        if !button.isHittable, let bubble = app.tabBars.buttons.allElementsBoundByIndex.first(where: \.isHittable) {
            bubble.tap()
        }
        guard expect(button, "\(name) tab") else { return }
        button.tap()
        // A second tap pops the tab's navigation stack back to its root.
        button.tap()
    }

    private func back() {
        let button = app.navigationBars.buttons.element(boundBy: 0)
        guard expect(button, "back button") else { return }
        button.tap()
    }

    private func swipeLeft(_ element: XCUIElement) {
        dismissKeyboard()
        guard expect(element, "row to swipe") else { return }
        element.swipeLeft()
    }

    /// Taps the revealed swipe-action Delete. Several elements can be labelled Delete (other
    /// rows' hidden actions, the keyboard), so pick the one that's actually on screen.
    private func tapDelete(_ what: String) {
        let candidates = app.buttons.matching(NSPredicate(format: "label == 'Delete'")).allElementsBoundByIndex
        // Swipe-action buttons often report isHittable == false even when tapping them works.
        if let button = candidates.first(where: { $0.isHittable }) ?? candidates.last {
            button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        } else {
            XCTFail("[\(section)] no visible Delete: \(what)")
            snap("NO DELETE — \(what)", audit: false)
        }
    }

    private func type(_ element: XCUIElement, _ text: String) {
        guard expect(element, "field to type into") else { return }
        if !(element.value(forKey: "hasKeyboardFocus") as? Bool ?? false) { element.tap() }
        element.typeText(text)
    }

    /// A navigation-bar button on the topmost screen. Stacked sheets leave same-named buttons
    /// (Cancel, Done) on the screens underneath, which aren't hittable.
    private func navButton(_ label: String) -> XCUIElement {
        let all = app.navigationBars.buttons.matching(NSPredicate(format: "label == %@", label))
        let hittable = all.allElementsBoundByIndex.filter(\.isHittable)
        return hittable.last ?? all.firstMatch
    }

    /// Closes a confirmation dialog without choosing its action. iOS 27 shows these as
    /// popovers with no cancel button; tapping outside cancels.
    private func dismissDialog(_ cancelLabel: String) {
        let cancel = app.buttons[cancelLabel]
        if cancel.exists, cancel.isHittable {
            cancel.tap()
        } else {
            dismissPopover()
        }
        sleep(1)
    }

    private func skipRestIfShowing() {
        let skip = app.buttons["Skip"]
        if skip.waitForExistence(timeout: 2), skip.isHittable { skip.tap() }
    }

    private func rowButton(_ label: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
    }

    private func pick(_ exercise: String) {
        let search = app.textFields["Search exercises"]
        tap(search, "picker search field")
        type(search, exercise)
        tap(app.staticTexts.matching(NSPredicate(format: "label == %@", exercise)).firstMatch, "\(exercise) in picker")
    }

    private func loadTemplate(_ name: String) {
        tap(app.buttons, "Templates", "Templates")
        tap(app.staticTexts, name, name)
        if app.alerts.buttons["Load"].waitForExistence(timeout: 2) { app.alerts.buttons["Load"].tap() }
        expect(app.buttons["Start Workout"], "\(name) loaded")
    }

    private func clear(_ field: XCUIElement) {
        guard field.exists else { return }
        // Tap the trailing edge so the cursor lands after the existing text.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        let length = (field.value as? String)?.count ?? 0
        if length > 0 {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: length + 2))
        }
    }

    private func dismissKeyboard() {
        if app.keyboards.count > 0 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap()
        }
    }

    private func dismissPopover() {
        let region = app.otherElements["PopoverDismissRegion"].firstMatch
        if region.exists {
            region.tap()
        } else {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.35)).tap()
        }
    }

    private func allowSystemAlert() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: 5) { allow.tap() }
    }

    /// Closes a system share sheet or document picker. Both appear a few seconds after the
    /// tap, so wait for their close button rather than guessing.
    private func closeSystemSheet() {
        let close = app.buttons.matching(NSPredicate(format: "label IN {'Close', 'Cancel'} OR identifier IN {'Close', 'Cancel'}"))
        let deadline = Date().addingTimeInterval(10)
        while Date() < deadline {
            if let button = close.allElementsBoundByIndex.last(where: { $0.isHittable }) {
                button.tap()
                sleep(1)
                return
            }
            usleep(500_000)
        }
        app.swipeDown(velocity: .fast)
    }
}
