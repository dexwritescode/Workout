// SPDX-License-Identifier: AGPL-3.0-or-later
//
//  SettingsView.swift
//  Workout
//
//  Settings tab: grouped dark card sections matching prototype design.
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @Query private var allSettings: [UserSettings]
    @Environment(\.modelContext) private var modelContext

    private var settings: UserSettings {
        if let existing = allSettings.first { return existing }
        let newSettings = UserSettings()
        modelContext.insert(newSettings)
        return newSettings
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // Header
                VStack(alignment: .leading, spacing: 4) {
                    Text("Preferences")
                        .appFont(13, weight: .medium)
                        .foregroundStyle(AppStyle.Colors.textTertiary)
                        .textCase(.uppercase)
                        .tracking(0.6)
                    Text("Settings")
                        .appFont(26, weight: .heavy)
                        .foregroundStyle(AppStyle.Colors.text)
                }
                .padding(.bottom, 20)

                // Units
                settingsSection("Units") {
                    pickerRow("Weight Unit") {
                        Picker("Weight Unit", selection: Binding(
                            get: { settings.unit },
                            set: { settings.unit = $0 }
                        )) {
                            ForEach(WeightUnit.allCases) { unit in
                                Text("\(unit.rawValue) (\(unit.abbreviation))").tag(unit)
                            }
                        }
                    }
                }

                // Equipment
                settingsSection("Equipment") {
                    NavigationLink {
                        PlateSetupView(settings: settings)
                    } label: {
                        SettingsRow(
                            label: "Plate Setup",
                            value: "\(settings.unit == .kg ? settings.availablePlatesKg.count : settings.availablePlatesLbs.count) plates"
                        )
                    }
                    .buttonStyle(.plain)
                }

                // Workout Defaults
                settingsSection("Workout Defaults") {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text("Rest Between Sets")
                            Spacer()
                            RestTimePickerField(seconds: Binding(
                                get: { settings.defaultRestTime },
                                set: { settings.defaultRestTime = $0 }
                            ))
                            .frame(width: 100)
                        }
                        .appFont(16)
                        .foregroundStyle(AppStyle.Colors.text)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 5)
                        Text("Timer duration after completing a set")
                            .appFont(13)
                            .foregroundStyle(AppStyle.Colors.textTertiary)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 8)
                    }
                }

                // Notifications
                settingsSection("Notifications") {
                    NavigationLink {
                        NotificationSettingsView()
                    } label: {
                        SettingsRow(label: "Workout Reminders", value: settings.notificationsEnabled ? "On" : "Off")
                    }
                    .buttonStyle(.plain)
                }

                // Data
                settingsSection("Data") {
                    NavigationLink {
                        DataManagementView()
                    } label: {
                        SettingsRow(label: "Export & Import", value: nil)
                    }
                    .buttonStyle(.plain)
                }

                // About
                settingsSection("About") {
                    SettingsRow(label: "Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0", showsChevron: false)
                    sectionDivider
                    SettingsRow(label: "Build", value: Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1", showsChevron: false)
                }

                // Acknowledgements
                settingsSection("Acknowledgements") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Body diagram muscle illustrations adapted from Wikimedia Commons.")
                            .appFont(14)
                            .foregroundStyle(AppStyle.Colors.textSecondary)
                        Text("By Termininja — CC BY-SA 3.0")
                            .appFont(13)
                            .foregroundStyle(AppStyle.Colors.textTertiary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                }
            }
            .padding(.horizontal, 16)
        }
        .background(AppStyle.Colors.background)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Section Builder

    private func settingsSection(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .sectionHeader()
                .padding(.leading, 4)

            VStack(spacing: 0) {
                content()
            }
            .background(AppStyle.Colors.surface1)
            .clipShape(RoundedRectangle(cornerRadius: AppStyle.Radius.card))
            .overlay(
                RoundedRectangle(cornerRadius: AppStyle.Radius.card)
                    .stroke(AppStyle.Colors.border, lineWidth: 1)
            )
        }
        .padding(.bottom, 24)
    }

    private func pickerRow<P: View>(_ label: String, @ViewBuilder picker: () -> P) -> some View {
        HStack {
            picker()
                .tint(AppStyle.Colors.textSecondary)
        }
        .appFont(16)
        .foregroundStyle(AppStyle.Colors.text)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 5)
    }

    private var sectionDivider: some View {
        AppStyle.Colors.border.frame(height: 1).padding(.leading, 16)
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .modelContainer(for: UserSettings.self, inMemory: true)
}
