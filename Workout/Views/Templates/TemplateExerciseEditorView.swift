// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  TemplateExerciseEditorView.swift
//  Workout
//
//  Per-exercise settings within a template: per-set weight/reps and rest time.
//  Loads existing TemplateSet rows; creates new ones on save.
//

import SwiftUI
import SwiftData

struct TemplateExerciseEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var allSettings: [UserSettings]
    private var userUnit: WeightUnit { allSettings.first?.unit ?? .kg }

    let templateExercise: TemplateExercise
    let onSave: () -> Void

    struct SetRow: Identifiable, Equatable {
        let id = UUID()
        var weight: Double
        /// The unit `weight` is in: the planned set's stored unit until it's edited, then the
        /// user's unit. Kept per row so an untouched row saves back exactly as it was.
        var unit: WeightUnit
        var reps: Int
    }

    @State private var setRows: [SetRow]
    @State private var restSeconds: Int

    private var globalDefaultRestSeconds: Int {
        allSettings.first?.defaultRestTime ?? 90
    }

    init(templateExercise: TemplateExercise, onSave: @escaping () -> Void = {}) {
        self.templateExercise = templateExercise
        self.onSave = onSave
        _restSeconds = State(initialValue: templateExercise.restSeconds)

        let rows: [SetRow]
        if templateExercise.setTargets.isEmpty {
            rows = (0..<max(1, templateExercise.targetSets)).map { _ in
                SetRow(weight: templateExercise.targetWeight, unit: templateExercise.storedTargetWeightUnit, reps: templateExercise.targetReps)
            }
        } else {
            rows = templateExercise.setTargets
                .sorted { $0.order < $1.order }
                .map { SetRow(weight: $0.targetWeight, unit: $0.storedTargetWeightUnit, reps: $0.targetReps) }
        }
        _setRows = State(initialValue: rows)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    heroImage

                    exerciseHeader

                    setsSection

                    restSection
                }
                .padding(16)
                .dismissesKeyboardOnTap()
            }
            .scrollDismissesKeyboard(.interactively)
            .background(AppStyle.Colors.background)
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: setRows) { oldRows, newRows in
                // Find which index changed and cascade independently per field
                for i in oldRows.indices where i < newRows.count {
                    let old = oldRows[i]; let new = newRows[i]
                    // Compare in kg: rows can hold different units.
                    let oldKg = old.unit.convert(old.weight, to: .kg)
                    if abs(new.unit.convert(new.weight, to: .kg) - oldKg) > 0.001 {
                        for j in (i + 1)..<setRows.count {
                            if abs(setRows[j].unit.convert(setRows[j].weight, to: .kg) - oldKg) < 0.001 {
                                setRows[j].weight = new.weight
                                setRows[j].unit = new.unit
                            } else { break }
                        }
                    }
                    if new.reps != old.reps {
                        for j in (i + 1)..<setRows.count {
                            if setRows[j].reps == old.reps { setRows[j].reps = new.reps } else { break }
                        }
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(AppStyle.Colors.textSecondary)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Done") {
                        save()
                        onSave()
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .disabled(setRows.isEmpty)
                }
            }
        }
    }

    // MARK: - Hero Image

    @ViewBuilder
    private var heroImage: some View {
        if templateExercise.exercise?.mediaFileName != nil {
            ExerciseImageView(
                mediaFileName: templateExercise.exercise?.mediaFileName,
                animated: true,
                cornerRadius: AppStyle.Radius.card,
                contentMode: .fit
            )
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Exercise Header

    private var exerciseHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(templateExercise.exercise?.name ?? "Exercise")
                .appFont(18, weight: .bold)
                .foregroundStyle(AppStyle.Colors.text)

            if let exercise = templateExercise.exercise {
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
        .padding(16)
        .background(AppStyle.Colors.surface1)
        .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                .stroke(AppStyle.Colors.border, lineWidth: 1)
        )
    }

    // MARK: - Sets Section

    private var setsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Sets").sectionHeader()
                .accessibilityIdentifier("templateSetsHeader")

            SetsListCard(rowCount: setRows.count, unit: userUnit, rowContent: { idx in
                setRowView(idx: idx)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        if setRows.count > 1 {
                            Button(role: .destructive) {
                                setRows.remove(at: idx)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            .tint(.red)
                        }
                    }
            }, onAddSet: {
                let last = setRows.last
                setRows.append(SetRow(weight: last?.weight ?? 0, unit: last?.unit ?? userUnit, reps: last?.reps ?? 10))
            })
        }
    }

    private func setRowView(idx: Int) -> some View {
        SetsListRow(
            index: idx, badge: .current, unit: userUnit,
            // Shown and typed in the user's unit; a typed value is stored in that unit.
            weight: .field(Binding(
                get: { setRows[idx].unit.convert(setRows[idx].weight, to: userUnit) },
                set: { setRows[idx].weight = $0; setRows[idx].unit = userUnit }
            )),
            reps: .field(Binding(get: { Double(setRows[idx].reps) }, set: { setRows[idx].reps = Int($0) })),
            weightID: "templateSetWeightField"
        )
    }

    // MARK: - Rest Section

    private var restSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Rest Between Sets").sectionHeader()

            RestTimePickerField(seconds: $restSeconds, defaultSeconds: globalDefaultRestSeconds)
                .frame(width: 140)
        }
    }

    // MARK: - Save

    private func save() {
        for existing in templateExercise.setTargets {
            modelContext.delete(existing)
        }

        for (idx, row) in setRows.enumerated() {
            let ts = TemplateSet(order: idx, targetWeight: row.weight, targetReps: row.reps)
            ts.targetWeightUnit = row.unit.rawValue
            ts.templateExercise = templateExercise
            modelContext.insert(ts)
        }

        templateExercise.targetSets   = setRows.count
        templateExercise.targetReps   = setRows.first?.reps ?? 10
        templateExercise.targetWeight = setRows.first?.weight ?? 0
        templateExercise.targetWeightUnit = (setRows.first?.unit ?? userUnit).rawValue
        templateExercise.restSeconds  = restSeconds
    }
}
