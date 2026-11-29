// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  ExerciseDetailView.swift
//  Workout
//
//  Exercise detail: hero card, about, instructions with step indicators.
//

import SwiftData
import SwiftUI

struct ExerciseDetailView: View {
    let exercise: Exercise
    /// False when opened from an active workout, where adding to a template is off-task.
    var showsAddToTemplate: Bool = true

    @Environment(\.modelContext) private var modelContext
    @State private var showContent = false
    @State private var showTemplatePicker = false
    @State private var addedToTemplate: String?
    @State private var hideAddedConfirmation: Task<Void, Never>?

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                // Hero card
                heroCard
                    .padding(.bottom, 4)

                // About
                aboutSection

                // Instructions
                instructionsSection

                if showsAddToTemplate {
                    addToTemplateButton
                }
            }
            .padding(16)
        }
        .overlay(alignment: .bottom) {
            if let addedToTemplate {
                Text("Added to \(addedToTemplate)")
                    .appFont(14, weight: .semibold)
                    .foregroundStyle(AppStyle.Colors.text)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(AppStyle.Colors.surface2, in: Capsule())
                    .overlay(Capsule().stroke(AppStyle.Colors.border, lineWidth: 1))
                    .padding(.bottom, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .accessibilityIdentifier("addedToTemplateConfirmation")
            }
        }
        .sheet(isPresented: $showTemplatePicker) {
            TemplatePickerView(pickTitle: "Add to Template", onSelect: { template in
                add(to: template)
            })
        }
        .background(AppStyle.Colors.background)
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    ExerciseHistoryView(exercise: exercise)
                } label: {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                }
                .accessibilityLabel("Exercise history")
                .accessibilityIdentifier("exerciseHistoryButton")
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.3)) {
                showContent = true
            }
        }
    }

    // MARK: - Hero Card

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            if exercise.mediaFileName != nil {
                ExerciseImageView(
                    mediaFileName: exercise.mediaFileName,
                    animated: true,
                    cornerRadius: 0,
                    contentMode: .fit
                )
                .frame(maxWidth: .infinity)
            }

            HStack(spacing: 16) {
                if exercise.mediaFileName == nil {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(AppStyle.Colors.brand.opacity(0.1))
                        .frame(width: 60, height: 60)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(AppStyle.Colors.brand.opacity(0.2), lineWidth: 1)
                        )
                        .overlay(
                            Image(systemName: "dumbbell")
                                .appFont(24)
                                .foregroundStyle(AppStyle.Colors.brand)
                        )
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text(exercise.difficulty.rawValue)
                            .appFont(10, weight: .semibold)
                            .foregroundStyle(AppStyle.difficultyColor(exercise.difficulty))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(AppStyle.difficultyColor(exercise.difficulty).opacity(0.13))
                            .clipShape(RoundedRectangle(cornerRadius: 6))

                        Text(exercise.primaryMusclesDisplayString)
                            .appFont(10, weight: .semibold)
                            .foregroundStyle(AppStyle.Colors.textSecondary)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(AppStyle.Colors.textSecondary.opacity(0.13))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }

                    Text(exercise.equipmentDisplayString)
                        .appFont(14)
                        .foregroundStyle(AppStyle.Colors.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        }
        .background(AppStyle.Colors.surface1)
        .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.large))
        .overlay(
            RoundedRectangle(cornerRadius: AppStyle.Radius.large)
                .stroke(AppStyle.Colors.border, lineWidth: 1)
        )
    }

    // MARK: - About

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("About")
                .sectionHeader()

            Text(exercise.exerciseDescription)
                .appFont(15)
                .foregroundStyle(AppStyle.Colors.text)
                .lineSpacing(4)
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

    // MARK: - Instructions

    private var instructionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How to perform")
                .sectionHeader()

            if exercise.instructions.isEmpty {
                Text("No instructions available.")
                    .appFont(14)
                    .foregroundStyle(AppStyle.Colors.textTertiary)
            } else {
                ForEach(Array(exercise.instructions.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 12) {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(AppStyle.Colors.brand.opacity(0.1))
                            .frame(width: 24, height: 24)
                            .overlay(
                                Text("\(index + 1)")
                                    .appFont(11, weight: .bold)
                                    .foregroundStyle(AppStyle.Colors.brand)
                            )

                        Text(step)
                            .appFont(15)
                            .foregroundStyle(AppStyle.Colors.text)
                            .lineSpacing(3)
                            .padding(.top, 2)
                    }
                    .opacity(showContent ? 1 : 0)
                    .offset(x: showContent ? 0 : -10)
                    .animation(.easeInOut(duration: 0.3).delay(Double(index) * 0.05), value: showContent)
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

    // MARK: - Add to Template

    /// Appends this exercise to the end of `template` with the editor's defaults (3 × 10, no
    /// rest override), then shows a brief confirmation.
    private func add(to template: WorkoutTemplate) {
        let te = TemplateExercise(order: template.nextExerciseOrder, targetSets: 3, targetReps: 10, restSeconds: 0)
        te.exercise = exercise
        te.template = template
        modelContext.insert(te)
        UINotificationFeedbackGenerator().notificationOccurred(.success)

        withAnimation(.easeInOut(duration: 0.25)) { addedToTemplate = template.name }
        // Restart the 2 s timer on every add, so a quick second add gets its full 2 s.
        hideAddedConfirmation?.cancel()
        hideAddedConfirmation = Task {
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.25)) { addedToTemplate = nil }
        }
    }

    private var addToTemplateButton: some View {
        Button {
            showTemplatePicker = true
        } label: {
            Text("+ Add to Template")
                .appFont(16, weight: .bold)
                .foregroundStyle(AppStyle.Colors.brand)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(AppStyle.Colors.brand.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
                .overlay(
                    RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                        .stroke(AppStyle.Colors.brand.opacity(0.25), lineWidth: 1)
                )
        }
    }
}

#Preview {
    NavigationStack {
        ExerciseDetailView(exercise: Exercise(
            name: "Barbell Bench Press",
            description: "A compound chest exercise performed lying on a flat bench, pressing a barbell from chest to full arm extension.",
            instructions: [
                "Lie flat on a bench with feet firmly on the ground",
                "Grip the barbell slightly wider than shoulder width",
                "Unrack the bar and hold it above your chest with arms extended",
                "Lower the bar to your mid-chest in a controlled manner",
                "Press the bar back up to the starting position",
                "Keep your shoulder blades retracted throughout the movement"
            ],
            equipment: ["Barbell", "Flat Bench"],
            primaryMuscles: [.chest],
            secondaryMuscles: [.triceps, .shoulders],
            difficultyLevel: .intermediate
        ))
    }
}
