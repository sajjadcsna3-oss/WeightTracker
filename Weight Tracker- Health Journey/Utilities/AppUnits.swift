import Foundation

enum AppUnits {
  static let poundsPerKilogram = 2.204_622_621_8

  static func weight(fromKilograms kilograms: Double, imperial: Bool) -> Double {
    imperial ? kilograms * poundsPerKilogram : kilograms
  }

  static func kilograms(fromDisplayWeight weight: Double, imperial: Bool) -> Double {
    imperial ? weight / poundsPerKilogram : weight
  }

  static func height(fromCentimeters centimeters: Double, imperial: Bool) -> Double {
    imperial ? centimeters / 2.54 : centimeters
  }

  static func centimeters(fromDisplayHeight height: Double, imperial: Bool) -> Double {
    imperial ? height * 2.54 : height
  }

  static func weightUnit(imperial: Bool) -> String { imperial ? "lb" : "kg" }
  static func heightUnit(imperial: Bool) -> String { imperial ? "in" : "cm" }
  static func paceUnit(imperial: Bool) -> String { imperial ? "lb/wk" : "kg/wk" }

  static func weightText(_ kilograms: Double, imperial: Bool, signed: Bool = false) -> String {
    let value = weight(fromKilograms: kilograms, imperial: imperial)
    let number = String(format: signed ? "%+.1f" : "%.1f", value)
    return "\(number) \(weightUnit(imperial: imperial))"
  }

  static func heightText(_ centimeters: Double, imperial: Bool) -> String {
    guard imperial else { return String(format: "%.0f cm", centimeters) }
    let totalInches = Int((centimeters / 2.54).rounded())
    return "\(totalInches / 12) ft \(totalInches % 12) in"
  }
}
