// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  SettingsRow.swift
//  Workout
//
//  A label with an optional value and chevron, as used in the Settings screens' cards. At least
//  44 pt tall, and the value moves under the label at accessibility text sizes.
//

import SwiftUI

struct SettingsRow: View {
    let label: String
    var value: String?
    var showsChevron = true

    var body: some View {
        HStack {
            AdaptiveStack(spacing: 4) {
                Text(label)
                    .appFont(16)
                    .foregroundStyle(AppStyle.Colors.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let value {
                    Text(value)
                        .appFont(15)
                        .foregroundStyle(AppStyle.Colors.textSecondary)
                }
            }
            if showsChevron {
                Image(systemName: "chevron.right")
                    .appFont(13, weight: .semibold)
                    .foregroundStyle(AppStyle.Colors.textTertiary)
            }
        }
        .frame(minHeight: 44)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }
}
