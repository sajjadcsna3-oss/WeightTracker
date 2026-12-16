import Foundation
import Observation
import SwiftData
import SwiftUI

@MainActor @Observable
final class SettingsViewModel {
  var alertMessage: String?
  var isUpdatingLock = false
  var isUpdatingReminder = false
  private(set) var reminderScheduled = false

  var lockSubtitle: LocalizedStringKey {
    AuthenticationService.isAvailable ? "Require on open" : "Touch ID unavailable"
  }

  var reminderSubtitle: LocalizedStringKey {
    reminderScheduled ? "Scheduled daily" : "Off"
  }

  func setUnits(imperial: Bool, profile: WeightProfile?, context: ModelContext) {
    guard let profile else { return }
    profile.usesImperialUnits = imperial
    save(context)
  }

  func setLockEnabled(_ enabled: Bool, profile: WeightProfile?, context: ModelContext) async {
    guard let profile else { return }
    guard !enabled || AuthenticationService.isAvailable else {
      alertMessage = "Touch ID is not configured or available on this Mac."
      return
    }
    isUpdatingLock = true
    defer { isUpdatingLock = false }
    if enabled {
      let authenticated = await AuthenticationService.authenticateBiometrics(reason: "Enable Touch ID lock")
      if !authenticated {
        alertMessage = "Touch ID authentication was not completed."
        return
      }
    }
    profile.lockEnabled = enabled
    save(context)
  }

  func setReminderEnabled(_ enabled: Bool, profile: WeightProfile?, context: ModelContext) async {
    guard let profile else { return }
    isUpdatingReminder = true
    defer { isUpdatingReminder = false }
    if enabled {
      do {
        try await ReminderService.enableMorningReminder(
          hour: profile.reminderHour, minute: profile.reminderMinute)
        profile.reminderEnabled = true
        reminderScheduled = true
      } catch {
        profile.reminderEnabled = false
        reminderScheduled = false
        alertMessage = error.localizedDescription
      }
    } else {
      ReminderService.disableMorningReminder()
      profile.reminderEnabled = false
      reminderScheduled = false
    }
    save(context)
  }

  func setReminderTime(_ date: Date, profile: WeightProfile?, context: ModelContext) async {
    guard let profile else { return }
    let components = Calendar.current.dateComponents([.hour, .minute], from: date)
    profile.reminderHour = components.hour ?? 7
    profile.reminderMinute = components.minute ?? 30
    if profile.reminderEnabled {
      do {
        try await ReminderService.enableMorningReminder(
          hour: profile.reminderHour, minute: profile.reminderMinute)
        reminderScheduled = true
      } catch {
        reminderScheduled = false
        profile.reminderEnabled = false
        alertMessage = error.localizedDescription
      }
    }
    save(context)
  }

  func refreshSystemState(profile: WeightProfile?, context: ModelContext) async {
    guard let profile else { return }
    reminderScheduled = await ReminderService.isMorningReminderEnabled()
    profile.reminderEnabled = reminderScheduled
    // The legacy flag is kept on the model for migration safety, but no sync is
    // advertised until a real CloudKit-backed ModelContainer is configured.
    profile.cloudSyncEnabled = false
    if !AuthenticationService.isAvailable { profile.lockEnabled = false }
    save(context)
  }

  func importCSV(_ result: Result<URL, Error>, entries: [WeightEntry], context: ModelContext) {
    do {
      let url = try result.get()
      let access = url.startAccessingSecurityScopedResource()
      defer { if access { url.stopAccessingSecurityScopedResource() } }
      let rows = try CSVService.parse(String(contentsOf: url, encoding: .utf8))
      let existing = Set(entries.map { Self.entryKey(date: $0.date, kilograms: $0.kilograms) })
      var keys = existing
      var count = 0
      for row in rows where keys.insert(Self.entryKey(date: row.date, kilograms: row.kilograms)).inserted {
        context.insert(WeightEntry(date: row.date, kilograms: row.kilograms, bodyFatPercent: row.bodyFatPercent, note: row.note, source: "CSV import"))
        count += 1
      }
      try context.save()
      alertMessage = "Imported \(count) entr\(count == 1 ? "y" : "ies")."
    } catch {
      alertMessage = error.localizedDescription
    }
  }

  func report(_ error: Error) { alertMessage = error.localizedDescription }

  private func save(_ context: ModelContext) {
    do { try context.save() } catch { alertMessage = error.localizedDescription }
  }

  private static func entryKey(date: Date, kilograms: Double) -> String {
    "\(date.timeIntervalSinceReferenceDate.rounded())|\((kilograms * 100).rounded())"
  }
}
