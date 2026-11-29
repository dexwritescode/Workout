// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  ScaledFont.swift
//  Workout
//
//  The app's one way to set a font: a design-spec point size that scales with Dynamic Type.
//  At the default text size it renders exactly at `size`; at other sizes it grows or shrinks
//  in step with the system text style nearest that size.
//

import SwiftUI

struct ScaledFont: ViewModifier {
    @ScaledMetric private var size: CGFloat
    private let weight: Font.Weight
    private let design: Font.Design

    init(size: CGFloat, weight: Font.Weight, design: Font.Design) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: Self.textStyle(for: size))
        self.weight = weight
        self.design = design
    }

    func body(content: Content) -> some View {
        content.font(.system(size: size, weight: weight, design: design))
    }

    /// The system text style whose default size is nearest `size`, so each size scales the way
    /// Apple's own text at that size does.
    static func textStyle(for size: CGFloat) -> Font.TextStyle {
        switch size {
        case ..<11.5: .caption2   // 11
        case ..<12.5: .caption    // 12
        case ..<14: .footnote     // 13
        case ..<15.5: .subheadline // 15
        case ..<16.5: .callout    // 16
        case ..<18.5: .body       // 17
        case ..<21: .title3       // 20
        case ..<25: .title2       // 22
        case ..<31: .title        // 28
        default: .largeTitle      // 34
        }
    }
}

extension View {
    /// Sets a font at a design-spec point size that scales with Dynamic Type. Use this instead
    /// of `.font(.system(size:))`, which stays fixed.
    func appFont(_ size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default) -> some View {
        modifier(ScaledFont(size: size, weight: weight, design: design))
    }
}
