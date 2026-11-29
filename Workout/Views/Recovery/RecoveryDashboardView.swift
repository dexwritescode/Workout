// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  RecoveryDashboardView.swift
//  Workout
//
//  Recovery tab: stats row + muscle silhouette heatmap + muscle list by group.
//

import SwiftUI
import SwiftData

struct RecoveryDashboardView: View {
    @Query(sort: \MuscleRecoveryState.muscleGroup) private var recoveryStates: [MuscleRecoveryState]

    @State private var selectedMuscle: MuscleGroup?

    private var upperBodyStates: [MuscleRecoveryState] {
        recoveryStates.filter { $0.muscle?.category == .upperBody }
            .sorted { ($0.muscle?.rawValue ?? "") < ($1.muscle?.rawValue ?? "") }
    }

    private var lowerBodyStates: [MuscleRecoveryState] {
        recoveryStates.filter { $0.muscle?.category == .lowerBody }
            .sorted { ($0.muscle?.rawValue ?? "") < ($1.muscle?.rawValue ?? "") }
    }

    private var overallRecovery: Double {
        guard !recoveryStates.isEmpty else { return 1.0 }
        let total = recoveryStates.reduce(0.0) { $0 + $1.currentRecoveryPercentage }
        return total / Double(recoveryStates.count)
    }

    /// Fits "100%" at any text size, so the column never wraps.
    @ScaledMetric(relativeTo: .subheadline) private var percentColumnWidth: CGFloat = 44

    private var daysSinceLastWorkout: Int? {
        let dates = recoveryStates.compactMap(\.lastWorkedDate)
        guard let latest = dates.max() else { return nil }
        return Calendar.current.dateComponents([.day], from: latest, to: Date()).day
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { _ in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Header
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Today")
                            .appFont(13, weight: .medium)
                            .foregroundStyle(AppStyle.Colors.textTertiary)
                            .textCase(.uppercase)
                            .tracking(0.6)
                        Text("Recovery")
                            .appFont(26, weight: .heavy)
                            .foregroundStyle(AppStyle.Colors.text)
                    }
                    .padding(.bottom, 16)

                    if recoveryStates.isEmpty {
                        emptyState
                    } else {
                        // Stats row
                        statsRow
                            .padding(.bottom, 20)

                        // Muscle silhouette heatmap
                        silhouetteSection
                            .padding(.bottom, 4)

                        // Muscle lists
                        if !upperBodyStates.isEmpty {
                            muscleGroupSection(title: "Upper Body", states: upperBodyStates)
                        }
                        if !lowerBodyStates.isEmpty {
                            muscleGroupSection(title: "Lower Body", states: lowerBodyStates)
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            .background(AppStyle.Colors.background)
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Stats Row

    private var statsRow: some View {
        AdaptiveStack(spacing: 10) {
            // Days since last workout
            VStack(alignment: .leading, spacing: 4) {
                // "—" before the first workout: "0 days" would claim one happened today.
                Text(daysSinceLastWorkout.map(String.init) ?? "—")
                    .appFont(28, weight: .black)
                    .foregroundStyle(AppStyle.Colors.text)
                Text("Days since last\nworkout")
                    .appFont(10, weight: .semibold)
                    .foregroundStyle(AppStyle.Colors.textTertiary)
                    .textCase(.uppercase)
                    .tracking(0.6)
                    .lineSpacing(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(AppStyle.Colors.surface1)
            .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
            .overlay(
                RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                    .stroke(AppStyle.Colors.border, lineWidth: 1)
            )

            // Overall recovery
            VStack(alignment: .leading, spacing: 4) {
                Text("\(Int(overallRecovery * 100))%")
                    .appFont(28, weight: .black)
                    .foregroundStyle(AppStyle.recoveryColor(overallRecovery))
                Text("Overall\nrecovery")
                    .appFont(10, weight: .semibold)
                    .foregroundStyle(AppStyle.Colors.textTertiary)
                    .textCase(.uppercase)
                    .tracking(0.6)
                    .lineSpacing(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(AppStyle.Colors.surface1)
            .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
            .overlay(
                RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                    .stroke(AppStyle.Colors.border, lineWidth: 1)
            )
        }
    }

    // MARK: - Silhouette Section

    private var silhouetteSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Body Map")
                .sectionHeader()

            MuscleSilhouetteView(
                recoveryStates: recoveryStates,
                selectedMuscle: $selectedMuscle
            )
            .padding(16)
            .background(AppStyle.Colors.surface1)
            .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
            .overlay(
                RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                    .stroke(AppStyle.Colors.border, lineWidth: 1)
            )
        }
        .padding(.bottom, 20)
    }

    // MARK: - Muscle Group Section

    private func muscleGroupSection(title: String, states: [MuscleRecoveryState]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .sectionHeader()

            VStack(spacing: 0) {
                ForEach(Array(states.enumerated()), id: \.element.muscleGroup) { index, state in
                    let pct = state.currentRecoveryPercentage
                    let pctInt = Int(pct * 100)
                    let color = AppStyle.recoveryColor(pct)
                    let statusLabel = pct >= 0.75 ? "Recovered" : pct >= 0.50 ? "Recovering" : "Fatigued"
                    let isSelected = state.muscle == selectedMuscle

                    HStack(spacing: 12) {
                        Text("\(pctInt)%")
                            .appFont(14, weight: .medium)
                            .foregroundStyle(AppStyle.Colors.textSecondary)
                            .lineLimit(1)
                            .fixedSize()
                            .frame(minWidth: percentColumnWidth, alignment: .leading)

                        VStack(alignment: .leading, spacing: 5) {
                            AdaptiveStack(spacing: 2) {
                                Text(state.muscle?.rawValue ?? state.muscleGroup)
                                    .appFont(14, weight: .medium)
                                    .foregroundStyle(AppStyle.Colors.text)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Text(statusLabel)
                                    .appFont(11, weight: .semibold)
                                    .foregroundStyle(color)
                            }

                            // Recovery bar
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(AppStyle.Colors.surface3)
                                        .frame(height: 4)
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(color)
                                        .frame(width: geo.size.width * pct, height: 4)
                                        .animation(.easeInOut(duration: 0.8), value: pct)
                                }
                            }
                            .frame(height: 4)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(
                        isSelected
                            ? AppStyle.Colors.brand.opacity(0.08)
                            : Color.clear
                    )
                    .animation(.easeInOut(duration: 0.2), value: selectedMuscle)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedMuscle = isSelected ? nil : state.muscle
                        }
                    }

                    if index < states.count - 1 {
                        AppStyle.Colors.border.frame(height: 1).padding(.leading, 64)
                    }
                }
            }
            .background(AppStyle.Colors.surface1)
            .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
            .overlay(
                RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                    .stroke(AppStyle.Colors.border, lineWidth: 1)
            )
        }
        .padding(.bottom, 20)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "heart.circle")
                .appFont(40)
                .foregroundStyle(AppStyle.Colors.textTertiary)
            Text("No Recovery Data")
                .appFont(16, weight: .semibold)
                .foregroundStyle(AppStyle.Colors.text)
            Text("Complete a workout to start tracking muscle recovery.")
                .appFont(14)
                .foregroundStyle(AppStyle.Colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

#Preview {
    NavigationStack {
        RecoveryDashboardView()
    }
    .modelContainer(for: MuscleRecoveryState.self, inMemory: true)
}
