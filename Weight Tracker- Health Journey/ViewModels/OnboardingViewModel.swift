//
//  OnboardingViewModel.swift
//  Weight Tracker- Health Journey
//
//  Created by Mac Mini on 08/10/2026.
//

import Combine
import SwiftData
import SwiftUI

@MainActor
final class OnboardingViewModel: ObservableObject {
  @Published var step = 0
  @Published var displayName = ""
  @Published var imperial = false
  @Published var height = "178"
  @Published var age = "31"
  @Published var weight = "82.4"
  @Published var goal = "70.0"
  @Published var pace = 0.5
  @Published var touchID = false
  @Published var reminder = false
  @Published var error: String?
  @Published private(set) var isFinishing = false

  var normalizedName: String {
    displayName.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  var heightCM: Double? {
    guard imperial else { return Double(height.replacingOccurrences(of: ",", with: ".")) }
    return Self.centimeters(fromImperialHeight: height)
  }
  var startingKG: Double? {
    guard let value = Double(weight) else { return nil }
    return imperial ? value * 0.45359237 : value
  }
  var goalKG: Double? {
    guard let value = Double(goal) else { return nil }
    return imperial ? value * 0.45359237 : value
  }
  var projectedDate: Date? {
    guard let a = startingKG, let b = goalKG, pace > 0 else { return nil }
    let weeks = abs(a - b) / pace
    guard weeks < 520 else { return nil }
    return Calendar.current.date(byAdding: .day, value: Int(ceil(weeks * 7)), to: .now)
  }

  func projectedDate(for weeklyPace: Double) -> Date? {
    guard let current = startingKG, let goal = goalKG, weeklyPace > 0 else { return nil }
    let weeks = abs(current - goal) / weeklyPace
    guard weeks.isFinite, weeks <= 520 else { return nil }
    return Calendar.current.date(byAdding: .day, value: Int(ceil(weeks * 7)), to: .now)
  }
  func next() {
    error = nil
    if step == 1 {
      guard !normalizedName.isEmpty else {
        error = "Enter your name to continue."
        return
      }
      guard normalizedName.count <= 40,
        let h = heightCM, (100...250).contains(h),
        let a = Int(age), (13...120).contains(a),
        let w = startingKG, (20...500).contains(w)
      else {
        error =
          imperial
          ? "Enter height in feet, age and weight in pounds."
          : "Enter valid height, age and weight."
        return
      }
      if goal.isEmpty { goal = weight }
    }
    if step == 2 {
      guard let g = goalKG, (20...500).contains(g) else {
        error = "Enter a valid target weight."
        return
      }
    }
    step = min(step + 1, 3)
  }
  func back() {
    error = nil
    step = max(0, step - 1)
  }

  static func centimeters(fromImperialHeight text: String) -> Double? {
    let cleaned = text.lowercased()
      .replacingOccurrences(of: "feet", with: " ")
      .replacingOccurrences(of: "foot", with: " ")
      .replacingOccurrences(of: "ft", with: " ")
      .replacingOccurrences(of: "inches", with: " ")
      .replacingOccurrences(of: "inch", with: " ")
      .replacingOccurrences(of: "in", with: " ")
      .replacingOccurrences(of: "′", with: " ")
      .replacingOccurrences(of: "'", with: " ")
      .replacingOccurrences(of: "″", with: " ")
      .replacingOccurrences(of: "\"", with: " ")
    let pieces = cleaned.split(whereSeparator: { $0.isWhitespace })
    if pieces.count >= 2, let feet = Double(pieces[0]), let inches = Double(pieces[1]),
      feet >= 0, (0..<12).contains(inches) {
      return (feet * 12 + inches) * 2.54
    }
    if let dot = cleaned.firstIndex(of: ".") {
      let feetPart = cleaned[..<dot]
      let inchPart = cleaned[cleaned.index(after: dot)...]
      if let feet = Double(feetPart), let inches = Double(inchPart),
        !inchPart.isEmpty, inches >= 0, inches < 12 {
        return (feet * 12 + inches) * 2.54
      }
    }
    guard let decimalFeet = Double(cleaned.trimmingCharacters(in: .whitespacesAndNewlines)) else { return nil }
    return decimalFeet * 30.48
  }

  func finish(context: ModelContext) async -> Bool {
    guard !isFinishing else { return false }
    guard !normalizedName.isEmpty, normalizedName.count <= 40,
      let h = heightCM, let a = Int(age), let w = startingKG,
      let g = goalKG, (100...250).contains(h), (13...120).contains(a),
      (20...500).contains(w), (20...500).contains(g)
    else {
      error = "Please complete your profile first."
      return false
    }
    isFinishing = true
    defer { isFinishing = false }
    let descriptor = FetchDescriptor<WeightProfile>(
      sortBy: [SortDescriptor(\.createdAt)]
    )
    let profile: WeightProfile
    if let existingProfile = try? context.fetch(descriptor).first {
      profile = existingProfile
      profile.displayName = normalizedName
      profile.startingKilograms = w
      profile.goalKilograms = g
      profile.heightCentimeters = h
      profile.age = a
      profile.paceKilogramsPerWeek = pace
      profile.usesImperialUnits = imperial
      profile.onboardingComplete = false
    } else {
      profile = WeightProfile(
        displayName: normalizedName, startingKilograms: w,
        goalKilograms: g, heightCentimeters: h, age: a,
        paceKilogramsPerWeek: pace, usesImperialUnits: imperial)
      context.insert(profile)
    }
    profile.cloudSyncEnabled = false
    profile.lockEnabled = false
    profile.reminderEnabled = false
    if touchID {
      guard AuthenticationService.isAvailable else {
        error = "Touch ID is unavailable on this Mac. Turn it off to continue."
        return false
      }
      guard await AuthenticationService.authenticate() else {
        error = "Touch ID authentication was not completed."
        return false
      }
      profile.lockEnabled = true
    }
    if reminder {
      do {
        try await ReminderService.enableMorningReminder()
        profile.reminderEnabled = true
      } catch {
        profile.reminderEnabled = false
        self.error = "Notifications were not authorized. You can enable reminders later."
      }
    }
    let entries = (try? context.fetch(FetchDescriptor<WeightEntry>())) ?? []
    if entries.isEmpty {
      let entry = WeightEntry(date: .now, kilograms: w)
      context.insert(entry)
    }
    do {
      try context.save()
      profile.onboardingComplete = true
      try context.save()
      return true
    } catch {
      self.error = error.localizedDescription
      return false
    }
  }
}
