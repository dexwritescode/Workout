// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  SeedDataService.swift
//  Workout
//
//  Created by Dexter Darwich on 2025-12-30.
//

import Foundation
import SwiftData

/// Seeds first-launch data and keeps the exercise library in sync with the bundled catalog
struct SeedDataService {
    
    // MARK: - Exercise catalog

    /// The bundled exercises.json. Bump `catalogVersion` whenever its exercises change, so
    /// existing stores sync to it on their next launch.
    struct ExerciseCatalog: Decodable {
        let catalogVersion: Int
        let exercises: [Entry]

        struct Entry: Decodable {
            let id: String
            let name: String
            let description: String
            let instructions: [String]
            let equipment: [String]
            let primaryMuscles: [String]
            let secondaryMuscles: [String]
            let difficultyLevel: String
            let mediaFileName: String?
        }
    }

    // MARK: - Public API
    
    /// Seeds settings, sample templates and the rest on first launch, and syncs the exercises
    /// to the bundled catalog whenever it is newer. Call this on app launch.
    @MainActor
    static func seedIfNeeded(modelContext: ModelContext) {
        seedDefaultSettings(modelContext: modelContext)
        do {
            try syncExerciseCatalog(loadBundledCatalog(), modelContext: modelContext)
        } catch {
            print("SeedDataService: Failed to sync exercises — \(error)")
        }
        seedSampleTemplates(modelContext: modelContext)
        seedRecoveryStates(modelContext: modelContext)
        seedDayTemplateAssignments(modelContext: modelContext)
    }
    
    // MARK: - Recovery States
    
    /// One state per muscle group, adding any group a newer build introduced.
    @MainActor
    private static func seedRecoveryStates(modelContext: ModelContext) {
        let existing = Set(((try? modelContext.fetch(FetchDescriptor<MuscleRecoveryState>())) ?? []).map(\.muscleGroup))
        let missing = MuscleGroup.allCases.filter { !existing.contains($0.rawValue) }
        guard !missing.isEmpty else { return }

        for muscle in missing {
            modelContext.insert(MuscleRecoveryState(muscleGroup: muscle, fatigueLevel: 0.0))
        }
        try? modelContext.save()
    }

    // MARK: - Day-Template Assignments

    @MainActor
    private static func seedDayTemplateAssignments(modelContext: ModelContext) {
        let descriptor = FetchDescriptor<DayTemplateAssignment>()
        let existingCount = (try? modelContext.fetchCount(descriptor)) ?? 0
        guard existingCount == 0 else { return }

        for weekday in Weekday.allCases {
            modelContext.insert(DayTemplateAssignment(weekday: weekday))
        }
        try? modelContext.save()
    }

    // MARK: - Exercise Sync

    /// Brings the store's exercises in line with `catalog` when it is newer than the last one
    /// synced. Matched by id: new exercises are inserted, existing ones updated in place (so
    /// templates and history keep pointing at them), and ones the catalog dropped are retired,
    /// never deleted, because history may reference them. Running it twice changes nothing.
    @MainActor
    static func syncExerciseCatalog(_ catalog: ExerciseCatalog, modelContext: ModelContext) throws {
        guard let settings = try modelContext.fetch(FetchDescriptor<UserSettings>()).first else { return }
        guard catalog.catalogVersion > settings.exerciseCatalogVersion else { return }

        var stored = Dictionary(
            try modelContext.fetch(FetchDescriptor<Exercise>()).map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        for entry in catalog.exercises {
            guard let fields = CatalogFields(entry) else { continue }
            if let exercise = stored.removeValue(forKey: fields.id) {
                fields.apply(to: exercise)
            } else {
                modelContext.insert(fields.makeExercise())
            }
        }
        for exercise in stored.values {
            exercise.isRetired = true
        }
        settings.exerciseCatalogVersion = catalog.catalogVersion
        try modelContext.save()
    }

    /// One catalog entry, validated: a real UUID and at least one known primary muscle.
    private struct CatalogFields {
        let id: UUID
        let name: String
        let description: String
        let instructions: [String]
        let equipment: [String]
        let primaryMuscles: [MuscleGroup]
        let secondaryMuscles: [MuscleGroup]
        let difficulty: DifficultyLevel
        let mediaFileName: String?

        init?(_ entry: ExerciseCatalog.Entry) {
            guard let id = UUID(uuidString: entry.id) else {
                print("SeedDataService: Invalid UUID for exercise '\(entry.name)', skipping")
                return nil
            }
            let primary = entry.primaryMuscles.compactMap { MuscleGroup(rawValue: $0) }
            guard !primary.isEmpty else {
                print("SeedDataService: No valid primary muscles for '\(entry.name)', skipping")
                return nil
            }
            self.id = id
            name = entry.name
            description = entry.description
            instructions = entry.instructions
            equipment = entry.equipment
            primaryMuscles = primary
            secondaryMuscles = entry.secondaryMuscles.compactMap { MuscleGroup(rawValue: $0) }
            difficulty = DifficultyLevel(rawValue: entry.difficultyLevel) ?? .intermediate
            mediaFileName = entry.mediaFileName
        }

        func makeExercise() -> Exercise {
            Exercise(
                id: id,
                name: name,
                description: description,
                instructions: instructions,
                equipment: equipment,
                primaryMuscles: primaryMuscles,
                secondaryMuscles: secondaryMuscles,
                difficultyLevel: difficulty,
                mediaFileName: mediaFileName
            )
        }

        func apply(to exercise: Exercise) {
            exercise.name = name
            exercise.exerciseDescription = description
            exercise.instructions = instructions
            exercise.equipment = equipment
            exercise.primaryMuscles = primaryMuscles.map(\.rawValue)
            exercise.secondaryMuscles = secondaryMuscles.map(\.rawValue)
            exercise.difficultyLevel = difficulty.rawValue
            exercise.mediaFileName = mediaFileName
            exercise.isRetired = false
        }
    }

    // MARK: - Default Settings
    
    @MainActor
    private static func seedDefaultSettings(modelContext: ModelContext) {
        let descriptor = FetchDescriptor<UserSettings>()
        let existingCount = (try? modelContext.fetchCount(descriptor)) ?? 0
        guard existingCount == 0 else { return }
        
        let settings = UserSettings()
        settings.unit = Locale.current.measurementSystem == .us ? .lbs : .kg
        modelContext.insert(settings)
        try? modelContext.save()
    }
    
    // MARK: - Sample Templates
    
    @MainActor
    private static func seedSampleTemplates(modelContext: ModelContext) {
        let descriptor = FetchDescriptor<WorkoutTemplate>(
            predicate: #Predicate { $0.draftKindRaw == nil }
        )
        let existingCount = (try? modelContext.fetchCount(descriptor)) ?? 0
        guard existingCount == 0 else { return }
        
        // Look up exercises by name to build the template.
        // Names MUST exactly match entries in shared/exercises.json.
        // Weights are sensible beginner starting points in kg; the user will
        // adjust them on their first session.
        let seedEntries: [(name: String, sets: Int, reps: Int, weight: Double)] = [
            ("Barbell Bench Press",      4, 8,  40),  // Olympic bar + small plates
            ("Incline Dumbbell Press",   4, 8,  12),  // per dumbbell
            ("Cable Chest Press",        3, 12, 15),
            ("Barbell Shoulder Press",   3, 12, 25),  // Olympic bar + light plates
            ("Dumbbell Raise",           3, 12, 5),   // lateral raise — keep light
            ("Dips - Triceps Version",   3, 12, 0),   // bodyweight
        ]

        let template = WorkoutTemplate(
            name: "Push Day A",
            description: "Chest, shoulders, and triceps",
            isPreBuilt: true
        )
        modelContext.insert(template)

        for (index, entry) in seedEntries.enumerated() {
            let name = entry.name
            var fetchDescriptor = FetchDescriptor<Exercise>(
                predicate: #Predicate { $0.name == name }
            )
            fetchDescriptor.fetchLimit = 1

            let exercise = try? modelContext.fetch(fetchDescriptor).first

            let templateExercise = TemplateExercise(
                order: index,
                targetSets: entry.sets,
                targetReps: entry.reps
            )
            templateExercise.targetWeight = entry.weight
            templateExercise.template = template
            templateExercise.exercise = exercise
            modelContext.insert(templateExercise)
        }
        
        try? modelContext.save()
    }
    
    // MARK: - Private
    
    /// Loads and decodes the bundled exercises.json.
    static func loadBundledCatalog() throws -> ExerciseCatalog {
        guard let url = Bundle.main.url(forResource: "exercises", withExtension: "json") else {
            throw SeedError.fileNotFound
        }
        return try JSONDecoder().decode(ExerciseCatalog.self, from: Data(contentsOf: url))
    }

    // MARK: - Errors
    
    enum SeedError: Error, LocalizedError {
        case fileNotFound
        
        var errorDescription: String? {
            switch self {
            case .fileNotFound:
                return "exercises.json not found in app bundle"
            }
        }
    }
}
