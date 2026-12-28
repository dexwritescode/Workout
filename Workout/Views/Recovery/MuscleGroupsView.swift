// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  MuscleGroupsView.swift
//  Workout
//
//  Recovery → Muscle Groups: every muscle group's recovery, by upper and lower body.
//

import SwiftUI
import SwiftData

struct MuscleGroupsView: View {
    @Query(sort: \MuscleRecoveryState.muscleGroup) private var recoveryStates: [MuscleRecoveryState]

    /// Fits "100%" at any text size, so the column never wraps.
    @ScaledMetric(relativeTo: .subheadline) private var percentColumnWidth: CGFloat = 44

    private func states(in category: MuscleCategory) -> [MuscleRecoveryState] {
        recoveryStates.filter { $0.muscle?.category == category }
            .sorted { ($0.muscle?.rawValue ?? "") < ($1.muscle?.rawValue ?? "") }
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { _ in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    section(title: "Upper Body", states: states(in: .upperBody))
                    section(title: "Lower Body", states: states(in: .lowerBody))
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
            .background(AppStyle.Colors.background)
        }
        .navigationTitle("Muscle Groups")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func section(title: String, states: [MuscleRecoveryState]) -> some View {
        if !states.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(title)
                    .sectionHeader()

                VStack(spacing: 0) {
                    ForEach(Array(states.enumerated()), id: \.element.muscleGroup) { index, state in
                        row(state)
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
    }

    private func row(_ state: MuscleRecoveryState) -> some View {
        let pct = state.currentRecoveryPercentage
        let color = AppStyle.recoveryColor(pct)
        let isRecovered = pct >= RecoveryEngine.recoveredThreshold
        let statusLabel = isRecovered ? "Recovered"
            : pct >= 0.50 ? "Recovering" : "Fatigued"

        return HStack(spacing: 12) {
            Text("\(Int(pct * 100))%")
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
                        // The recovered grey is too dark to read as small text.
                        .foregroundStyle(isRecovered ? AppStyle.Colors.textTertiary : color)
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
    }
}

#Preview {
    NavigationStack {
        MuscleGroupsView()
    }
    .modelContainer(for: MuscleRecoveryState.self, inMemory: true)
}
