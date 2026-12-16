//
//  theme.swift
//  Weight Tracker- Health Journey
//
//  Created by Mac Mini on 08/10/2026.
//

import SwiftUI

enum AppTheme {
  static let background = Color("ThemeBackground")
  static let sidebar = Color("ThemeSidebar")
  static let surface = Color("ThemeSurface")
  static let ink = Color(red: 0.067, green: 0.071, blue: 0.078)
  static let lime = Color(red: 0.73, green: 0.96, blue: 0.32)
  static var accent: Color {
    accent(named: UserDefaults.standard.string(forKey: "appearance.accent") ?? "lime")
  }
  static let violet = Color(red: 0.52, green: 0.43, blue: 0.98)
  static let stroke = Color("ThemeStroke")
  static let subtleFill = Color.primary.opacity(0.055)

  static func accent(named name: String) -> Color {
    switch name {
    case "coral": Color(red: 1, green: 0.39, blue: 0.27)
    case "blue": Color(red: 0.42, green: 0.64, blue: 0.96)
    case "violet": violet
    default: lime
    }
  }

}

extension AppTheme {
  static let purple = violet
  static let border = stroke
  static let black = ink
}

private struct AppScreenEntranceModifier: ViewModifier {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var appeared = false

  func body(content: Content) -> some View {
    content
      .opacity(appeared ? 1 : 0)
      .offset(y: appeared || reduceMotion ? 0 : 10)
      .onAppear {
        guard !appeared else { return }
        if reduceMotion {
          appeared = true
        } else {
          withAnimation(.easeOut(duration: 0.42)) { appeared = true }
        }
      }
  }
}

extension View {
  func appScreenEntrance() -> some View {
    modifier(AppScreenEntranceModifier())
  }
}
