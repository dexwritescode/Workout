// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  ContentView.swift
//  Workout
//
//  Created by Dexter Darwich on 2025-12-30.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(ActiveWorkoutCoordinator.self) private var coordinator

    var body: some View {
        @Bindable var coordinator = coordinator

        TabView {
            Tab("Workout", systemImage: "figure.strengthtraining.traditional") {
                NavigationStack {
                    WorkoutStagingView()
                }
            }

            Tab("Recovery", systemImage: "heart.circle") {
                NavigationStack {
                    RecoveryDashboardView()
                }
            }

            Tab("History", systemImage: "calendar") {
                NavigationStack {
                    WorkoutHistoryView()
                }
            }

            Tab("Exercises", systemImage: "dumbbell") {
                NavigationStack {
                    ExerciseLibraryView()
                }
            }

            Tab("Settings", systemImage: "gearshape") {
                NavigationStack {
                    SettingsView()
                }
            }
        }
        .tint(AppStyle.Colors.brand)
        .tabBarMinimizeBehavior(.onScrollDown)
        .tabViewBottomAccessory(isEnabled: coordinator.isActive && !coordinator.isPresented) {
            ActiveWorkoutMiniBar()
        }
        .fullScreenCover(isPresented: $coordinator.isPresented) {
            NavigationStack {
                ActiveWorkoutView()
            }
        }
        .alert(
            "Pick up where you left off?",
            isPresented: Binding(get: { coordinator.unfinishedWorkout != nil }, set: { _ in }),
            presenting: coordinator.unfinishedWorkout
        ) { workout in
            // The cancel role keeps iOS from adding its own Cancel button, which would do neither.
            Button("Resume", role: .cancel) { coordinator.resumeUnfinishedWorkout() }
            if workout.hasLoggedSets {
                Button("Save What I Logged") { coordinator.saveUnfinishedWorkout() }
            }
            Button("Discard", role: .destructive) { coordinator.discardUnfinishedWorkout() }
        } message: { workout in
            Text(workout.unfinishedDescription)
        }
    }
}

#Preview {
    ContentView()
        .environment(ActiveWorkoutCoordinator())
        .modelContainer(for: [
            WorkoutTemplate.self,
            MuscleRecoveryState.self,
            WorkoutSession.self,
            Exercise.self
        ], inMemory: true)
}
