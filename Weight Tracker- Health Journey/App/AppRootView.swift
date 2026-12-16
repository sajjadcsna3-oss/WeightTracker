
//
//  AppRootView.swift
//  Weight Tracker- Health Journey
//
//  Created by Mac Mini on 08/10/2026.
//
import SwiftData
import SwiftUI

struct AppRootView: View {
  @Environment(\.scenePhase) private var scenePhase
  @Query private var profiles: [WeightProfile]
  @AppStorage("appearance.mode") private var appearanceMode = "auto"
  @AppStorage("appearance.accent") private var accentName = "lime"
  @AppStorage("app.language") private var languageCode = AppLanguage.english.rawValue
  @State private var phase: AppLaunchPhase = .splash
  @State private var unlocked = false
  @State private var authenticating = false

  var body: some View {
    ResponsiveAppContainer {
      ZStack {
        switch phase {

      case .splash:
        SplashView()
          .transition(.opacity)

      case .onboarding:
        OnboardingFlowView {
          unlocked = true
          withAnimation(.easeInOut(duration: 0.35)) {
            phase = .main
          }
        }
        .transition(.opacity)

      case .main:
        if let profile = completedProfile, profile.lockEnabled && !unlocked {
          lockScreen
            .transition(.opacity)
        } else {
          ContentView()
            .transition(.opacity)
        }
        }
      }
    }
    .frame(minWidth: 900, minHeight: 650)
    .preferredColorScheme(preferredColorScheme)
    .tint(AppTheme.accent(named: accentName))
    .environment(\.locale, selectedLanguage.locale)
    .environment(\.layoutDirection, selectedLanguage.layoutDirection)
    // Recreate stateful controls (notably Picker and NavigationSplitView) when
    // the in-app locale changes. SwiftUI text still resolves through the
    // locale environment, while this prevents controls from retaining labels
    // produced under the previous locale.
    .id(languageCode)
    .task {
      await PremiumService.shared.refreshEntitlements()
      guard phase == .splash else { return }
      try? await Task.sleep(for: .milliseconds(1600))
      guard !Task.isCancelled else { return }
      withAnimation(.easeInOut(duration: 0.35)) {
        phase = completedProfile == nil ? .onboarding : .main
      }
    }
    .onChange(of: scenePhase) { _, newPhase in
      if newPhase != .active, completedProfile?.lockEnabled == true {
        unlocked = false
      }
      if newPhase == .active {
        Task { await PremiumService.shared.refreshEntitlements() }
      }
    }
  }

  private var preferredColorScheme: ColorScheme? {
    switch appearanceMode {
    case "light": .light
    case "dark": .dark
    default: nil
    }
  }

  private var selectedLanguage: AppLanguage {
    AppLanguage(rawValue: languageCode) ?? .english
  }

  private var completedProfile: WeightProfile? {
    return profiles.first(where: \.onboardingComplete)
  }

  private var lockScreen: some View {
    VStack(spacing: 16) {
      Image(systemName: "lock.shield")
        .font(.system(size: 42))

      Text("Weight Tracker- Health Journey is locked")
        .font(.title2.bold())

      Button("Unlock") {
        Task {
          await unlock()
        }
      }
      .buttonStyle(.borderedProminent)
      .disabled(authenticating)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(AppTheme.background)
    .task {
      await unlock()
    }
  }

  @MainActor private func unlock() async {
    guard !authenticating else { return }
    authenticating = true
    unlocked = await AuthenticationService.authenticate()
    authenticating = false
  }
}

private enum AppLaunchPhase {
  case splash
  case onboarding
  case main
}

#Preview {
  AppRootView()
    .modelContainer(for: [WeightProfile.self, WeightEntry.self, MealEntry.self, FoodItem.self, Challenge.self, FastingSession.self, WeightPlan.self, WaterLog.self], inMemory: true)
}
