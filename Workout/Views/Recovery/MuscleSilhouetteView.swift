// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  MuscleSilhouetteView.swift
//  Workout
//
//  Interactive anterior/posterior body silhouette with fatigue heatmap.
//  Swipe left/right to toggle between front and back views.
//  Tapping a muscle region shows its recovery in a line under the map.
//

import SwiftUI
import SwiftData
import MuscleMap

struct MuscleSilhouetteView: View {
    let recoveryStates: [MuscleRecoveryState]
    @Binding var selectedMuscle: MuscleGroup?

    @State private var side: BodySide = .front
    @State private var dragOffset: CGFloat = 0

    // MARK: - Derived data

    /// Live fatigue values as MuscleIntensity entries, in the same colors as the lists.
    private var intensities: [MuscleIntensity] {
        recoveryStates.compactMap { (state) -> MuscleIntensity? in
            guard let bodyMuscle = state.muscle?.bodyMuscle else { return nil }
            return MuscleIntensity(
                muscle: bodyMuscle,
                intensity: state.currentFatigue,
                color: AppStyle.recoveryColor(state.currentRecoveryPercentage)
            )
        }
    }

    /// Custom style: surface3 body fill so the silhouette reads against
    /// the dark surface1 card background; slightly brighter stroke lines.
    private var bodyStyle: BodyViewStyle {
        BodyViewStyle(
            defaultFillColor: Color(hex: 0x252528),   // AppStyle.Colors.surface3
            strokeColor: .white.opacity(0.18),
            strokeWidth: 1.5,
            selectionColor: AppStyle.Colors.brand.opacity(0.15),
            selectionStrokeColor: AppStyle.Colors.brand,
            selectionStrokeWidth: 2,
            headColor: Color(hex: 0x252528),
            hairColor: Color(hex: 0x1C1C1F),
            shadowColor: .clear,
            shadowRadius: 0,
            shadowOffset: .zero
        )
    }

    // MARK: - Selection

    /// "Quadriceps · 49% · ready tomorrow" for the tapped muscle, else a hint.
    @ViewBuilder private var selectionLine: some View {
        if let muscle = selectedMuscle,
           let state = recoveryStates.first(where: { $0.muscle == muscle }) {
            let pct = state.currentRecoveryPercentage
            let ready = RecoveryEngine.readyDate(for: state)
                .map { "ready \(RecoverySummary.dayName($0))" } ?? "recovered"
            HStack(spacing: 6) {
                Circle()
                    .fill(AppStyle.recoveryColor(pct))
                    .frame(width: 8, height: 8)
                    .accessibilityHidden(true)
                Text(muscle.rawValue)
                    .appFont(14, weight: .semibold)
                    .foregroundStyle(AppStyle.Colors.text)
                Text("· \(Int(pct * 100))% · \(ready)")
                    .appFont(14)
                    .foregroundStyle(AppStyle.Colors.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
        } else {
            Text("Tap a muscle for details")
                .appFont(13)
                .foregroundStyle(AppStyle.Colors.textTertiary)
                .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .bottomTrailing) {
                BodyView(gender: .male, side: side)
                    .heatmap(intensities)
                    .bodyStyle(bodyStyle)
                    .onMuscleSelected { muscle, _ in
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedMuscle = muscle.muscleGroup
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .gesture(
                        DragGesture(minimumDistance: 30)
                            .onChanged { value in
                                dragOffset = value.translation.width
                            }
                            .onEnded { value in
                                if abs(value.translation.width) > 50 {
                                    withAnimation(.easeInOut(duration: 0.3)) {
                                        side = (side == .front) ? .back : .front
                                    }
                                }
                                dragOffset = 0
                            }
                    )

                // Swipe hint icon
                Image(systemName: "rotate.3d")
                    .appFont(16, weight: .medium)
                    .foregroundStyle(AppStyle.Colors.textTertiary)
                    .padding(10)
            }

            selectionLine

            // Side label + legend
            HStack(alignment: .center) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(AppStyle.recoveryColor(1))
                        .frame(width: 7, height: 7)
                    Text("Recovered")
                        .appFont(10, weight: .medium)
                        .foregroundStyle(AppStyle.Colors.textTertiary)
                }

                Spacer()

                Text(side == .front ? "Front" : "Back")
                    .appFont(11, weight: .semibold)
                    .foregroundStyle(AppStyle.Colors.textTertiary)
                    .animation(.easeInOut(duration: 0.2), value: side)

                Spacer()

                HStack(spacing: 5) {
                    Text("Fatigued")
                        .appFont(10, weight: .medium)
                        .foregroundStyle(AppStyle.Colors.textTertiary)
                    Circle()
                        .fill(AppStyle.recoveryColor(0))
                        .frame(width: 7, height: 7)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 2)
        }
    }
}

#Preview {
    NavigationStack {
        MuscleSilhouetteView(
            recoveryStates: [],
            selectedMuscle: .constant(nil)
        )
        .padding()
        .background(AppStyle.Colors.surface1)
    }
    .modelContainer(for: MuscleRecoveryState.self, inMemory: true)
}
