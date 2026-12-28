// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  PlateCalculatorView.swift
//  Workout
//
//  Shows which plates to load on each side of the bar for a target weight.
//  Uses a greedy algorithm with standard Olympic plate denominations.
//

import SwiftUI
import SwiftData

struct PlateCalculatorView: View {
    let targetWeight: Double

    @Environment(\.dismiss) private var dismiss
    @Query private var allSettings: [UserSettings]

    private var settings: UserSettings? { allSettings.first }
    private var unit: WeightUnit { settings?.unit ?? .kg }
    private var isKg: Bool { unit == .kg }
    private var barbellWeight: Double { isKg ? (settings?.barbellWeightKg ?? 20) : (settings?.barbellWeightLbs ?? 45) }
    private var availablePlates: [Double] {
        let plates = isKg ? (settings?.availablePlatesKg ?? UserSettings.standardPlatesKg)
                          : (settings?.availablePlatesLbs ?? UserSettings.standardPlatesLbs)
        return plates.sorted(by: >)
    }
    private var unitLabel: String { unit.abbreviation }

    private var platesPerSide: [(plate: Double, count: Int)] {
        Self.platesPerSide(target: targetWeight, bar: barbellWeight, plates: availablePlates)
    }

    /// The plates for each side of the bar, heaviest first, without going over `target`.
    /// `plates` must be sorted heaviest first.
    static func platesPerSide(target: Double, bar: Double, plates: [Double]) -> [(plate: Double, count: Int)] {
        var remaining = max(0, target - bar) / 2
        var result: [(plate: Double, count: Int)] = []
        for plate in plates {
            let count = Int(remaining / plate)
            if count > 0 {
                result.append((plate: plate, count: count))
                remaining -= Double(count) * plate
            }
        }
        return result
    }

    private var loadedWeight: Double {
        let perSide = platesPerSide.reduce(0.0) { $0 + $1.plate * Double($1.count) }
        return barbellWeight + perSide * 2
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                targetHeader
                    .padding(20)

                Divider().overlay(AppStyle.Colors.border)

                if platesPerSide.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            barVisualization
                                .padding(.horizontal, 20)
                                .padding(.top, 20)

                            plateList
                                .padding(.horizontal, 20)

                            if abs(loadedWeight - targetWeight) > 0.01 {
                                nearestNote
                                    .padding(.horizontal, 20)
                            }
                        }
                        .padding(.bottom, 20)
                    }
                }
            }
            .background(AppStyle.Colors.background)
            .navigationTitle("Plate Calculator")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.bold)
                }
            }
        }
    }

    // MARK: - Target Header

    private var targetHeader: some View {
        HStack(spacing: 0) {
            VStack(spacing: 2) {
                Text("\(formatWeight(targetWeight)) \(unitLabel)")
                    .appFont(32, weight: .heavy)
                    .foregroundStyle(AppStyle.Colors.text)
                Text("target")
                    .appFont(12)
                    .foregroundStyle(AppStyle.Colors.textTertiary)
            }
            .frame(maxWidth: .infinity)

            Text("→")
                .appFont(20)
                .foregroundStyle(AppStyle.Colors.textTertiary)

            VStack(spacing: 2) {
                Text("\(formatWeight(loadedWeight)) \(unitLabel)")
                    .appFont(32, weight: .heavy)
                    .foregroundStyle(abs(loadedWeight - targetWeight) < 0.01
                        ? AppStyle.Colors.brand
                        : AppStyle.Colors.textSecondary)
                Text("loaded")
                    .appFont(12)
                    .foregroundStyle(AppStyle.Colors.textTertiary)
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Bar Visualization

    private var barVisualization: some View {
        HStack(spacing: 0) {
            // Left plates (reversed for visual symmetry)
            HStack(spacing: 2) {
                ForEach(Array(platesPerSide.reversed().enumerated()), id: \.offset) { _, entry in
                    ForEach(0..<entry.count, id: \.self) { _ in
                        plateSlice(entry.plate)
                    }
                }
            }

            // Bar
            RoundedRectangle(cornerRadius: 2)
                .fill(AppStyle.Colors.textTertiary.opacity(0.4))
                .frame(width: 40, height: 8)

            // Right plates
            HStack(spacing: 2) {
                ForEach(Array(platesPerSide.enumerated()), id: \.offset) { _, entry in
                    ForEach(0..<entry.count, id: \.self) { _ in
                        plateSlice(entry.plate)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 56)
        .padding(16)
        .background(AppStyle.Colors.surface1)
        .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                .stroke(AppStyle.Colors.border, lineWidth: 1)
        )
    }

    private func plateSlice(_ plate: Double) -> some View {
        RoundedRectangle(cornerRadius: 2)
            .fill(PlateStyle.color(plate, unit: unit))
            .frame(width: 10, height: PlateStyle.height(plate, unit: unit))
    }

    // MARK: - Plate List

    private var plateList: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Per side")
                    .sectionHeader()
                Spacer()
                Text("Bar: \(formatWeight(barbellWeight)) \(unitLabel)")
                    .appFont(12)
                    .foregroundStyle(AppStyle.Colors.textTertiary)
            }
            .padding(.leading, 4)

            VStack(spacing: 0) {
                ForEach(Array(platesPerSide.enumerated()), id: \.offset) { index, entry in
                    if index > 0 { AppStyle.Colors.border.frame(height: 1).padding(.leading, 16) }
                    HStack {
                        Circle()
                            .fill(PlateStyle.color(entry.plate, unit: unit))
                            .frame(width: 12, height: 12)
                        Text("\(formatWeight(entry.plate)) \(unitLabel)")
                            .appFont(15, weight: .semibold)
                            .foregroundStyle(AppStyle.Colors.text)
                            .fixedSize()
                        Spacer(minLength: 8)
                        Text("× \(entry.count)")
                            .appFont(15, weight: .medium, design: .monospaced)
                            .foregroundStyle(AppStyle.Colors.textSecondary)
                            .fixedSize()
                        Text("= \(formatWeight(entry.plate * Double(entry.count))) \(unitLabel)")
                            .appFont(13)
                            .foregroundStyle(AppStyle.Colors.textTertiary)
                            .fixedSize()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
            }
            .background(AppStyle.Colors.surface1)
            .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
            .overlay(
                RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                    .stroke(AppStyle.Colors.border, lineWidth: 1)
            )
        }
    }

    // MARK: - Nearest Note

    private var nearestNote: some View {
        HStack(spacing: 8) {
            Image(systemName: "info.circle")
                .appFont(13)
                .foregroundStyle(AppStyle.Colors.textTertiary)
            Text("Nearest loadable weight is \(formatWeight(loadedWeight)) \(unitLabel)")
                .appFont(13)
                .foregroundStyle(AppStyle.Colors.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "scalemass")
                .appFont(36)
                .foregroundStyle(AppStyle.Colors.textTertiary)
            Text("Just the bar")
                .appFont(16, weight: .semibold)
                .foregroundStyle(AppStyle.Colors.text)
            Text("Target weight equals the barbell — no plates needed.")
                .appFont(14)
                .foregroundStyle(AppStyle.Colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
        .padding(.horizontal, 32)
    }

    // MARK: - Helpers

    private func formatWeight(_ value: Double) -> String {
        WeightUnit.number(value, maxDecimals: 2)
    }
}

#Preview("Standard load") {
    PlateCalculatorView(targetWeight: 102.5)
        .modelContainer(for: UserSettings.self, inMemory: true)
}

#Preview("Just the bar") {
    PlateCalculatorView(targetWeight: 20)
        .modelContainer(for: UserSettings.self, inMemory: true)
}
