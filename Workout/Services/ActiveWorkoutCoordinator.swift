// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  ActiveWorkoutCoordinator.swift
//  Workout
//
//  App-level coordinator for an active workout session. Lives above TabView so
//  the workout state persists across tab switches and can be surfaced both
//  full-screen and as a tab bar bottom accessory.
//

import Foundation
import SwiftData

@Observable
final class ActiveWorkoutCoordinator {
    /// Non-nil while a workout is in progress (running or finished, pre-save).
    var viewModel: ActiveWorkoutViewModel?

    /// True when the full-screen workout view should be presented. False when
    /// the workout is minimized to the tab bar accessory.
    var isPresented: Bool = false

    var isActive: Bool { viewModel != nil }

    /// A workout the app was closed in the middle of, too long ago to reopen without asking.
    private(set) var unfinishedWorkout: ActiveWorkoutViewModel?

    /// How long after its last set a workout reopens without asking. UI tests shorten it.
    private static var resumeWithoutAskingFor: TimeInterval {
        ProcessInfo.processInfo.environment["UITEST_RESUME_WITHIN"].flatMap(Double.init) ?? 4 * 60 * 60
    }

    func start(template: WorkoutTemplate, modelContext: ModelContext) {
        let vm = ActiveWorkoutViewModel(template: template, modelContext: modelContext)
        vm.startWorkout()
        viewModel = vm
        isPresented = true
    }

    /// On launch: goes back into the workout the app was closed in the middle of, or, if its last
    /// set was hours ago, sets `unfinishedWorkout` so the user is asked.
    func restoreUnfinishedWorkout(modelContext: ModelContext, now: Date = Date()) {
        guard !isActive, unfinishedWorkout == nil,
              let workout = ActiveWorkoutViewModel.unfinished(in: modelContext) else { return }
        if now.timeIntervalSince(workout.lastActivity) < Self.resumeWithoutAskingFor {
            viewModel = workout
            isPresented = true
        } else {
            unfinishedWorkout = workout
        }
    }

    func resumeUnfinishedWorkout() {
        viewModel = unfinishedWorkout
        unfinishedWorkout = nil
        isPresented = viewModel != nil
    }

    /// Saves the sets logged so far, as a workout that ended with the last one.
    func saveUnfinishedWorkout() {
        guard let workout = unfinishedWorkout else { return }
        workout.finishWorkout(at: workout.lastActivity)
        workout.saveWorkout()
        unfinishedWorkout = nil
    }

    func discardUnfinishedWorkout() {
        unfinishedWorkout?.discardWorkout()
        unfinishedWorkout = nil
    }

    func minimize() {
        isPresented = false
    }

    func expand() {
        guard viewModel != nil else { return }
        isPresented = true
    }

    func clear() {
        viewModel = nil
        isPresented = false
    }
}
