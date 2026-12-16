//
//  OnboardingPermissionsView.swift
//  Weight Tracker- Health Journey
//
//  Created by Mac Mini on 08/10/2026.
//

import SwiftUI

struct OnboardingPermissionsView: View {
  @ObservedObject var vm: OnboardingViewModel
  let finish: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      title

      settingRow(
        title: "Touch ID lock",
        subtitle: AuthenticationService.isAvailable ? "Ask when opening" : "Touch ID unavailable",
        icon: "touchid",
        isOn: $vm.touchID,
        enabled: AuthenticationService.isAvailable
      )
      .padding(.bottom, 8)

      settingRow(
        title: "Morning reminder",
        subtitle: "07:30 daily",
        icon: "bell",
        isOn: $vm.reminder
      )
      .padding(.bottom, 16)

      trialBanner

      Spacer()

      bottomButtons
    }
    .font(.system(size: 13))
  }

  private var title: some View {
    Text("Protect it.\nStay consistent.")
      .font(.system(size: 33, weight: .bold))
      .tracking(-1)
      .foregroundStyle(.primary)
      .padding(.bottom, 15)
  }

  private var trialBanner: some View {
    Label("Meal Lens is available with Weight Tracker Pro", systemImage: "sparkles")
      .font(.system(size: 13))
      .foregroundStyle(AppTheme.violet)
      .frame(maxWidth: .infinity, minHeight: 43, alignment: .leading)
      .padding(.horizontal, 14)
      .background(AppTheme.violet.opacity(0.12))
      .cornerRadius(11)
  }

  private var bottomButtons: some View {
    HStack {
      Button("Back") {
        vm.back()
      }
      .buttonStyle(.plain)
      .foregroundStyle(.secondary)

      Spacer()

      OnboardingButton(
        title: vm.isFinishing ? "Setting up…" : "Start tracking",
        style: .lime,
        action: finish
      )
      .disabled(vm.isFinishing)
    }
  }

  private func settingRow(
    title: String,
    subtitle: String,
    icon: String,
    isOn: Binding<Bool>,
    enabled: Bool = true
  ) -> some View {
    Button {
      guard enabled else { return }
      withAnimation { isOn.wrappedValue.toggle() }
    } label: {
      HStack(spacing: 13) {
        Image(systemName: icon)
          .font(.system(size: 16))
          .frame(width: 35, height: 35)
          .background(AppTheme.subtleFill)
          .cornerRadius(10)

        VStack(alignment: .leading, spacing: 2) {
          Text(title)
            .font(.system(size: 14, weight: .semibold))
          Text(subtitle)
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
        }

        Spacer()

        switchControl(isOn: isOn.wrappedValue)
      }
      .padding(.horizontal, 14)
      .frame(maxWidth: .infinity, minHeight: 62)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .background(AppTheme.surface)
    .cornerRadius(14)
    .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.stroke))
    .foregroundStyle(.primary)
    .opacity(enabled ? 1 : 0.55)
    .disabled(!enabled)
    .accessibilityValue(isOn.wrappedValue ? "On" : "Off")
  }

  private func switchControl(isOn: Bool) -> some View {
    HStack(spacing: 0) {
      if isOn { Spacer() }
      Circle().fill(AppTheme.surface).frame(width: 19, height: 19)
      if !isOn { Spacer() }
    }
    .padding(2)
    .frame(width: 39, height: 23)
    .background(isOn ? AppTheme.ink : AppTheme.stroke)
    .clipShape(Capsule())
  }
}

#Preview {
  OnboardingPermissionsView(vm: OnboardingViewModel(), finish: {})
    .padding()
    .frame(width: 520, height: 650)
    .background(AppTheme.background)
}
