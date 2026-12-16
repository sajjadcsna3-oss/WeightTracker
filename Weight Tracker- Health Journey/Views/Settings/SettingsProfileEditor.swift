import SwiftData
import SwiftUI

struct SettingsProfileEditor: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var context
  let profile: WeightProfile

  @State private var height: Double
  @State private var start: Double
  @State private var goal: Double
  @State private var pace: Double
  @State private var errorMessage: String?

  init(profile: WeightProfile) {
    self.profile = profile
    let multiplier = profile.usesImperialUnits ? 2.204_622_621_8 : 1
    _height = State(initialValue: profile.usesImperialUnits ? profile.heightCentimeters / 2.54 : profile.heightCentimeters)
    _start = State(initialValue: profile.startingKilograms * multiplier)
    _goal = State(initialValue: profile.goalKilograms * multiplier)
    _pace = State(initialValue: profile.paceKilogramsPerWeek * multiplier)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      Text("Edit profile").font(.system(size: 22, weight: .bold))
      field("Height (\(profile.usesImperialUnits ? "in" : "cm"))", $height)
      field("Start weight (\(weightUnit))", $start)
      field("Goal weight (\(weightUnit))", $goal)
      field("Weekly pace (\(weightUnit))", $pace)
      HStack(spacing: 10) {
        Spacer()
        Button("Cancel") { dismiss() }
        Button("Save", action: save)
          .buttonStyle(.borderedProminent)
          .tint(AppTheme.ink)
      }
    }
    .padding(24)
    .frame(width: 420)
    .alert("Invalid profile", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
      Button("OK") {}
    } message: {
      Text(errorMessage ?? "")
    }
  }

  private var weightUnit: String { profile.usesImperialUnits ? "lbs" : "kg" }

  private func field(_ title: LocalizedStringKey, _ value: Binding<Double>) -> some View {
    HStack {
      Text(title)
      Spacer()
      TextField(title, value: value, format: .number.precision(.fractionLength(0...1)))
        .multilineTextAlignment(.trailing)
        .frame(width: 110)
    }
  }

  private func save() {
    let heightCM = profile.usesImperialUnits ? height * 2.54 : height
    let divisor = profile.usesImperialUnits ? 2.204_622_621_8 : 1
    let startKG = start / divisor
    let goalKG = goal / divisor
    let paceKG = pace / divisor

    guard (100...250).contains(heightCM) else {
      errorMessage = "Enter a height between 100 and 250 cm."
      return
    }
    guard (20...500).contains(startKG), (20...500).contains(goalKG) else {
      errorMessage = "Enter weights between 20 and 500 kg."
      return
    }
    guard (0.1...2).contains(paceKG) else {
      errorMessage = "Enter a weekly pace between 0.1 and 2.0 kg."
      return
    }

    profile.heightCentimeters = heightCM
    profile.startingKilograms = startKG
    profile.goalKilograms = goalKG
    profile.paceKilogramsPerWeek = paceKG
    do {
      try context.save()
      dismiss()
    } catch {
      errorMessage = error.localizedDescription
    }
  }
}
