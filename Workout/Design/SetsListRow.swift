// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  SetsListRow.swift
//  Workout
//
//  The one row used in every sets table (tracking a workout, editing a template): the set
//  number plus a weight and a reps cell. Values are bare numbers in every state; the unit lives
//  in the column header (`SetsListCard(unit:)`), so nothing appears or disappears when a cell
//  switches between showing a value and editing it.
//

import SwiftUI

/// Which value in a set row has the keyboard.
enum SetField: Hashable { case weight, reps }

struct SetsListRow: View {
    enum Badge { case upcoming, current, done }

    enum Cell {
        /// A value shown as text (a logged or upcoming set). `nil` shows "—".
        case plain(Double?, dimmed: Bool = false)
        /// A value in a box that opens for editing when tapped (the set about to be logged).
        case boxed(Double?, onTap: () -> Void)
        /// An editable value.
        case field(Binding<Double>)
    }

    let index: Int
    let badge: Badge
    let unit: WeightUnit
    let weight: Cell
    let reps: Cell
    var focus: FocusState<SetField?>.Binding? = nil
    var weightID: String? = nil
    var repsID: String? = nil

    @ScaledMetric(relativeTo: .subheadline) private var badgeSize: CGFloat = 28

    var body: some View {
        HStack(spacing: SetsListRowMetrics.columnSpacing) {
            badgeView
            cell(weight, field: .weight, keyboard: .decimalPad, id: weightID)
                .accessibilityValue(weightValue.flatMap { $0 > 0 ? "\(WeightUnit.number($0, maxDecimals: 2)) \(unit.abbreviation)" : nil } ?? "")
            cell(reps, field: .reps, keyboard: .numberPad, id: repsID)
        }
        .padding(.horizontal, 16)
        .setsListRowHeight()
    }

    // MARK: - Badge

    // A plain number; once a set is logged a green circle sits behind it.
    private var badgeView: some View {
        Text("\(index + 1)")
            .appFont(14, weight: .bold)
            .foregroundStyle(badgeColor)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(width: badgeSize, height: badgeSize)
            .background {
                if badge == .done { Circle().fill(AppStyle.Colors.success) }
            }
            .setsListIndexColumn()
    }

    private var badgeColor: Color {
        switch badge {
        case .upcoming: AppStyle.Colors.textTertiary
        case .current: AppStyle.Colors.brand
        case .done: .white
        }
    }

    // MARK: - Cells

    @ViewBuilder
    private func cell(_ cell: Cell, field: SetField, keyboard: UIKeyboardType, id: String?) -> some View {
        switch cell {
        case .plain(let value, let dimmed):
            Text(Self.text(value))
                .setValueText(dimmed ? AppStyle.Colors.textTertiary : AppStyle.Colors.text)
                .identified(id)
        case .boxed(let value, let onTap):
            Text(Self.text(value))
                .setValueFieldStyle()
                .contentShape(Rectangle())
                .onTapGesture(perform: onTap)
                .accessibilityAddTraits(.isButton)
                .identified(id)
        case .field(let binding):
            SetValueField(value: binding, keyboard: keyboard)
                .focused(on: focus, equals: field)
                .setValueFieldStyle()
                .identified(id)
        }
    }

    private var weightValue: Double? {
        switch weight {
        case .plain(let v, _), .boxed(let v, _): v
        case .field(let b): b.wrappedValue
        }
    }

    static func text(_ value: Double?) -> String {
        guard let value, value > 0 else { return "—" }
        return WeightUnit.number(value, maxDecimals: 2)
    }
}

/// An editable weight or reps value. It keeps its own text, so what's typed is never rewritten
/// mid-typing ("62." stays "62." while the value is 62), and sends every edit to `value` as it's
/// typed. An empty field is 0, and a value of 0 shows as an empty field. The text reloads from
/// `value` only when the value changes from elsewhere, such as a cascade from the row above.
/// Tapping into it selects the text, so typing replaces the old value.
struct SetValueField: View {
    @Binding var value: Double
    let keyboard: UIKeyboardType
    @State private var text = ""
    @State private var selection: TextSelection?
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField("", text: $text, selection: $selection)
            .keyboardType(keyboard)
            .focused($isFocused)
            .onChange(of: isFocused) { _, isFocused in
                selection = isFocused && !text.isEmpty ? TextSelection(range: text.startIndex..<text.endIndex) : nil
            }
            .onAppear { text = Self.format(value) }
            .onChange(of: text) { _, newText in
                // Text that isn't a number ("6.2.") leaves the value as it was.
                if let parsed = Self.parse(newText), parsed != value { value = parsed }
            }
            .onChange(of: value) { _, newValue in
                if Self.parse(text) != newValue { text = Self.format(newValue) }
            }
    }

    static func format(_ value: Double) -> String {
        value > 0 ? WeightUnit.number(value, maxDecimals: 2) : ""
    }

    /// Reads the text in the user's locale ("62,5" where the decimal pad has a comma). An empty
    /// field is 0, a trailing separator ("62.") reads as the number before it, and anything else
    /// that isn't a number is nil.
    static func parse(_ text: String) -> Double? {
        if text.isEmpty { return 0 }
        let separator = Locale.current.decimalSeparator ?? "."
        return Double(text.replacingOccurrences(of: separator, with: "."))
    }
}

private extension View {
    @ViewBuilder
    func identified(_ id: String?) -> some View {
        if let id { accessibilityIdentifier(id) } else { self }
    }

    @ViewBuilder
    func focused(on focus: FocusState<SetField?>.Binding?, equals field: SetField) -> some View {
        if let focus { focused(focus, equals: field) } else { self }
    }
}
