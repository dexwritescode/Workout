// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  StatTile.swift
//  Workout
//
//  A value over a label in a bordered card: the stat strips on History, History detail,
//  Progress and the workout summary.
//

import SwiftUI

struct StatTile: View {
    let value: String
    let label: String
    /// The summary's bigger tiles; the default is the compact strip tile.
    var large = false

    var body: some View {
        VStack(spacing: large ? 4 : 2) {
            Text(value)
                .appFont(large ? 22 : 17, weight: .heavy)
                .foregroundStyle(AppStyle.Colors.brand)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
            Text(label)
                .appFont(large ? 13 : 10, weight: .medium)
                .foregroundStyle(large ? AppStyle.Colors.textSecondary : AppStyle.Colors.textTertiary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, large ? 16 : 12)
        .padding(.horizontal, large ? 16 : 8)
        .background(AppStyle.Colors.surface1)
        .clipShape(RoundedRectangle(cornerRadius: large ? AppStyle.Radius.card : AppStyle.Radius.medium))
        .overlay(
            RoundedRectangle(cornerRadius: large ? AppStyle.Radius.card : AppStyle.Radius.medium)
                .stroke(AppStyle.Colors.border, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }
}
