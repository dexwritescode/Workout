// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  WeightUnit+Format.swift
//  Workout
//

import Foundation

extension WeightUnit {
    /// Formats a weight value with smart decimal handling:
    /// whole numbers show no decimal ("225 lbs"), fractional values show one place ("102.5 kg").
    func formatted(_ value: Double) -> String {
        "\(Self.number(value)) \(abbreviation)"
    }

    /// The number alone: no decimals for whole numbers, otherwise up to `maxDecimals` places
    /// with trailing zeros dropped (1.25 → "1.25" at 2 places, 102.5 → "102.5").
    static func number(_ value: Double, maxDecimals: Int = 1) -> String {
        value.formatted(.number.precision(.fractionLength(0...maxDecimals)).grouping(.never))
    }

    /// Converts a weight stored in `storedUnit` and formats it for display in this unit.
    func display(_ value: Double, storedIn storedUnit: WeightUnit) -> String {
        formatted(storedUnit.convert(value, to: self))
    }

    /// Total weight × reps of the completed sets, each converted from the unit it was
    /// logged in to this unit.
    func volume(of sets: [ExerciseSet]) -> Double {
        sets.filter(\.isCompleted).reduce(0.0) {
            $0 + $1.weight(in: self) * Double($1.reps)
        }
    }

    /// A volume in this unit, abbreviated: "950 kg", "1.7k kg", "1.2M lbs". Pass
    /// `withUnit: false` where a column header already names the unit.
    func formattedVolume(_ volume: Double, withUnit: Bool = true) -> String {
        // Pick the tier from the value as it will be rounded, so 999,960 reads "1.0M", not
        // "1000.0k", and 999.6 reads "1.0k", not "1000".
        let short: String
        if (volume / 1000 * 10).rounded() / 10 >= 1000 {
            short = String(format: "%.1fM", volume / 1_000_000)
        } else if volume.rounded() >= 1000 {
            short = String(format: "%.1fk", volume / 1000)
        } else {
            short = String(format: "%.0f", volume)
        }
        return withUnit ? "\(short) \(abbreviation)" : short
    }
}
