//
//  OnboardingProfileView.swift
//  Weight Tracker- Health Journey
//
//  Created by Mac Mini on 08/10/2026.
//
import SwiftUI

struct OnboardingProfileView: View {
  @ObservedObject var vm: OnboardingViewModel
  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      Text("A little\nabout you.").font(.system(size: 33, weight: .bold))
        .tracking(-1)
        .foregroundStyle(.primary)
      Text("Used for BMI and healthy-range targets. Stays on your Mac.")
        .font(.system(size: 13))
        .foregroundStyle(.secondary)
      HStack(spacing: 4) {
        unitButton("kg · cm", imperial: false)
        unitButton("lbs · ft", imperial: true)
      }.padding(4)
        .background(AppTheme.stroke.opacity(0.55))
        .clipShape(RoundedRectangle(cornerRadius: 12))
      OnboardingField(title: "Name", value: $vm.displayName, unit: "")
      OnboardingField(title: "Height", value: $vm.height, unit: vm.imperial ? "ft" : "cm")
      OnboardingField(title: "Age", value: $vm.age, unit: "")
      OnboardingField(title: "Current weight", value: $vm.weight, unit: vm.imperial ? "lb" : "kg")
      Spacer()
      HStack {
        Button("Back", action: vm.back)
          .buttonStyle(.plain)
          .foregroundStyle(.secondary)
        Spacer()
        OnboardingButton(title: "Continue", action: vm.next)
      }
    }
  }
    
  private func unitButton(_ title: String, imperial: Bool) -> some View {
    Button {
      guard vm.imperial != imperial else { return }
      let oldImperial = vm.imperial
      if imperial, let centimeters = Double(vm.height.replacingOccurrences(of: ",", with: ".")) {
          let totalInches = Int((centimeters / 2.54).rounded())
          vm.height = "\(totalInches / 12)' \(totalInches % 12)\""
      } else if !imperial, oldImperial,
        let centimeters = OnboardingViewModel.centimeters(fromImperialHeight: vm.height) {
          vm.height = String(format: "%.0f", centimeters)
      } else if imperial != oldImperial {
          vm.height = ""
      }
      if let w = Double(vm.weight.replacingOccurrences(of: ",", with: ".")) {
        vm.weight = String(format: "%.1f", imperial ? w / 0.45359237 : w * 0.45359237)
      } else {
        vm.weight = ""
      }
      if let g = Double(vm.goal) {
        vm.goal = String(format: "%.1f", imperial ? g / 0.45359237 : g * 0.45359237)
      }
      vm.imperial = imperial
    } label: {
      Text(title).font(.system(size: 13, weight: vm.imperial == imperial ? .semibold : .regular))
        .frame(maxWidth: .infinity).frame(height: 38)
        .background(vm.imperial == imperial ? AppTheme.surface : .clear)
        .clipShape(RoundedRectangle(cornerRadius: 9))
        .foregroundStyle(.primary)
        .contentShape(Rectangle())
    }

    .buttonStyle(.plain)
  }
}

#Preview {
  OnboardingProfileView(vm: OnboardingViewModel())
    .padding()
    .frame(width: 520, height: 650)
    .background(AppTheme.background)
}
