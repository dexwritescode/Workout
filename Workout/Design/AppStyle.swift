// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  AppStyle.swift
//  Workout
//
//  Centralized design tokens for the Workout app.
//

import SwiftUI

/// Central namespace for all design tokens.
/// Usage: AppStyle.Colors.brand, AppStyle.Spacing.md, AppStyle.Radius.card
enum AppStyle {

    // MARK: - Colors

    enum Colors {
        // Surfaces (dark theme)
        static let background = Color(hex: 0x0C0C0E)
        static let surface1 = Color(hex: 0x141416)
        static let surface2 = Color(hex: 0x1C1C1F)
        static let surface3 = Color(hex: 0x252528)

        // Text
        static let text = Color(hex: 0xF0F0F3)
        static let textSecondary = Color(hex: 0xA6A6AE)
        static let textTertiary = Color(hex: 0x8B8B91)

        // Borders
        static let border = Color.white.opacity(0.07)
        static let borderStrong = Color.white.opacity(0.12)

        // Brand (Forge orange). Selectable accent colours were removed; see the
        // archive/accent-color branch.
        static let brand = Color(hex: 0xFF8C32)

        // Semantic status
        static let success = Color(hex: 0x34C76A)
        static let error = Color(hex: 0xFF4444)
        static let warning = Color(hex: 0xF5A623)
        static let caution = Color(hex: 0xF5A623)

        // Exercise type badges
        static let compound = Color(hex: 0x50A0FF)
        static let isolation = Color(hex: 0xA070FF)

        // MARK: Tint Helpers

        /// Very subtle tint for status card backgrounds (0.05)
        static func statusTint(_ color: Color) -> Color {
            color.opacity(0.05)
        }

        /// Light tint for row highlights, active states (0.08)
        static func subtleTint(_ color: Color) -> Color {
            color.opacity(0.08)
        }

        /// Standard tint for badges, pills, numbered circles (0.12)
        static func badgeTint(_ color: Color) -> Color {
            color.opacity(0.12)
        }

        /// Ring/stroke background tint (0.2)
        static func ringTrack(_ color: Color) -> Color {
            color.opacity(0.2)
        }
    }

    // MARK: - Spacing

    enum Spacing {
        static let xxs: CGFloat = 2
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 24
        static let xxxl: CGFloat = 32
    }

    // MARK: - Corner Radius

    enum Radius {
        /// Small inner elements (8pt)
        static let small: CGFloat = 8
        /// Medium elements (12pt)
        static let medium: CGFloat = 12
        /// Primary cards, containers (14pt)
        static let card: CGFloat = 14
        /// Large cards, gradient hero cards (16pt)
        static let large: CGFloat = 16
    }

    // MARK: - Icon Sizes

    enum IconSize {
        /// Large hero icons — checkmarks, empty states (48pt)
        static let hero: CGFloat = 48
        /// Extra-large hero — summary screen (56pt)
        static let heroLarge: CGFloat = 56
    }

    // Fonts: use `.appFont(size, weight:, design:)` (ScaledFont.swift), which scales with
    // Dynamic Type. Never `.font(.system(size:))`.

    // MARK: - Section Header Style

    /// Uppercase section header style matching the design prototype
    struct SectionHeaderStyle: ViewModifier {
        func body(content: Content) -> some View {
            content
                .appFont(11, weight: .semibold)
                .foregroundStyle(Colors.textSecondary)
                .textCase(.uppercase)
                .tracking(0.7)
        }
    }

    // MARK: - Shared Color Functions

    /// Color for difficulty level: beginner=green, intermediate=orange, advanced=red
    static func difficultyColor(_ level: DifficultyLevel) -> Color {
        switch level {
        case .beginner: return Colors.success
        case .intermediate: return Colors.warning
        case .advanced: return Colors.error
        }
    }

    /// Color for a muscle's recovery (0-1), on the body map and in the lists: grey once recovered,
    /// below that a blend from pale red to strong red.
    static func recoveryColor(_ percentage: Double) -> Color {
        let recovered = RecoveryEngine.recoveredThreshold
        guard percentage < recovered else { return Color(hex: 0x55555C) }
        let pale = Color(hex: 0xF7C4C1), medium = Color(hex: 0xF0645F), strong = Color(hex: 0xD8161D)
        let fatigue = 1 - max(percentage, 0) / recovered
        return fatigue < 0.5
            ? pale.mix(with: medium, by: fatigue * 2, in: .device)
            : medium.mix(with: strong, by: fatigue * 2 - 1, in: .device)
    }

}

// MARK: - Color Hex Extension

extension Color {
    init(hex: UInt, opacity: Double = 1.0) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: opacity
        )
    }
}
