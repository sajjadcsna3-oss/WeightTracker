
//
//  GoalSettingsSheet.swift
//  Weight Tracker- Health Journey
//
//  Created by Mac Mini on 08/10/2026.
//
import SwiftUI
import SwiftData
struct GoalSettingsSheet: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var context
  @Bindable var profile: WeightProfile
  @State private var error: String?
  @State private var startWeight: Double
  @State private var goalWeight: Double
  @State private var height: Double

  init(profile: WeightProfile) {
    self.profile = profile
    let imperial = profile.usesImperialUnits
    _startWeight = State(initialValue: AppUnits.weight(fromKilograms: profile.startingKilograms, imperial: imperial))
    _goalWeight = State(initialValue: AppUnits.weight(fromKilograms: profile.goalKilograms, imperial: imperial))
    _height = State(initialValue: AppUnits.height(fromCentimeters: profile.heightCentimeters, imperial: imperial))
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      Text("Weight goals")
        .font(.title2.bold())

      TextField("Display name", text: $profile.displayName)

      LabeledContent("Starting weight (\(AppUnits.weightUnit(imperial: profile.usesImperialUnits)))") {
        TextField("Start", value: $startWeight, format: .number)
          .frame(width: 110)
      }

      LabeledContent("Goal weight (\(AppUnits.weightUnit(imperial: profile.usesImperialUnits)))") {
        TextField("Goal", value: $goalWeight, format: .number)
          .frame(width: 110)
      }

      LabeledContent("Height (\(AppUnits.heightUnit(imperial: profile.usesImperialUnits)))") {
        TextField("Height", value: $height, format: .number)
          .frame(width: 110)
      }

      Text("Supports weight loss, gain, and maintenance.")
        .font(.caption)
        .foregroundStyle(.secondary)

      if let error {
        Text(error)
          .foregroundStyle(.red)
      }

      HStack {
        Spacer()
        Button("Done") {
          saveChanges()
        }
        .buttonStyle(.borderedProminent)
        .tint(AppTheme.ink)
      }
    }
    .padding(28)
    .frame(width: 390)
  }

  private func saveChanges() {
    let startKilograms = AppUnits.kilograms(fromDisplayWeight: startWeight, imperial: profile.usesImperialUnits)
    let goalKilograms = AppUnits.kilograms(fromDisplayWeight: goalWeight, imperial: profile.usesImperialUnits)
    let heightCentimeters = AppUnits.centimeters(fromDisplayHeight: height, imperial: profile.usesImperialUnits)
    let startIsValid = (20...500).contains(startKilograms)
    let goalIsValid = (20...500).contains(goalKilograms)
    let heightIsValid = (100...250).contains(heightCentimeters)

    guard startIsValid && goalIsValid && heightIsValid else {
      error = "Please enter realistic values."
      return
    }

    profile.startingKilograms = startKilograms
    profile.goalKilograms = goalKilograms
    profile.heightCentimeters = heightCentimeters

    do {
      try context.save()
      dismiss()
    } catch {
      self.error = error.localizedDescription
    }
  }
}

#Preview {
  GoalSettingsSheet(
    profile: WeightProfile(
      displayName: "Alex",
      startingKilograms: 82.4,
      goalKilograms: 70,
      heightCentimeters: 178,
      age: 31,
      paceKilogramsPerWeek: 0.5
    )
  )
  .modelContainer(for: [WeightProfile.self, WeightEntry.self], inMemory: true)
}
