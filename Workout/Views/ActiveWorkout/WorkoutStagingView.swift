// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  WorkoutStagingView.swift
//  Workout
//
//  Unified workout-starting flow: today's scheduled template (or a blank plan), load a template,
//  edit freely, start — all against the single draft WorkoutTemplate.
//

import SwiftUI
import SwiftData

struct WorkoutStagingView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(ActiveWorkoutCoordinator.self) private var coordinator

    @Query private var dayAssignments: [DayTemplateAssignment]
    @Query(
        filter: #Predicate<WorkoutSession> { $0.isCompleted },
        sort: \WorkoutSession.startTime,
        order: .reverse
    ) private var completedSessions: [WorkoutSession]

    @State private var draft: WorkoutTemplate?
    @State private var isDirty = false
    @State private var showTemplateEntry = false
    @State private var showAddExercise = false
    @State private var exerciseToEdit: TemplateExercise?
    @State private var pendingTemplateLoad: WorkoutTemplate?

    private var todaysAssignment: DayTemplateAssignment? {
        let today = Weekday.today.rawValue
        return dayAssignments.first { $0.weekday == today }
    }

    /// Today's scheduled workout, once it has been saved today with at least one logged set.
    /// After that the template isn't loaded again and the blank plan says it's done. Any other
    /// workout today (freeform, another template, nothing logged) leaves the schedule alone.
    private var todaysCompletedSession: WorkoutSession? {
        guard let scheduledID = todaysAssignment?.template?.id else { return nil }
        return completedSessions.first {
            Calendar.current.isDateInToday($0.startTime)
                && $0.template?.id == scheduledID
                && !$0.loggedSets.isEmpty
        }
    }

    private var sortedExercises: [TemplateExercise] {
        draft?.exercises.sorted { $0.order < $1.order } ?? []
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 20) {
                    if sortedExercises.isEmpty {
                        emptyState
                            .padding(.horizontal, 16)
                            .transition(.opacity)
                    } else {
                        workoutPreview
                            .padding(.horizontal, 16)
                            .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    }
                }
                .padding(.top, 16)
            }
            .background(AppStyle.Colors.background)

            if !sortedExercises.isEmpty && !coordinator.isActive {
                Button {
                    startWorkout()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "play.fill")
                            .appFont(15)
                        Text("Start Workout")
                    }
                }
                .buttonStyle(PrimaryActionButtonStyle())
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
        .background(AppStyle.Colors.background)
        .navigationTitle("Workout")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    WorkoutSettingsView()
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("Workout Settings")
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showTemplateEntry = true
                } label: {
                    Image(systemName: "list.bullet.rectangle")
                }
                .accessibilityLabel("Templates")
            }
        }
        .onAppear {
            let draft = WorkoutTemplate.stagingTemplate(kind: .workoutStaging, in: modelContext)
            self.draft = draft
            refreshIfNeeded(draft)
        }
        .onChange(of: coordinator.isActive) { _, isActive in
            // This view never leaves the hierarchy while a workout is active (it's just covered
            // full-screen or minimized to the mini-bar), so onAppear alone won't refire once the
            // workout ends — e.g. saveWorkout() clearing the draft back to empty. Re-run the same
            // on-appear logic whenever a workout finishes, is cancelled, or is discarded.
            if !isActive, let draft {
                refreshIfNeeded(draft)
            }
        }
        .sheet(isPresented: $showTemplateEntry) {
            TemplateEntryView { template in
                if sortedExercises.isEmpty {
                    draft?.loadExercises(from: template, context: modelContext)
                    isDirty = false
                } else {
                    pendingTemplateLoad = template
                }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showAddExercise) {
            ExercisePickerView { exercise in
                addExercise(exercise)
            }
        }
        .sheet(item: $exerciseToEdit) { te in
            TemplateExerciseEditorView(templateExercise: te, onSave: { isDirty = true })
        }
        .alert(
            "Load Template?",
            isPresented: Binding(
                get: { pendingTemplateLoad != nil },
                set: { if !$0 { pendingTemplateLoad = nil } }
            )
        ) {
            Button("Load", role: .destructive) {
                if let template = pendingTemplateLoad {
                    draft?.loadExercises(from: template, context: modelContext)
                    isDirty = false
                }
                pendingTemplateLoad = nil
            }
            Button("Cancel", role: .cancel) { pendingTemplateLoad = nil }
        } message: {
            Text("This replaces the current plan.")
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            if let done = todaysCompletedSession {
                Image(systemName: "checkmark.circle")
                    .appFont(AppStyle.IconSize.hero)
                    .foregroundStyle(AppStyle.Colors.success)

                VStack(spacing: 4) {
                    Text("\(done.displayName) done today")
                        .appFont(17, weight: .semibold)
                        .foregroundStyle(AppStyle.Colors.text)
                    Text("Load another template or add exercises to keep going.")
                        .appFont(15)
                        .foregroundStyle(AppStyle.Colors.textSecondary)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("doneTodayMessage")
            } else {
                Image(systemName: "calendar")
                    .appFont(AppStyle.IconSize.hero)
                    .foregroundStyle(AppStyle.Colors.textTertiary)

                Text("No template scheduled for today.")
                    .appFont(15)
                    .foregroundStyle(AppStyle.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }

            Button {
                showTemplateEntry = true
            } label: {
                Label("Load Template", systemImage: "list.bullet.rectangle")
            }
            .buttonStyle(PrimaryActionButtonStyle())

            AddExerciseButton {
                showAddExercise = true
            }
        }
        .padding(.vertical, 32)
    }

    // MARK: - Workout Preview

    private var targetMuscles: [MuscleGroup] {
        var seen = Set<MuscleGroup>()
        var result: [MuscleGroup] = []
        for te in sortedExercises {
            for muscle in te.exercise?.primaryMuscleGroups ?? [] where !seen.contains(muscle) {
                seen.insert(muscle)
                result.append(muscle)
            }
        }
        return result
    }

    private var estimatedMinutes: Int {
        let totalSets = sortedExercises.reduce(0) { $0 + $1.targetSets }
        return max(20, totalSets * 2 + sortedExercises.count * 2)
    }

    private var workoutPreview: some View {
        VStack(spacing: 16) {
            headerCard

            // Non-scrolling List (the outer ScrollView still owns scroll) purely to get native
            // .swipeActions — same delete mechanism/shape as TemplateEditorView's exercise rows.
            List {
                ForEach(sortedExercises, id: \.id) { te in
                    exerciseRow(te)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                deleteExercise(te)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            .tint(.red)
                        }
                        .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 6, trailing: 0))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollDisabled(true)
            .frame(height: CGFloat(sortedExercises.count) * 74)

            AddExerciseButton {
                showAddExercise = true
            }

        }
    }

    private var headerCard: some View {
        VStack(spacing: 6) {
            Text(draft?.name ?? "Workout")
                .appFont(22, weight: .heavy)
                .foregroundStyle(AppStyle.Colors.text)

            AdaptiveStack(horizontalAlignment: .center, spacing: 16) {
                Label("^[\(sortedExercises.count) exercise](inflect: true)", systemImage: "square.grid.2x2")
                Label("~\(estimatedMinutes) min", systemImage: "clock")
            }
            .labelStyle(.compact)
            .appFont(14)
            .foregroundStyle(AppStyle.Colors.textSecondary)

            FlowLayout(spacing: 6) {
                ForEach(targetMuscles) { muscle in
                    Text(muscle.rawValue)
                        .appFont(11, weight: .semibold)
                        .foregroundStyle(AppStyle.Colors.brand)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(AppStyle.Colors.brand.opacity(0.12))
                        .clipShape(Capsule())
                }
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(AppStyle.Colors.surface1)
        .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                .stroke(AppStyle.Colors.border, lineWidth: 1)
        )
    }

    private func exerciseRow(_ te: TemplateExercise) -> some View {
        Button {
            exerciseToEdit = te
        } label: {
            HStack(spacing: 14) {
                ExerciseImageView(
                    mediaFileName: te.exercise?.mediaFileName,
                    animated: false,
                    cornerRadius: 8
                )
                .frame(width: 44, height: 44)
                .hiddenAtAccessibilitySizes()

                VStack(alignment: .leading, spacing: 2) {
                    Text(te.exercise?.name ?? "Unknown")
                        .appFont(15, weight: .semibold)
                        .foregroundStyle(AppStyle.Colors.text)
                    Text("^[\(te.targetSets) set](inflect: true) × \(te.targetReps) reps · \(te.exercise?.primaryMusclesDisplayString ?? "")")
                        .appFont(13)
                        .foregroundStyle(AppStyle.Colors.textTertiary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .appFont(12, weight: .semibold)
                    .foregroundStyle(AppStyle.Colors.textTertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(AppStyle.Colors.surface1)
        .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.medium))
        .overlay(
            RoundedRectangle(cornerRadius: AppStyle.Radius.medium)
                .stroke(AppStyle.Colors.border, lineWidth: 1)
        )
    }

    // MARK: - Actions

    /// Populates the draft on appear: loads today's scheduled template, or clears a stale
    /// auto-load from an earlier day back to a blank plan. Never touches a plan the user loaded
    /// or edited themselves today (`autoLoadedForWeekday == nil` with exercises staged).
    private func refreshIfNeeded(_ draft: WorkoutTemplate) {
        let today = Weekday.today.rawValue
        guard draft.autoLoadedForWeekday != today else { return }

        if let assigned = todaysAssignment?.template {
            // A stale prior-day auto-load, or an empty draft, is safe to replace — unless a
            // workout was already saved today, which leaves the plan blank until tomorrow.
            if draft.autoLoadedForWeekday != nil || (draft.exercises.isEmpty && todaysCompletedSession == nil) {
                withAnimation(.easeInOut(duration: 0.3)) {
                    draft.loadExercises(from: assigned, context: modelContext)
                    draft.autoLoadedForWeekday = today
                    isDirty = false
                }
            }
        } else if draft.autoLoadedForWeekday != nil {
            // Yesterday's auto-loaded template, with nothing scheduled today → blank plan.
            withAnimation(.easeInOut(duration: 0.3)) {
                draft.clearDraft(context: modelContext)
                isDirty = false
            }
        }
    }

    private func addExercise(_ exercise: Exercise) {
        guard let draft else { return }
        let te = TemplateExercise(order: draft.nextExerciseOrder, targetSets: 3, targetReps: 10, restSeconds: 0)
        te.exercise = exercise
        te.template = draft
        modelContext.insert(te)
        isDirty = true
    }

    private func deleteExercise(_ te: TemplateExercise) {
        modelContext.delete(te)
        isDirty = true
    }

    private func startWorkout() {
        guard let draft else { return }
        coordinator.start(template: draft, modelContext: modelContext)
    }
}

#Preview {
    NavigationStack {
        WorkoutStagingView()
    }
    .environment(ActiveWorkoutCoordinator())
    .modelContainer(for: [
        MuscleRecoveryState.self,
        Exercise.self,
        WorkoutSession.self,
        UserSettings.self,
        WorkoutTemplate.self,
        DayTemplateAssignment.self
    ], inMemory: true)
}