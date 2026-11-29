// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  ExportService.swift
//  Workout
//
//  Created by Dexter Darwich on 2025-12-30.
//

import Foundation
import SwiftData

/// Exports workout data to JSON for backup.
struct ExportService {
    
    // MARK: - Codable Types
    
    struct ExportData: Codable {
        let exportDate: Date
        let version: Int
        let sessions: [SessionExport]
        let settings: SettingsExport?
    }
    
    struct SessionExport: Codable {
        let id: String
        let templateName: String?
        let startTime: Date
        let endTime: Date?
        let notes: String?
        let exercises: [ExerciseExport]
    }
    
    struct ExerciseExport: Codable {
        let name: String
        let order: Int
        let sets: [SetExport]
    }
    
    struct SetExport: Codable {
        let setNumber: Int
        let weight: Double
        let reps: Int
        let rpe: Int?
        let completedAt: Date?
        /// The unit `weight` was logged in. Optional so exports made before it existed still
        /// import (as kg, the app's only unit back then).
        var weightUnit: String? = nil
    }
    
    struct SettingsExport: Codable {
        let weightUnit: String
        let defaultRestTime: Int
    }
    
    // MARK: - Export
    
    /// Exports all completed workout sessions and settings to JSON Data.
    static func exportAll(modelContext: ModelContext) throws -> Data {
        // Fetch completed sessions
        var sessionDescriptor = FetchDescriptor<WorkoutSession>(
            predicate: #Predicate { $0.isCompleted },
            sortBy: [SortDescriptor(\WorkoutSession.startTime, order: .reverse)]
        )
        sessionDescriptor.fetchLimit = 1000
        let sessions = (try? modelContext.fetch(sessionDescriptor)) ?? []
        
        let sessionExports = sessions.map { session in
            let exercises = session.loggedExercises
                .map { ce in
                    ExerciseExport(
                        name: ce.exercise?.name ?? "Unknown",
                        order: ce.order,
                        sets: ce.loggedSets
                            .map { set in
                                SetExport(
                                    setNumber: set.setNumber,
                                    weight: set.weight,
                                    reps: set.reps,
                                    rpe: set.rpe,
                                    completedAt: set.completedAt,
                                    weightUnit: set.storedWeightUnit.rawValue
                                )
                            }
                    )
                }
            
            return SessionExport(
                id: session.id.uuidString,
                templateName: session.displayName,
                startTime: session.startTime,
                endTime: session.endTime,
                notes: session.notes,
                exercises: exercises
            )
        }
        
        // Fetch settings
        let settingsDescriptor = FetchDescriptor<UserSettings>()
        let userSettings = try? modelContext.fetch(settingsDescriptor).first
        let settingsExport = userSettings.map { s in
            SettingsExport(
                weightUnit: s.weightUnit,
                defaultRestTime: s.defaultRestTime
            )
        }
        
        let exportData = ExportData(
            exportDate: Date(),
            version: 1,
            sessions: sessionExports,
            settings: settingsExport
        )
        
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(exportData)
    }
    
    /// Returns a temporary file URL for sharing the export.
    static func exportToFile(modelContext: ModelContext) throws -> URL {
        let data = try exportAll(modelContext: modelContext)
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let fileName = "workout-export-\(dateFormatter.string(from: Date())).json"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        try data.write(to: url)
        return url
    }
}
