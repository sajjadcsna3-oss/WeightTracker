//
//  ReminderService.swift
//  Weight Tracker- Health Journey
//
//  Created by Mac Mini on 08/10/2026.
//
import Foundation
import UserNotifications

enum ReminderService {
  static let identifier = "weight.morning.reminder"
  static let fastingIdentifier = "fasting.completion.reminder"
  static let waterIdentifierPrefix = "water.reminder."

  enum EnableError: LocalizedError {
    case denied

    var errorDescription: String? {
      "Notifications are disabled. Enable them in System Settings to use reminders."
    }
  }

  @MainActor
  static func enableMorningReminder(hour: Int = 7, minute: Int = 30) async throws {
    let center = UNUserNotificationCenter.current()
    try await ensureAuthorization(center)

    let content = UNMutableNotificationContent()
    content.title = "Log your weight"
    content.body = "A quick morning check-in helps you see your progress."
    content.sound = .default
    var components = DateComponents()
    components.hour = min(max(hour, 0), 23)
    components.minute = min(max(minute, 0), 59)
    let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
    let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
    try await center.add(request)
  }

  static func disableMorningReminder() {
    UNUserNotificationCenter.current().removePendingNotificationRequests(
      withIdentifiers: [identifier])
  }


  static func isMorningReminderEnabled() async -> Bool {
    let requests = await UNUserNotificationCenter.current().pendingNotificationRequests()
    return requests.contains { $0.identifier == identifier }
  }

  @MainActor
  static func scheduleFastingCompletion(at date: Date) async throws {
    let center = UNUserNotificationCenter.current()
    try await ensureAuthorization(center)
    center.removePendingNotificationRequests(withIdentifiers: [fastingIdentifier])

    let content = UNMutableNotificationContent()
    content.title = "Fasting window complete"
    content.body = "You reached your fasting goal. Your eating window can begin now."
    content.sound = .default
    let components = Calendar.current.dateComponents(
      [.year, .month, .day, .hour, .minute], from: date)
    let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    try await center.add(UNNotificationRequest(
      identifier: fastingIdentifier, content: content, trigger: trigger))
  }

  static func disableFastingCompletion() {
    UNUserNotificationCenter.current().removePendingNotificationRequests(
      withIdentifiers: [fastingIdentifier])
  }

  @MainActor
  static func enableWaterReminders(
    everyHours interval: Int,
    startHour: Int = 8,
    endHour: Int = 22
  ) async throws {
    let center = UNUserNotificationCenter.current()
    try await ensureAuthorization(center)
    disableWaterReminders()

    let safeInterval = min(max(interval, 1), 6)
    let safeStart = min(max(startHour, 0), 23)
    let safeEnd = min(max(endHour, safeStart), 23)
    for hour in stride(from: safeStart, through: safeEnd, by: safeInterval) {
      let content = UNMutableNotificationContent()
      content.title = "Time to drink water"
      content.body = "A glass of water will help you stay on track with today's goal."
      content.sound = .default
      var components = DateComponents()
      components.hour = hour
      let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
      try await center.add(UNNotificationRequest(
        identifier: "\(waterIdentifierPrefix)\(hour)", content: content, trigger: trigger))
    }
  }

  static func disableWaterReminders() {
    let identifiers = (0...23).map { "\(waterIdentifierPrefix)\($0)" }
    UNUserNotificationCenter.current().removePendingNotificationRequests(
      withIdentifiers: identifiers)
  }

  static func areWaterRemindersEnabled() async -> Bool {
    let requests = await UNUserNotificationCenter.current().pendingNotificationRequests()
    return requests.contains { $0.identifier.hasPrefix(waterIdentifierPrefix) }
  }

  @MainActor
  private static func ensureAuthorization(_ center: UNUserNotificationCenter) async throws {
    let settings = await center.notificationSettings()
    let granted: Bool
    switch settings.authorizationStatus {
    case .authorized, .provisional: granted = true
    case .notDetermined:
      granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
    default: granted = false
    }
    guard granted else { throw EnableError.denied }
  }
}
