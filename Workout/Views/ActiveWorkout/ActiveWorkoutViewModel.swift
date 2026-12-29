// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  ActiveWorkoutViewModel.swift
//  Workout
//
//  Created by Dexter Darwich on 2025-12-30.
//

import Foundation
import SwiftData

/// Manages the lifecycle of an active workout session
@Observable
final class ActiveWorkoutViewModel {
    
    // MARK: - State
    
    enum WorkoutState: Equatable {
        case notStarted
        case inProgress
        case finished
    }
    
    private(set) var state: WorkoutState = .notStarted
    private(set) var session: WorkoutSession?
    private(set) var currentExerciseIndex: Int = 0
    private(set) var sessionExercises: [TemplateExercise] = []
    private(set) var adhocExercises: [TemplateExercise] = []

    let template: WorkoutTemplate?
    let sessionName: String
    private let modelContext: ModelContext

    /// Sorted exercises for the active session — always the session's own copy (see
    /// `startWorkout()`), never a live read of the template/draft's current exercises.
    var sortedExercises: [TemplateExercise] {
        sessionExercises
    }

    /// All exercises for the active session — session-local copy of template exercises
    /// plus any exercises added mid-workout. Does not mutate the template.
    var allTemplateExercises: [TemplateExercise] {
        sessionExercises + adhocExercises
    }

    // MARK: - Init

    init(template: WorkoutTemplate, modelContext: ModelContext) {
        self.template = template
        self.sessionName = template.name
        self.modelContext = modelContext
    }

    /// Picks up a session that was never finished because the app was closed. Its exercises are
    /// the unattached copies `startWorkout()` and `addExercise()` made, matched back in order.
    private init(resuming session: WorkoutSession, modelContext: ModelContext) {
        self.sessionName = session.displayName
        self.modelContext = modelContext
        self.session = session
        self.state = .inProgress

        // The plan it was started from, so saving clears it as usual. Not if it's been replaced.
        let draft = WorkoutTemplate.existingStagingTemplate(kind: .workoutStaging, in: modelContext)
        self.template = draft?.name == session.displayName && draft?.sourceTemplateID == session.template?.id ? draft : nil

        var copies = ((try? modelContext.fetch(FetchDescriptor<TemplateExercise>(predicate: #Predicate { $0.template == nil }))) ?? [])
            .sorted { $0.order < $1.order }
        for completed in sortedCompletedExercises {
            let copy: TemplateExercise
            if let match = copies.firstIndex(where: { $0.exercise?.id == completed.exercise?.id }) {
                copy = copies.remove(at: match)
            } else {
                copy = TemplateExercise(order: completed.order, targetSets: 3, targetReps: 10)
                copy.exercise = completed.exercise
                modelContext.insert(copy)
            }
            copy.order = completed.order
            sessionExercises.append(copy)
        }
        let completed = sortedCompletedExercises
        currentExerciseIndex = sessionExercises.indices.first { completed[$0].loggedSets.count < sessionExercises[$0].targetSets }
            ?? max(0, sessionExercises.count - 1)
    }

    /// The latest workout that was started but never finished or cancelled, if any.
    static func unfinished(in context: ModelContext) -> ActiveWorkoutViewModel? {
        var descriptor = FetchDescriptor<WorkoutSession>(
            predicate: #Predicate { !$0.isCompleted },
            sortBy: [SortDescriptor(\.startTime, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        guard let session = try? context.fetch(descriptor).first else { return nil }
        return ActiveWorkoutViewModel(resuming: session, modelContext: context)
    }

    /// When the last set was logged, or the workout started if none was.
    var lastActivity: Date {
        session?.loggedSets.compactMap(\.completedAt).max() ?? session?.startTime ?? Date()
    }

    var hasLoggedSets: Bool { !(session?.loggedSets.isEmpty ?? true) }

    /// "Pull Day: 7 sets logged, last one 4 hours ago."
    var unfinishedDescription: String {
        let count = session?.loggedSets.count ?? 0
        let when = lastActivity.formatted(.relative(presentation: .named))
        return count == 0
            ? "\(sessionName): started \(when), no sets logged."
            : "\(sessionName): \(count) \(count == 1 ? "set" : "sets") logged, last one \(when)."
    }

    // MARK: - Session Lifecycle
    
    /// Starts a new workout session, creating CompletedExercise entries for each template exercise
    func startWorkout() {
        let isDraftSession = template?.draftKind == .workoutStaging
        let source = template?.sourceTemplateID.flatMap { WorkoutTemplate.template(withID: $0, in: modelContext) }
        // A draft session links to the template its plan was loaded from (if any), so
        // "done today" can tell which scheduled workout was done. Never to the draft itself,
        // which is cleared and reused.
        let newSession = WorkoutSession(template: isDraftSession ? source : template)
        if isDraftSession || template == nil { newSession.sessionTitle = sessionName }
        modelContext.insert(newSession)

        // Deep-copy the template/draft's exercises into new, unattached rows (te.template = nil,
        // same convention addExercise() uses below) rather than holding live references. This
        // decouples the running session from the draft entirely — editing/loading
        // the draft while this workout is active can't corrupt what's being tracked here.
        if let template {
            sessionExercises = template.exercises
                .sorted { $0.order < $1.order }
                .map { $0.duplicated(in: modelContext) }
        }

        for templateExercise in sessionExercises {
            let completed = CompletedExercise(order: templateExercise.order)
            completed.exercise = templateExercise.exercise
            completed.session = newSession
            modelContext.insert(completed)
            newSession.completedExercises.append(completed)
        }

        if let source {
            source.lastUsedDate = Date()
            source.timesStarted += 1
        }

        session = newSession
        currentExerciseIndex = 0
        state = .inProgress
        // Saved right away, so the workout can be picked up again if the app is closed.
        try? modelContext.save()
    }
    
    /// Finishes the current workout session
    func finishWorkout(at end: Date = Date()) {
        guard let session, state == .inProgress else { return }
        session.endTime = end
        session.isCompleted = true
        for exercise in session.completedExercises { exercise.renumberLoggedSets() }
        state = .finished
    }
    
    /// Adds an exercise to the current session without modifying the template
    func addExercise(_ exercise: Exercise) {
        guard let session else { return }
        // One past the highest, not the count: deleting mid-workout leaves gaps in `order`.
        let order = (allTemplateExercises.map(\.order).max() ?? -1) + 1
        let te = TemplateExercise(order: order, targetSets: 3, targetReps: 10, restSeconds: 0)
        te.exercise = exercise
        modelContext.insert(te)
        adhocExercises.append(te)

        let ce = CompletedExercise(order: order)
        ce.exercise = exercise
        ce.session = session
        modelContext.insert(ce)
        session.completedExercises.append(ce)
    }

    /// Removes an exercise from the current session by its position in allTemplateExercises.
    /// Template exercises are removed from the session list only — the template is not modified.
    func removeExercise(at index: Int) {
        guard let session else { return }
        let sorted = sortedCompletedExercises
        guard index < sorted.count else { return }

        let ce = sorted[index]
        session.completedExercises.removeAll { $0 === ce }
        modelContext.delete(ce)

        if index < sessionExercises.count {
            // Deleted, not just dropped: a leftover copy could be matched when resuming.
            modelContext.delete(sessionExercises.remove(at: index))
        } else {
            let adhocIndex = index - sessionExercises.count
            if adhocIndex < adhocExercises.count {
                modelContext.delete(adhocExercises.remove(at: adhocIndex))
            }
        }

        for (i, c) in sortedCompletedExercises.enumerated() { c.order = i }

        let remaining = allTemplateExercises.count
        if currentExerciseIndex >= remaining { currentExerciseIndex = max(0, remaining - 1) }
    }

    /// Cancels and deletes the current workout session
    func cancelWorkout() {
        // sessionExercises/adhocExercises are the session's own independent copies (see
        // startWorkout()) — safe to delete regardless of outcome. The draft's own exercises are
        // left untouched: nothing was completed, so the staged plan should still be there to retry.
        for te in sessionExercises { modelContext.delete(te) }
        for te in adhocExercises { modelContext.delete(te) }
        adhocExercises = []
        sessionExercises = []
        guard let session else { return }
        modelContext.delete(session)
        try? modelContext.save()
        self.session = nil
        state = .notStarted
    }
    
    // MARK: - Navigation
    
    /// Moves to the next exercise in the list
    func moveToNextExercise() {
        let maxIndex = sortedExercises.count - 1
        if currentExerciseIndex < maxIndex {
            currentExerciseIndex += 1
        }
    }
    
    /// Moves to the previous exercise in the list
    func moveToPreviousExercise() {
        if currentExerciseIndex > 0 {
            currentExerciseIndex -= 1
        }
    }
    
    /// Selects a specific exercise by index
    func selectExercise(at index: Int) {
        guard index >= 0 && index < sortedExercises.count else { return }
        currentExerciseIndex = index
    }
    
    // MARK: - Set Completion
    
    /// Marks an exercise as complete and auto-advances to the next incomplete exercise
    func markExerciseComplete(at index: Int) {
        let all = allTemplateExercises
        let maxIndex = all.count - 1
        guard index + 1 <= maxIndex else { return }
        for i in (index + 1)...maxIndex {
            let te = all[i]
            let ce = sortedCompletedExercises.count > i ? sortedCompletedExercises[i] : nil
            let done = ce?.loggedSets.count ?? 0
            if done < te.targetSets {
                currentExerciseIndex = i
                return
            }
        }
        // If all after are done, stay put
    }
    
    // MARK: - Summary Stats
    
    struct WorkoutSummary {
        let duration: TimeInterval
        let exercisesCompleted: Int
        let totalExercises: Int
        let totalSets: Int
        let totalVolume: Double // weight × reps summed, in kg
        let exerciseBreakdowns: [ExerciseBreakdown]
        let musclesWorked: [MuscleGroup: Double] // muscle → fatigue delta
    }
    
    struct ExerciseBreakdown {
        let name: String
        let sets: [SetDetail]
    }
    
    struct SetDetail {
        let setNumber: Int
        let weight: Double
        let unit: WeightUnit // the unit `weight` was logged in
        let reps: Int
    }
    
    /// Computes summary stats for the finished workout
    var summary: WorkoutSummary? {
        guard let session, state == .finished else { return nil }
        
        let duration = session.duration ?? 0
        let logged = session.loggedExercises

        let breakdowns: [ExerciseBreakdown] = logged.map { ce in
            ExerciseBreakdown(
                name: ce.exercise?.name ?? "Unknown",
                sets: ce.loggedSets.map { SetDetail(setNumber: $0.setNumber, weight: $0.weight, unit: $0.storedWeightUnit, reps: $0.reps) }
            )
        }
        
        let musclesWorked = RecoveryEngine.calculateFatigueDeltas(for: session)
        
        return WorkoutSummary(
            duration: duration,
            exercisesCompleted: logged.count,
            totalExercises: session.completedExercises.count,
            totalSets: session.loggedSets.count,
            totalVolume: session.volume(in: .kg),
            exerciseBreakdowns: breakdowns,
            musclesWorked: musclesWorked
        )
    }
    
    /// Saves the workout and updates muscle recovery states
    func saveWorkout() {
        guard let session else { return }
        session.isCompleted = true
        RecoveryEngine.updateRecoveryStates(for: session, modelContext: modelContext)

        // sessionExercises/adhocExercises are independent copies with no further purpose now
        // that CompletedExercise/ExerciseSet hold the real, saved record.
        for te in sessionExercises { modelContext.delete(te) }
        for te in adhocExercises { modelContext.delete(te) }
        sessionExercises = []
        adhocExercises = []

        // The draft's own exercises are cleared only on an actual completion, so the next time
        // the staging view appears it starts from a clean slate rather than an already-used plan.
        if let template, template.draftKind == .workoutStaging {
            template.clearExercises(context: modelContext)
            template.sourceTemplateID = nil
            template.autoLoadedForWeekday = nil
        }
        // Written now: an autosave can come too late if the app is closed right after.
        try? modelContext.save()
    }

    /// Discards the workout by deleting the session
    func discardWorkout() {
        // Same reasoning as cancelWorkout(): these are independent copies, safe to delete
        // regardless of outcome, but the draft's own exercises are left untouched since nothing
        // was actually completed.
        for te in sessionExercises { modelContext.delete(te) }
        for te in adhocExercises { modelContext.delete(te) }
        adhocExercises = []
        sessionExercises = []
        guard let session else { return }
        modelContext.delete(session)
        try? modelContext.save()
        self.session = nil
    }
    
    /// Updates session notes
    func updateNotes(_ notes: String) {
        session?.notes = notes.isEmpty ? nil : notes
    }
    
    // MARK: - Helpers
    
    /// Returns the sorted completed exercises matching the template order
    var sortedCompletedExercises: [CompletedExercise] {
        session?.completedExercises.sorted { $0.order < $1.order } ?? []
    }
    
    /// Elapsed time since workout started (for use with TimelineView)
    var elapsedTime: TimeInterval {
        guard let session, state == .inProgress else { return 0 }
        return Date().timeIntervalSince(session.startTime)
    }
    
    /// Formats a time interval as MM:SS or H:MM:SS
    static func formatDuration(_ interval: TimeInterval) -> String {
        let totalSeconds = Int(interval)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
}
