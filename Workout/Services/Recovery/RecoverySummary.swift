// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  RecoverySummary.swift
//  Workout
//
//  What the Recovery tab's summary line says.
//

import Foundation

struct RecoverySummary: Equatable {
    /// Muscles below `RecoveryEngine.recoveredThreshold`, least recovered first.
    let recovering: [MuscleGroup]
    /// When the last of `recovering` is ready; nil when nothing is recovering.
    let allReadyBy: Date?

    init(states: [MuscleRecoveryState], now: Date = Date()) {
        let pending = states.compactMap { state -> (MuscleGroup, Double, Date)? in
            guard let muscle = state.muscle,
                  let ready = RecoveryEngine.readyDate(for: state, now: now) else { return nil }
            return (muscle, RecoveryEngine.currentRecoveryPercentage(for: state, now: now), ready)
        }
        .sorted { $0.1 < $1.1 }
        recovering = pending.map(\.0)
        allReadyBy = pending.map(\.2).max()
    }

    /// "today", "tomorrow", "yesterday", a weekday within the week either side, else a short date.
    static func dayName(_ date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        let days = calendar.dateComponents(
            [.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: date)
        ).day ?? 0
        switch days {
        case 0: return "today"
        case 1: return "tomorrow"
        case -1: return "yesterday"
        case -6...6: return date.formatted(.dateTime.weekday(.abbreviated))
        default: return date.formatted(.dateTime.month(.abbreviated).day())
        }
    }
}
