import Foundation
import SwiftData

@Model
final class FastingSession {
  var id: UUID = UUID()
  var startedAt: Date = Date()
  var endedAt: Date?
  var plannedHours: Int = 16

  init(startedAt: Date = .now, plannedHours: Int) {
    self.id = UUID()
    self.startedAt = startedAt
    self.plannedHours = plannedHours
  }

  var plannedEnd: Date {
    startedAt.addingTimeInterval(TimeInterval(plannedHours * 3600))
  }

  var isActive: Bool { endedAt == nil }
  var completed: Bool { (endedAt ?? .now) >= plannedEnd }
}

@Model
final class WeightPlan {
  var id: UUID = UUID()
  var name: String = "My weight plan"
  var startingKilograms: Double = 0
  var targetKilograms: Double = 0
  var weeklyPaceKilograms: Double = 0.5
  var startedAt: Date = Date()
  var targetDate: Date = Date()
  var isActive: Bool = true

  init(
    name: String,
    startingKilograms: Double,
    targetKilograms: Double,
    weeklyPaceKilograms: Double,
    startedAt: Date = .now,
    targetDate: Date,
    isActive: Bool = true
  ) {
    self.id = UUID()
    self.name = name
    self.startingKilograms = startingKilograms
    self.targetKilograms = targetKilograms
    self.weeklyPaceKilograms = weeklyPaceKilograms
    self.startedAt = startedAt
    self.targetDate = targetDate
    self.isActive = isActive
  }

  func progress(currentKilograms: Double) -> Double {
    let total = targetKilograms - startingKilograms
    guard abs(total) > 0.01 else { return 1 }
    return min(max((currentKilograms - startingKilograms) / total, 0), 1)
  }
}

@Model
final class WaterLog {
  var id: UUID = UUID()
  var date: Date = Date()
  var milliliters: Int = 250

  init(date: Date = .now, milliliters: Int = 250) {
    self.id = UUID()
    self.date = date
    self.milliliters = milliliters
  }
}
