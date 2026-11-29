// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  SetsListCard.swift
//  Workout
//
//  Shared chrome for an editable/trackable sets list: column header, a List embedded purely for
//  native .swipeActions, the bordered/clipped card wrapper, and a freestanding Add Set button
//  below. State-agnostic — callers own what each row means (completed/current/future, or a
//  uniform editable target row) and attach their own .swipeActions per row.
//

import SwiftUI

/// Single source of truth for set-row sizes — in this card and in any caller's own row content —
/// so the embedded List's swipe-to-delete button sizes identically across every row state and
/// screen. Both scale with Dynamic Type; apply them with `.setsListRowHeight()` and
/// `.setsListIndexColumn()`.
enum SetsListRowMetrics {
    static let height: CGFloat = 60
    static let indexColumnWidth: CGFloat = 32
    /// Space between the set number and the value columns, in every row and the header.
    static let columnSpacing: CGFloat = 8
    /// Leading inset of a weight/reps value inside its column, boxed or plain, so values
    /// (and the column headers) line up in every row state.
    static let valueInset: CGFloat = 12
    /// Point size of weight/reps values.
    static let valueFontSize: CGFloat = 20
}

private struct SetsListRowHeight: ViewModifier {
    @ScaledMetric(relativeTo: .body) private var height = SetsListRowMetrics.height
    func body(content: Content) -> some View { content.frame(height: height) }
}

private struct SetsListIndexColumn: ViewModifier {
    @ScaledMetric(relativeTo: .subheadline) private var width = SetsListRowMetrics.indexColumnWidth
    func body(content: Content) -> some View { content.frame(width: width, alignment: .leading) }
}

extension View {
    /// The set row's height, scaled with Dynamic Type.
    func setsListRowHeight() -> some View { modifier(SetsListRowHeight()) }
    /// The SET column's width, scaled with Dynamic Type.
    func setsListIndexColumn() -> some View { modifier(SetsListIndexColumn()) }
}

struct SetsListCard<RowContent: View>: View {
    let rowCount: Int
    /// Named in the WEIGHT header; the rows show bare numbers.
    let unit: WeightUnit
    @ScaledMetric(relativeTo: .body) private var rowHeight = SetsListRowMetrics.height
    @ViewBuilder let rowContent: (Int) -> RowContent
    let onAddSet: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                columnHeader

                List {
                    ForEach(0..<rowCount, id: \.self) { index in
                        rowContent(index)
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .listRowSeparatorTint(AppStyle.Colors.border)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .scrollDisabled(true)
                .frame(height: CGFloat(rowCount) * rowHeight)
            }
            .background(AppStyle.Colors.surface1)
            .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
            .overlay(
                RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                    .stroke(AppStyle.Colors.border, lineWidth: 1)
            )

            addSetButton
        }
    }

    private var columnHeader: some View {
        HStack(spacing: SetsListRowMetrics.columnSpacing) {
            Text("SET")
                .setsListIndexColumn()
            Text("WEIGHT (\(unit.abbreviation.uppercased()))")
                .padding(.leading, SetsListRowMetrics.valueInset)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("REPS")
                .padding(.leading, SetsListRowMetrics.valueInset)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .appFont(11, weight: .semibold)
        .foregroundStyle(AppStyle.Colors.textTertiary)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .overlay(alignment: .bottom) {
            AppStyle.Colors.border.frame(height: 1)
        }
    }

    private var addSetButton: some View {
        Button(action: onAddSet) {
            HStack(spacing: 6) {
                Image(systemName: "plus.circle")
                Text("Add Set")
            }
            .appFont(14, weight: .semibold)
            .foregroundStyle(AppStyle.Colors.brand)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(AppStyle.Colors.brand.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
            .overlay(
                RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                    .stroke(AppStyle.Colors.brand.opacity(0.2), lineWidth: 1)
            )
        }
        .accessibilityIdentifier("addSetButton")
        .padding(.top, 8)
    }
}
