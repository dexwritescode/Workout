// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  WorkoutUITests.swift
//  WorkoutUITests
//
//  Created by Dexter Darwich on 2025-12-30.
//

import XCTest

final class WorkoutUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        app.launch()
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    @MainActor
    func testSaveShowsConfirmationThenAutoReturnsToStagingView() throws {
        // Relaunch with a longer confirmation delay so this test can reliably observe the
        // screen despite XCUITest's ~1s accessibility-snapshot polling interval. 6s (not 3s)
        // because snapshots take several seconds each on slow CI simulators (iPhone 17e).
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["--ui-testing"]
        app.launchEnvironment["UITEST_SAVE_CONFIRMATION_DELAY"] = "6"
        app.launch()

        loadPushDayA(app)
        app.buttons["Start Workout"].tap()

        let finishButton = app.buttons["Finish Workout"]
        XCTAssertTrue(finishButton.waitForExistence(timeout: 5), "Expected to land in-progress with a Finish Workout button")
        finishButton.tap()

        let saveButton = app.buttons["Save Workout"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5), "Expected WorkoutSummaryView with Save Workout button")
        saveButton.tap()

        let confirmation = app.staticTexts["Workout Complete!"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5), "Expected the checkmark confirmation screen right after saving")
        XCTAssertFalse(app.buttons["Save Workout"].exists, "Summary screen should be popped, not stacked under the confirmation")

        let dismissed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: confirmation)
        XCTAssertEqual(XCTWaiter().wait(for: [dismissed], timeout: 10), .completed, "Confirmation screen should auto-dismiss")

        // Saving clears the plan, so the staging view comes back blank (nothing scheduled today).
        XCTAssertTrue(app.buttons["Load Template"].waitForExistence(timeout: 5), "Expected to auto-return to the blank staging view")
    }

    @MainActor
    func testDiscardButtonRespondsOutsideItsTextLabel() throws {
        let app = XCUIApplication()

        loadPushDayA(app)
        app.buttons["Start Workout"].tap()

        let finishButton = app.buttons["Finish Workout"]
        XCTAssertTrue(finishButton.waitForExistence(timeout: 5), "Expected to land in-progress with a Finish Workout button")
        finishButton.tap()

        let discardButton = app.buttons["Discard"]
        XCTAssertTrue(discardButton.waitForExistence(timeout: 5), "Expected WorkoutSummaryView with Discard button")

        // Tap near the button's edge, away from its centered text label, to prove the whole
        // button — not just the text glyphs — registers the tap.
        discardButton.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5)).tap()

        let confirmation = app.staticTexts["Discard Workout?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5), "Tapping near the Discard button's edge should trigger the discard confirmation dialog")
    }

    @MainActor
    func testAddExerciseIsInlineAndCancelButtonDirectlyTriggersConfirmationDuringActiveWorkout() throws {
        let app = XCUIApplication()

        loadPushDayA(app)
        app.buttons["Start Workout"].tap()

        XCTAssertTrue(app.buttons["Finish Workout"].waitForExistence(timeout: 5), "Expected to land in-progress with a Finish Workout button")

        // Add Exercise should be inline on the active workout screen, not buried in a toolbar menu.
        XCTAssertTrue(app.buttons["Add Exercise"].waitForExistence(timeout: 5), "Add Exercise should be inline during an active workout")

        let cancelButton = app.buttons["Cancel Workout"]
        XCTAssertTrue(cancelButton.waitForExistence(timeout: 5), "Expected a direct cancel button, not a toolbar menu")
        cancelButton.tap()

        // Confirmation dialogs anchored to a toolbar item render as a compact popover on this iOS
        // version rather than a bottom action sheet, and drop the .cancel-role button entirely in
        // that presentation (dismissed by tapping outside instead) — matching how the Discard-flow
        // confirmation is tested elsewhere in this file, only the trigger itself is verified here.
        XCTAssertTrue(app.staticTexts["Cancel Workout?"].waitForExistence(timeout: 5), "Tapping the button should directly trigger the cancel confirmation, with no menu in between")
    }

    @MainActor
    func testStartWorkoutButtonHiddenWhileWorkoutActive() throws {
        let app = XCUIApplication()

        loadPushDayA(app)
        app.buttons["Start Workout"].tap()

        let minimizeButton = app.buttons["Minimize Workout"]
        XCTAssertTrue(minimizeButton.waitForExistence(timeout: 5), "Expected the active workout screen with a minimize button")
        minimizeButton.tap()

        app.buttons["Workout"].tap()
        XCTAssertTrue(app.buttons["Add Exercise"].waitForExistence(timeout: 5), "Expected the staging view's plan to remain editable")
        XCTAssertFalse(app.buttons["Start Workout"].exists, "Start Workout button should be hidden, not just disabled, while a workout is active")
    }

    @MainActor
    func testCreatingATemplateTapsIntoExerciseRowThenSavesAndAppearsInList() throws {
        let app = XCUIApplication()

        app.buttons["Templates"].tap()
        app.buttons["Manage Templates"].tap()
        app.buttons["Add Template"].tap()

        let nameField = app.textFields["Template Name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.tap()
        nameField.typeText("Test Template")

        app.buttons["addExerciseInTemplateEditor"].tap()
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 5))
        app.staticTexts["Barbell Bench Press"].tap()

        // Back in TemplateEditorView once the picker sheet's dismiss animation settles — tapping
        // the exercise row (not a separate edit icon) opens the sets/reps editor.
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 5), "Exercise row should appear in the template editor")
        app.staticTexts["Barbell Bench Press"].tap()
        // Check the nav bar rather than a Form section further down — the hero image now
        // renders at full (uncapped) height to match ExerciseDetailView, which can push later
        // sections below the initially-rendered viewport of the lazily-loaded Form.
        XCTAssertTrue(app.navigationBars.buttons["Done"].waitForExistence(timeout: 5), "Tapping the row should open the set editor")
        app.navigationBars.buttons["Done"].tap()

        app.buttons["Save"].tap()

        XCTAssertTrue(app.staticTexts["Test Template"].waitForExistence(timeout: 5), "New template should appear in Manage Templates after saving")
    }

    @MainActor
    func testRestTimeFieldOpensPopoverAndUseDefaultResetsIt() throws {
        let app = XCUIApplication()

        app.buttons["Templates"].tap()
        app.buttons["Manage Templates"].tap()
        app.buttons["Add Template"].tap()

        app.buttons["addExerciseInTemplateEditor"].tap()
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 5))
        app.staticTexts["Barbell Bench Press"].tap()

        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 5))
        app.staticTexts["Barbell Bench Press"].tap()

        let restField = app.buttons["restTimeField"]
        XCTAssertTrue(restField.waitForExistence(timeout: 5))
        XCTAssertTrue(restField.label.contains("Default"), "A newly added exercise should inherit the global rest-time default")

        restField.tap()

        let wheel = app.pickerWheels.firstMatch
        XCTAssertTrue(wheel.waitForExistence(timeout: 5), "Expected the rest-time wheel picker to appear in a popover")
        wheel.adjust(toPickerWheelValue: "2:00")

        let useDefaultButton = app.buttons["Use Default"]
        XCTAssertTrue(useDefaultButton.waitForExistence(timeout: 5), "Per-exercise popover should offer a way back to the global default")
        useDefaultButton.tap()

        XCTAssertTrue(restField.label.contains("Default"), "Use Default should reset the field back to inheriting the global default")
    }

    @MainActor
    func testAddingAndSwipeDeletingASetRowInTemplateExerciseEditor() throws {
        let app = XCUIApplication()

        app.buttons["Templates"].tap()
        app.buttons["Manage Templates"].tap()
        app.buttons["Add Template"].tap()

        app.buttons["addExerciseInTemplateEditor"].tap()
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 5))
        app.staticTexts["Barbell Bench Press"].tap()

        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 5))
        app.staticTexts["Barbell Bench Press"].tap()

        let weightFields = app.textFields.matching(identifier: "templateSetWeightField")
        XCTAssertTrue(weightFields.firstMatch.waitForExistence(timeout: 5), "Expected the sets list to be visible")
        let initialCount = weightFields.count

        let addSetButton = app.buttons["addSetButton"]
        XCTAssertTrue(addSetButton.waitForExistence(timeout: 5))
        addSetButton.tap()
        XCTAssertEqual(weightFields.count, initialCount + 1, "Add Set should append exactly one row")

        weightFields.firstMatch.swipeLeft()
        app.buttons["Delete"].tap()

        XCTAssertEqual(weightFields.count, initialCount, "Swipe-to-delete should remove exactly one row")
    }

    @MainActor
    func testSwipingAnExerciseRowInTemplateEditorDeletesIt() throws {
        let app = XCUIApplication()

        app.buttons["Templates"].tap()
        app.buttons["Manage Templates"].tap()
        app.buttons["Add Template"].tap()

        app.buttons["addExerciseInTemplateEditor"].tap()
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 5))
        app.staticTexts["Barbell Bench Press"].tap()

        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 5))
        // Swipe the full row Button, not the child text label -- swiping a narrow text element's
        // own frame is unreliable across screen sizes for triggering a List row's swipeActions
        // (flaked on the iPhone 17 CI runner specifically).
        let exerciseRow = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Barbell Bench Press'")).firstMatch
        XCTAssertTrue(exerciseRow.waitForExistence(timeout: 5))
        exerciseRow.swipeLeft()
        app.buttons["Delete"].tap()

        XCTAssertTrue(app.navigationBars["New Template"].waitForExistence(timeout: 2), "Should still be in the template editor sheet right after deleting the last exercise")
        XCTAssertFalse(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 2), "Exercise row should be gone after swipe-to-delete")
    }

    @MainActor
    func testSwipingAnExerciseRowInActiveWorkoutRemovesItFromTheList() throws {
        let app = XCUIApplication()

        loadPushDayA(app)
        app.buttons["Start Workout"].tap()

        XCTAssertTrue(app.buttons["Finish Workout"].waitForExistence(timeout: 5), "Expected to land in-progress with a Finish Workout button")

        let exerciseRows = app.buttons.matching(identifier: "activeWorkoutExerciseRow")
        let initialCount = exerciseRows.count
        XCTAssertGreaterThan(initialCount, 1, "Need at least two exercises to verify swipe-to-delete removes exactly one")

        exerciseRows.firstMatch.swipeLeft()
        app.buttons["Delete"].tap()

        XCTAssertEqual(exerciseRows.count, initialCount - 1, "Exercise row should be gone after swipe-to-delete")
        XCTAssertTrue(app.buttons["Finish Workout"].exists, "Deleting an exercise mid-workout should not dismiss the active workout screen")
    }

    @MainActor
    func testCancellingTemplateCreationDiscardsStagedExercises() throws {
        let app = XCUIApplication()

        app.buttons["Templates"].tap()
        app.buttons["Manage Templates"].tap()
        app.buttons["Add Template"].tap()

        app.buttons["addExerciseInTemplateEditor"].tap()
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 5))
        app.staticTexts["Barbell Bench Press"].tap()
        app.navigationBars.buttons["Cancel"].tap()

        app.buttons["Add Template"].tap()
        XCTAssertTrue(app.buttons["addExerciseInTemplateEditor"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Barbell Bench Press"].exists, "Cancelling should discard the staged exercise, not leak it into the next new-template session")
    }

    @MainActor
    func testWorkoutSettingsShowsOnlyTheWeeklySchedule() throws {
        let app = XCUIApplication()

        XCTAssertTrue(app.buttons["Workout Settings"].waitForExistence(timeout: 5))
        app.buttons["Workout Settings"].tap()

        XCTAssertTrue(app.staticTexts["Weekly Schedule"].waitForExistence(timeout: 5), "Weekly Schedule should always be available")
        XCTAssertFalse(app.buttons["workoutStartModePicker"].exists, "Start mode picker was removed with Smart Workout")
        XCTAssertFalse(app.staticTexts["If No Template"].exists, "Fallback picker was removed with Smart Workout")
    }

    @MainActor
    func testTodaysScheduledTemplateAutoLoadsOnTheWorkoutTab() throws {
        let app = XCUIApplication()

        XCTAssertTrue(app.buttons["Load Template"].waitForExistence(timeout: 5), "Nothing is scheduled yet, so the plan should start blank")

        app.buttons["Workout Settings"].tap()
        XCTAssertTrue(app.staticTexts["Weekly Schedule"].waitForExistence(timeout: 5))
        app.staticTexts["Weekly Schedule"].tap()

        let today = Calendar.current.component(.weekday, from: Date())
        let todayRow = app.buttons["weekdayRow-\(today)"]
        XCTAssertTrue(todayRow.waitForExistence(timeout: 5))
        todayRow.tap()
        XCTAssertTrue(app.staticTexts["Push Day A"].waitForExistence(timeout: 5))
        app.staticTexts["Push Day A"].tap()
        XCTAssertTrue(todayRow.waitForExistence(timeout: 5))

        // Back out to the staging view: Weekly Schedule → Workout Settings → Workout.
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Workout Settings"].waitForExistence(timeout: 5), "Expected to be back on Workout Settings")
        app.navigationBars.buttons.firstMatch.tap()

        XCTAssertTrue(app.buttons["Start Workout"].waitForExistence(timeout: 5), "Today's scheduled template should auto-load")
        XCTAssertTrue(app.staticTexts["Push Day A"].exists, "The staged plan should be the scheduled template")
    }

    @MainActor
    func testWeeklyScheduleRowTapAssignsTemplateWithCorrectSheetTitle() throws {
        let app = XCUIApplication()

        app.buttons["Workout Settings"].tap()

        XCTAssertTrue(app.staticTexts["Weekly Schedule"].waitForExistence(timeout: 5))
        app.staticTexts["Weekly Schedule"].tap()

        let mondayRow = app.buttons["weekdayRow-2"]
        XCTAssertTrue(mondayRow.waitForExistence(timeout: 5))
        // Tapping the element's default location hits its center — the blank space between the
        // day name and the chevron that was previously untappable (WRK-55 bug: missing
        // .contentShape(Rectangle()) meant only the rendered glyphs were hit-testable).
        mondayRow.tap()

        XCTAssertTrue(app.navigationBars["Assign Template"].waitForExistence(timeout: 5), "Sheet should use a context-appropriate title, not the misleading 'Load Template'")
        XCTAssertFalse(app.navigationBars["Load Template"].exists)

        XCTAssertTrue(app.staticTexts["Push Day A"].waitForExistence(timeout: 5))
        app.staticTexts["Push Day A"].tap()

        XCTAssertTrue(mondayRow.waitForExistence(timeout: 5))
        XCTAssertTrue(mondayRow.label.contains("Push Day A"), "Monday's row should reflect the newly assigned template: \(mondayRow.label)")
    }

    @MainActor
    func testWeeklyScheduleClearAssignmentOnlyOffersClearWhenSomethingIsAssigned() throws {
        let app = XCUIApplication()

        app.buttons["Workout Settings"].tap()
        app.staticTexts["Weekly Schedule"].tap()

        let mondayRow = app.buttons["weekdayRow-2"]
        XCTAssertTrue(mondayRow.waitForExistence(timeout: 5))
        mondayRow.tap()

        XCTAssertTrue(app.navigationBars["Assign Template"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Clear Assignment"].exists, "An unassigned day should not offer a clear option")

        app.staticTexts["Push Day A"].tap()
        XCTAssertTrue(mondayRow.waitForExistence(timeout: 5))
        XCTAssertTrue(mondayRow.label.contains("Push Day A"))

        mondayRow.tap()
        XCTAssertTrue(app.navigationBars["Assign Template"].waitForExistence(timeout: 5))
        let clearButton = app.buttons["Clear Assignment"]
        XCTAssertTrue(clearButton.waitForExistence(timeout: 5), "Once assigned, the sheet should offer a way to clear it")
        clearButton.tap()

        XCTAssertTrue(mondayRow.waitForExistence(timeout: 5))
        XCTAssertTrue(mondayRow.label.contains("None"), "Monday should be unassigned again after clearing: \(mondayRow.label)")
    }

    /// Loads the seeded "Push Day A" template into the blank plan via the empty state's
    /// Load Template button, leaving the staging view ready to start.
    @MainActor
    private func loadPushDayA(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["Load Template"].waitForExistence(timeout: 5), "Expected the blank plan with a Load Template button")
        app.buttons["Load Template"].tap()
        XCTAssertTrue(app.staticTexts["Push Day A"].waitForExistence(timeout: 5))
        app.staticTexts["Push Day A"].tap()
        XCTAssertTrue(app.buttons["Start Workout"].waitForExistence(timeout: 5), "Expected Push Day A loaded and ready to start")
    }
}
