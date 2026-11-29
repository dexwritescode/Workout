// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  ActiveWorkoutMiniBar.swift
//  Workout
//
//  Bottom accessory shown above the tab bar while a workout is active and
//  minimized. Tap to expand back into the full-screen ActiveWorkoutView.
//

import SwiftUI

struct ActiveWorkoutMiniBar: View {
    @Environment(ActiveWorkoutCoordinator.self) private var coordinator
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 36

    var body: some View {
        Button {
            coordinator.expand()
        } label: {
            content
        }
        .buttonStyle(.plain)
        // The tab bar accessory has a fixed system height; larger text would collide.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityIdentifier("activeWorkoutMiniBar")
    }

    @ViewBuilder
    private var content: some View {
        if let viewModel = coordinator.viewModel, let session = viewModel.session {
            switch placement {
            case .expanded:
                expandedContent(viewModel: viewModel, startTime: session.startTime)
            default:
                inlineContent(viewModel: viewModel, startTime: session.startTime)
            }
        }
    }

    private func inlineContent(viewModel: ActiveWorkoutViewModel, startTime: Date) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "figure.strengthtraining.traditional")
                .appFont(14, weight: .semibold)
                .foregroundStyle(AppStyle.Colors.brand)

            Text(viewModel.sessionName)
                .appFont(14, weight: .semibold)
                .foregroundStyle(AppStyle.Colors.text)
                .lineLimit(1)

            Spacer()

            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(ActiveWorkoutViewModel.formatDuration(context.date.timeIntervalSince(startTime)))
                    .appFont(13, weight: .medium, design: .monospaced)
                    .foregroundStyle(AppStyle.Colors.brand)
                    .contentTransition(.numericText())
                    .monospacedDigit()
            }
        }
        .padding(.horizontal, 14)
        .contentShape(Rectangle())
    }

    private func expandedContent(viewModel: ActiveWorkoutViewModel, startTime: Date) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "figure.strengthtraining.traditional")
                .appFont(18, weight: .semibold)
                .foregroundStyle(AppStyle.Colors.brand)
                .frame(width: iconSize, height: iconSize)
                .background(AppStyle.Colors.brand.opacity(0.12))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 1) {
                Text(viewModel.sessionName)
                    .appFont(15, weight: .semibold)
                    .foregroundStyle(AppStyle.Colors.text)
                    .lineLimit(1)

                currentExerciseLabel(viewModel: viewModel)
                    .appFont(12)
                    .foregroundStyle(AppStyle.Colors.textSecondary)
                    .lineLimit(1)
            }

            Spacer()

            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(ActiveWorkoutViewModel.formatDuration(context.date.timeIntervalSince(startTime)))
                    .appFont(15, weight: .semibold, design: .monospaced)
                    .foregroundStyle(AppStyle.Colors.brand)
                    .contentTransition(.numericText())
                    .monospacedDigit()
            }

            Image(systemName: "chevron.up")
                .appFont(13, weight: .semibold)
                .foregroundStyle(AppStyle.Colors.textTertiary)
        }
        .padding(.horizontal, 14)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func currentExerciseLabel(viewModel: ActiveWorkoutViewModel) -> some View {
        let exercises = viewModel.allTemplateExercises
        if !exercises.isEmpty, viewModel.currentExerciseIndex < exercises.count,
           let name = exercises[viewModel.currentExerciseIndex].exercise?.name {
            Text(name)
        } else {
            Text("In progress")
        }
    }
}
