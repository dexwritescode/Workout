// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  AdaptiveStack.swift
//  Workout
//
//  Side by side at normal text sizes, stacked at accessibility text sizes, where side-by-side
//  content no longer fits a phone's width and words start breaking mid-word.
//

import SwiftUI

struct AdaptiveStack<Content: View>: View {
    var horizontalAlignment: HorizontalAlignment = .leading
    var verticalAlignment: VerticalAlignment = .center
    var spacing: CGFloat?
    @ViewBuilder var content: () -> Content

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: horizontalAlignment, spacing: spacing))
            : AnyLayout(HStackLayout(alignment: verticalAlignment, spacing: spacing))
        layout(content)
    }
}

private struct HiddenAtAccessibilitySizes: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    func body(content: Content) -> some View {
        if !dynamicTypeSize.isAccessibilitySize { content }
    }
}

extension View {
    /// Drops decorative extras (row thumbnails) at accessibility text sizes so the text keeps
    /// the row's full width.
    func hiddenAtAccessibilitySizes() -> some View { modifier(HiddenAtAccessibilitySizes()) }
}
