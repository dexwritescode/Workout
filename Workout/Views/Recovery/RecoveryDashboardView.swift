// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  RecoveryDashboardView.swift
//  Workout
//
//  Recovery tab: summary line + body map heatmap; the per-muscle list is one tap away
//  (MuscleGroupsView).
//

import SwiftUI
import SwiftData

struct RecoveryDashboardView: View {
    @Query(sort: \MuscleRecoveryState.muscleGroup) private var recoveryStates: [MuscleRecoveryState]
    @Query(Self.lastWorkoutDescriptor) private var lastWorkout: [WorkoutSession]

    @State private var selectedMuscle: MuscleGroup?

    private static var lastWorkoutDescriptor: FetchDescriptor<WorkoutSession> {
        var descriptor = FetchDescriptor<WorkoutSession>(
            predicate: #Predicate { $0.isCompleted },
            sortBy: [SortDescriptor(\.startTime, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return descriptor
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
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
                    .padding(.bottom, 10)

                    if recoveryStates.isEmpty {
                        emptyState
                    } else {
                        summaryLine(now: context.date)
                            .padding(.bottom, 8)

                        MuscleSilhouetteView(
                            recoveryStates: recoveryStates,
                            selectedMuscle: $selectedMuscle
                        )
                        .containerRelativeFrame(.vertical) { height, _ in height * 0.72 }
                        .padding(.bottom, 12)

                        muscleGroupsLink
                            .padding(.bottom, 16)
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(AppStyle.Colors.background)
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Summary

    private func summaryLine(now: Date) -> some View {
        let summary = RecoverySummary(states: recoveryStates, now: now)
        let title: String
        let detail: String
        if let readyBy = summary.allReadyBy {
            let names = summary.recovering.prefix(3).map(\.rawValue).joined(separator: ", ")
            let more = summary.recovering.count > 3 ? " +\(summary.recovering.count - 3)" : ""
            let day = RecoverySummary.dayName(readyBy, now: now)
            title = "Recovering: \(names)\(more)"
            detail = day == "today" ? "All ready later today" : "All ready by \(day)"
        } else {
            title = "All muscles recovered"
            detail = lastWorkout.first.map {
                "Last workout \(RecoverySummary.dayName($0.startTime, now: now))"
            } ?? "No workouts yet"
        }
        return VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .appFont(15, weight: .semibold)
                .foregroundStyle(AppStyle.Colors.text)
            Text(detail)
                .appFont(13)
                .foregroundStyle(AppStyle.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Muscle Groups link

    private var muscleGroupsLink: some View {
        NavigationLink {
            MuscleGroupsView()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "list.bullet")
                    .foregroundStyle(AppStyle.Colors.brand)
                    .accessibilityHidden(true)
                Text("Muscle Groups")
                    .appFont(15, weight: .medium)
                    .foregroundStyle(AppStyle.Colors.text)
                Spacer()
                Image(systemName: "chevron.right")
                    .appFont(13, weight: .semibold)
                    .foregroundStyle(AppStyle.Colors.textTertiary)
                    .accessibilityHidden(true)
            }
            .padding(14)
            .background(AppStyle.Colors.surface1)
            .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
            .overlay(
                RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                    .stroke(AppStyle.Colors.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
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
    .modelContainer(for: [MuscleRecoveryState.self, WorkoutSession.self], inMemory: true)
}
