// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  WorkoutHistoryDetailView.swift
//  Workout
//
//  Workout detail: summary stats + per-exercise set breakdown with best set highlight.
//

import SwiftUI
import SwiftData

struct WorkoutHistoryDetailView: View {
    let session: WorkoutSession
    @Query private var allSettings: [UserSettings]
    private var userUnit: WeightUnit { allSettings.first?.unit ?? .kg }
    @State private var showContent = false

    init(session: WorkoutSession) {
        self.session = session
    }

    private var totalSets: Int { session.loggedSets.count }

    private var totalVolume: Double { session.volume(in: userUnit) }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                // Summary stats
                statsRow

                // Exercises
                Text("Exercises")
                    .sectionHeader()
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(Array(session.loggedExercises.enumerated()), id: \.element.id) { index, completedExercise in
                    exerciseCard(completedExercise, sets: completedExercise.loggedSets, index: index)
                }
            }
            .padding(16)
        }
        .background(AppStyle.Colors.background)
        .navigationTitle(session.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.3)) {
                showContent = true
            }
        }
    }

    // MARK: - Stats Row

    private var statsRow: some View {
        AdaptiveStack(spacing: 8) {
            if let duration = session.duration {
                StatTile(value: formatDuration(duration), label: "Duration")
            }
            StatTile(value: "\(totalSets)", label: "Sets")
            StatTile(value: userUnit.formattedVolume(totalVolume), label: "Volume")
        }
    }

    // MARK: - Exercise Card

    private func exerciseCard(_ completedExercise: CompletedExercise, sets: [ExerciseSet], index: Int) -> some View {
        let exVol = userUnit.volume(of: sets)
        // Best = heaviest set, more reps breaking a tie. The ↑ marks that same set, and only
        // when it stands out: more than one set, and no other set matches its weight and reps.
        let best = sets.max(by: { ($0.weight(in: .kg), $0.reps) < ($1.weight(in: .kg), $1.reps) })
        let bestSetID: UUID? = best.flatMap { b in
            let ties = sets.filter { abs($0.weight(in: .kg) - b.weight(in: .kg)) < 0.001 && $0.reps == b.reps }
            return sets.count > 1 && ties.count == 1 ? b.id : nil
        }

        return VStack(spacing: 0) {
            // Header
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 9)
                    .fill(AppStyle.Colors.brand.opacity(0.1))
                    .frame(width: 32, height: 32)
                    .overlay(
                        Image(systemName: "dumbbell")
                            .appFont(13)
                            .foregroundStyle(AppStyle.Colors.brand)
                    )
                    .hiddenAtAccessibilitySizes()

                AdaptiveStack(spacing: 4) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(completedExercise.exercise?.name ?? "Unknown")
                            .appFont(14, weight: .semibold)
                            .foregroundStyle(AppStyle.Colors.text)
                        if let best {
                            Text("^[\(sets.count) set](inflect: true) · Best: \(userUnit.display(best.weight, storedIn: best.storedWeightUnit)) × \(best.reps)")
                                .appFont(11)
                                .foregroundStyle(AppStyle.Colors.textTertiary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Text(userUnit.formattedVolume(exVol))
                        .appFont(13, weight: .semibold)
                        .foregroundStyle(AppStyle.Colors.textSecondary)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .overlay(alignment: .bottom) {
                AppStyle.Colors.border.frame(height: 1)
            }

            // Column headers
            HStack {
                Text("Set").setsListIndexColumn()
                Text("Weight").frame(maxWidth: .infinity, alignment: .leading)
                Text("Reps").frame(maxWidth: .infinity, alignment: .leading)
                Text("Vol").frame(maxWidth: .infinity, alignment: .leading)
            }
            .appFont(10, weight: .semibold)
            .foregroundStyle(AppStyle.Colors.textTertiary)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .textCase(.uppercase)
            .tracking(0.5)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .overlay(alignment: .bottom) {
                AppStyle.Colors.border.frame(height: 1)
            }

            // Set rows
            ForEach(sets, id: \.id) { set in
                let isBest = set.id == bestSetID
                HStack {
                    Text("\(set.setNumber)")
                        .appFont(14, weight: .semibold)
                        .foregroundStyle(AppStyle.Colors.textTertiary)
                        .setsListIndexColumn()

                    Text(userUnit.display(set.weight, storedIn: set.storedWeightUnit))
                        .appFont(14)
                        .foregroundStyle(AppStyle.Colors.text)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Text("\(set.reps)")
                        .appFont(14)
                        .foregroundStyle(AppStyle.Colors.text)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Text(userUnit.formattedVolume(userUnit.volume(of: [set]), withUnit: false) + (isBest ? " ↑" : ""))
                        .appFont(14, weight: isBest ? .semibold : .regular)
                        .foregroundStyle(isBest ? AppStyle.Colors.brand : AppStyle.Colors.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(isBest ? AppStyle.Colors.brand.opacity(0.05) : Color.clear)
            }
        }
        .background(AppStyle.Colors.surface1)
        .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                .stroke(AppStyle.Colors.border, lineWidth: 1)
        )
        .opacity(showContent ? 1 : 0)
        .offset(y: showContent ? 0 : 10)
        .animation(.easeInOut(duration: 0.3).delay(Double(index) * 0.06), value: showContent)
    }

    // MARK: - Helpers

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
        WorkoutHistoryDetailView(session: WorkoutSession())
    }
}
