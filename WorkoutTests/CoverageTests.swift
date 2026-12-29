// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  CoverageTests.swift
//  WorkoutTests
//
//  Logic behind the plate calculator, Analytics, the template editor, the exercise filters, a workout in progress,
//  saved fatigue and backup import.
//

import Testing
import Foundation
import SwiftData
@testable import Workout

/// Keep the container for the whole test: a context doesn't keep it alive.
@MainActor
private func makeStore() throws -> ModelContainer {
    try AppStore.makeContainer(inMemory: true)
}

@MainActor
private func addExercise(
    _ name: String,
    primary: [MuscleGroup] = [.chest],
    secondary: [MuscleGroup] = [],
    difficulty: DifficultyLevel = .beginner,
    equipment: [String] = ["Barbell"],
    to context: ModelContext
) -> Exercise {
    let exercise = Exercise(
        name: name, description: "", equipment: equipment,
        primaryMuscles: primary, secondaryMuscles: secondary, difficultyLevel: difficulty
    )
    context.insert(exercise)
    return exercise
}

/// A saved workout with one exercise; each set is weight × reps in `unit`.
@MainActor
private func addSession(
    _ exercise: Exercise,
    sets: [(weight: Double, reps: Int)],
    unit: WeightUnit = .kg,
    on date: Date = Date(),
    to context: ModelContext
) -> WorkoutSession {
    let session = WorkoutSession(startTime: date)
    session.endTime = date.addingTimeInterval(1800)
    session.isCompleted = true
    context.insert(session)
    let completed = CompletedExercise(order: 0)
    completed.exercise = exercise
    completed.session = session
    context.insert(completed)
    for (index, values) in sets.enumerated() {
        let set = ExerciseSet(setNumber: index + 1, weight: values.weight, reps: values.reps, isCompleted: true)
        set.weightUnit = unit.rawValue
        set.completedExercise = completed
        context.insert(set)
    }
    return session
}

private func calendar(firstWeekday: Int) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    calendar.firstWeekday = firstWeekday
    return calendar
}

private func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
    calendar(firstWeekday: 2).date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
}

// MARK: - Plate calculator

@Suite("Plate calculator")
@MainActor
struct PlateCalculatorTests {
    private func load(_ target: Double, bar: Double = 20, plates: [Double] = [25, 20, 15, 10, 5, 2.5, 1.25]) -> [Double] {
        PlateCalculatorView.platesPerSide(target: target, bar: bar, plates: plates)
            .flatMap { Array(repeating: $0.plate, count: $0.count) }
    }

    @Test("loads the heaviest plates first, per side")
    func heaviestFirst() {
        #expect(load(102.5) == [25, 15, 1.25])
        #expect(load(220) == [25, 25, 25, 25])
        #expect(load(135, bar: 45, plates: [45, 35, 25, 10, 5, 2.5, 1.25]) == [45])
    }

    @Test("only uses the plates you have")
    func missingPlates() {
        #expect(load(60, plates: [15, 5]) == [15, 5])
        #expect(load(60, plates: []).isEmpty)
    }

    @Test("stays under a target the plates can't reach")
    func unreachable() {
        #expect(load(63, plates: [20, 1.25]) == [20, 1.25])
        #expect(load(21, plates: [20, 1.25]).isEmpty)
    }

    @Test("needs no plates at or below the bar's weight")
    func barOnly() {
        #expect(load(20).isEmpty)
        #expect(load(10).isEmpty)
    }
}

// MARK: - Analytics

@Suite("Analytics")
@MainActor
struct AnalyticsTests {
    /// Thursday 17 December 2026.
    private let today = day(2026, 12, 17)

    @Test("the streak counts weeks in a row back from this week")
    func streak() {
        let weeks = calendar(firstWeekday: 2)
        func streak(_ dates: [Date]) -> Int { WorkoutProgressView.streak(workoutDates: dates, now: today, calendar: weeks) }

        #expect(streak([]) == 0)
        // Two workouts in one week count once; Sunday the 13th belongs to last week.
        #expect(streak([day(2026, 12, 15), day(2026, 12, 17), day(2026, 12, 13)]) == 2)
        // Nothing in the week of the 7th: the older weeks don't count.
        #expect(streak([day(2026, 12, 15), day(2026, 12, 3), day(2026, 11, 25)]) == 1)
    }

    @Test("the streak carries on across New Year")
    func streakOverNewYear() {
        let dates = [day(2027, 1, 6), day(2026, 12, 30), day(2026, 12, 23)]
        #expect(WorkoutProgressView.streak(workoutDates: dates, now: day(2027, 1, 7), calendar: calendar(firstWeekday: 2)) == 3)
    }

    @Test("a record is the heaviest set, more reps breaking a tie, compared across units")
    func personalRecords() throws {
        let container = try makeStore()
        let context = container.mainContext
        let bench = addExercise("Bench", to: context)
        let squat = addExercise("Squat", primary: [.quadriceps], to: context)
        let sessions = [
            addSession(bench, sets: [(100, 5), (100, 8), (90, 12)], on: day(2026, 12, 1), to: context),
            addSession(bench, sets: [(200, 5)], unit: .lbs, on: day(2026, 12, 8), to: context),   // 90.7 kg
            addSession(squat, sets: [(140, 3)], on: day(2026, 12, 8), to: context),
        ]

        let records = WorkoutProgressView.personalRecords(in: sessions, unit: .kg)
        #expect(records.map(\.exerciseName) == ["Squat", "Bench"])
        #expect(records.last?.weight == 100)
        #expect(records.last?.reps == 8)
        #expect(records.last?.date == day(2026, 12, 1))
    }

    @Test("muscle volume counts secondary muscles for half and leaves out older workouts")
    func muscleVolume() throws {
        let container = try makeStore()
        let context = container.mainContext
        let bench = addExercise("Bench", primary: [.chest], secondary: [.triceps], to: context)
        let sessions = [
            addSession(bench, sets: [(100, 10)], on: day(2026, 12, 10), to: context),
            addSession(bench, sets: [(100, 10)], on: day(2026, 10, 1), to: context),
        ]

        let recent = WorkoutProgressView.muscleVolume(in: sessions, since: day(2026, 12, 1), unit: .kg)
        #expect(recent.map(\.muscle) == [.chest, .triceps])
        #expect(recent.map(\.volume) == [1000, 500])
        #expect(WorkoutProgressView.muscleVolume(in: sessions, since: .distantPast, unit: .kg).first?.volume == 2000)
    }

    @Test("the activity grid puts each day's workouts in its week and weekday, and blanks days to come")
    func heatmap() {
        let dates = [day(2026, 12, 14), day(2026, 12, 14), day(2026, 12, 9)]
        let grid = WorkoutProgressView.heatmapGrid(workoutDates: dates, today: today, calendar: calendar(firstWeekday: 2))
        #expect(grid.count == 12)
        #expect(grid.last == [2, 0, 0, 0, -1, -1, -1])   // Monday the 14th to Sunday the 20th
        #expect(grid[10] == [0, 0, 1, 0, 0, 0, 0])       // Wednesday the 9th
    }

    @Test("the activity grid's rows match its Monday-first labels where weeks start on Sunday")
    func heatmapSundayFirst() {
        let grid = WorkoutProgressView.heatmapGrid(workoutDates: [day(2026, 12, 14)], today: today, calendar: calendar(firstWeekday: 1))
        #expect(grid.last == [1, 0, 0, 0, -1, -1, -1])
        // On a Sunday, the week is still the one that started last Monday.
        let sunday = WorkoutProgressView.heatmapGrid(workoutDates: [day(2026, 12, 14)], today: day(2026, 12, 20), calendar: calendar(firstWeekday: 1))
        #expect(sunday.last == [1, 0, 0, 0, 0, 0, 0])
    }
}

// MARK: - Template editor carry-down

@Suite("Template editor carry-down")
@MainActor
struct TemplateCarryDownTests {
    private typealias Editor = TemplateExerciseEditorView

    private func rows(_ values: [(Double, WeightUnit, Int)]) -> [Editor.SetRow] {
        values.map { Editor.SetRow(weight: $0.0, unit: $0.1, reps: $0.2) }
    }

    @Test("a weight carries down to the rows that had the same one, stopping at the first that differs")
    func weight() {
        var sets = rows([(50, .kg, 8), (40, .kg, 8), (40, .kg, 8), (60, .kg, 8), (40, .kg, 8)])
        Editor.setWeight(45, unit: .kg, at: 1, in: &sets)
        #expect(sets.map(\.weight) == [50, 45, 45, 60, 40])
    }

    @Test("typing 40 and deleting it key by key leaves every row empty")
    func typedAndDeleted() {
        var sets = rows([(0, .kg, 10), (0, .kg, 10), (0, .kg, 10)])
        for weight in [4.0, 40, 4, 0] {
            Editor.setWeight(weight, unit: .kg, at: 0, in: &sets)
            #expect(sets.map(\.weight) == [weight, weight, weight])
        }
    }

    @Test("the same weight in another unit counts as equal, and takes the new unit")
    func units() {
        var sets = rows([(40, .kg, 8), (WeightUnit.kg.convert(40, to: .lbs), .lbs, 8)])
        Editor.setWeight(100, unit: .lbs, at: 0, in: &sets)
        #expect(sets.map(\.weight) == [100, 100])
        #expect(sets.map(\.unit) == [.lbs, .lbs])
    }

    @Test("reps carry down the same way and leave the weights alone")
    func reps() {
        var sets = rows([(40, .kg, 8), (50, .kg, 8), (60, .kg, 6)])
        Editor.setReps(10, at: 0, in: &sets)
        #expect(sets.map(\.reps) == [10, 10, 6])
        #expect(sets.map(\.weight) == [40, 50, 60])
    }
}

// MARK: - Exercise filters

@Suite("Exercise filters")
@MainActor
struct ExerciseFilterTests {
    @Test("search matches name, primary muscle and equipment; filters combine with it")
    func filters() throws {
        let container = try makeStore()
        let context = container.mainContext
        let all = [
            addExercise("Bench Press", primary: [.chest], secondary: [.triceps], difficulty: .intermediate, to: context),
            addExercise("Cable Fly", primary: [.chest], equipment: ["Cable Machine"], to: context),
            addExercise("Pushdown", primary: [.triceps], equipment: ["Cable Machine"], to: context),
        ]
        func names(_ search: String = "", _ muscle: MuscleGroup? = nil, _ difficulty: DifficultyLevel? = nil) -> [String] {
            ExerciseLibraryView.filter(all, search: search, muscle: muscle, difficulty: difficulty).map(\.name)
        }

        #expect(names() == ["Bench Press", "Cable Fly", "Pushdown"])
        #expect(names("BENCH") == ["Bench Press"])
        #expect(names("chest") == ["Bench Press", "Cable Fly"])
        #expect(names("cable") == ["Cable Fly", "Pushdown"])
        #expect(names("", .triceps) == ["Bench Press", "Pushdown"])
        #expect(names("", .chest, .beginner) == ["Cable Fly"])
        #expect(names("cable", .triceps) == ["Pushdown"])
        #expect(names("zzz").isEmpty)
    }
}

// MARK: - Workout in progress

@Suite("Workout in progress")
@MainActor
struct WorkoutInProgressTests {
    /// A started workout with three planned exercises, "A", "B" and "C", of one set each.
    private func start(in context: ModelContext) -> (viewModel: ActiveWorkoutViewModel, template: WorkoutTemplate) {
        let template = WorkoutTemplate(name: "Day")
        context.insert(template)
        for (index, name) in ["A", "B", "C"].enumerated() {
            let planned = TemplateExercise(order: index, targetSets: 1, targetReps: 10)
            planned.exercise = addExercise(name, to: context)
            planned.template = template
            context.insert(planned)
        }
        let viewModel = ActiveWorkoutViewModel(template: template, modelContext: context)
        viewModel.startWorkout()
        return (viewModel, template)
    }

    private func names(_ viewModel: ActiveWorkoutViewModel) -> [String?] {
        viewModel.sortedCompletedExercises.map { $0.exercise?.name }
    }

    private func logSet(_ viewModel: ActiveWorkoutViewModel, exercise index: Int, weight: Double, reps: Int, in context: ModelContext) {
        let set = ExerciseSet(setNumber: 1, weight: weight, reps: reps, isCompleted: true)
        set.completedExercise = viewModel.sortedCompletedExercises[index]
        context.insert(set)
    }

    @Test("exercises added and removed mid-workout keep the list in step and leave the template alone")
    func addAndRemove() throws {
        let container = try makeStore()
        let context = container.mainContext
        let (viewModel, template) = start(in: context)

        viewModel.removeExercise(at: 1)
        viewModel.addExercise(addExercise("D", to: context))
        #expect(names(viewModel) == ["A", "C", "D"])
        #expect(viewModel.allTemplateExercises.map { $0.exercise?.name } == ["A", "C", "D"])

        viewModel.removeExercise(at: 2)
        viewModel.removeExercise(at: 9)
        #expect(names(viewModel) == ["A", "C"])
        #expect(template.exercises.count == 3)
    }

    @Test("finishing an exercise moves on to the next one with sets left")
    func movesOn() throws {
        let container = try makeStore()
        let context = container.mainContext
        let (viewModel, _) = start(in: context)

        logSet(viewModel, exercise: 1, weight: 50, reps: 10, in: context)
        viewModel.markExerciseComplete(at: 0)
        #expect(viewModel.currentExerciseIndex == 2)

        viewModel.removeExercise(at: 2)
        #expect(viewModel.currentExerciseIndex == 1)
    }

    @Test("the summary counts only what was logged")
    func summary() throws {
        let container = try makeStore()
        let context = container.mainContext
        let (viewModel, _) = start(in: context)
        #expect(viewModel.summary == nil)

        logSet(viewModel, exercise: 0, weight: 50, reps: 10, in: context)
        viewModel.finishWorkout()
        let summary = try #require(viewModel.summary)
        #expect(summary.exercisesCompleted == 1)
        #expect(summary.totalExercises == 3)
        #expect(summary.totalSets == 1)
        #expect(summary.totalVolume == 500)
        #expect(summary.exerciseBreakdowns.map(\.name) == ["A"])
        #expect(Array(summary.musclesWorked.keys) == [.chest])
    }

    @Test("a note is saved with the workout, and an empty one isn't")
    func notes() throws {
        let container = try makeStore()
        let (viewModel, _) = start(in: container.mainContext)
        viewModel.updateNotes("Felt strong")
        #expect(viewModel.session?.notes == "Felt strong")
        viewModel.updateNotes("")
        #expect(viewModel.session?.notes == nil)
    }

    @Test("durations read M:SS, and H:MM:SS from an hour")
    func durations() {
        #expect(ActiveWorkoutViewModel.formatDuration(65) == "1:05")
        #expect(ActiveWorkoutViewModel.formatDuration(3725) == "1:02:05")
    }

    @Test("a workout can be minimised, reopened and cleared")
    func coordinator() throws {
        let container = try makeStore()
        let context = container.mainContext
        let coordinator = ActiveWorkoutCoordinator()
        coordinator.expand()
        #expect(!coordinator.isPresented)

        let template = WorkoutTemplate(name: "Day")
        context.insert(template)
        coordinator.start(template: template, modelContext: context)
        #expect(coordinator.isActive && coordinator.isPresented)
        coordinator.minimize()
        #expect(coordinator.isActive && !coordinator.isPresented)
        coordinator.expand()
        #expect(coordinator.isPresented)
        coordinator.clear()
        #expect(!coordinator.isActive && !coordinator.isPresented)
    }
}

// MARK: - Unfinished workout

@Suite("Workout the app was closed in the middle of")
@MainActor
struct UnfinishedWorkoutTests {
    /// Starts "Pull Day" from the staged plan (A: 2 sets, B: 3, C: 1), adds D, removes B, and
    /// logs one set of A at `loggedAt`. Then forgets the coordinator, as closing the app does.
    private func leaveUnfinished(in context: ModelContext, loggedAt: Date?) throws -> WorkoutTemplate {
        let template = WorkoutTemplate(name: "Pull Day")
        context.insert(template)
        for (index, plan) in [("A", 2), ("B", 3), ("C", 1)].enumerated() {
            let planned = TemplateExercise(order: index, targetSets: plan.1, targetReps: 10)
            planned.exercise = addExercise(plan.0, to: context)
            planned.template = template
            context.insert(planned)
        }
        let draft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)
        draft.loadExercises(from: template, context: context)

        let coordinator = ActiveWorkoutCoordinator()
        coordinator.start(template: draft, modelContext: context)
        let workout = try #require(coordinator.viewModel)
        workout.addExercise(addExercise("D", to: context))
        workout.removeExercise(at: 1)
        if let loggedAt {
            workout.session?.startTime = loggedAt.addingTimeInterval(-600)
            let set = ExerciseSet(setNumber: 1, weight: 50, reps: 10, isCompleted: true)
            set.completedAt = loggedAt
            set.completedExercise = workout.sortedCompletedExercises[0]
            context.insert(set)
        }
        try context.save()
        return draft
    }

    private func hoursAgo(_ hours: Double) -> Date { Date(timeIntervalSinceNow: -hours * 3600) }

    @Test("closed a few hours ago: goes straight back in, with the same exercises, plan and sets")
    func reopens() throws {
        let container = try makeStore()
        let context = container.mainContext
        _ = try leaveUnfinished(in: context, loggedAt: hoursAgo(3))

        let coordinator = ActiveWorkoutCoordinator()
        coordinator.restoreUnfinishedWorkout(modelContext: context)
        #expect(coordinator.isPresented && coordinator.unfinishedWorkout == nil)
        let workout = try #require(coordinator.viewModel)
        #expect(workout.sessionName == "Pull Day" && workout.state == .inProgress)
        #expect(workout.allTemplateExercises.map { $0.exercise?.name } == ["A", "C", "D"])
        #expect(workout.sortedCompletedExercises.map { $0.exercise?.name } == ["A", "C", "D"])
        #expect(workout.allTemplateExercises.map(\.targetSets) == [2, 1, 3])
        #expect(workout.currentExerciseIndex == 0)
        #expect(workout.session?.loggedSets.count == 1)
    }

    @Test("closed longer ago: asks first, and resuming opens it")
    func asks() throws {
        let container = try makeStore()
        let context = container.mainContext
        _ = try leaveUnfinished(in: context, loggedAt: hoursAgo(5))

        let coordinator = ActiveWorkoutCoordinator()
        coordinator.restoreUnfinishedWorkout(modelContext: context)
        #expect(!coordinator.isActive)
        #expect(coordinator.unfinishedWorkout?.unfinishedDescription == "Pull Day: 1 set logged, last one 5 hours ago.")
        coordinator.resumeUnfinishedWorkout()
        #expect(coordinator.isActive && coordinator.isPresented && coordinator.unfinishedWorkout == nil)
    }

    @Test("saving what was logged ends the workout, and its recovery, at the last set")
    func saves() throws {
        let container = try makeStore()
        let context = container.mainContext
        let lastSet = hoursAgo(30)
        let draft = try leaveUnfinished(in: context, loggedAt: lastSet)
        let chest = MuscleRecoveryState(muscleGroup: .chest)
        chest.lastUpdated = hoursAgo(100)
        context.insert(chest)

        let coordinator = ActiveWorkoutCoordinator()
        coordinator.restoreUnfinishedWorkout(modelContext: context)
        coordinator.saveUnfinishedWorkout()
        let session = try #require(try context.fetch(FetchDescriptor<WorkoutSession>()).first)
        #expect(session.isCompleted && session.endTime == lastSet && session.duration == 600)
        #expect(chest.lastWorkedDate == lastSet && chest.fatigueLevel > 0)
        #expect(draft.exercises.isEmpty, "The staged plan is used up, like after any workout")
        #expect(!coordinator.isActive && coordinator.unfinishedWorkout == nil)

        let next = ActiveWorkoutCoordinator()
        next.restoreUnfinishedWorkout(modelContext: context)
        #expect(!next.isActive && next.unfinishedWorkout == nil)
    }

    @Test("discarding deletes the workout and keeps the plan")
    func discards() throws {
        let container = try makeStore()
        let context = container.mainContext
        let draft = try leaveUnfinished(in: context, loggedAt: hoursAgo(5))

        let coordinator = ActiveWorkoutCoordinator()
        coordinator.restoreUnfinishedWorkout(modelContext: context)
        coordinator.discardUnfinishedWorkout()
        try context.save()
        #expect(try context.fetchCount(FetchDescriptor<WorkoutSession>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<TemplateExercise>(predicate: #Predicate { $0.template == nil })) == 0)
        #expect(draft.exercises.count == 3)
    }

    @Test("with no sets logged, it counts from the start and has nothing to save")
    func nothingLogged() throws {
        let container = try makeStore()
        let context = container.mainContext
        _ = try leaveUnfinished(in: context, loggedAt: nil)

        let coordinator = ActiveWorkoutCoordinator()
        coordinator.restoreUnfinishedWorkout(modelContext: context, now: Date(timeIntervalSinceNow: 5 * 3600))
        #expect(coordinator.unfinishedWorkout?.hasLoggedSets == false)
    }
}

// MARK: - Saved fatigue

@Suite("Saved fatigue")
@MainActor
struct SavedFatigueTests {
    @Test("a workout adds to the fatigue left from the last one, up to 100%, and only for its muscles")
    func addsUp() throws {
        let container = try makeStore()
        let context = container.mainContext
        let bench = addExercise("Bench", primary: [.chest], to: context)
        let chest = MuscleRecoveryState(muscleGroup: .chest, fatigueLevel: 0.8)
        chest.lastUpdated = Date().addingTimeInterval(-28.8 * 3600)   // one half-life: 0.4 left
        let calves = MuscleRecoveryState(muscleGroup: .calves, fatigueLevel: 0.3)
        context.insert(chest)
        context.insert(calves)

        let workout = addSession(bench, sets: [(100, 10)], to: context)
        RecoveryEngine.updateRecoveryStates(for: workout, modelContext: context)
        let added = RecoveryEngine.normalizeFatigue(volume: 1000)
        #expect(abs(chest.fatigueLevel - (0.4 + added)) < 0.001)
        #expect(chest.estimatedFullRecoveryDate > Date())
        #expect(calves.fatigueLevel == 0.3)

        for _ in 0..<2 {
            RecoveryEngine.updateRecoveryStates(for: addSession(bench, sets: [(500, 50)], to: context), modelContext: context)
        }
        #expect(chest.fatigueLevel == 1)
    }

    @Test("a muscle with no saved state gets one; a workout with nothing logged changes nothing")
    func createsState() throws {
        let container = try makeStore()
        let context = container.mainContext
        let bench = addExercise("Bench", primary: [.chest], to: context)

        RecoveryEngine.updateRecoveryStates(for: addSession(bench, sets: [], to: context), modelContext: context)
        #expect(try context.fetchCount(FetchDescriptor<MuscleRecoveryState>()) == 0)

        RecoveryEngine.updateRecoveryStates(for: addSession(bench, sets: [(100, 10)], to: context), modelContext: context)
        let states = try context.fetch(FetchDescriptor<MuscleRecoveryState>())
        #expect(states.map(\.muscle) == [.chest])
    }
}

// MARK: - Backup import

@Suite("Backup import into another store")
@MainActor
struct BackupImportTests {
    @Test("a backup restores notes, links exercises by name, and keeps sets of exercises it can't find")
    func restore() throws {
        let source = try makeStore()
        let bench = addExercise("Bench", to: source.mainContext)
        let custom = addExercise("Not in the library", to: source.mainContext)
        addSession(bench, sets: [(135, 8)], unit: .lbs, to: source.mainContext).notes = "Felt strong"
        _ = addSession(custom, sets: [(20, 5), (20, 5)], on: Date().addingTimeInterval(-86_400), to: source.mainContext)
        let backup = try ExportService.exportAll(modelContext: source.mainContext)

        let target = try makeStore()
        let context = target.mainContext
        let retired = addExercise("Bench", to: context)
        retired.isRetired = true
        #expect(try ImportService.importData(from: backup, modelContext: context).sessionsImported == 2)

        let sessions = try context.fetch(FetchDescriptor<WorkoutSession>(sortBy: [SortDescriptor(\.startTime, order: .reverse)]))
        #expect(sessions[0].notes == "Felt strong")
        #expect(sessions[0].loggedExercises.first?.exercise === retired)
        #expect(sessions[0].loggedSets.first?.storedWeightUnit == .lbs)
        #expect(sessions[1].loggedSets.count == 2)
        #expect(sessions[1].loggedExercises.first?.exercise == nil)

        #expect(try ImportService.importData(from: backup, modelContext: context).sessionsImported == 0)
    }
}
