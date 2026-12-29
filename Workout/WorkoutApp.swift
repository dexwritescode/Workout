// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  WorkoutApp.swift
//  Workout
//
//  Created by Dexter Darwich on 2025-12-30.
//

import SwiftUI
import SwiftData

@main
struct WorkoutApp: App {
    /// UI tests start each run from an empty in-memory store; everything else uses the file.
    private static let inMemory = CommandLine.arguments.contains("--ui-testing")

    /// A UI test that closes and reopens the app names a temporary store file to keep.
    private static let testStore = inMemory
        ? ProcessInfo.processInfo.environment["UITEST_STORE"].map { URL.temporaryDirectory.appending(path: $0) }
        : nil

    /// The opened store, or why it couldn't be opened. A store that fails to open (a failed
    /// migration, say) is left untouched on disk and the app shows `StoreErrorView`, rather than
    /// starting empty, so a later build can still open it.
    @State private var store = Result { try AppStore.makeContainer(url: WorkoutApp.testStore, inMemory: WorkoutApp.inMemory) }

    @State private var activeWorkoutCoordinator = ActiveWorkoutCoordinator()

    var body: some Scene {
        WindowGroup {
            Group {
                switch store {
                case .success(let container):
                    ContentView()
                        .environment(activeWorkoutCoordinator)
                        .onAppear {
                            SeedDataService.seedIfNeeded(modelContext: container.mainContext)
                            activeWorkoutCoordinator.restoreUnfinishedWorkout(modelContext: container.mainContext)
                        }
                        .modelContainer(container)
                case .failure(let error):
                    StoreErrorView(error: error) {
                        store = Result { try AppStore.makeContainer(url: Self.testStore, inMemory: Self.inMemory) }
                    }
                }
            }
            .preferredColorScheme(.dark)
            // Text keeps scaling up to the third accessibility size. The two largest can't fit
            // set tables and stat cards on a phone without breaking words mid-word.
            .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        }
    }
}
