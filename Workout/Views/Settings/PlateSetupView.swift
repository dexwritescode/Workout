// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  PlateSetupView.swift
//  Workout
//
//  Lets the user select which plates they have available and set their
//  barbell weight. Settings are stored per unit (kg / lbs) independently.
//

import SwiftUI
import SwiftData

struct PlateSetupView: View {
    @Bindable var settings: UserSettings

    private var isKg: Bool { settings.unit == .kg }

    private var allPlates: [Double] {
        isKg ? UserSettings.standardPlatesKg : UserSettings.standardPlatesLbs
    }

    private var availablePlates: Binding<[Double]> {
        isKg ? $settings.availablePlatesKg : $settings.availablePlatesLbs
    }

    private var barbellWeight: Binding<Double> {
        isKg ? $settings.barbellWeightKg : $settings.barbellWeightLbs
    }

    private var unitLabel: String { isKg ? "kg" : "lbs" }

    var body: some View {
        Form {
            // Bar weight
            Section {
                AdaptiveStack(spacing: 8) {
                    Text("Barbell weight")
                        .foregroundStyle(AppStyle.Colors.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Stepper(
                        "\(formatWeight(barbellWeight.wrappedValue)) \(unitLabel)",
                        value: barbellWeight,
                        in: isKg ? 10...30 : 20...65,
                        step: isKg ? 2.5 : 5
                    )
                    .fixedSize()
                    .foregroundStyle(AppStyle.Colors.text)
                }
            } header: {
                Text("Barbell").sectionHeader()
            } footer: {
                Text("Standard Olympic bar is \(isKg ? "20 kg" : "45 lbs").")
                    .foregroundStyle(AppStyle.Colors.textTertiary)
            }
            .listRowBackground(AppStyle.Colors.surface1)
            .listRowSeparatorTint(AppStyle.Colors.border)

            // Available plates
            Section {
                ForEach(allPlates, id: \.self) { plate in
                    let isOn = availablePlates.wrappedValue.contains(plate)
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            if isOn {
                                availablePlates.wrappedValue.removeAll { $0 == plate }
                            } else {
                                availablePlates.wrappedValue.append(plate)
                                availablePlates.wrappedValue.sort(by: >)
                            }
                        }
                    } label: {
                        HStack {
                            Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isOn ? AppStyle.Colors.brand : AppStyle.Colors.textTertiary)
                                .appFont(20)
                            Text("\(formatWeight(plate)) \(unitLabel)")
                                .foregroundStyle(AppStyle.Colors.text)
                            Spacer()
                            RoundedRectangle(cornerRadius: 3)
                                .fill(PlateStyle.color(plate, unit: isKg ? .kg : .lbs))
                                .frame(width: 10, height: 28)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                Text("Plates you have").sectionHeader()
            } footer: {
                Text("The calculator will only use selected plates.")
                    .foregroundStyle(AppStyle.Colors.textTertiary)
            }
            .listRowBackground(AppStyle.Colors.surface1)
            .listRowSeparatorTint(AppStyle.Colors.border)
        }
        .scrollContentBackground(.hidden)
        .background(AppStyle.Colors.background)
        .navigationTitle("Plate Setup")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func formatWeight(_ value: Double) -> String {
        WeightUnit.number(value, maxDecimals: 2)
    }
}
