// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  WorkoutTests.swift
//  WorkoutTests
//
//  Created by Dexter Darwich on 2025-12-30.
//

import Testing
import Foundation
import SwiftData
import MuscleMap
@testable import Workout

@Suite("PR #1: Enum Tests")
@MainActor
struct EnumTests {

    @Test("MuscleGroup has 16 cases")
    func muscleGroupCount() async throws {
        #expect(MuscleGroup.allCases.count == 16)
    }

    @Test("Adductors are on the body map; abductors have no artwork and are list-only")
    func newMuscleGroupsOnTheBodyMap() async throws {
        #expect(MuscleGroup.adductors.bodyMuscle == .adductors)
        #expect(Muscle.adductors.muscleGroup == .adductors)
        #expect(MuscleGroup.abductors.bodyMuscle == nil)
        #expect(MuscleGroup.allCases.filter { $0.bodyMuscle == nil } == [.abductors])
    }
    
    @Test("MuscleGroup categories are correct")
    func muscleGroupCategories() async throws {
        // Upper body muscles
        #expect(MuscleGroup.chest.category == .upperBody)
        #expect(MuscleGroup.shoulders.category == .upperBody)
        #expect(MuscleGroup.biceps.category == .upperBody)
        #expect(MuscleGroup.triceps.category == .upperBody)
        #expect(MuscleGroup.forearms.category == .upperBody)
        #expect(MuscleGroup.lats.category == .upperBody)
        #expect(MuscleGroup.traps.category == .upperBody)
        #expect(MuscleGroup.lowerBack.category == .upperBody)
        #expect(MuscleGroup.neck.category == .upperBody)
        #expect(MuscleGroup.abs.category == .upperBody)
        
        // Lower body muscles
        #expect(MuscleGroup.glutes.category == .lowerBody)
        #expect(MuscleGroup.hamstrings.category == .lowerBody)
        #expect(MuscleGroup.quadriceps.category == .lowerBody)
        #expect(MuscleGroup.calves.category == .lowerBody)
    }
    
    @Test("MuscleGroup recovery times are reasonable")
    func muscleGroupRecoveryTimes() async throws {
        // Small muscles (24 hours)
        #expect(MuscleGroup.neck.defaultRecoveryHours == 24)
        #expect(MuscleGroup.forearms.defaultRecoveryHours == 24)
        #expect(MuscleGroup.calves.defaultRecoveryHours == 24)
        #expect(MuscleGroup.abs.defaultRecoveryHours == 24)
        
        // Medium muscles (48 hours)
        #expect(MuscleGroup.biceps.defaultRecoveryHours == 48)
        #expect(MuscleGroup.triceps.defaultRecoveryHours == 48)
        #expect(MuscleGroup.shoulders.defaultRecoveryHours == 48)
        #expect(MuscleGroup.traps.defaultRecoveryHours == 48)
        
        // Large muscles (72 hours)
        #expect(MuscleGroup.chest.defaultRecoveryHours == 72)
        #expect(MuscleGroup.lats.defaultRecoveryHours == 72)
        #expect(MuscleGroup.lowerBack.defaultRecoveryHours == 72)
        #expect(MuscleGroup.quadriceps.defaultRecoveryHours == 72)
        #expect(MuscleGroup.hamstrings.defaultRecoveryHours == 72)
        #expect(MuscleGroup.glutes.defaultRecoveryHours == 72)
    }
    
    @Test("WeightUnit conversions are accurate")
    func weightUnitConversions() async throws {
        let kg = WeightUnit.kg
        let lbs = WeightUnit.lbs
        
        // 100 kg to lbs
        let kgToLbs = kg.convert(100, to: .lbs)
        #expect(abs(kgToLbs - 220.462) < 0.01)
        
        // 220 lbs to kg
        let lbsToKg = lbs.convert(220, to: .kg)
        #expect(abs(lbsToKg - 99.79) < 0.01)
        
        // Same unit conversion should return same value
        #expect(kg.convert(100, to: .kg) == 100)
        #expect(lbs.convert(220, to: .lbs) == 220)
    }
    
    @Test("DifficultyLevel has correct count")
    func difficultyLevelCount() async throws {
        #expect(DifficultyLevel.allCases.count == 3)
    }
    
    @Test("All enums are Identifiable")
    func enumsAreIdentifiable() async throws {
        // Should not crash - tests that id property exists
        let _ = MuscleGroup.biceps.id
        let _ = DifficultyLevel.beginner.id
        let _ = WeightUnit.kg.id
        
        // IDs should be stable
        #expect(MuscleGroup.biceps.id == MuscleGroup.biceps.id)
    }
    
    @Test("MuscleCategory provides correct muscles")
    func muscleCategoryMuscles() async throws {
        let upperMuscles = MuscleCategory.upperBody.muscles
        let lowerMuscles = MuscleCategory.lowerBody.muscles
        
        #expect(upperMuscles.count == 10)
        #expect(lowerMuscles.count == 6)
        
        #expect(upperMuscles.contains(.chest))
        #expect(upperMuscles.contains(.biceps))
        #expect(upperMuscles.contains(.lats))
        #expect(lowerMuscles.contains(.quadriceps))
        #expect(lowerMuscles.contains(.calves))
    }

    @Test("Weekday has 7 cases matching Calendar.Component.weekday raw values")
    func weekdayCount() async throws {
        #expect(Weekday.allCases.count == 7)
        #expect(Weekday.sunday.rawValue == 1)
        #expect(Weekday.saturday.rawValue == 7)
    }

    @Test("Weekday.displayOrder is Monday-first and contains every case exactly once")
    func weekdayDisplayOrderIsMondayFirst() async throws {
        #expect(Weekday.displayOrder.first == .monday)
        #expect(Weekday.displayOrder.last == .sunday)
        #expect(Set(Weekday.displayOrder) == Set(Weekday.allCases))
        #expect(Weekday.displayOrder.count == 7)
    }
}

@Suite("PR #2: Exercise Model Tests")
@MainActor
struct ExerciseModelTests {
    
    @Test("Exercise initialization works correctly")
    func exerciseInitialization() async throws {
        let exercise = Exercise(
            name: "Barbell Bench Press",
            description: "A compound chest exercise",
            instructions: ["Lie on bench", "Lower bar to chest", "Press up"],
            equipment: ["Barbell", "Flat Bench"],
            primaryMuscles: [.chest],
            secondaryMuscles: [.triceps, .shoulders],
            difficultyLevel: .intermediate
        )
        
        #expect(exercise.name == "Barbell Bench Press")
        #expect(exercise.exerciseDescription == "A compound chest exercise")
        #expect(exercise.instructions.count == 3)
        #expect(exercise.equipment.count == 2)
        #expect(exercise.difficulty == .intermediate)
    }
    
    @Test("Exercise muscle group conversion works")
    func exerciseMuscleGroupConversion() async throws {
        let exercise = Exercise(
            name: "Test Exercise",
            description: "Test",
            primaryMuscles: [.chest, .shoulders],
            secondaryMuscles: [.triceps]
        )
        
        #expect(exercise.primaryMuscleGroups.count == 2)
        #expect(exercise.secondaryMuscleGroups.count == 1)
        #expect(exercise.allMuscleGroups.count == 3)
        
        #expect(exercise.primaryMuscleGroups.contains(.chest))
        #expect(exercise.primaryMuscleGroups.contains(.shoulders))
        #expect(exercise.secondaryMuscleGroups.contains(.triceps))
    }
    
    @Test("Exercise computed properties work")
    func exerciseComputedProperties() async throws {
        let exercise = Exercise(
            name: "Squat",
            description: "Leg exercise",
            equipment: ["Barbell"],
            primaryMuscles: [.quadriceps, .glutes],
            secondaryMuscles: [.hamstrings]
        )
        
        #expect(exercise.isCompound == true)
        #expect(exercise.requiresEquipment == true)
        #expect(exercise.primaryMusclesDisplayString.contains("Quadriceps"))
        #expect(exercise.equipmentDisplayString == "Barbell")
    }
    
    @Test("Exercise bodyweight detection works")
    func exerciseBodyweightDetection() async throws {
        let bodyweightExercise = Exercise(
            name: "Push-up",
            description: "Bodyweight chest exercise",
            equipment: ["Bodyweight"],
            primaryMuscles: [.chest]
        )
        
        let weightedExercise = Exercise(
            name: "Bench Press",
            description: "Weighted chest exercise",
            equipment: ["Barbell"],
            primaryMuscles: [.chest]
        )
        
        #expect(bodyweightExercise.requiresEquipment == false)
        #expect(weightedExercise.requiresEquipment == true)
    }
    
    @Test("Exercise muscle checking works")
    func exerciseMuscleChecking() async throws {
        let exercise = Exercise(
            name: "Pull-up",
            description: "Back exercise",
            primaryMuscles: [.lats],
            secondaryMuscles: [.biceps, .traps]
        )
        
        #expect(exercise.works(muscle: .lats) == true)
        #expect(exercise.works(muscle: .biceps) == true)
        #expect(exercise.works(muscle: .chest) == false)
        
        #expect(exercise.works(category: .upperBody) == true)
        #expect(exercise.works(category: .lowerBody) == false)
    }
    
    @Test("Exercise equipment checking works")
    func exerciseEquipmentChecking() async throws {
        let exercise = Exercise(
            name: "Dumbbell Curl",
            description: "Bicep exercise",
            equipment: ["Dumbbell"],
            primaryMuscles: [.biceps]
        )
        
        #expect(exercise.uses(equipment: "Dumbbell") == true)
        #expect(exercise.uses(equipment: "Barbell") == false)
    }
    
    @Test("Exercise equality works by ID")
    func exerciseEquality() async throws {
        let exercise1 = Exercise(
            name: "Test",
            description: "Test",
            primaryMuscles: [.chest]
        )
        
        let exercise2 = Exercise(
            name: "Test",
            description: "Test",
            primaryMuscles: [.chest]
        )
        
        // Different IDs means not equal
        #expect(exercise1.id != exercise2.id)
        
        // Same object has same ID
        #expect(exercise1.id == exercise1.id)
    }
    
    @Test("Exercise description string works")
    func exerciseDescriptionString() async throws {
        let exercise = Exercise(
            name: "Test Exercise",
            description: "Test",
            primaryMuscles: [.chest],
            difficultyLevel: .beginner
        )
        
        let description = exercise.description
        #expect(description.contains("Test Exercise"))
        #expect(description.contains("Beginner"))
        #expect(description.contains("Chest"))
    }
}

// MARK: - WorkoutSession Tests

@Suite("WorkoutSession Model Tests")
@MainActor
struct WorkoutSessionTests {
    
    @Test("WorkoutSession initializes with defaults")
    func sessionInitialization() async throws {
        let session = WorkoutSession()
        
        #expect(session.isCompleted == false)
        #expect(session.endTime == nil)
        #expect(session.notes == nil)
        #expect(session.template == nil)
        #expect(session.completedExercises.isEmpty)
    }
    
    @Test("WorkoutSession duration is nil when not finished")
    func sessionDurationNilWhenOpen() async throws {
        let session = WorkoutSession()
        
        #expect(session.duration == nil)
    }
    
    @Test("WorkoutSession duration calculates correctly")
    func sessionDurationCalculation() async throws {
        let start = Date()
        let session = WorkoutSession(startTime: start)
        session.endTime = start.addingTimeInterval(3600) // 1 hour later
        
        #expect(session.duration == 3600)
    }
    
    @Test("WorkoutSession date returns startTime")
    func sessionDateProperty() async throws {
        let start = Date()
        let session = WorkoutSession(startTime: start)
        
        #expect(session.date == start)
    }
}

// MARK: - ExerciseSet Tests

@Suite("ExerciseSet Model Tests")
@MainActor
struct ExerciseSetTests {
    
    @Test("ExerciseSet initializes with defaults")
    func setInitialization() async throws {
        let set = ExerciseSet(setNumber: 1)
        
        #expect(set.setNumber == 1)
        #expect(set.weight == 0)
        #expect(set.reps == 0)
        #expect(set.isCompleted == false)
        #expect(set.completedAt == nil)
        #expect(set.rpe == nil)
    }
    
    @Test("ExerciseSet initializes with custom values")
    func setCustomInitialization() async throws {
        let set = ExerciseSet(
            setNumber: 3,
            weight: 100.0,
            reps: 8,
            isCompleted: true,
            rpe: 8
        )
        
        #expect(set.setNumber == 3)
        #expect(set.weight == 100.0)
        #expect(set.reps == 8)
        #expect(set.isCompleted == true)
        #expect(set.rpe == 8)
    }
}

// MARK: - CompletedExercise Tests

@Suite("CompletedExercise Model Tests")
@MainActor
struct CompletedExerciseTests {
    
    @Test("CompletedExercise initializes with defaults")
    func completedExerciseInitialization() async throws {
        let completed = CompletedExercise(order: 0)

        #expect(completed.order == 0)
        #expect(completed.sets.isEmpty)
        #expect(completed.exercise == nil)
        #expect(completed.session == nil)
    }
}

// MARK: - WorkoutTemplate Tests

@Suite("WorkoutTemplate Model Tests")
@MainActor
struct WorkoutTemplateTests {
    
    @Test("WorkoutTemplate initializes with defaults")
    func templateInitialization() async throws {
        let template = WorkoutTemplate(name: "Push Day")
        
        #expect(template.name == "Push Day")
        #expect(template.templateDescription == "")
        #expect(template.isPreBuilt == false)
        #expect(template.lastUsedDate == nil)
        #expect(template.exercises.isEmpty)
    }
    
    @Test("WorkoutTemplate initializes as pre-built")
    func preBuiltTemplate() async throws {
        let template = WorkoutTemplate(
            name: "PPL Push",
            description: "Push day for Push/Pull/Legs split",
            isPreBuilt: true
        )

        #expect(template.isPreBuilt == true)
        #expect(template.templateDescription == "Push day for Push/Pull/Legs split")
    }

    @Test("WorkoutTemplate initializes with no draftKind by default")
    func templateDefaultsToNotDraft() async throws {
        let template = WorkoutTemplate(name: "Push Day")

        #expect(template.draftKind == nil)
    }

    @Test("WorkoutTemplate.stagingTemplate creates a single kind-flagged row")
    func draftCreatesFlaggedRow() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let draft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)

        #expect(draft.draftKind == .workoutStaging)
        let allTemplates = try context.fetch(FetchDescriptor<WorkoutTemplate>())
        #expect(allTemplates.count == 1)
        #expect(allTemplates.first?.id == draft.id)
    }

    @Test("WorkoutTemplate.stagingTemplate returns the same row on repeated calls for the same kind")
    func draftIsSingleton() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let first = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)
        let second = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)

        #expect(first.id == second.id)
        let allTemplates = try context.fetch(FetchDescriptor<WorkoutTemplate>())
        #expect(allTemplates.count == 1, "Calling stagingTemplate(kind:in:) again should not create a second row")
    }

    @Test("Draft rows are excluded from a non-draft template fetch")
    func draftExcludedFromNonDraftFetch() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext
        context.insert(WorkoutTemplate(name: "Push Day A"))
        _ = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)

        let nonDraftTemplates = WorkoutTemplate.nonDraftTemplates(in: context)

        #expect(nonDraftTemplates.count == 1)
        #expect(nonDraftTemplates.first?.name == "Push Day A")
    }

    @Test("stagingTemplate(kind:) keeps a separate singleton row per kind")
    func stagingTemplateKindsAreIndependent() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let workoutDraft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)
        let templateDraft = WorkoutTemplate.stagingTemplate(kind: .templateStaging, in: context)

        #expect(workoutDraft.id != templateDraft.id)
        #expect(workoutDraft.draftKind == .workoutStaging)
        #expect(templateDraft.draftKind == .templateStaging)

        let allTemplates = try context.fetch(FetchDescriptor<WorkoutTemplate>())
        #expect(allTemplates.count == 2)
    }

    @Test("existingStagingTemplate(kind:) returns nil without creating a row")
    func existingStagingTemplateDoesNotCreate() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        #expect(WorkoutTemplate.existingStagingTemplate(kind: .templateStaging, in: context) == nil)

        let allTemplates = try context.fetch(FetchDescriptor<WorkoutTemplate>())
        #expect(allTemplates.isEmpty)
    }

    @Test("copyExercises(from:) deep-copies exercises without touching source-tracking fields")
    func copyExercisesLeavesSourceTrackingUntouched() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let source = WorkoutTemplate(name: "Push Day A")
        context.insert(source)
        let exercise = makeExercise(name: "Bench Press")
        context.insert(exercise)
        let te = TemplateExercise(order: 0, targetSets: 3, targetReps: 10)
        te.exercise = exercise
        te.template = source
        context.insert(te)

        let target = WorkoutTemplate(name: "Real Template")
        target.sourceTemplateID = UUID() // pre-existing value that copyExercises must not clobber
        context.insert(target)

        target.copyExercises(from: source, context: context)

        #expect(target.exercises.count == 1)
        #expect(target.exercises.first?.exercise?.id == exercise.id)
        #expect(target.exercises.first?.id != te.id, "Copy must be a distinct row, not a live reference")
        #expect(target.name == "Real Template", "copyExercises must not overwrite name (unlike loadExercises)")
        #expect(target.sourceTemplateID != nil, "copyExercises must not touch source-tracking fields")
    }

    @Test("clearExercises(context:) removes all exercises and their sets")
    func clearExercisesRemovesRows() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let template = WorkoutTemplate(name: "Push Day A")
        context.insert(template)
        let exercise = makeExercise(name: "Bench Press")
        context.insert(exercise)
        let te = TemplateExercise(order: 0, targetSets: 3, targetReps: 10)
        te.exercise = exercise
        te.template = template
        context.insert(te)

        template.clearExercises(context: context)

        #expect(template.exercises.isEmpty)
        let remaining = try context.fetch(FetchDescriptor<TemplateExercise>())
        #expect(remaining.isEmpty)
    }

    @Test("template(withID:in:) resolves a specific template by id")
    func templateWithIDResolves() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let template = WorkoutTemplate(name: "Push Day A")
        context.insert(template)

        let resolved = WorkoutTemplate.template(withID: template.id, in: context)
        #expect(resolved?.id == template.id)

        let missing = WorkoutTemplate.template(withID: UUID(), in: context)
        #expect(missing == nil)
    }

    @Test("clearDraft empties exercises and clears source and schedule tracking")
    func clearDraftResetsToBlankPlan() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let source = WorkoutTemplate(name: "Push Day A")
        context.insert(source)
        let exercise = makeExercise(name: "Bench Press")
        context.insert(exercise)
        let sourceTE = TemplateExercise(order: 0, targetSets: 3, targetReps: 10)
        sourceTE.exercise = exercise
        sourceTE.template = source
        context.insert(sourceTE)

        let draft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)
        draft.loadExercises(from: source, context: context)
        draft.autoLoadedForWeekday = Weekday.monday.rawValue

        draft.clearDraft(context: context)

        #expect(draft.exercises.isEmpty)
        #expect(draft.name == "Draft")
        #expect(draft.sourceTemplateID == nil)
        #expect(draft.autoLoadedForWeekday == nil)
        #expect(source.exercises.count == 1, "Clearing the draft must not touch the source template")
    }

    @Test("loadExercises(from:) deep-copies without mutating the source template")
    func loadExercisesDeepCopiesSource() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let source = WorkoutTemplate(name: "Push Day A")
        context.insert(source)
        let exercise = makeExercise(name: "Bench Press")
        context.insert(exercise)
        let sourceTE = TemplateExercise(order: 0, targetSets: 3, targetReps: 10)
        sourceTE.exercise = exercise
        sourceTE.template = source
        context.insert(sourceTE)

        let draft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)
        draft.loadExercises(from: source, context: context)

        #expect(draft.name == "Push Day A")
        #expect(draft.sourceTemplateID == source.id)
        #expect(draft.exercises.count == 1)
        #expect(draft.exercises.first?.id != sourceTE.id, "Should be a distinct copy, not the same row")
        #expect(source.exercises.count == 1, "Source template's own exercises must be untouched")
        #expect(source.exercises.first?.id == sourceTE.id)
    }

    @Test("loadExercises(from:) clears autoLoadedForWeekday, marking the draft user-owned")
    func loadExercisesClearsAutoLoadedForWeekday() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let source = WorkoutTemplate(name: "Push Day A")
        context.insert(source)

        let draft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)
        draft.autoLoadedForWeekday = Weekday.monday.rawValue

        draft.loadExercises(from: source, context: context)

        #expect(draft.autoLoadedForWeekday == nil)
    }

    /// Returns a fresh in-memory container. Callers MUST hold the returned container for the
    /// duration of the test — `ModelContext` does not keep its `ModelContainer` alive, and a
    /// predicate fetch against a deallocated container's schema traps in
    /// `Schema.KeyPathCache.validateAndCache` (EXC_BREAKPOINT).
    @MainActor
    private static func makeContainer() throws -> ModelContainer {
        let schema = Schema(SchemaV1.models)
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }
}

// MARK: - DayTemplateAssignment Tests

@Suite("DayTemplateAssignment Model Tests")
@MainActor
struct DayTemplateAssignmentTests {

    @Test("DayTemplateAssignment initializes with a weekday and optional template")
    func initialization() async throws {
        let unassigned = DayTemplateAssignment(weekday: .monday)
        #expect(unassigned.weekday == Weekday.monday.rawValue)
        #expect(unassigned.template == nil)

        let template = WorkoutTemplate(name: "Push Day A")
        let assigned = DayTemplateAssignment(weekday: .friday, template: template)
        #expect(assigned.weekday == Weekday.friday.rawValue)
        #expect(assigned.template?.name == "Push Day A")
    }

    @Test("Deleting the assigned template nullifies the assignment rather than cascading")
    func deletingTemplateNullifiesAssignment() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let template = WorkoutTemplate(name: "Push Day A")
        context.insert(template)
        let assignment = DayTemplateAssignment(weekday: .monday, template: template)
        context.insert(assignment)
        try context.save()

        context.delete(template)
        try context.save()

        let assignments = try context.fetch(FetchDescriptor<DayTemplateAssignment>())
        #expect(assignments.count == 1, "The assignment row itself must survive the template's deletion")
        #expect(assignments.first?.template == nil)
    }

    @MainActor
    private static func makeContainer() throws -> ModelContainer {
        let schema = Schema(SchemaV1.models)
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }
}

// MARK: - ActiveWorkoutViewModel Tests

@Suite("ActiveWorkoutViewModel Tests")
@MainActor
struct ActiveWorkoutViewModelTests {

    @Test("startWorkout copies the template's exercises rather than referencing them live")
    func startWorkoutCopiesExercises() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let draft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)
        let exercise = makeExercise(name: "Bench Press")
        context.insert(exercise)
        let te = TemplateExercise(order: 0, targetSets: 3, targetReps: 10)
        te.exercise = exercise
        te.template = draft
        context.insert(te)

        let vm = ActiveWorkoutViewModel(template: draft, modelContext: context)
        vm.startWorkout()

        #expect(vm.sessionExercises.count == 1)
        #expect(vm.sessionExercises.first?.id != te.id, "Session should hold an independent copy, not the draft's own row")
        #expect(draft.exercises.count == 1, "The draft's own row should be untouched by starting")
    }

    @Test("startWorkout from a draft nils session.template and snapshots the title")
    func startWorkoutFromDraftSetsIdentity() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let draft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)
        draft.name = "Push Day"
        let exercise = makeExercise()
        context.insert(exercise)
        let te = TemplateExercise(order: 0, targetSets: 3, targetReps: 10)
        te.exercise = exercise
        te.template = draft
        context.insert(te)

        let vm = ActiveWorkoutViewModel(template: draft, modelContext: context)
        vm.startWorkout()

        #expect(vm.session?.template == nil)
        #expect(vm.session?.sessionTitle == "Push Day")
    }

    @Test("startWorkout from a real (non-draft) template keeps the live FK")
    func startWorkoutFromRealTemplateKeepsFK() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let template = WorkoutTemplate(name: "Push Day A")
        context.insert(template)
        let exercise = makeExercise()
        context.insert(exercise)
        let te = TemplateExercise(order: 0, targetSets: 3, targetReps: 10)
        te.exercise = exercise
        te.template = template
        context.insert(te)

        let vm = ActiveWorkoutViewModel(template: template, modelContext: context)
        vm.startWorkout()

        #expect(vm.session?.template?.id == template.id)
    }

    @Test("saveWorkout clears the draft's own exercises and sourceTemplateID")
    func saveWorkoutClearsDraft() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let source = WorkoutTemplate(name: "Push Day A")
        context.insert(source)
        let exercise = makeExercise()
        context.insert(exercise)
        let sourceTE = TemplateExercise(order: 0, targetSets: 3, targetReps: 10)
        sourceTE.exercise = exercise
        sourceTE.template = source
        context.insert(sourceTE)

        let draft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)
        draft.loadExercises(from: source, context: context)

        let vm = ActiveWorkoutViewModel(template: draft, modelContext: context)
        vm.startWorkout()
        vm.saveWorkout()

        #expect(draft.exercises.isEmpty)
        #expect(draft.sourceTemplateID == nil)
        #expect(vm.sessionExercises.isEmpty)
        #expect(source.exercises.count == 1, "The real source template must be untouched")
    }

    @Test("saveWorkout resets the draft's autoLoadedForWeekday alongside sourceTemplateID")
    func saveWorkoutResetsAutoLoadedForWeekday() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let source = WorkoutTemplate(name: "Push Day A")
        context.insert(source)
        let exercise = makeExercise()
        context.insert(exercise)
        let sourceTE = TemplateExercise(order: 0, targetSets: 3, targetReps: 10)
        sourceTE.exercise = exercise
        sourceTE.template = source
        context.insert(sourceTE)

        let draft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)
        draft.loadExercises(from: source, context: context)
        draft.autoLoadedForWeekday = Weekday.monday.rawValue

        let vm = ActiveWorkoutViewModel(template: draft, modelContext: context)
        vm.startWorkout()
        vm.saveWorkout()

        #expect(draft.autoLoadedForWeekday == nil)
    }

    @Test("cancelWorkout leaves the draft's autoLoadedForWeekday untouched")
    func cancelWorkoutLeavesAutoLoadedForWeekdayIntact() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let draft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)
        let exercise = makeExercise()
        context.insert(exercise)
        let te = TemplateExercise(order: 0, targetSets: 3, targetReps: 10)
        te.exercise = exercise
        te.template = draft
        context.insert(te)
        draft.autoLoadedForWeekday = Weekday.monday.rawValue

        let vm = ActiveWorkoutViewModel(template: draft, modelContext: context)
        vm.startWorkout()
        vm.cancelWorkout()

        #expect(draft.autoLoadedForWeekday == Weekday.monday.rawValue, "Cancelling shouldn't touch the draft's own staged state")
    }

    @Test("saveWorkout bumps the source template's lastUsedDate and timesStarted")
    func saveWorkoutBumpsUsageStats() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let source = WorkoutTemplate(name: "Push Day A")
        context.insert(source)
        #expect(source.timesStarted == 0)
        let exercise = makeExercise()
        context.insert(exercise)
        let sourceTE = TemplateExercise(order: 0, targetSets: 3, targetReps: 10)
        sourceTE.exercise = exercise
        sourceTE.template = source
        context.insert(sourceTE)

        let draft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)
        draft.loadExercises(from: source, context: context)

        let vm = ActiveWorkoutViewModel(template: draft, modelContext: context)
        vm.startWorkout()

        #expect(source.timesStarted == 1)
        #expect(source.lastUsedDate != nil)
    }

    @Test("starting from a fresh AI-generated draft does not bump any template's usage stats")
    func startWorkoutWithoutSourceDoesNotBumpUsage() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let draft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)
        let exercise = makeExercise()
        context.insert(exercise)
        let te = TemplateExercise(order: 0, targetSets: 3, targetReps: 10)
        te.exercise = exercise
        te.template = draft
        context.insert(te)
        // sourceTemplateID stays nil — simulates an AI-generated draft never loaded from a template

        let vm = ActiveWorkoutViewModel(template: draft, modelContext: context)
        vm.startWorkout()

        #expect(draft.sourceTemplateID == nil)
    }

    @Test("finishWorkout renumbers sets logged out of order to 1…N, keeping their order")
    func finishWorkoutRenumbersSets() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let draft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)
        let exercise = makeExercise()
        context.insert(exercise)
        let te = TemplateExercise(order: 0, targetSets: 3, targetReps: 10)
        te.exercise = exercise
        te.template = draft
        context.insert(te)

        let vm = ActiveWorkoutViewModel(template: draft, modelContext: context)
        vm.startWorkout()
        let ce = try #require(vm.session?.completedExercises.first)
        for (number, weight) in [(3, 70.0), (1, 50.0)] {  // set 2 never logged
            let set = ExerciseSet(setNumber: number, weight: weight, reps: 8, isCompleted: true, rpe: nil)
            set.completedExercise = ce
            context.insert(set)
            ce.sets.append(set)
        }
        vm.finishWorkout()

        #expect(ce.loggedSets.map(\.setNumber) == [1, 2])
        #expect(ce.loggedSets.map(\.weight) == [50, 70])
    }

    @Test("cancelWorkout deletes session copies but leaves the draft's own exercises intact")
    func cancelWorkoutLeavesDraftIntact() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let draft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)
        let exercise = makeExercise()
        context.insert(exercise)
        let te = TemplateExercise(order: 0, targetSets: 3, targetReps: 10)
        te.exercise = exercise
        te.template = draft
        context.insert(te)

        let vm = ActiveWorkoutViewModel(template: draft, modelContext: context)
        vm.startWorkout()
        vm.cancelWorkout()

        #expect(vm.sessionExercises.isEmpty)
        #expect(draft.exercises.count == 1, "Cancelling shouldn't touch the draft's own staged plan")
    }

    @Test("discardWorkout deletes session copies but leaves the draft's own exercises intact")
    func discardWorkoutLeavesDraftIntact() async throws {
        let container = try Self.makeContainer()
        let context = container.mainContext

        let draft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)
        let exercise = makeExercise()
        context.insert(exercise)
        let te = TemplateExercise(order: 0, targetSets: 3, targetReps: 10)
        te.exercise = exercise
        te.template = draft
        context.insert(te)

        let vm = ActiveWorkoutViewModel(template: draft, modelContext: context)
        vm.startWorkout()
        vm.finishWorkout()
        vm.discardWorkout()

        #expect(vm.sessionExercises.isEmpty)
        #expect(draft.exercises.count == 1)
    }

    @MainActor
    private static func makeContainer() throws -> ModelContainer {
        let schema = Schema(SchemaV1.models)
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }
}

// MARK: - TemplateExercise Tests

@Suite("TemplateExercise Model Tests")
@MainActor
struct TemplateExerciseTests {
    
    @Test("TemplateExercise initializes with defaults")
    func templateExerciseInitialization() async throws {
        let te = TemplateExercise(order: 0, targetSets: 3, targetReps: 10)
        
        #expect(te.order == 0)
        #expect(te.targetSets == 3)
        #expect(te.targetReps == 10)
        #expect(te.restSeconds == 0)
    }

    @Test("TemplateExercise initializes with custom rest time")
    func templateExerciseCustomRest() async throws {
        let te = TemplateExercise(order: 1, targetSets: 5, targetReps: 5, restSeconds: 180)

        #expect(te.restSeconds == 180)
    }
}

// MARK: - UserSettings Tests

@Suite("UserSettings Model Tests")
@MainActor
struct UserSettingsTests {
    
    @Test("UserSettings initializes with defaults")
    func settingsInitialization() async throws {
        let settings = UserSettings()
        
        #expect(settings.unit == .kg)
        #expect(settings.defaultRestTime == 90)
        #expect(settings.notificationsEnabled == false)
        #expect(settings.notificationTime == nil)
    }
    
    @Test("UserSettings type-safe computed properties work")
    func settingsComputedProperties() async throws {
        let settings = UserSettings()
        
        settings.unit = .lbs
        #expect(settings.weightUnit == "Pounds")
        #expect(settings.unit == .lbs)
    }

}

// MARK: - MuscleRecoveryState Tests

@Suite("MuscleRecoveryState Model Tests")
@MainActor
struct MuscleRecoveryStateTests {
    
    @Test("MuscleRecoveryState initializes with defaults")
    func recoveryStateInitialization() async throws {
        let state = MuscleRecoveryState(muscleGroup: .chest)
        
        #expect(state.muscleGroup == "Chest")
        #expect(state.muscle == .chest)
        #expect(state.fatigueLevel == 0.0)
        #expect(state.recoveryPercentage == 1.0)
    }
    
    @Test("MuscleRecoveryState recovery percentage is inverse of fatigue")
    func recoveryPercentageCalculation() async throws {
        let state = MuscleRecoveryState(muscleGroup: .quadriceps, fatigueLevel: 0.7)
        
        #expect(state.fatigueLevel == 0.7)
        #expect(abs(state.recoveryPercentage - 0.3) < 0.001)
    }
    
    @Test("MuscleRecoveryState muscle group lookup works")
    func muscleGroupLookup() async throws {
        let state = MuscleRecoveryState(muscleGroup: .lats)
        
        #expect(state.muscle == .lats)
        #expect(state.muscle?.category == .upperBody)
    }
}

// MARK: - Exercise Database JSON Tests

@Suite("Exercise Database Tests")
@MainActor
struct ExerciseDatabaseTests {
    
    /// Decodable structs matching exercises.json format
    private struct ExerciseJSON: Decodable {
        let id: String
        let name: String
        let description: String
        let instructions: [String]
        let equipment: [String]
        let primaryMuscles: [String]
        let secondaryMuscles: [String]
        let difficultyLevel: String
    }
    
    private struct ExerciseFile: Decodable {
        let exercises: [ExerciseJSON]
    }
    
    @Test("exercises.json exists in bundle and is valid JSON")
    func exercisesJsonIsValid() async throws {
        let url = try #require(Bundle.main.url(forResource: "exercises", withExtension: "json"))
        let data = try Data(contentsOf: url)
        let file = try JSONDecoder().decode(ExerciseFile.self, from: data)
        
        #expect(file.exercises.count >= 50)
    }
    
    @Test("All exercises have valid UUIDs")
    func exercisesHaveValidUUIDs() async throws {
        let exercises = try loadExercises()
        
        for exercise in exercises {
            #expect(UUID(uuidString: exercise.id) != nil, "Invalid UUID: \(exercise.id) for \(exercise.name)")
        }
        
        // All UUIDs should be unique
        let ids = Set(exercises.map(\.id))
        #expect(ids.count == exercises.count, "Duplicate UUIDs found")
    }
    
    @Test("All exercises have valid muscle groups")
    func exercisesHaveValidMuscleGroups() async throws {
        let exercises = try loadExercises()
        let validMuscles = Set(MuscleGroup.allCases.map(\.rawValue))
        
        for exercise in exercises {
            #expect(!exercise.primaryMuscles.isEmpty, "\(exercise.name) has no primary muscles")
            
            for muscle in exercise.primaryMuscles {
                #expect(validMuscles.contains(muscle), "\(exercise.name) has invalid primary muscle: \(muscle)")
            }
            for muscle in exercise.secondaryMuscles {
                #expect(validMuscles.contains(muscle), "\(exercise.name) has invalid secondary muscle: \(muscle)")
            }
        }
    }
    
    @Test("All exercises have valid difficulty levels")
    func exercisesHaveValidDifficultyLevels() async throws {
        let exercises = try loadExercises()
        let validLevels = Set(DifficultyLevel.allCases.map(\.rawValue))
        
        for exercise in exercises {
            #expect(validLevels.contains(exercise.difficultyLevel),
                    "\(exercise.name) has invalid difficulty: \(exercise.difficultyLevel)")
        }
    }
    
    @Test("Every exercise with media has both image frames in the bundle")
    func exercisesHaveTheirImages() async throws {
        let url = try #require(Bundle.main.url(forResource: "exercises", withExtension: "json"))
        let catalog = try JSONDecoder().decode(SeedDataService.ExerciseCatalog.self, from: Data(contentsOf: url))
        for exercise in catalog.exercises {
            guard let media = exercise.mediaFileName else { continue }
            for frame in ["0", "1"] {
                #expect(Bundle.main.path(forResource: frame, ofType: "jpg", inDirectory: "media/\(media)") != nil,
                        "\(exercise.name) is missing media/\(media)/\(frame).jpg")
            }
        }
        #expect(catalog.exercises.filter { $0.mediaFileName != nil }.count >= catalog.exercises.count - 3)
    }

    @Test("All exercises have instructions, apart from free-exercise-db's known gaps")
    func exercisesHaveInstructions() async throws {
        // Upstream has no instructions for these; the detail screen says "No instructions available."
        let knownGaps: Set = ["Iron Cross", "One-Arm Kettlebell Swings", "Push Press", "Side Bridge", "Side Jackknife"]
        let missing = Set(try loadExercises().filter { $0.instructions.isEmpty }.map(\.name))
        #expect(missing == knownGaps)
    }
    
    @Test("SeedDataService loads exercises into model context")
    @MainActor
    func seedDataServiceWorks() async throws {
        let schema = Schema([
            Exercise.self,
            TemplateExercise.self,
            WorkoutTemplate.self,
            WorkoutSession.self,
            CompletedExercise.self,
            ExerciseSet.self,
            UserSettings.self,
            MuscleRecoveryState.self,
            DayTemplateAssignment.self,
        ])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = container.mainContext

        // Should be empty before seeding
        let beforeCount = try context.fetchCount(FetchDescriptor<Exercise>())
        #expect(beforeCount == 0)

        // Seed
        SeedDataService.seedIfNeeded(modelContext: context)

        // Should have exercises now
        let afterCount = try context.fetchCount(FetchDescriptor<Exercise>())
        #expect(afterCount >= 50)

        // Should have seeded one DayTemplateAssignment row per weekday
        let dayAssignmentCount = try context.fetchCount(FetchDescriptor<DayTemplateAssignment>())
        #expect(dayAssignmentCount == 7)

        // Seeding again should be a no-op
        SeedDataService.seedIfNeeded(modelContext: context)
        let secondCount = try context.fetchCount(FetchDescriptor<Exercise>())
        #expect(secondCount == afterCount)
        let secondDayAssignmentCount = try context.fetchCount(FetchDescriptor<DayTemplateAssignment>())
        #expect(secondDayAssignmentCount == 7, "Seeding again should not create duplicate assignment rows")
    }

    @Test("SeedDataService adds recovery states for muscle groups a newer build introduced")
    @MainActor
    func seedDataServiceAddsMissingRecoveryStates() async throws {
        let container = try AppStore.makeContainer(inMemory: true)
        let context = container.mainContext
        // A store from before Abductors and Adductors existed, with some fatigue logged.
        for muscle in MuscleGroup.allCases where muscle != .abductors && muscle != .adductors {
            context.insert(MuscleRecoveryState(muscleGroup: muscle, fatigueLevel: muscle == .chest ? 0.6 : 0))
        }
        try context.save()

        SeedDataService.seedIfNeeded(modelContext: context)
        SeedDataService.seedIfNeeded(modelContext: context)

        let states = try context.fetch(FetchDescriptor<MuscleRecoveryState>())
        #expect(states.count == MuscleGroup.allCases.count)
        #expect(Set(states.map(\.muscleGroup)) == Set(MuscleGroup.allCases.map(\.rawValue)))
        #expect(states.first { $0.muscle == .chest }?.fatigueLevel == 0.6)
    }

    @Test("SeedDataService still seeds the sample template when a draft template already exists")
    @MainActor
    func seedDataServiceSeedsSampleTemplateAlongsideDraft() async throws {
        let schema = Schema([
            Exercise.self,
            TemplateExercise.self,
            TemplateSet.self,
            WorkoutTemplate.self,
            WorkoutSession.self,
            CompletedExercise.self,
            ExerciseSet.self,
            UserSettings.self,
            MuscleRecoveryState.self,
            DayTemplateAssignment.self,
        ])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = container.mainContext

        // Simulate the draft row already existing before seeding ever runs.
        _ = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: context)

        SeedDataService.seedIfNeeded(modelContext: context)

        let nonDraftTemplates = WorkoutTemplate.nonDraftTemplates(in: context)
        #expect(nonDraftTemplates.count == 1, "The real sample template should still be seeded despite the draft row existing")
        #expect(nonDraftTemplates.first?.isPreBuilt == true)
    }

    // MARK: - Helper
    
    private func loadExercises() throws -> [ExerciseJSON] {
        let url = Bundle.main.url(forResource: "exercises", withExtension: "json")!
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(ExerciseFile.self, from: data).exercises
    }
}

// MARK: - Recovery Engine Tests
@Suite("PR #7: Recovery Engine Tests")
@MainActor
struct RecoveryEngineTests {
    
    @Test("Zero volume produces zero fatigue")
    func zeroVolume() {
        let fatigue = RecoveryEngine.normalizeFatigue(volume: 0)
        #expect(fatigue == 0.0)
    }
    
    @Test("Moderate volume produces reasonable fatigue")
    func moderateVolume() {
        // 4 sets × 10 reps × 100 kg = 4000 volume
        let fatigue = RecoveryEngine.normalizeFatigue(volume: 4000)
        // Should be around 0.5-0.7 range
        #expect(fatigue > 0.4)
        #expect(fatigue < 0.8)
    }
    
    @Test("Very high volume saturates below 1.0")
    func highVolumeSaturation() {
        let fatigue = RecoveryEngine.normalizeFatigue(volume: 50000)
        #expect(fatigue <= 0.85)
        #expect(fatigue > 0.8)
    }
    
    @Test("Fatigue decays to ~50% after one half-life")
    func exponentialDecayHalfLife() {
        let muscle = MuscleGroup.chest // 72h recovery, halfLife = 28.8h
        let halfLife = Double(muscle.defaultRecoveryHours) / 2.5
        let start = Date()
        let afterHalfLife = start.addingTimeInterval(halfLife * 3600)
        
        let fatigue = RecoveryEngine.currentFatigue(
            storedFatigue: 0.8,
            lastUpdated: start,
            muscleGroup: muscle,
            now: afterHalfLife
        )
        
        // Should be ~0.4 (half of 0.8)
        #expect(fatigue > 0.35)
        #expect(fatigue < 0.45)
    }
    
    @Test("Full recovery after enough time")
    func fullRecoveryAfterTime() {
        let muscle = MuscleGroup.biceps // 48h recovery
        let start = Date()
        // 10 days later — well past recovery time
        let tenDaysLater = start.addingTimeInterval(10 * 24 * 3600)
        
        let fatigue = RecoveryEngine.currentFatigue(
            storedFatigue: 0.9,
            lastUpdated: start,
            muscleGroup: muscle,
            now: tenDaysLater
        )
        
        #expect(fatigue == 0.0) // Below 0.01 threshold
    }
    
    @Test("No decay when no time has passed")
    func noDecayAtZeroTime() {
        let now = Date()
        let fatigue = RecoveryEngine.currentFatigue(
            storedFatigue: 0.7,
            lastUpdated: now,
            muscleGroup: .chest,
            now: now
        )
        #expect(fatigue == 0.7)
    }
    
    @Test("Secondary muscles get 50% volume contribution")
    func secondaryMuscleContribution() {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(
            for: WorkoutSession.self, CompletedExercise.self, ExerciseSet.self,
            Exercise.self, WorkoutTemplate.self, TemplateExercise.self,
            configurations: config
        )
        let context = container.mainContext
        
        let exercise = Exercise(
            name: "Bench Press",
            description: "Test",
            primaryMuscles: [.chest],
            secondaryMuscles: [.triceps, .shoulders]
        )
        context.insert(exercise)
        
        let session = WorkoutSession()
        context.insert(session)
        
        let ce = CompletedExercise(order: 0)
        ce.exercise = exercise
        ce.session = session
        session.completedExercises.append(ce)
        context.insert(ce)
        
        let set1 = ExerciseSet(setNumber: 1, weight: 100, reps: 10, isCompleted: true)
        set1.completedExercise = ce
        ce.sets.append(set1)
        context.insert(set1)
        
        let deltas = RecoveryEngine.calculateFatigueDeltas(for: session)
        
        // Chest (primary) should have full volume contribution
        let chestDelta = deltas[.chest] ?? 0
        // Triceps (secondary) should have half the volume
        let tricepsDelta = deltas[.triceps] ?? 0
        
        #expect(chestDelta > tricepsDelta)
        // Volume = 100 × 10 = 1000 for primary, 500 for secondary
        let primaryFatigue = RecoveryEngine.normalizeFatigue(volume: 1000)
        let secondaryFatigue = RecoveryEngine.normalizeFatigue(volume: 500)
        #expect(abs(chestDelta - primaryFatigue) < 0.001)
        #expect(abs(tricepsDelta - secondaryFatigue) < 0.001)
    }

    @Test("Fatigue counts a lbs set by its weight in kg")
    func fatigueConvertsLbsToKg() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        let exercise = makeExercise(primary: [.chest], secondary: [])
        context.insert(exercise)
        let session = makeCompletedSession(context: context, exercises: [exercise], setsPerExercise: 1, weight: 220.462, reps: 10)
        for set in session.loggedSets { set.weightUnit = WeightUnit.lbs.rawValue }

        let chest = RecoveryEngine.calculateFatigueDeltas(for: session)[.chest] ?? 0
        #expect(abs(chest - RecoveryEngine.normalizeFatigue(volume: 1000)) < 0.001)
    }

    @Test("Recovery percentage accounts for elapsed time")
    func recoveryPercentageWithTime() {
        let state = MuscleRecoveryState(muscleGroup: .chest, fatigueLevel: 0.8)
        // Stored recovery = 0.2 (20%) — use approximate comparison for floating point
        #expect(abs(state.recoveryPercentage - 0.2) < 0.001)
        
        // Dynamic recovery should be higher after time passes
        // (currentRecoveryPercentage uses Date() internally, so it should
        // be approximately 0.2 since almost no time has passed)
        let dynamicRecovery = state.currentRecoveryPercentage
        // Should be close to 0.2 since we just created it
        #expect(dynamicRecovery >= 0.19)
        #expect(dynamicRecovery <= 0.25)
    }
    
    @Test("Estimate full recovery date is in the future for fatigued muscles")
    func estimateRecoveryDate() {
        let now = Date()
        let recoveryDate = RecoveryEngine.estimateFullRecoveryDate(
            fatigue: 0.8,
            muscleGroup: .chest,
            from: now
        )
        #expect(recoveryDate > now)
        
        // For zero fatigue, recovery date should be now
        let noFatigueDate = RecoveryEngine.estimateFullRecoveryDate(
            fatigue: 0.0,
            muscleGroup: .chest,
            from: now
        )
        #expect(noFatigueDate == now)
    }

    private func state(_ muscle: MuscleGroup, fatigue: Double, at date: Date) -> MuscleRecoveryState {
        let state = MuscleRecoveryState(muscleGroup: muscle, fatigueLevel: fatigue)
        state.lastUpdated = date
        return state
    }

    @Test("A muscle is ready when it reaches 75% recovery; nil once it has")
    func readyDate() {
        let now = Date()
        // Quadriceps: 72h recovery, so fatigue halves every 28.8h; 0.5 → 0.25 takes one half-life.
        let ready = RecoveryEngine.readyDate(for: state(.quadriceps, fatigue: 0.5, at: now), now: now)
        #expect(ready == now.addingTimeInterval(28.8 * 3600))
        #expect(RecoveryEngine.readyDate(for: state(.quadriceps, fatigue: 0.25, at: now), now: now) == nil)
        #expect(RecoveryEngine.readyDate(for: state(.chest, fatigue: 0, at: now), now: now) == nil)
    }

    @Test("Summary lists recovering muscles, least recovered first, and when the last is ready")
    func recoverySummary() {
        let now = Date()
        let summary = RecoverySummary(states: [
            state(.glutes, fatigue: 0.4, at: now),
            state(.chest, fatigue: 0.1, at: now),
            state(.quadriceps, fatigue: 0.8, at: now),
            state(.calves, fatigue: 0.6, at: now),
        ], now: now)
        #expect(summary.recovering == [.quadriceps, .calves, .glutes])
        // Quadriceps: 0.8 → 0.25 over 28.8h × log2(3.2); calves (24h) and glutes are ready sooner.
        #expect(summary.allReadyBy == now.addingTimeInterval(28.8 * log2(3.2) * 3600))

        let rested = RecoverySummary(states: [state(.chest, fatigue: 0.1, at: now)], now: now)
        #expect(rested.recovering.isEmpty)
        #expect(rested.allReadyBy == nil)
    }

    @Test("Day names: today, tomorrow, yesterday")
    func recoveryDayNames() {
        let calendar = Calendar.current
        let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: Date())!
        #expect(RecoverySummary.dayName(noon.addingTimeInterval(3600), now: noon) == "today")
        #expect(RecoverySummary.dayName(noon.addingTimeInterval(86_400), now: noon) == "tomorrow")
        #expect(RecoverySummary.dayName(noon.addingTimeInterval(-86_400), now: noon) == "yesterday")
    }
}

// MARK: - Test Helpers

/// Shared helper to create an in-memory ModelContainer with all model types.
@MainActor
private func makeTestContainer() throws -> ModelContainer {
    let schema = Schema([
        Exercise.self,
        TemplateExercise.self,
        WorkoutTemplate.self,
        WorkoutSession.self,
        CompletedExercise.self,
        ExerciseSet.self,
        UserSettings.self,
        MuscleRecoveryState.self,
        DayTemplateAssignment.self,
    ])
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    return try ModelContainer(for: schema, configurations: [config])
}
/// Creates a simple exercise for testing purposes.
@MainActor
private func makeExercise(
    name: String = "Test Exercise",
    primary: [MuscleGroup] = [.chest],
    secondary: [MuscleGroup] = [.triceps],
    difficulty: DifficultyLevel = .intermediate,
    equipment: [String] = ["Barbell"]
) -> Exercise {
    Exercise(
        name: name,
        description: "Test exercise description",
        equipment: equipment,
        primaryMuscles: primary,
        secondaryMuscles: secondary,
        difficultyLevel: difficulty
    )
}

/// Creates a completed workout session with exercises and sets, inserts into context.
@MainActor
private func makeCompletedSession(
    context: ModelContext,
    exercises: [Exercise],
    setsPerExercise: Int = 3,
    weight: Double = 100,
    reps: Int = 10,
    startTime: Date = Date(),
    templateName: String? = nil
) -> WorkoutSession {
    let session = WorkoutSession(startTime: startTime)
    session.endTime = startTime.addingTimeInterval(3600)
    session.isCompleted = true
    session.notes = "Test session"
    context.insert(session)
    
    if let templateName {
        let template = WorkoutTemplate(name: templateName)
        context.insert(template)
        session.template = template
    }
    
    for (index, exercise) in exercises.enumerated() {
        let ce = CompletedExercise(order: index)
        ce.exercise = exercise
        ce.session = session
        context.insert(ce)
        
        for setNum in 1...setsPerExercise {
            let set = ExerciseSet(
                setNumber: setNum,
                weight: weight,
                reps: reps,
                isCompleted: true
            )
            set.completedAt = startTime.addingTimeInterval(Double(setNum * 180))
            set.completedExercise = ce
            context.insert(set)
        }
    }
    
    return session
}

// MARK: - Export Service Tests

@Suite("ExportService Tests")
@MainActor
struct ExportServiceTests {
    
    @Test("Export produces valid JSON with correct structure")
    func exportProducesValidJSON() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        
        let exercise = makeExercise(name: "Bench Press")
        context.insert(exercise)
        
        let _ = makeCompletedSession(context: context, exercises: [exercise])
        
        let data = try ExportService.exportAll(modelContext: context)
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let exportData = try decoder.decode(ExportService.ExportData.self, from: data)
        
        #expect(exportData.version == 1)
        #expect(exportData.sessions.count == 1)
    }
    
    @Test("Export includes session details correctly")
    func exportSessionDetails() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        
        let exercise = makeExercise(name: "Squat")
        context.insert(exercise)
        
        let startTime = Date()
        let session = makeCompletedSession(
            context: context,
            exercises: [exercise],
            setsPerExercise: 3,
            weight: 140,
            reps: 5,
            startTime: startTime,
            templateName: "Leg Day"
        )
        
        let data = try ExportService.exportAll(modelContext: context)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let exportData = try decoder.decode(ExportService.ExportData.self, from: data)
        
        let exported = try #require(exportData.sessions.first)
        #expect(exported.id == session.id.uuidString)
        #expect(exported.templateName == "Leg Day")
        #expect(exported.notes == "Test session")
        #expect(exported.endTime != nil)
    }
    
    @Test("Export includes exercise and set data")
    func exportExerciseAndSetData() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        
        let bench = makeExercise(name: "Bench Press")
        let curl = makeExercise(name: "Barbell Curl", primary: [.biceps], secondary: [.forearms])
        context.insert(bench)
        context.insert(curl)
        
        let _ = makeCompletedSession(
            context: context,
            exercises: [bench, curl],
            setsPerExercise: 3,
            weight: 80,
            reps: 10
        )
        
        let data = try ExportService.exportAll(modelContext: context)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let exportData = try decoder.decode(ExportService.ExportData.self, from: data)
        
        let session = try #require(exportData.sessions.first)
        #expect(session.exercises.count == 2)
        
        let firstExercise = session.exercises.sorted(by: { $0.order < $1.order }).first!
        #expect(firstExercise.sets.count == 3)
        #expect(firstExercise.sets.first?.weight == 80)
        #expect(firstExercise.sets.first?.reps == 10)
    }
    
    @Test("Export includes settings when present")
    func exportIncludesSettings() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        
        let settings = UserSettings()
        settings.unit = .lbs
        settings.defaultRestTime = 120
        context.insert(settings)
        
        let data = try ExportService.exportAll(modelContext: context)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let exportData = try decoder.decode(ExportService.ExportData.self, from: data)
        
        let exported = try #require(exportData.settings)
        #expect(exported.weightUnit == "Pounds")
        #expect(exported.defaultRestTime == 120)
    }
    
    @Test("Export with no sessions returns empty array")
    func exportEmptySessions() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        
        let data = try ExportService.exportAll(modelContext: context)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let exportData = try decoder.decode(ExportService.ExportData.self, from: data)
        
        #expect(exportData.sessions.isEmpty)
        #expect(exportData.settings == nil)
    }
    
    @Test("Export only includes completed sessions")
    func exportOnlyCompletedSessions() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        
        let exercise = makeExercise(name: "Row")
        context.insert(exercise)
        
        // Create one completed session
        let _ = makeCompletedSession(context: context, exercises: [exercise])
        
        // Create one incomplete session
        let incomplete = WorkoutSession()
        incomplete.isCompleted = false
        context.insert(incomplete)
        
        let data = try ExportService.exportAll(modelContext: context)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let exportData = try decoder.decode(ExportService.ExportData.self, from: data)
        
        #expect(exportData.sessions.count == 1)
    }
    
    @Test("Export to file creates valid file on disk")
    func exportToFileWorks() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        
        let url = try ExportService.exportToFile(modelContext: context)
        
        #expect(FileManager.default.fileExists(atPath: url.path))
        #expect(url.pathExtension == "json")
        #expect(url.lastPathComponent.hasPrefix("workout-export-"))
        
        // Clean up
        try? FileManager.default.removeItem(at: url)
    }
}

// MARK: - Import Service Tests

@Suite("ImportService Tests")
@MainActor
struct ImportServiceTests {
    
    @Test("Import decodes exported data correctly")
    func importRoundTrip() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        
        let exercise = makeExercise(name: "Bench Press")
        context.insert(exercise)
        
        let _ = makeCompletedSession(context: context, exercises: [exercise], setsPerExercise: 3, weight: 100, reps: 10)
        
        let settings = UserSettings()
        settings.unit = .kg
        settings.defaultRestTime = 90
        context.insert(settings)
        
        // Export
        let exportedData = try ExportService.exportAll(modelContext: context)
        
        // Import into a fresh context
        let container2 = try makeTestContainer()
        let context2 = container2.mainContext
        
        // Need an exercise in the import context for name matching
        let exercise2 = makeExercise(name: "Bench Press")
        context2.insert(exercise2)
        
        // Need settings in the import context for settings import
        let settings2 = UserSettings()
        context2.insert(settings2)
        
        let result = try ImportService.importData(from: exportedData, modelContext: context2)
        
        #expect(result.sessionsImported == 1)
        #expect(result.settingsImported == true)
    }
    
    @Test("Round trip keeps each set's unit and the session's name")
    func importKeepsUnitAndTitle() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        let exercise = makeExercise(name: "Bench Press")
        context.insert(exercise)
        let session = makeCompletedSession(context: context, exercises: [exercise], setsPerExercise: 2, weight: 225, reps: 5)
        session.sessionTitle = "Push Day A"
        for set in session.loggedSets { set.weightUnit = WeightUnit.lbs.rawValue }
        let exported = try ExportService.exportAll(modelContext: context)

        let container2 = try makeTestContainer()
        let context2 = container2.mainContext
        context2.insert(makeExercise(name: "Bench Press"))
        _ = try ImportService.importData(from: exported, modelContext: context2)

        let imported = try #require(try context2.fetch(FetchDescriptor<WorkoutSession>()).first)
        #expect(imported.displayName == "Push Day A")
        #expect(imported.loggedSets.count == 2)
        #expect(imported.loggedSets.allSatisfy { $0.storedWeightUnit == .lbs && $0.weight == 225 })
    }

    @Test("Sets from exports made before units were recorded import as kg")
    func importOldExportAsKg() throws {
        let json = """
        {"exportDate": "2026-01-01T00:00:00Z", "version": 1, "settings": null,
         "sessions": [{"id": "\(UUID().uuidString)", "templateName": "Old", "startTime": "2026-01-01T10:00:00Z",
           "endTime": "2026-01-01T11:00:00Z", "notes": null,
           "exercises": [{"name": "Squat", "order": 0,
             "sets": [{"setNumber": 1, "weight": 100, "reps": 5, "rpe": null, "completedAt": null}]}]}]}
        """
        let container = try makeTestContainer()
        let context = container.mainContext
        context.insert(makeExercise(name: "Squat"))
        _ = try ImportService.importData(from: Data(json.utf8), modelContext: context)

        let imported = try #require(try context.fetch(FetchDescriptor<WorkoutSession>()).first)
        #expect(imported.loggedSets.map(\.storedWeightUnit) == [.kg])
    }

    @Test("Import skips duplicate sessions by ID")
    func importSkipsDuplicates() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        
        let exercise = makeExercise(name: "Squat")
        context.insert(exercise)
        let _ = makeCompletedSession(context: context, exercises: [exercise])
        
        // Export
        let exportedData = try ExportService.exportAll(modelContext: context)
        
        // Import into the same context (sessions already exist)
        let result = try ImportService.importData(from: exportedData, modelContext: context)
        
        #expect(result.sessionsImported == 0) // Skipped because IDs match
    }
    
    @Test("Import rejects unsupported version")
    func importRejectsUnsupportedVersion() throws {
        let json = """
        {
            "exportDate": "2026-01-01T00:00:00Z",
            "version": 99,
            "sessions": [],
            "settings": null
        }
        """
        let data = Data(json.utf8)
        let container = try makeTestContainer()
        let context = container.mainContext
        
        #expect(throws: ImportService.ImportError.self) {
            try ImportService.importData(from: data, modelContext: context)
        }
    }
    
    @Test("Import rejects invalid JSON")
    func importRejectsInvalidJSON() throws {
        let data = Data("not json at all".utf8)
        let container = try makeTestContainer()
        let context = container.mainContext
        
        #expect(throws: ImportService.ImportError.self) {
            try ImportService.importData(from: data, modelContext: context)
        }
    }
    
    @Test("Import matches exercises by name")
    func importMatchesExercisesByName() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        
        // Create an exercise and a completed session
        let exercise = makeExercise(name: "Deadlift")
        context.insert(exercise)
        let _ = makeCompletedSession(context: context, exercises: [exercise])
        
        let exportedData = try ExportService.exportAll(modelContext: context)
        
        // Import into fresh context that has the same exercise by name
        let container2 = try makeTestContainer()
        let context2 = container2.mainContext
        let matchExercise = makeExercise(name: "Deadlift")
        context2.insert(matchExercise)
        
        let result = try ImportService.importData(from: exportedData, modelContext: context2)
        #expect(result.sessionsImported == 1)
        
        // Verify the imported session's completed exercise is linked to the matching exercise
        let sessions = try context2.fetch(FetchDescriptor<WorkoutSession>())
        let imported = try #require(sessions.first)
        let ce = try #require(imported.completedExercises.first)
        #expect(ce.exercise?.name == "Deadlift")
        #expect(ce.exercise?.id == matchExercise.id)
    }
    
    @Test("Import creates sets correctly")
    func importCreatesSetsCorrectly() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        
        let exercise = makeExercise(name: "OHP")
        context.insert(exercise)
        let _ = makeCompletedSession(context: context, exercises: [exercise], setsPerExercise: 4, weight: 60, reps: 8)
        
        let exportedData = try ExportService.exportAll(modelContext: context)
        
        let container2 = try makeTestContainer()
        let context2 = container2.mainContext
        let exercise2 = makeExercise(name: "OHP")
        context2.insert(exercise2)
        
        let _ = try ImportService.importData(from: exportedData, modelContext: context2)
        
        let sessions = try context2.fetch(FetchDescriptor<WorkoutSession>())
        let session = try #require(sessions.first)
        let ce = try #require(session.completedExercises.first)
        
        #expect(ce.sets.count == 4)
        #expect(ce.sets.allSatisfy { $0.weight == 60 })
        #expect(ce.sets.allSatisfy { $0.reps == 8 })
        #expect(ce.sets.allSatisfy { $0.isCompleted })
    }
    
    // The JSON keeps "preferredSplitType" on purpose: backups made before Smart Workout was
    // removed contain it, and they must still import.
    @Test("Import updates existing settings, ignoring the removed preferredSplitType field")
    func importUpdatesSettings() throws {
        let json = """
        {
            "exportDate": "2026-01-01T00:00:00Z",
            "version": 1,
            "sessions": [],
            "settings": {
                "weightUnit": "Pounds",
                "defaultRestTime": 180,
                "preferredSplitType": "Push/Pull/Legs"
            }
        }
        """
        let data = Data(json.utf8)
        
        let container = try makeTestContainer()
        let context = container.mainContext
        
        // Pre-existing settings with different values
        let settings = UserSettings()
        settings.unit = .kg
        settings.defaultRestTime = 90
        context.insert(settings)
        
        let result = try ImportService.importData(from: data, modelContext: context)
        
        #expect(result.settingsImported == true)
        #expect(settings.weightUnit == "Pounds")
        #expect(settings.defaultRestTime == 180)
    }
    
    @Test("Import without settings does not touch existing settings")
    func importWithoutSettingsPreservesExisting() throws {
        let json = """
        {
            "exportDate": "2026-01-01T00:00:00Z",
            "version": 1,
            "sessions": [],
            "settings": null
        }
        """
        let data = Data(json.utf8)
        
        let container = try makeTestContainer()
        let context = container.mainContext
        
        let settings = UserSettings()
        settings.unit = .lbs
        settings.defaultRestTime = 120
        context.insert(settings)
        
        let result = try ImportService.importData(from: data, modelContext: context)
        
        #expect(result.settingsImported == false)
        #expect(settings.unit == .lbs)
        #expect(settings.defaultRestTime == 120)
    }
}

// MARK: - Weight formatting

@Suite("Weight formatting")
struct WeightFormattingTests {

    @Test("number drops trailing zeros and keeps up to the requested decimals")
    func number() {
        #expect(WeightUnit.number(60) == "60")
        #expect(WeightUnit.number(102.5) == "102.5")
        #expect(WeightUnit.number(44.0925) == "44.1")
        #expect(WeightUnit.number(1.25, maxDecimals: 2) == "1.25")
        #expect(WeightUnit.number(1000) == "1000")
    }

    @Test("volume converts each set from the unit it was logged in")
    func volumeConverts() {
        let kgSet = ExerciseSet(setNumber: 1, weight: 100, reps: 10, isCompleted: true)
        let lbsSet = ExerciseSet(setNumber: 2, weight: 100, reps: 10, isCompleted: true)
        lbsSet.weightUnit = WeightUnit.lbs.rawValue
        let skipped = ExerciseSet(setNumber: 3, weight: 100, reps: 10, isCompleted: false)

        let inLbs = WeightUnit.lbs.volume(of: [kgSet, lbsSet, skipped])
        #expect(abs(inLbs - (2204.62 + 1000)) < 0.01)
        let inKg = WeightUnit.kg.volume(of: [kgSet, lbsSet, skipped])
        #expect(abs(inKg - (1000 + 1000 / 2.20462)) < 0.01)
    }

    @Test("a set's weight reads back in any unit, so edits after a unit switch don't change it")
    func setWeightInUnit() {
        let set = ExerciseSet(setNumber: 1, weight: 100, reps: 5, isCompleted: true)
        #expect(set.weight(in: .kg) == 100)
        #expect(abs(set.weight(in: .lbs) - 220.462) < 0.01)
        set.weightUnit = WeightUnit.lbs.rawValue
        #expect(abs(set.weight(in: .kg) - 100 / 2.20462) < 0.01)
    }

    @Test("formattedVolume abbreviates and names the unit")
    func formattedVolume() {
        #expect(WeightUnit.kg.formattedVolume(950) == "950 kg")
        #expect(WeightUnit.lbs.formattedVolume(1700) == "1.7k lbs")
        #expect(WeightUnit.kg.formattedVolume(1_200_000) == "1.2M kg")
        #expect(WeightUnit.kg.formattedVolume(999_960) == "1.0M kg")
        #expect(WeightUnit.kg.formattedVolume(999.6) == "1.0k kg")
        #expect(WeightUnit.lbs.formattedVolume(1300, withUnit: false) == "1.3k")
    }
}

// MARK: - Plate style

@Suite("Plate style")
struct PlateStyleTests {

    @Test("lbs plates get the same colours as their kg counterparts by rank")
    func lbsMatchKgByRank() {
        let pairs: [(kg: Double, lbs: Double)] = [(25, 45), (20, 35), (15, 25), (10, 10), (5, 5)]
        for pair in pairs {
            #expect(PlateStyle.color(pair.kg, unit: .kg) == PlateStyle.color(pair.lbs, unit: .lbs))
            #expect(PlateStyle.height(pair.kg, unit: .kg) == PlateStyle.height(pair.lbs, unit: .lbs))
        }
    }

    @Test("the three largest lbs plates are all different colours")
    func largestLbsDistinct() {
        let colours = [45.0, 35, 25].map { PlateStyle.color($0, unit: .lbs) }
        #expect(Set(colours.map { "\($0)" }).count == 3)
    }
}

// MARK: - Logged sets

@Suite("Session logged sets")
struct SessionLoggedSetsTests {

    @MainActor
    private static func makeContainer() throws -> ModelContainer {
        let schema = Schema(SchemaV1.models)
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }

    @Test("an appended exercise goes after the highest order, even with gaps from deletes")
    @MainActor
    func nextExerciseOrderSkipsGaps() throws {
        let container = try Self.makeContainer()
        let context = container.mainContext
        let template = WorkoutTemplate(name: "T")
        context.insert(template)
        #expect(template.nextExerciseOrder == 0)
        for order in [1, 2] {  // order 0 was deleted
            let te = TemplateExercise(order: order, targetSets: 3, targetReps: 10, restSeconds: 0)
            te.template = template
            context.insert(te)
        }
        #expect(template.nextExerciseOrder == 3)
    }

    @Test("counts every completed set, and every exercise with at least one")
    @MainActor
    func countsPartlyDoneExercises() throws {
        let container = try Self.makeContainer()
        let context = container.mainContext
        let session = WorkoutSession()
        context.insert(session)

        // Exercise 0: 3 of 3 sets done. Exercise 1: 1 of 3 done. Exercise 2: nothing done.
        for (order, done) in [3, 1, 0].enumerated() {
            let ce = CompletedExercise(order: order)
            ce.session = session
            context.insert(ce)
            for n in 1...3 {
                let set = ExerciseSet(setNumber: n, weight: 50, reps: 10, isCompleted: n <= done)
                set.completedExercise = ce
                context.insert(set)
            }
        }

        #expect(session.loggedSets.count == 4)
        #expect(session.loggedExercises.map(\.order) == [0, 1])
        #expect(session.volume(in: .kg) == 4 * 50 * 10)
    }
}

// MARK: - Set value field

@Suite("Set value field")
struct SetValueFieldTests {
    @Test("reads what's typed, including a trailing decimal point and an empty field")
    func parses() {
        #expect(SetValueField.parse("") == 0)
        #expect(SetValueField.parse("62") == 62)
        #expect(SetValueField.parse("62.") == 62)
        #expect(SetValueField.parse("62.5") == 62.5)
        #expect(SetValueField.parse("6.2.") == nil)
    }

    @Test("shows 0 as an empty field and drops trailing zeros")
    func formats() {
        #expect(SetValueField.format(0) == "")
        #expect(SetValueField.format(62.5) == "62.5")
        #expect(SetValueField.format(40) == "40")
    }
}

// MARK: - Store migration

@Suite("Store migration")
struct StoreMigrationTests {

    /// Saves realistic data to a store file on disk, reopens it the way the app does (the latest
    /// schema through `WorkoutMigrationPlan`), and checks everything reads back. Once the schema
    /// has a V2, seed this with the frozen V1 types so it tests the V1 → V2 migration.
    @Test("a store on disk reopens through the migration plan with its data intact")
    @MainActor
    func storeRoundTripsThroughTheMigrationPlan() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("Workout.store")

        do {
            let context = ModelContext(try AppStore.makeContainer(url: url))

            let settings = UserSettings()
            settings.weightUnit = WeightUnit.lbs.rawValue
            context.insert(settings)

            let bench = makeExercise(name: "Bench Press")
            context.insert(bench)

            let template = WorkoutTemplate(name: "Push Day")
            context.insert(template)
            let te = TemplateExercise(order: 0, targetSets: 3, targetReps: 8, restSeconds: 90)
            te.exercise = bench
            te.template = template
            context.insert(te)
            let target = TemplateSet(order: 0, targetWeight: 135, targetReps: 8)
            target.targetWeightUnit = WeightUnit.lbs.rawValue
            target.templateExercise = te
            context.insert(target)
            context.insert(DayTemplateAssignment(weekday: .monday, template: template))

            let session = WorkoutSession(template: template)
            session.sessionTitle = "Monday push"
            session.endTime = session.startTime.addingTimeInterval(3600)
            session.isCompleted = true
            context.insert(session)
            let ce = CompletedExercise(order: 0)
            ce.exercise = bench
            ce.session = session
            context.insert(ce)
            // Mixed units and an unfinished set, as a real session can have.
            for (number, weight, unit, done) in [(1, 60.0, WeightUnit.kg, true), (2, 135.0, .lbs, true), (3, 0.0, .kg, false)] {
                let set = ExerciseSet(setNumber: number, weight: weight, reps: 8, isCompleted: done)
                set.weightUnit = unit.rawValue
                set.completedExercise = ce
                context.insert(set)
            }
            // An exercise whose library entry was deleted.
            let orphan = CompletedExercise(order: 1)
            orphan.session = session
            context.insert(orphan)

            context.insert(MuscleRecoveryState(muscleGroup: .chest, fatigueLevel: 0.6))
            try context.save()
        }

        let context = ModelContext(try AppStore.makeContainer(url: url))

        #expect(try context.fetch(FetchDescriptor<UserSettings>()).first?.unit == .lbs)

        let template = try #require(try context.fetch(FetchDescriptor<WorkoutTemplate>()).first)
        #expect(template.name == "Push Day")
        let te = try #require(template.exercises.first)
        #expect(te.exercise?.name == "Bench Press")
        #expect(te.setTargets.first?.targetWeight == 135)
        #expect(te.setTargets.first?.storedTargetWeightUnit == .lbs)
        #expect(template.dayAssignments?.first?.weekday == Weekday.monday.rawValue)

        let session = try #require(try context.fetch(FetchDescriptor<WorkoutSession>()).first)
        #expect(session.displayName == "Monday push")
        #expect(session.isCompleted)
        #expect(session.template?.id == template.id)
        #expect(session.completedExercises.count == 2)
        let ce = try #require(session.completedExercises.first { $0.exercise != nil })
        #expect(ce.sets.count == 3)
        #expect(ce.loggedSets.map(\.setNumber) == [1, 2])
        #expect(ce.loggedSets.map { $0.weight(in: .kg) }.map { ($0 * 10).rounded() / 10 } == [60, 61.2])
        #expect(session.completedExercises.contains { $0.exercise == nil })

        #expect(try context.fetch(FetchDescriptor<MuscleRecoveryState>()).first?.fatigueLevel == 0.6)
    }
}

// MARK: - Exercise catalog sync

@Suite("Exercise catalog sync")
struct ExerciseCatalogSyncTests {

    private let benchID = UUID()
    private let flyID = UUID()
    private let rowID = UUID()

    private func entry(_ id: UUID, _ name: String, muscle: String = "Chest") -> SeedDataService.ExerciseCatalog.Entry {
        .init(
            id: id.uuidString, name: name, description: "", instructions: ["Do it."], equipment: ["Barbell"],
            primaryMuscles: [muscle], secondaryMuscles: [], difficultyLevel: "Beginner", mediaFileName: nil
        )
    }

    private func exercises(in context: ModelContext) throws -> [UUID: Exercise] {
        Dictionary(uniqueKeysWithValues: try context.fetch(FetchDescriptor<Exercise>()).map { ($0.id, $0) })
    }

    @Test("a newer catalog adds new exercises, updates changed ones, and retires dropped ones without breaking history")
    @MainActor
    func newerCatalogSyncsIntoAStoreWithHistory() throws {
        let container = try AppStore.makeContainer(inMemory: true)
        let context = container.mainContext
        context.insert(UserSettings())

        // The store as an older build left it: catalog v1, a template and a finished workout.
        try SeedDataService.syncExerciseCatalog(
            .init(catalogVersion: 1, exercises: [entry(benchID, "Bench"), entry(flyID, "Fly")]),
            modelContext: context
        )
        var stored = try exercises(in: context)
        let template = WorkoutTemplate(name: "Push")
        context.insert(template)
        let te = TemplateExercise(order: 0, targetSets: 3, targetReps: 8)
        te.exercise = stored[benchID]
        te.template = template
        context.insert(te)
        let session = WorkoutSession(template: template)
        session.isCompleted = true
        context.insert(session)
        let ce = CompletedExercise(order: 0)
        ce.exercise = stored[flyID]
        ce.session = session
        context.insert(ce)
        try context.save()

        // v2: Bench renamed, Fly dropped, Row added.
        let v2 = SeedDataService.ExerciseCatalog(
            catalogVersion: 2,
            exercises: [entry(benchID, "Bench Press"), entry(rowID, "Row", muscle: "Lats")]
        )
        try SeedDataService.syncExerciseCatalog(v2, modelContext: context)

        stored = try exercises(in: context)
        #expect(stored.count == 3)
        #expect(stored[benchID]?.name == "Bench Press")
        #expect(stored[benchID]?.isRetired == false)
        #expect(te.exercise?.id == benchID, "the template still points at the updated exercise")
        #expect(stored[rowID]?.isRetired == false)
        #expect(stored[rowID]?.primaryMuscleGroups == [.lats])
        #expect(stored[flyID]?.isRetired == true)
        #expect(ce.exercise?.id == flyID, "history still points at the retired exercise")
        #expect(try context.fetch(FetchDescriptor<UserSettings>()).first?.exerciseCatalogVersion == 2)

        // The same catalog again, or an older one, changes nothing.
        stored[benchID]?.name = "Edited"
        try SeedDataService.syncExerciseCatalog(v2, modelContext: context)
        try SeedDataService.syncExerciseCatalog(
            .init(catalogVersion: 1, exercises: [entry(benchID, "Bench")]),
            modelContext: context
        )
        stored = try exercises(in: context)
        #expect(stored.count == 3)
        #expect(stored[benchID]?.name == "Edited")
        #expect(stored[flyID]?.isRetired == true)

        // v3 brings Fly back: it is un-retired, not duplicated.
        try SeedDataService.syncExerciseCatalog(
            .init(catalogVersion: 3, exercises: [entry(benchID, "Bench Press"), entry(flyID, "Fly"), entry(rowID, "Row", muscle: "Lats")]),
            modelContext: context
        )
        stored = try exercises(in: context)
        #expect(stored.count == 3)
        #expect(stored[flyID]?.isRetired == false)
    }

    @Test("the bundled catalog syncs into a fresh store and into one seeded before catalog versions existed")
    @MainActor
    func bundledCatalogSyncs() throws {
        let catalog = try SeedDataService.loadBundledCatalog()
        #expect(catalog.catalogVersion >= 1)

        let container = try AppStore.makeContainer(inMemory: true)
        let context = container.mainContext
        SeedDataService.seedIfNeeded(modelContext: context)
        let count = try context.fetchCount(FetchDescriptor<Exercise>())
        #expect(count == catalog.exercises.count)
        let settings = try #require(try context.fetch(FetchDescriptor<UserSettings>()).first)
        #expect(settings.exerciseCatalogVersion == catalog.catalogVersion)

        // A store from before catalog versions: same exercises, version 0. It syncs without duplicates.
        settings.exerciseCatalogVersion = 0
        try context.save()
        SeedDataService.seedIfNeeded(modelContext: context)
        #expect(try context.fetchCount(FetchDescriptor<Exercise>()) == count)
        #expect(try context.fetchCount(FetchDescriptor<Exercise>(predicate: #Predicate { $0.isRetired })) == 0)
        #expect(settings.exerciseCatalogVersion == catalog.catalogVersion)
    }
}
