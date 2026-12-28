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
        XCTAssertTrue(restField.label.contains("1:30"), "A newly added exercise should inherit the global rest-time default (1:30); got \(restField.label)")

        restField.tap()

        let wheel = app.pickerWheels.firstMatch
        XCTAssertTrue(wheel.waitForExistence(timeout: 5), "Expected the rest-time wheel picker to appear in a popover")
        wheel.adjust(toPickerWheelValue: "2:00")

        let useDefaultButton = app.buttons["Use Default"]
        XCTAssertTrue(useDefaultButton.waitForExistence(timeout: 5), "Per-exercise popover should offer a way back to the global default")
        XCTAssertTrue(restField.label.contains("2:00"), "The badge shows the picked rest time; got \(restField.label)")
        useDefaultButton.tap()

        XCTAssertTrue(restField.label.contains("1:30"), "Use Default should reset the field back to the global default; got \(restField.label)")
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
    func testTemplateSetFieldsCloseTheKeyboardOnTapOutsideWithNoDoneBar() throws {
        let app = XCUIApplication()

        app.buttons["Templates"].tap()
        app.buttons["Manage Templates"].tap()
        app.buttons["Add Template"].tap()
        app.buttons["addExerciseInTemplateEditor"].tap()
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 5))
        app.staticTexts["Barbell Bench Press"].tap()
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 5))
        app.staticTexts["Barbell Bench Press"].tap()

        let weight = app.textFields.matching(identifier: "templateSetWeightField").firstMatch
        XCTAssertTrue(weight.waitForExistence(timeout: 5))
        // The unit follows the device region (lbs on US simulators, as on CI).
        XCTAssertTrue(app.staticTexts["WEIGHT (KG)"].exists || app.staticTexts["WEIGHT (LBS)"].exists, "Same unit header as the tracking screen")
        weight.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["keyboardDoneButton"].exists, "No Done bar above the keyboard")

        app.staticTexts["templateSetsHeader"].tap()
        let closed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: app.keyboards.firstMatch)
        XCTAssertEqual(XCTWaiter().wait(for: [closed], timeout: 3), .completed, "Tapping outside should close the keyboard")
    }

    @MainActor
    func testTemplateWeightCascadesDownTheColumnAsTypedAndDeleted() throws {
        let app = XCUIApplication()

        app.buttons["Templates"].tap()
        app.buttons["Manage Templates"].tap()
        app.buttons["Add Template"].tap()
        app.buttons["addExerciseInTemplateEditor"].tap()
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 5))
        app.staticTexts["Barbell Bench Press"].tap()
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 5))
        app.staticTexts["Barbell Bench Press"].tap()

        let fields = app.textFields.matching(identifier: "templateSetWeightField")
        XCTAssertTrue(fields.firstMatch.waitForExistence(timeout: 5))
        XCTAssertGreaterThan(fields.count, 1, "Need rows below the first to see the cascade")
        let values = { (0..<fields.count).map { fields.element(boundBy: $0).value as? String ?? "" } }
        XCTAssertTrue(values().allSatisfy { !$0.contains(where: \.isNumber) }, "A new exercise starts with no planned weight; got \(values())")

        let first = fields.firstMatch
        first.tap()
        let focused = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hasKeyboardFocus == true"), object: first)
        XCTAssertEqual(XCTWaiter().wait(for: [focused], timeout: 3), .completed)
        first.typeText("40")
        XCTAssertTrue(values().allSatisfy { $0.hasPrefix("40 ") }, "Typing carries down rows that had the same value; got \(values())")

        first.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 2))
        XCTAssertTrue(values().allSatisfy { !$0.contains(where: \.isNumber) }, "Deleting it empties the whole column, not just the row; got \(values())")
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
    func testTappingACompletedSetOpensItForEditing() throws {
        let app = XCUIApplication()

        loadPushDayA(app)
        app.buttons["Start Workout"].tap()
        app.buttons.matching(identifier: "activeWorkoutExerciseRow").firstMatch.tap()

        logFirstSet(app)

        let completed = app.buttons.matching(identifier: "completedSetRow").firstMatch
        XCTAssertTrue(completed.waitForExistence(timeout: 3), "Logged set should show as a completed row")
        // The unit follows the device region (lbs on US simulators, as on CI).
        XCTAssertTrue(app.staticTexts["WEIGHT (KG)"].exists || app.staticTexts["WEIGHT (LBS)"].exists, "The unit lives in the column header")
        XCTAssertFalse(completed.label.contains("kg") || completed.label.contains("lb"), "Set values are bare numbers; got \(completed.label)")
        completed.tap()

        // The set opens with the keyboard already on its weight; no Update button to confirm.
        let field = app.textFields["setWeightInput"]
        XCTAssertTrue(field.waitForExistence(timeout: 3), "Tapping a completed set should open its fields")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3), "The keyboard should open on the weight")
        XCTAssertFalse(app.buttons["Update Set 1"].exists)
        XCTAssertTrue(app.buttons["Log Set"].isHittable, "Log Set stays visible above the keyboard")

        // Type only once the field really has the keyboard: the row swaps into edit mode and
        // takes focus as it appears, and keys sent before then go missing.
        let focused = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hasKeyboardFocus == true"), object: field)
        XCTAssertEqual(XCTWaiter().wait(for: [focused], timeout: 3), .completed, "The weight field should take focus")
        let length = (field.value as? String)?.count ?? 0
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: length + 2) + "62.5")

        // Tapping outside the fields closes the keyboard and keeps what was typed.
        app.staticTexts["setsHeader"].tap()
        let closed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: app.keyboards.firstMatch)
        XCTAssertEqual(XCTWaiter().wait(for: [closed], timeout: 3), .completed, "Tapping outside should close the number pad")
        XCTAssertTrue(completed.waitForExistence(timeout: 3))
        XCTAssertTrue(completed.label.contains("62.5"), "The edit is saved as typed; got \(completed.label)")
    }

    @MainActor
    func testSetsCanBeLoggedOutOfOrderAndLogSetFillsTheGapNext() throws {
        let app = XCUIApplication()

        loadPushDayA(app)
        app.buttons["Start Workout"].tap()
        app.buttons.matching(identifier: "activeWorkoutExerciseRow").firstMatch.tap()
        logFirstSet(app)

        // Tap set 3 (skipping set 2), type a weight and log it. Set 2 is the boxed current row,
        // so set 3 is the first upcoming row.
        let future = app.buttons.matching(identifier: "futureSetRow")
        XCTAssertTrue(future.firstMatch.waitForExistence(timeout: 3), "Set 3 should be an upcoming row")
        future.element(boundBy: 0).tap()
        let field = app.textFields["setWeightInput"]
        XCTAssertTrue(field.waitForExistence(timeout: 3), "Tapping an upcoming set should open its fields")
        let focused = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hasKeyboardFocus == true"), object: field)
        XCTAssertEqual(XCTWaiter().wait(for: [focused], timeout: 3), .completed)
        let length = (field.value as? String)?.count ?? 0
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: length + 2) + "77.5")
        app.buttons["Log Set"].tap()
        if app.buttons["Skip"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }

        let completed = app.buttons.matching(identifier: "completedSetRow")
        XCTAssertEqual(completed.count, 2, "Sets 1 and 3 are logged")
        XCTAssertTrue(completed.element(boundBy: 1).label.hasPrefix("3"), "The second logged row is set 3; got \(completed.element(boundBy: 1).label)")
        XCTAssertTrue(completed.element(boundBy: 1).label.contains("77.5"), "Set 3 keeps its typed weight")

        // With no row being edited, Log Set logs the gap: set 2.
        app.buttons["Log Set"].tap()
        if app.buttons["Skip"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        XCTAssertEqual(completed.count, 3)
        XCTAssertTrue(completed.element(boundBy: 1).label.hasPrefix("2"), "Log Set filled set 2; got \(completed.element(boundBy: 1).label)")

        // Log Set on an already-logged row just closes it: no new set, no rest timer.
        completed.element(boundBy: 0).tap()
        XCTAssertTrue(app.textFields["setWeightInput"].waitForExistence(timeout: 3))
        app.buttons["Log Set"].tap()
        let closed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: app.keyboards.firstMatch)
        XCTAssertEqual(XCTWaiter().wait(for: [closed], timeout: 3), .completed, "Log Set closes the keyboard")
        XCTAssertEqual(completed.count, 3, "Relogging a set doesn't add one")
        XCTAssertFalse(app.buttons["Skip"].exists, "Relogging a set doesn't restart the rest timer")
    }

    @MainActor
    func testEditingASetsWeightCarriesDownToUnloggedRowsUpToALoggedOne() throws {
        let app = XCUIApplication()

        loadPushDayA(app)
        app.buttons["Start Workout"].tap()
        app.buttons.matching(identifier: "activeWorkoutExerciseRow").firstMatch.tap()

        // Bench press plans 4 sets at the same weight: changing set 1 carries to sets 2-4.
        setWeightOfCurrentSet(app, to: "77.5")
        let future = app.buttons.matching(identifier: "futureSetRow")
        XCTAssertEqual(future.count, 3)
        let labels = { (0..<future.count).map { future.element(boundBy: $0).label } }
        XCTAssertTrue(labels().allSatisfy { $0.contains("77.5") }, "Sets 2-4 take the new weight; got \(labels())")

        // Log set 3, then change set 1 again: set 2 follows, set 4 (past the logged set) doesn't.
        future.element(boundBy: 1).tap()
        XCTAssertTrue(app.textFields["setWeightInput"].waitForExistence(timeout: 3))
        app.buttons["Log Set"].tap()
        if app.buttons["Skip"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
        setWeightOfCurrentSet(app, to: "82.5")
        XCTAssertEqual(future.count, 2)
        XCTAssertTrue(future.element(boundBy: 0).label.hasPrefix("2") && future.element(boundBy: 0).label.contains("82.5"), "Set 2 takes the new weight; got \(labels())")
        XCTAssertTrue(future.element(boundBy: 1).label.hasPrefix("4") && future.element(boundBy: 1).label.contains("77.5"), "Set 4 is past a logged set and keeps its weight; got \(labels())")
    }

    @MainActor
    func testRestTimeCanBeChangedDuringAWorkoutAndTheNextRestTimerUsesIt() throws {
        let app = XCUIApplication()

        loadPushDayA(app)
        app.buttons["Start Workout"].tap()
        app.buttons.matching(identifier: "activeWorkoutExerciseRow").firstMatch.tap()

        let rest = app.buttons["restTimeField"]
        XCTAssertTrue(rest.waitForExistence(timeout: 5), "The tracking screen shows the rest time")
        rest.tap()
        let wheel = app.pickerWheels.firstMatch
        XCTAssertTrue(wheel.waitForExistence(timeout: 5), "Tapping it opens the rest-time picker")
        wheel.adjust(toPickerWheelValue: "0:30")
        app.staticTexts["setsHeader"].tap()
        XCTAssertTrue(rest.label.contains("0:30"), "The badge shows the new rest time; got \(rest.label)")

        app.buttons["Log Set"].tap()
        let timer = app.staticTexts.matching(NSPredicate(format: "label MATCHES '0:[0-3][0-9]'")).firstMatch
        XCTAssertTrue(timer.waitForExistence(timeout: 5), "The rest timer counts down from 0:30, not the default")
    }

    @MainActor
    func testAddToTemplateFromExerciseDetailAppendsTheExercise() throws {
        let app = XCUIApplication()

        app.tabBars.buttons["Exercises"].tap()
        let search = app.textFields["Search exercises..."]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Barbell Squat")
        app.staticTexts["Barbell Squat"].firstMatch.tap()

        let add = app.buttons["+ Add to Template"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        for _ in 0..<3 where !add.isHittable { app.swipeUp() }
        add.tap()

        XCTAssertTrue(app.navigationBars["Add to Template"].waitForExistence(timeout: 5), "Should open the template picker")
        app.staticTexts["Push Day A"].tap()
        XCTAssertTrue(app.staticTexts["addedToTemplateConfirmation"].waitForExistence(timeout: 3), "Should confirm the exercise was added")

        // The tab bar minimises while scrolling down; scroll back up to restore it.
        let workoutTab = app.tabBars.buttons["Workout"]
        for _ in 0..<3 where !workoutTab.isHittable { app.swipeDown() }
        workoutTab.tap()
        loadPushDayA(app)
        XCTAssertTrue(app.staticTexts["Barbell Squat"].waitForExistence(timeout: 5), "Push Day A should now include Barbell Squat")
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
    func testSavingTodaysScheduledWorkoutShowsDoneForTodayInsteadOfReloadingIt() throws {
        let app = XCUIApplication()
        scheduleTodayAsPushDayA(app)

        XCTAssertTrue(app.buttons["Start Workout"].waitForExistence(timeout: 5), "Today's scheduled template should auto-load")
        app.buttons["Start Workout"].tap()
        app.buttons.matching(identifier: "activeWorkoutExerciseRow").firstMatch.tap()
        logFirstSet(app)
        app.navigationBars.buttons.firstMatch.tap()
        finishAndSave(app)

        XCTAssertTrue(app.staticTexts["doneTodayMessage"].waitForExistence(timeout: 10), "After saving, the Workout tab should say today's workout is done")
        XCTAssertFalse(app.buttons["Start Workout"].exists, "Today's plan must not reload after it was saved")
        XCTAssertTrue(app.buttons["Load Template"].exists, "Loading another template should still be possible")
    }

    @MainActor
    func testSavingTodaysWorkoutWithNoSetsLoggedDoesNotCountAsDone() throws {
        let app = XCUIApplication()
        scheduleTodayAsPushDayA(app)

        XCTAssertTrue(app.buttons["Start Workout"].waitForExistence(timeout: 5))
        app.buttons["Start Workout"].tap()
        finishAndSave(app)

        XCTAssertTrue(app.buttons["Start Workout"].waitForExistence(timeout: 10), "A save with nothing logged leaves today's plan to do")
        XCTAssertFalse(app.staticTexts["doneTodayMessage"].exists)
    }

    /// Assigns Push Day A to today's weekday and returns to the Workout tab.
    private func scheduleTodayAsPushDayA(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["Workout Settings"].waitForExistence(timeout: 5))
        app.buttons["Workout Settings"].tap()
        XCTAssertTrue(app.staticTexts["Weekly Schedule"].waitForExistence(timeout: 5))
        app.staticTexts["Weekly Schedule"].tap()
        let todayRow = app.buttons["weekdayRow-\(Calendar.current.component(.weekday, from: Date()))"]
        XCTAssertTrue(todayRow.waitForExistence(timeout: 5))
        todayRow.tap()
        XCTAssertTrue(app.staticTexts["Push Day A"].waitForExistence(timeout: 5))
        app.staticTexts["Push Day A"].tap()
        XCTAssertTrue(todayRow.waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Workout Settings"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()
    }

    /// On an exercise's tracking screen: logs set 1 (typing a weight if none is planned) and
    /// skips the rest timer.
    /// Opens the current set's weight, replaces it with `weight`, and closes the keyboard.
    private func setWeightOfCurrentSet(_ app: XCUIApplication, to weight: String, file: StaticString = #filePath, line: UInt = #line) {
        let current = app.descendants(matching: .any)["currentSetWeight"]
        XCTAssertTrue(current.waitForExistence(timeout: 5), "Expected a current set to edit", file: file, line: line)
        current.tap()
        let field = app.textFields["setWeightInput"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        let focused = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hasKeyboardFocus == true"), object: field)
        XCTAssertEqual(XCTWaiter().wait(for: [focused], timeout: 3), .completed, "The weight field should take focus")
        let length = (field.value as? String)?.count ?? 0
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: length + 2) + weight)
        app.staticTexts["setsHeader"].tap()
        let closed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: app.keyboards.firstMatch)
        XCTAssertEqual(XCTWaiter().wait(for: [closed], timeout: 3), .completed, "Tapping outside should close the number pad")
    }

    private func logFirstSet(_ app: XCUIApplication) {
        let logSet = app.buttons["Log Set"]
        XCTAssertTrue(logSet.waitForExistence(timeout: 5))
        if !logSet.isEnabled {
            app.staticTexts["currentSetWeight"].tap()
            let weight = app.textFields["setWeightInput"]
            XCTAssertTrue(weight.waitForExistence(timeout: 2))
            weight.tap()
            weight.typeText("60")
        }
        logSet.tap()
        if app.buttons["Skip"].waitForExistence(timeout: 3) { app.buttons["Skip"].tap() }
    }

    private func finishAndSave(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["Finish Workout"].waitForExistence(timeout: 5))
        app.buttons["Finish Workout"].tap()
        XCTAssertTrue(app.buttons["Save Workout"].waitForExistence(timeout: 5))
        app.buttons["Save Workout"].tap()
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

    // MARK: - Recovery

    @MainActor
    func testRecoveryTabOnAFreshInstallShowsTheMapAndOpensMuscleGroups() throws {
        let app = XCUIApplication()
        app.tabBars.buttons["Recovery"].tap()

        XCTAssertTrue(element(app, labelContaining: "All muscles recovered", "No workouts yet").waitForExistence(timeout: 5), "Nothing logged: the summary should say so")

        tapChestOnTheBodyMap(app)
        XCTAssertTrue(element(app, labelContaining: "Chest", "100%", "recovered").waitForExistence(timeout: 5), "Tapping the chest should show its recovery under the map")

        app.buttons["Muscle Groups"].tap()
        XCTAssertTrue(app.navigationBars["Muscle Groups"].waitForExistence(timeout: 5))
        for name in ["Upper Body", "Chest", "Lower Body", "Abductors", "Adductors"] {
            XCTAssertTrue(app.staticTexts[name].exists, "\(name) should be in the list")
        }

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["Chest, Left"].waitForExistence(timeout: 5), "Back should return to the body map")
    }

    @MainActor
    func testRecoveryTabShowsTheMusclesAWorkoutTired() throws {
        let app = XCUIApplication()
        loadPushDayA(app)
        app.buttons["Start Workout"].tap()
        app.buttons.matching(identifier: "activeWorkoutExerciseRow").firstMatch.tap()
        // One set has to be very heavy to leave the chest below 75% recovered.
        setWeightOfCurrentSet(app, to: "900")
        logFirstSet(app)
        app.navigationBars.buttons.firstMatch.tap()
        finishAndSave(app)
        XCTAssertTrue(app.buttons["Load Template"].waitForExistence(timeout: 10), "Saving should return to the staging view")

        app.tabBars.buttons["Recovery"].tap()
        XCTAssertTrue(element(app, labelContaining: "Recovering: Chest", "All ready").waitForExistence(timeout: 5), "The summary should name the chest first, the most tired muscle")

        tapChestOnTheBodyMap(app)
        XCTAssertTrue(element(app, labelContaining: "Chest", "%", "ready").waitForExistence(timeout: 5), "Tapping the chest should say when it will be ready")
    }

    /// The first element whose accessibility label contains every one of `parts`.
    private func element(_ app: XCUIApplication, labelContaining parts: String...) -> XCUIElement {
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: parts.map { NSPredicate(format: "label CONTAINS %@", $0) })
        return app.descendants(matching: .any).matching(predicate).firstMatch
    }

    private func tapChestOnTheBodyMap(_ app: XCUIApplication) {
        let chest = app.buttons["Chest, Left"]
        XCTAssertTrue(chest.waitForExistence(timeout: 5), "Expected the chest on the front of the body map")
        chest.tap()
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
