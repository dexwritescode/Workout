// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  WorkoutSummaryView.swift
//  Workout
//
//  Post-workout summary: stats grid, muscles trained pills, save/discard.
//

import SwiftData
import SwiftUI

struct WorkoutSummaryView: View {
    let summary: ActiveWorkoutViewModel.WorkoutSummary
    let templateName: String
    let onSave: (String) -> Void
    let onDiscard: () -> Void

    @Query private var allSettings: [UserSettings]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private var userUnit: WeightUnit { allSettings.first?.unit ?? .kg }

    @State private var notes: String = ""
    @State private var showDiscardConfirmation = false
    @State private var showContent = false
    @State private var showNotes = false
    @FocusState private var notesFieldFocused: Bool

    var body: some View {
        // No NavigationStack — this view is presented fullScreenCover and has
        // no child navigation destinations. NavigationStack adds a UINavigationController
        // with a white UIKit background that SwiftUI modifiers cannot reach.
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    // Trophy
                    trophyIcon
                        .padding(.top, 32)
                        .padding(.bottom, 16)
                        .scaleEffect(showContent ? 1 : 0.6)
                        .opacity(showContent ? 1 : 0)

                    Text("Workout Complete!")
                        .appFont(24, weight: .heavy)
                        .foregroundStyle(AppStyle.Colors.text)
                        .padding(.bottom, 6)

                    Text(templateName)
                        .appFont(15)
                        .foregroundStyle(AppStyle.Colors.textSecondary)
                        .padding(.bottom, 28)

                    // Stats grid
                    statsGrid
                        .padding(.horizontal, 20)
                        .padding(.bottom, 24)
                        .offset(y: showContent ? 0 : 20)
                        .opacity(showContent ? 1 : 0)

                    // Muscles trained
                    if !summary.musclesWorked.isEmpty {
                        musclesSection
                            .padding(.horizontal, 20)
                            .padding(.bottom, 16)
                            .offset(y: showContent ? 0 : 20)
                            .opacity(showContent ? 1 : 0)
                    }

                    // Exercise breakdown
                    exerciseBreakdownSection
                        .padding(.horizontal, 20)
                        .padding(.bottom, 16)
                        .offset(y: showContent ? 0 : 20)
                        .opacity(showContent ? 1 : 0)

                    // Session note
                    notesSection
                        .padding(.horizontal, 20)
                        .padding(.bottom, 24)
                        .offset(y: showContent ? 0 : 20)
                        .opacity(showContent ? 1 : 0)
                        .id("notesSection")
                }
            }
            .scrollContentBackground(.hidden)
            .onChange(of: showNotes) { _, expanded in
                if expanded {
                    withAnimation {
                        proxy.scrollTo("notesSection", anchor: .bottom)
                    }
                }
            }
            } // ScrollViewReader

            // Bottom buttons
            VStack(spacing: 8) {
                Button {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    onSave(notes)
                } label: {
                    Text("Save Workout")
                }
                .buttonStyle(PrimaryActionButtonStyle())

                Button {
                    showDiscardConfirmation = true
                } label: {
                    Text("Discard")
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        // ignoresSafeArea ensures the dark bg covers the status bar area during
        // the fullScreenCover slide-up/down animation — no white edge visible.
        .background(AppStyle.Colors.background.ignoresSafeArea())
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                showContent = true
            }
        }
        .confirmationDialog(
            "Discard Workout?",
            isPresented: $showDiscardConfirmation,
            titleVisibility: .visible
        ) {
            Button("Discard Workout", role: .destructive) {
                onDiscard()
            }
            Button("Keep", role: .cancel) {}
        } message: {
            Text("This workout will be permanently deleted.")
        }
    }

    // MARK: - Trophy Icon

    private var trophyIcon: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(AppStyle.Colors.success.opacity(0.1))
                .frame(width: 80, height: 80)
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(AppStyle.Colors.success.opacity(0.25), lineWidth: 2)
                )
                .shadow(color: AppStyle.Colors.success.opacity(0.2), radius: 16)

            Image(systemName: "checkmark")
                .appFont(32, weight: .bold)
                .foregroundStyle(AppStyle.Colors.success)
        }
    }

    // MARK: - Stats Grid

    private var statsGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: dynamicTypeSize.isAccessibilitySize ? 1 : 2), spacing: 10) {
            StatTile(value: ActiveWorkoutViewModel.formatDuration(summary.duration), label: "Duration", large: true)
            StatTile(value: "\(summary.totalSets)", label: "Sets", large: true)
            StatTile(value: "\(summary.exercisesCompleted)", label: "Exercises", large: true)
            StatTile(value: userUnit.formattedVolume(WeightUnit.kg.convert(summary.totalVolume, to: userUnit)), label: "Volume", large: true)
        }
    }

    // MARK: - Muscles Trained

    private var musclesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Muscles Trained")
                .sectionHeader()

            FlowLayout(spacing: 8) {
                ForEach(summary.musclesWorked.keys.sorted(by: { $0.rawValue < $1.rawValue }), id: \.self) { muscle in
                    Text(muscle.rawValue)
                        .appFont(13, weight: .semibold)
                        .foregroundStyle(AppStyle.Colors.brand)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(AppStyle.Colors.brand.opacity(0.1))
                        .clipShape(Capsule())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppStyle.Colors.surface1)
        .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                .stroke(AppStyle.Colors.border, lineWidth: 1)
        )
    }

    // MARK: - Exercise Breakdown

    private var exerciseBreakdownSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Exercise Breakdown")
                .sectionHeader()

            ForEach(Array(summary.exerciseBreakdowns.enumerated()), id: \.offset) { index, breakdown in
                VStack(alignment: .leading, spacing: 6) {
                    Text(breakdown.name)
                        .appFont(15, weight: .semibold)
                        .foregroundStyle(AppStyle.Colors.text)

                    ForEach(breakdown.sets, id: \.setNumber) { set in
                        HStack {
                            Text("Set \(set.setNumber)")
                                .appFont(13)
                                .foregroundStyle(AppStyle.Colors.textTertiary)
                                .frame(width: 44, alignment: .leading)

                            Text("\(userUnit.display(set.weight, storedIn: set.unit)) × \(set.reps)")
                                .appFont(13)
                                .foregroundStyle(AppStyle.Colors.textSecondary)

                            Spacer()
                        }
                    }
                }
                .padding(14)
                .background(AppStyle.Colors.surface1)
                .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.medium))
                .overlay(
                    RoundedRectangle(cornerRadius: AppStyle.Radius.medium)
                        .stroke(AppStyle.Colors.border, lineWidth: 1)
                )
                .offset(y: showContent ? 0 : 30)
                .opacity(showContent ? 1 : 0)
                .animation(
                    .spring(response: 0.5, dampingFraction: 0.7).delay(Double(index) * 0.08),
                    value: showContent
                )
            }
        }
    }

    // MARK: - Session Note

    private var notesSection: some View {
        Group {
            if showNotes {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Label("Note", systemImage: "pencil")
                            .appFont(13, weight: .semibold)
                            .foregroundStyle(AppStyle.Colors.textSecondary)
                        Spacer()
                        Button("Done") {
                            showNotes = false
                            notesFieldFocused = false
                        }
                        .appFont(13, weight: .semibold)
                        .foregroundStyle(AppStyle.Colors.brand)
                    }
                    TextEditor(text: $notes)
                        .focused($notesFieldFocused)
                        .scrollContentBackground(.hidden)
                        .background(Color.clear)
                        .appFont(15)
                        .foregroundStyle(AppStyle.Colors.text)
                        .frame(minHeight: 80)
                }
                .padding(16)
                .background(AppStyle.Colors.surface1)
                .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
                .overlay(
                    RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                        .stroke(AppStyle.Colors.border, lineWidth: 1)
                )
            } else {
                Button {
                    showNotes = true
                    notesFieldFocused = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "pencil")
                            .foregroundStyle(AppStyle.Colors.textSecondary)
                        Text(notes.isEmpty ? "Add a note" : notes)
                            .appFont(15)
                            .foregroundStyle(notes.isEmpty ? AppStyle.Colors.textSecondary : AppStyle.Colors.text)
                            .lineLimit(3)
                            .multilineTextAlignment(.leading)
                        Spacer()
                        if !notes.isEmpty {
                            Image(systemName: "chevron.right")
                                .appFont(12)
                                .foregroundStyle(AppStyle.Colors.textTertiary)
                        }
                    }
                    .padding(16)
                    .contentShape(Rectangle())
                    .background(AppStyle.Colors.surface1)
                    .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
                    .overlay(
                        RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                            .stroke(AppStyle.Colors.border, lineWidth: 1)
                    )
                }
            }
        }
    }
}

#Preview {
    WorkoutSummaryView(
        summary: ActiveWorkoutViewModel.WorkoutSummary(
            duration: 2745,
            exercisesCompleted: 3,
            totalExercises: 4,
            totalSets: 10,
            totalVolume: 8500,
            exerciseBreakdowns: [
                .init(name: "Barbell Bench Press", sets: [
                    .init(setNumber: 1, weight: 100, unit: .kg, reps: 8),
                    .init(setNumber: 2, weight: 100, unit: .kg, reps: 8),
                    .init(setNumber: 3, weight: 95, unit: .kg, reps: 7),
                ]),
            ],
            musclesWorked: [
                .chest: 0.65,
                .shoulders: 0.45,
                .triceps: 0.35,
            ]
        ),
        templateName: "Push Day A",
        onSave: { _ in },
        onDiscard: {}
    )
}
