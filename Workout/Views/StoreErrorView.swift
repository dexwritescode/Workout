// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  StoreErrorView.swift
//  Workout
//
//  Shown instead of the app when the saved data can't be opened (a failed migration, say).
//  The store file is left as it is, so Retry, or a later build, can still open it.
//

import SwiftUI

struct StoreErrorView: View {
    let error: Error
    let onRetry: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .appFont(40)
                    .foregroundStyle(AppStyle.Colors.error)
                    .accessibilityHidden(true)
                Text("Your data couldn't be opened")
                    .appFont(22, weight: .bold)
                    .foregroundStyle(AppStyle.Colors.text)
                    .accessibilityAddTraits(.isHeader)
                Text("Your workouts are still saved on this iPhone and nothing has been deleted. Try again, or update the app if this keeps happening.")
                    .appFont(15)
                    .foregroundStyle(AppStyle.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button(action: onRetry) {
                    Text("Retry")
                }
                .buttonStyle(PrimaryActionButtonStyle())
                .accessibilityIdentifier("storeErrorRetry")
                Text(String(describing: error))
                    .appFont(11, design: .monospaced)
                    .foregroundStyle(AppStyle.Colors.textTertiary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(24)
            .padding(.top, 40)
        }
        .background(AppStyle.Colors.background)
    }
}

#Preview {
    StoreErrorView(error: CocoaError(.fileReadCorruptFile)) {}
}
