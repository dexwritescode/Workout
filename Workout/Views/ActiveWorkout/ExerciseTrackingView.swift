// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  ExerciseTrackingView.swift
//  Workout
//
//  Set tracking: inline weight/reps input in the sets table, rest timer banner.
//

import SwiftUI
import SwiftData

struct ExerciseTrackingView: View {
    @Bindable var completedExercise: CompletedExercise
    let templateExercise: TemplateExercise
    let modelContext: ModelContext
    let onAllSetsComplete: () -> Void

    @Environment(\.dismiss) private var dismiss

    @Query private var allSettings: [UserSettings]
    private var userUnit: WeightUnit { allSettings.first?.unit ?? .kg }

    /// A row's weight (in the user's unit) and reps.
    private struct SetValues { var weight: Double; var reps: Double }

    /// What was typed into rows that aren't logged yet, by row. Kept until the row is logged.
    @State private var drafts: [Int: SetValues] = [:]
    /// The row whose fields are open, if any.
    @State private var editingRow: Int?
    @State private var showRestTimer = false
    @State private var restTimerEndDate: Date?
    @State private var extraSets: Int = 0
    @State private var lastSession: (date: Date, sets: [(weight: Double, reps: Int)])? = nil
    @State private var showPlateCalculator = false
    @FocusState private var focusedField: SetField?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private static let restTimerKey = "activeRestTimerEndDate"

    private var completedSets: [ExerciseSet] {
        completedExercise.loggedSets
    }

    /// Logged sets by row: row `i` holds set number `i + 1`. Sets can be logged in any order;
    /// they're renumbered 1…N when the workout finishes.
    private var loggedByRow: [Int: ExerciseSet] {
        Dictionary(completedSets.map { ($0.setNumber - 1, $0) }, uniquingKeysWith: { first, _ in first })
    }

    private var targetSets: Int {
        max(1, completedSets.map(\.setNumber).max() ?? 0, templateExercise.targetSets + extraSets)
    }

    private var firstUnloggedRow: Int? {
        let logged = loggedByRow
        return (0..<targetSets).first { logged[$0] == nil }
    }

    private var allSetsComplete: Bool {
        firstUnloggedRow == nil
    }

    /// The row Log Set acts on: the one being edited, else the first one not logged yet.
    private var selectedRow: Int? {
        editingRow ?? firstUnloggedRow
    }

    private var selectedRowIsLogged: Bool {
        selectedRow.map { loggedByRow[$0] != nil } ?? false
    }

    private var selectedWeight: Double {
        selectedRow.map { values(forRow: $0).weight } ?? 0
    }

    var body: some View {
        VStack(spacing: 0) {
            // Nav subtitle
            HStack(spacing: 6) {
                Text("\(completedSets.count > 0 ? completedSets.count : 1) of ^[\(targetSets) set](inflect: true)")
                    .appFont(11)
                    .foregroundStyle(AppStyle.Colors.textTertiary)
                Text("·")
                    .foregroundStyle(AppStyle.Colors.textTertiary)
                Text(completedExercise.exercise?.primaryMusclesDisplayString ?? "")
                    .appFont(11)
                    .foregroundStyle(AppStyle.Colors.textTertiary)
                Spacer()
                if allSetsComplete {
                    Text("Done")
                        .appFont(10, weight: .semibold)
                        .foregroundStyle(AppStyle.Colors.success)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(AppStyle.Colors.success.opacity(0.13))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                // This workout's own copy of the exercise: the template keeps its rest time.
                RestTimePickerField(
                    seconds: Binding(get: { templateExercise.restSeconds }, set: { templateExercise.restSeconds = $0 }),
                    defaultSeconds: allSettings.first?.defaultRestTime ?? UserSettings().defaultRestTime,
                    compact: true
                )
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)

            ScrollView {
                VStack(spacing: 16) {
                    // Exercise hero
                    if completedExercise.exercise?.mediaFileName != nil {
                        ExerciseImageView(
                            mediaFileName: completedExercise.exercise?.mediaFileName,
                            animated: true,
                            cornerRadius: AppStyle.Radius.card,
                            contentMode: .fit
                        )
                        .frame(maxWidth: .infinity)
                    }

                    // Rest timer banner
                    if showRestTimer, let endDate = restTimerEndDate {
                        RestTimerView(
                            endDate: endDate,
                            onComplete: { clearRestTimer() },
                            onSkip: { clearRestTimer() }
                        )
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    // Last session banner
                    lastSessionBanner

                    // Interactive sets table
                    setsTable

                    // All complete banner
                    if allSetsComplete && editingRow == nil {
                        allCompleteBanner
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .padding(16)
                .dismissesKeyboardOnTap()
                .animation(.easeInOut(duration: 0.3), value: showRestTimer)
                .animation(.easeInOut(duration: 0.3), value: allSetsComplete)
                .animation(.easeInOut(duration: 0.3), value: editingRow)
            }
            .scrollDismissesKeyboard(.interactively)

            // Bottom button. Outside the ScrollView, so it rides up with the keyboard and the
            // list shrinks to the space above it.
            bottomButton
        }
        // No Done bar on the number pads: tapping outside the fields or scrolling closes the
        // keyboard, and every value is already saved as it's typed.
        .onChange(of: focusedField) { _, field in
            if field == nil { editingRow = nil }
        }
        .background(AppStyle.Colors.background)
        .navigationTitle(completedExercise.exercise?.name ?? "Exercise")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                if let exercise = completedExercise.exercise {
                    NavigationLink {
                        ExerciseDetailView(exercise: exercise, showsAddToTemplate: false)
                    } label: {
                        Image(systemName: "info.circle")
                    }
                    .accessibilityLabel("Exercise info")
                    .accessibilityIdentifier("exerciseInfoButton")
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showPlateCalculator = true
                } label: {
                    Image(systemName: "scalemass")
                }
                .accessibilityLabel("Plate calculator")
                .accessibilityIdentifier("plateCalculatorButton")
                .disabled(selectedWeight <= 0)
            }
        }
        .sheet(isPresented: $showPlateCalculator) {
            PlateCalculatorView(targetWeight: selectedWeight)
        }
        .onAppear {
            restoreState()
        }
    }

    // MARK: - Last Session Banner

    @ViewBuilder
    private var lastSessionBanner: some View {
        if let info = lastSession {
            AdaptiveStack(spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: "clock.arrow.circlepath")
                        .appFont(12)
                        .foregroundStyle(AppStyle.Colors.textTertiary)
                    Text(info.date.formatted(.relative(presentation: .named)))
                        .appFont(12, weight: .medium)
                        .foregroundStyle(AppStyle.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(info.sets.map { "\(WeightUnit.number($0.weight))×\($0.reps)" }.joined(separator: "  "))
                    .appFont(12, weight: .medium, design: .monospaced)
                    .foregroundStyle(AppStyle.Colors.textSecondary)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? 3 : 1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                overloadBadge(lastWeight: info.sets.first?.weight)
                    .fixedSize()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(AppStyle.Colors.surface1)
            .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.medium))
            .overlay(
                RoundedRectangle(cornerRadius: AppStyle.Radius.medium)
                    .stroke(AppStyle.Colors.border, lineWidth: 1)
            )
            .transition(.opacity.combined(with: .move(edge: .top)))
            .animation(.easeInOut(duration: 0.2), value: selectedWeight)
        }
    }

    @ViewBuilder
    private func overloadBadge(lastWeight: Double?) -> some View {
        let weight = selectedWeight
        if let lastWeight, lastWeight > 0, weight > 0, !selectedRowIsLogged {
            let delta = weight - lastWeight
            let isUp = delta > 0.001
            let isDown = delta < -0.001
            let label = isUp
                ? "+\(userUnit.formatted(abs(delta)))"
                : isDown ? "−\(userUnit.formatted(abs(delta)))" : "Same"
            let color: Color = isUp ? AppStyle.Colors.success : isDown ? AppStyle.Colors.error : AppStyle.Colors.textTertiary
            let icon = isUp ? "arrow.up" : isDown ? "arrow.down" : "equal"

            HStack(spacing: 3) {
                Image(systemName: icon)
                    .appFont(9, weight: .bold)
                Text(label)
                    .appFont(11, weight: .bold)
            }
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(color.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
    }

    // MARK: - Rest Timer

    private func clearRestTimer() {
        showRestTimer = false
        restTimerEndDate = nil
        UserDefaults.standard.removeObject(forKey: Self.restTimerKey)
    }

    // MARK: - Sets Table

    private func deleteSwipeButton(action: @escaping () -> Void) -> some View {
        Button(role: .destructive, action: action) {
            Label("Delete", systemImage: "trash")
        }
        .tint(.red)
    }

    private var setsTable: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Sets — \(completedSets.count)/\(targetSets)")
                    .sectionHeader()
                    .accessibilityIdentifier("setsHeader")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, 10)

            SetsListCard(rowCount: targetSets, unit: userUnit, rowContent: { i in
                setRow(i)
            }, onAddSet: addSet)
        }
    }

    // MARK: - Rows

    /// Row `i` of the sets table, in whichever state it's in: being edited, logged, the row
    /// Log Set will log next, or another row not logged yet. Every row can be tapped to edit.
    @ViewBuilder
    private func setRow(_ i: Int) -> some View {
        let logged = loggedByRow[i]

        if editingRow == i {
            SetsListRow(
                index: i, badge: .current, unit: userUnit,
                weight: .field(logged.map(weightBinding) ?? draftBinding(i, \.weight)),
                reps: .field(logged.map(repsBinding) ?? draftBinding(i, \.reps)),
                focus: $focusedField, weightID: "setWeightInput", repsID: "setRepsInput"
            )
            .background(AppStyle.Colors.brand.opacity(0.05))
        } else if let s = logged {
            // A Button here never fires inside the List, so use a tap gesture.
            SetsListRow(
                index: i, badge: .done, unit: userUnit,
                weight: .plain(s.weight(in: userUnit)), reps: .plain(Double(s.reps))
            )
            .contentShape(Rectangle())
            .onTapGesture { beginEditing(i, .weight) }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { beginEditing(i, .weight) }
            .accessibilityIdentifier("completedSetRow")
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                deleteSwipeButton { unlog(s, row: i) }
            }
        } else if i == selectedRow {
            let v = values(forRow: i)
            SetsListRow(
                index: i, badge: .current, unit: userUnit,
                weight: .boxed(v.weight, onTap: { beginEditing(i, .weight) }),
                reps: .boxed(v.reps, onTap: { beginEditing(i, .reps) }),
                weightID: "currentSetWeight", repsID: "currentSetReps"
            )
            .background(AppStyle.Colors.brand.opacity(0.04))
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                deleteSwipeButton { deleteExtraRow() }
            }
        } else {
            let v = values(forRow: i)
            SetsListRow(
                index: i, badge: .upcoming, unit: userUnit,
                weight: .plain(v.weight, dimmed: true), reps: .plain(v.reps, dimmed: true)
            )
            .contentShape(Rectangle())
            .onTapGesture { beginEditing(i, .weight) }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { beginEditing(i, .weight) }
            .accessibilityIdentifier("futureSetRow")
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                deleteSwipeButton { deleteExtraRow() }
            }
        }
    }

    /// Row `i`'s values: its logged set's, what was typed into it, or a default. The default is
    /// the template's plan for that set, else the row above's values (so typing into one row
    /// carries down to the unplanned rows below it), else last session's first set.
    private func values(forRow i: Int) -> SetValues {
        if let s = loggedByRow[i] { return SetValues(weight: s.weight(in: userUnit), reps: Double(s.reps)) }
        if let d = drafts[i] { return d }
        let planned = plannedValues(forSetIndex: i)
        let above: SetValues? = i > 0
            ? values(forRow: i - 1)
            : lastSession?.sets.first.map { SetValues(weight: $0.weight, reps: Double($0.reps)) }
        return SetValues(
            weight: planned.weight > 0 ? planned.weight : above?.weight ?? 0,
            reps: planned.reps > 0 ? Double(planned.reps) : above?.reps ?? 10
        )
    }

    /// A logged set's weight, edited in place.
    private func weightBinding(_ s: ExerciseSet) -> Binding<Double> {
        Binding(get: { s.weight(in: userUnit) }, set: { setValue(s.setNumber - 1, \.weight, to: $0) })
    }

    /// A logged set's reps, edited in place.
    private func repsBinding(_ s: ExerciseSet) -> Binding<Double> {
        Binding(get: { Double(s.reps) }, set: { setValue(s.setNumber - 1, \.reps, to: $0) })
    }

    /// A value of a row that isn't logged yet; typing into it saves a draft for that row.
    private func draftBinding(_ i: Int, _ key: WritableKeyPath<SetValues, Double>) -> Binding<Double> {
        Binding(
            get: { values(forRow: i)[keyPath: key] },
            set: { setValue(i, key, to: $0) }
        )
    }

    /// Sets row `i`'s value and carries it down, like the template editor: the unlogged rows
    /// below that had the same value take the new one, up to the first row that differs or is
    /// logged.
    private func setValue(_ i: Int, _ key: WritableKeyPath<SetValues, Double>, to new: Double) {
        let old = values(forRow: i)[keyPath: key]
        let logged = loggedByRow
        // Read the rows below before changing row `i`: unplanned rows take their values from it.
        var below: [(row: Int, values: SetValues)] = []
        for j in (i + 1)..<max(i + 1, targetSets) {
            let v = values(forRow: j)
            guard logged[j] == nil, abs(v[keyPath: key] - old) < 0.001 else { break }
            below.append((j, v))
        }

        if let s = logged[i] {
            if key == \SetValues.weight {
                s.weight = new
                s.weightUnit = userUnit.rawValue
            } else {
                s.reps = Int(new)
            }
        } else {
            var v = values(forRow: i)
            v[keyPath: key] = new
            drafts[i] = v
        }
        for var row in below {
            row.values[keyPath: key] = new
            drafts[row.row] = row.values
        }
    }

    // MARK: - All Complete

    private var allCompleteBanner: some View {
        VStack(spacing: 8) {
            Text("All sets complete!")
                .appFont(16, weight: .bold)
                .foregroundStyle(AppStyle.Colors.success)
            Text("Head back to continue your workout.")
                .appFont(14)
                .foregroundStyle(AppStyle.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(AppStyle.Colors.success.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                .stroke(AppStyle.Colors.success.opacity(0.15), lineWidth: 1)
        )
    }

    // MARK: - Bottom Button

    @ViewBuilder
    private var bottomButton: some View {
        if !allSetsComplete || editingRow != nil {
            let enabled = selectedRowIsLogged || selectedWeight > 0
            Button {
                logSelectedSet()
            } label: {
                Text("Log Set")
                    .appFont(16, weight: .bold)
            }
            .buttonStyle(PrimaryActionButtonStyle(color: enabled ? AppStyle.Colors.brand : AppStyle.Colors.surface3))
            .disabled(!enabled)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        } else {
            Button {
                dismiss()
            } label: {
                Text("Done")
                    .appFont(16, weight: .bold)
            }
            .buttonStyle(PrimaryActionButtonStyle(color: AppStyle.Colors.success))
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }

    // MARK: - Editing

    /// Opens row `i`'s fields with the keyboard on the tapped value.
    private func beginEditing(_ i: Int, _ field: SetField) {
        editingRow = i
        focusedField = field
    }

    /// Adds a row that copies the last one.
    private func addSet() {
        let row = targetSets
        drafts[row] = values(forRow: row - 1)
        extraSets = row + 1 - templateExercise.targetSets
    }

    private func deleteExtraRow() {
        guard targetSets > max(1, completedSets.map(\.setNumber).max() ?? 0) else { return }
        extraSets -= 1
        if let row = editingRow, row >= targetSets {
            editingRow = nil
            focusedField = nil
        }
        drafts = drafts.filter { $0.key < targetSets }
    }

    /// Un-logs a set. Its row stays, holding the set's values, so the rows below keep their
    /// numbers.
    private func unlog(_ set: ExerciseSet, row i: Int) {
        drafts[i] = SetValues(weight: set.weight(in: userUnit), reps: Double(set.reps))
        if editingRow == i {
            editingRow = nil
            focusedField = nil
        }
        completedExercise.sets.removeAll { $0 === set }
        modelContext.delete(set)
    }

    // MARK: - Actions

    /// Logs the selected row as complete. An already-logged row's edits were saved as they were
    /// typed, so for one of those this just closes the keyboard, with no new rest timer.
    private func logSelectedSet() {
        guard let i = selectedRow else { return }
        let alreadyLogged = loggedByRow[i] != nil
        let v = values(forRow: i)
        editingRow = nil
        focusedField = nil
        guard !alreadyLogged else { return }

        let newSet = ExerciseSet(
            setNumber: i + 1,
            weight: v.weight,
            reps: Int(v.reps),
            isCompleted: true,
            rpe: nil
        )
        newSet.weightUnit = userUnit.rawValue
        newSet.completedAt = Date()
        newSet.completedExercise = completedExercise
        modelContext.insert(newSet)
        completedExercise.sets.append(newSet)
        try? modelContext.save()
        drafts[i] = nil

        if allSetsComplete {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            clearRestTimer()
            onAllSetsComplete()
        } else {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            let restDuration = templateExercise.restSeconds > 0
                ? templateExercise.restSeconds
                : (allSettings.first?.defaultRestTime ?? UserSettings().defaultRestTime)
            let endDate = Date().addingTimeInterval(Double(restDuration))
            restTimerEndDate = endDate
            showRestTimer = true
            UserDefaults.standard.set(endDate.timeIntervalSince1970, forKey: Self.restTimerKey)
        }
    }

    // MARK: - State Restoration

    private func plannedValues(forSetIndex index: Int) -> (weight: Double, reps: Int) {
        let targets = templateExercise.setTargets.sorted { $0.order < $1.order }
        if index < targets.count, targets[index].targetWeight > 0 {
            let converted = targets[index].storedTargetWeightUnit.convert(targets[index].targetWeight, to: userUnit)
            return (converted, targets[index].targetReps)
        }
        let converted = templateExercise.storedTargetWeightUnit.convert(templateExercise.targetWeight, to: userUnit)
        return (converted, templateExercise.targetReps)
    }

    private func loadLastSession() {
        guard let exercise = completedExercise.exercise else { return }
        let exerciseID = exercise.id
        let currentSessionID = completedExercise.session?.id

        do {
            let all = try modelContext.fetch(FetchDescriptor<CompletedExercise>())
            let previous = all
                .filter { ce in
                    ce.exercise?.id == exerciseID &&
                    ce.session?.isCompleted == true &&
                    (currentSessionID == nil || ce.session?.id != currentSessionID)
                }
                .sorted { ($0.session?.startTime ?? .distantPast) > ($1.session?.startTime ?? .distantPast) }

            guard let last = previous.first, let date = last.session?.startTime else { return }
            let sets = last.loggedSets
                .map { (weight: $0.weight(in: userUnit), reps: $0.reps) }
            guard !sets.isEmpty else { return }
            lastSession = (date: date, sets: sets)
        } catch {}
    }

    private func restoreState() {
        loadLastSession()

        // Restore rest timer from UserDefaults
        let savedEnd = UserDefaults.standard.double(forKey: Self.restTimerKey)
        if savedEnd > 0 {
            let endDate = Date(timeIntervalSince1970: savedEnd)
            if endDate > Date() {
                restTimerEndDate = endDate
                showRestTimer = true
            } else {
                UserDefaults.standard.removeObject(forKey: Self.restTimerKey)
            }
        }
    }
}


private struct ExerciseTrackingPreview: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var data: (CompletedExercise, TemplateExercise)?

    var body: some View {
        NavigationStack {
            if let data {
                ExerciseTrackingView(
                    completedExercise: data.0,
                    templateExercise: data.1,
                    modelContext: modelContext,
                    onAllSetsComplete: {}
                )
            } else {
                ProgressView()
                    .onAppear { seedData() }
            }
        }
    }

    private func seedData() {
        let exercise = Exercise(
            name: "Barbell Bench Press",
            description: "Compound chest exercise",
            primaryMuscles: [.chest],
            secondaryMuscles: [.triceps, .shoulders]
        )
        modelContext.insert(exercise)

        let te = TemplateExercise(order: 0, targetSets: 4, targetReps: 8, restSeconds: 90)
        te.targetWeight = 80
        te.exercise = exercise
        modelContext.insert(te)

        let ce = CompletedExercise(order: 0)
        ce.exercise = exercise
        modelContext.insert(ce)

        data = (ce, te)
    }
}

#Preview {
    ExerciseTrackingPreview()
        .modelContainer(for: CompletedExercise.self, inMemory: true)
}
