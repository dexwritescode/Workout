// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  AppSchema.swift
//  Workout
//

import Foundation
import SwiftData

enum SchemaV1: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 4, 0)
    static var models: [any PersistentModel.Type] {
        [
            Exercise.self,
            TemplateSet.self,
            TemplateExercise.self,
            WorkoutTemplate.self,
            WorkoutSession.self,
            CompletedExercise.self,
            ExerciseSet.self,
            UserSettings.self,
            MuscleRecoveryState.self,
            DayTemplateAssignment.self,
        ]
    }
}

enum WorkoutMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

enum AppStore {
    /// The app's container: the latest schema, opened through the migration plan. `url` picks
    /// the store file (tests pass a temporary one); nil uses the default location.
    static func makeContainer(url: URL? = nil, inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV1.self)
        let configuration = if let url {
            ModelConfiguration(schema: schema, url: url)
        } else {
            ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        }
        return try ModelContainer(for: schema, migrationPlan: WorkoutMigrationPlan.self, configurations: [configuration])
    }
}
