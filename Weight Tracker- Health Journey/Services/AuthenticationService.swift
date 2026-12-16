//
//  AuthenticationService.swift
//  Weight Tracker- Health Journey
//
//  Created by Mac Mini on 08/10/2026.
//

import Foundation
import LocalAuthentication

enum AuthenticationService {
  static var isAvailable: Bool {
    let context = LAContext()
    var error: NSError?
    return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
  }
  static func authenticate() async -> Bool {

        let context = LAContext()
    do {
      return try await context.evaluatePolicy(
        .deviceOwnerAuthentication,
        localizedReason: "Unlock Weight Tracker- Health Journey")
    } catch { return false }
  }

    static func authenticateBiometrics(reason: String) async -> Bool {
    let context = LAContext()
    var error: NSError?
    guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
      return false
    }
    do {
      return try await context.evaluatePolicy(
        .deviceOwnerAuthenticationWithBiometrics,
        localizedReason: reason
      )
    } catch { return false }
  }
}
