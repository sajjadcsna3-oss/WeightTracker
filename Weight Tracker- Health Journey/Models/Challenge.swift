import Foundation
import SwiftData

enum ChallengeKind: String, CaseIterable, Identifiable {
  case percentage = "Most % lost"
  case goal = "First to goal"
  case streak = "Logging streak"
  var id: String { rawValue }
  var icon: String {
    switch self { case .percentage: "percent"; case .goal: "flag"; case .streak: "flame" }
  }
}

@Model
final class Challenge {
  var id = UUID()
  var name = "Challenge"
  var kindRawValue = ChallengeKind.percentage.rawValue
  var startDate = Date()
  var durationDays = 30
  var target = 3.5
  var startingKilograms = 0.0
  var inviteCode = ""
  var createdAt = Date()

  init(name: String, kind: ChallengeKind, startDate: Date, durationDays: Int,
       target: Double, startingKilograms: Double) {
    self.name = name
    self.kindRawValue = kind.rawValue
    self.startDate = startDate
    self.durationDays = durationDays
    self.target = target
    self.startingKilograms = startingKilograms
    self.inviteCode = Self.makeCode()
  }

  var kind: ChallengeKind { ChallengeKind(rawValue: kindRawValue) ?? .percentage }
  var endDate: Date { Calendar.current.date(byAdding: .day, value: durationDays, to: startDate) ?? startDate }
  var isComplete: Bool { Date() >= endDate }

  private static func makeCode() -> String {
    let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
    return "WT-" + String((0..<4).compactMap { _ in alphabet.randomElement() })
  }
}
