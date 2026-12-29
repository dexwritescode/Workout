// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  ViewModifiers.swift
//  Workout
//
//  Reusable ViewModifiers and View extensions for common UI patterns.
//

import SwiftUI

// MARK: - Section Header

struct SectionHeaderModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .appFont(11, weight: .semibold)
            .foregroundStyle(AppStyle.Colors.textSecondary)
            .textCase(.uppercase)
            .tracking(0.7)
    }
}

// MARK: - Set Value Field

/// A boxed weight/reps value (a field, or a tappable value). Left-aligned at the same inset as
/// `SetValueTextModifier`, so a value doesn't jump when its row switches between states.
struct SetValueFieldModifier: ViewModifier {
    var size: CGFloat = SetsListRowMetrics.valueFontSize
    @ScaledMetric(relativeTo: .callout) private var height: CGFloat = 44

    func body(content: Content) -> some View {
        content
            .appFont(size, weight: .semibold)
            .monospacedDigit()
            .foregroundStyle(AppStyle.Colors.text)
            .multilineTextAlignment(.leading)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, SetsListRowMetrics.valueInset)
            .frame(maxWidth: .infinity, minHeight: height, alignment: .leading)
            .background(AppStyle.Colors.surface2)
            .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.small))
            .overlay(
                RoundedRectangle(cornerRadius: AppStyle.Radius.small)
                    .stroke(AppStyle.Colors.brand.opacity(0.4), lineWidth: 1)
            )
    }
}

// MARK: - View Extensions

extension View {
    /// Uppercase section header style
    func sectionHeader() -> some View {
        modifier(SectionHeaderModifier())
    }

    /// Canonical chrome for a weight/reps set-value box (tracking + template editing screens):
    /// mono font, bordered surface, consistent corner radius and tap-target height. Width is left
    /// to the caller since flexible vs. fixed-width layouts differ between screens.
    func setValueFieldStyle(size: CGFloat = SetsListRowMetrics.valueFontSize) -> some View {
        modifier(SetValueFieldModifier(size: size))
    }

    /// A plain (unboxed) weight/reps value in a sets row, aligned with boxed ones.
    func setValueText(_ color: Color = AppStyle.Colors.text) -> some View {
        self
            .appFont(SetsListRowMetrics.valueFontSize, weight: .semibold)
            .monospacedDigit()
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.leading, SetsListRowMetrics.valueInset)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Card List

extension View {
    /// A scrolling List of cards on the app background, without the system's row chrome.
    func cardList() -> some View {
        listStyle(.plain)
            .scrollContentBackground(.hidden)
            .contentMargins(.vertical, 16, for: .scrollContent)
            .environment(\.defaultMinListRowHeight, 0)
    }

    /// One card (or header) in a `cardList()`, inset from the screen edges.
    func cardListRow(top: CGFloat = 0, bottom: CGFloat = 0) -> some View {
        listRowInsets(EdgeInsets(top: top, leading: 16, bottom: bottom, trailing: 16))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}

// MARK: - Keyboard Dismissal

extension View {
    /// The app's one way to close the keyboard: tapping empty space in this content. Number
    /// pads have no return key and there is no Done bar; pair with
    /// `.scrollDismissesKeyboard(.interactively)` on the ScrollView so dragging down also closes
    /// it. Apply to the scroll content, so taps on fields and buttons still reach them.
    func dismissesKeyboardOnTap() -> some View {
        contentShape(Rectangle())
            .onTapGesture {
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
    }
}

// MARK: - Compact Label

/// Icon and text 4 pt apart. The default label style leaves an icon-sized gap that reads as a
/// hole in small metadata lines ("▦   6 exercises").
struct CompactLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon
            configuration.title
        }
    }
}

extension LabelStyle where Self == CompactLabelStyle {
    static var compact: CompactLabelStyle { CompactLabelStyle() }
}
