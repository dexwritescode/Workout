// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  PlateStyle.swift
//  Workout
//
//  Colour and drawn height of a weight plate, shared by the plate calculator and Plate Setup.
//  Plates are styled by their rank in the unit's standard set, so 45/35/25 lb plates get the
//  same red/blue/yellow as 25/20/15 kg ones.
//

import SwiftUI

enum PlateStyle {
    private static let colors: [Color] = [
        Color(red: 0.85, green: 0.15, blue: 0.15), // red: 25 kg / 45 lbs
        Color(red: 0.10, green: 0.45, blue: 0.85), // blue: 20 kg / 35 lbs
        Color(red: 0.90, green: 0.70, blue: 0.10), // yellow: 15 kg / 25 lbs
        Color(red: 0.20, green: 0.65, blue: 0.30), // green: 10 kg / 10 lbs
        Color(red: 0.55, green: 0.55, blue: 0.60), // grey: 5 kg / 5 lbs
    ]
    private static let smallColor = Color(red: 0.80, green: 0.75, blue: 0.70)
    private static let heights: [CGFloat] = [48, 42, 36, 30, 24]
    private static let smallHeight: CGFloat = 18

    static func color(_ plate: Double, unit: WeightUnit) -> Color {
        rank(plate, unit: unit).map { colors[$0] } ?? smallColor
    }

    static func height(_ plate: Double, unit: WeightUnit) -> CGFloat {
        rank(plate, unit: unit).map { heights[$0] } ?? smallHeight
    }

    /// Position among the unit's five largest standard plates, nil for anything smaller.
    private static func rank(_ plate: Double, unit: WeightUnit) -> Int? {
        let standard = unit == .kg ? UserSettings.standardPlatesKg : UserSettings.standardPlatesLbs
        let largest = standard.sorted(by: >).prefix(colors.count)
        if let index = largest.firstIndex(of: plate) { return index }
        // A non-standard plate takes the style of the next standard plate below it.
        return largest.firstIndex { $0 < plate }
    }
}
