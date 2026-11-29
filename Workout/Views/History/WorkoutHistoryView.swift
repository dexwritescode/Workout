// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  WorkoutHistoryView.swift
//  Workout
//
//  History tab: stats strip + session list with date and volume info.
//

import SwiftUI
import SwiftData

struct WorkoutHistoryView: View {
    @Query(
        filter: #Predicate<WorkoutSession> { $0.isCompleted },
        sort: \WorkoutSession.startTime,
        order: .reverse
    ) private var sessions: [WorkoutSession]
    @Query private var allSettings: [UserSettings]
    private var userUnit: WeightUnit { allSettings.first?.unit ?? .kg }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // Header
                VStack(alignment: .leading, spacing: 4) {
                    Text("Log")
                        .appFont(13, weight: .medium)
                        .foregroundStyle(AppStyle.Colors.textTertiary)
                        .textCase(.uppercase)
                        .tracking(0.6)
                    Text("History")
                        .appFont(26, weight: .heavy)
                        .foregroundStyle(AppStyle.Colors.text)
                }
                .padding(.bottom, 20)

                if sessions.isEmpty {
                    emptyState
                } else {
                    // Stats strip
                    statsStrip
                        .padding(.bottom, 20)

                    // Session list
                    VStack(spacing: 8) {
                        ForEach(sessions) { session in
                            NavigationLink {
                                WorkoutHistoryDetailView(session: session)
                            } label: {
                                sessionRow(session)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("historySessionRow")
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .background(AppStyle.Colors.background)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    WorkoutProgressView()
                } label: {
                    Image(systemName: "chart.bar")
                        .appFont(15)
                        .foregroundStyle(AppStyle.Colors.textSecondary)
                }
                .accessibilityLabel("Progress")
                .accessibilityIdentifier("progressButton")
            }
        }
    }

    // MARK: - Stats Strip

    private var statsStrip: some View {
        AdaptiveStack(spacing: 8) {
            StatTile(value: "\(sessions.count)", label: "Workouts")
            StatTile(value: "\(totalSets)", label: "Total Sets")
            StatTile(value: userUnit.formattedVolume(totalVolume), label: "Volume")
        }
    }

    // MARK: - Session Row

    private func sessionRow(_ session: WorkoutSession) -> some View {
        HStack(spacing: 14) {
            // Icon
            RoundedRectangle(cornerRadius: 12)
                .fill(AppStyle.Colors.brand.opacity(0.1))
                .frame(width: 44, height: 44)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppStyle.Colors.brand.opacity(0.16), lineWidth: 1)
                )
                .overlay(
                    Image(systemName: "dumbbell")
                        .appFont(16)
                        .foregroundStyle(AppStyle.Colors.brand)
                )
                .hiddenAtAccessibilitySizes()

            VStack(alignment: .leading, spacing: 4) {
                AdaptiveStack(verticalAlignment: .firstTextBaseline, spacing: 8) {
                    Text(session.displayName)
                        .appFont(15, weight: .semibold)
                        .foregroundStyle(AppStyle.Colors.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(session.startTime.formatted(.dateTime.month(.abbreviated).day()))
                        .appFont(13)
                        .foregroundStyle(AppStyle.Colors.textSecondary)
                }

                AdaptiveStack(spacing: 10) {
                    if let duration = session.duration {
                        Label(formatDuration(duration), systemImage: "clock")
                    }
                    Label("^[\(session.loggedSets.count) set](inflect: true)", systemImage: "square.grid.2x2")
                    let vol = sessionVolume(session)
                    if vol > 0 {
                        Label(userUnit.formattedVolume(vol), systemImage: "scalemass")
                    }
                }
                .labelStyle(.compact)
                .appFont(13)
                .foregroundStyle(AppStyle.Colors.textTertiary)
            }

            Image(systemName: "chevron.right")
                .appFont(12, weight: .semibold)
                .foregroundStyle(AppStyle.Colors.textTertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(AppStyle.Colors.surface1)
        .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                .stroke(AppStyle.Colors.border, lineWidth: 1)
        )
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "calendar")
                .appFont(40)
                .foregroundStyle(AppStyle.Colors.textTertiary)
            Text("No Workouts Yet")
                .appFont(16, weight: .semibold)
                .foregroundStyle(AppStyle.Colors.text)
            Text("Completed workouts will appear here.")
                .appFont(14)
                .foregroundStyle(AppStyle.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Helpers

    private var totalSets: Int {
        sessions.reduce(0) { $0 + $1.loggedSets.count }
    }

    private var totalVolume: Double {
        sessions.reduce(0.0) { $0 + $1.volume(in: userUnit) }
    }

    private func sessionVolume(_ session: WorkoutSession) -> Double {
        session.volume(in: userUnit)
    }

    private func formatDuration(_ interval: TimeInterval) -> String {
        let totalSeconds = Int(interval)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        if hours > 0 { return "\(hours)h \(minutes)m" }
        return "\(minutes) min"
    }

}

#Preview {
    NavigationStack {
        WorkoutHistoryView()
    }
    .modelContainer(for: WorkoutSession.self, inMemory: true)
}
