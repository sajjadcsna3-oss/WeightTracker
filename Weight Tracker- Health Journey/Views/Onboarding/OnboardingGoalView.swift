//
//  OnboardingGoalView.swift
//  Weight Tracker- Health Journey
//
//  Created by Mac Mini on 08/10/2026.
//
import SwiftUI

struct OnboardingGoalView: View {
  @ObservedObject var vm: OnboardingViewModel

  private let paceOptions: [(value: Double, title: String)] = [
    (0.25, "Gentle"),
    (0.50, "Steady"),
    (0.75, "Focused"),
  ]

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Text("Where are\nyou headed?")
        .font(.system(size: 33, weight: .bold))
        .tracking(-1)
        .foregroundStyle(.primary)

      HStack {
        VStack(alignment: .leading, spacing: 2) {
          Text("NOW")
            .font(.system(size: 10, design: .monospaced))
            .foregroundStyle(.secondary)
          Text(vm.weight.isEmpty ? "—" : vm.weight)
            .font(.system(size: 29))
            .foregroundStyle(.primary)
        }

        Spacer()
        Image(systemName: "arrow.right")
          .font(.system(size: 20, weight: .regular))
          .foregroundStyle(.secondary)
        Spacer()

        VStack(alignment: .trailing, spacing: 2) {
          Text("GOAL")
            .font(.system(size: 10, design: .monospaced))
            .foregroundStyle(.secondary)
          HStack(alignment: .lastTextBaseline, spacing: 1) {
            TextField("Goal", text: $vm.goal)
              .textFieldStyle(.plain)
              .multilineTextAlignment(.trailing)
              .font(.system(size: 29, weight: .semibold))
              .foregroundStyle(.primary)
              .frame(width: 90)
            Text(vm.imperial ? "lb" : "kg")
              .font(.system(size: 11))
              .foregroundStyle(.secondary)
          }
        }
      }
      .padding(.horizontal, 20)
      .frame(height: 96)
      .background(AppTheme.surface)
      .clipShape(RoundedRectangle(cornerRadius: 17))
      .overlay(RoundedRectangle(cornerRadius: 17).stroke(AppTheme.stroke))
      .padding(.top, 18)

      Text("Pace")
        .font(.system(size: 13))
        .foregroundStyle(.secondary)
        .padding(.top, 19)
        .padding(.bottom, 18)

      VStack(spacing: 8) {
        ForEach(paceOptions, id: \.value) { option in
          Button {
            vm.pace = option.value
          } label: {
            HStack {
              Text("\(option.title) · \(paceText(option.value)) \(vm.imperial ? "lb/wk" : "kg/wk")")
              Spacer()
              Text(goalDate(for: option.value))
                .foregroundStyle(vm.pace == option.value ? AppTheme.ink : Color.secondary)
            }
            .font(.system(size: 13, weight: vm.pace == option.value ? .semibold : .regular))
            .foregroundStyle(vm.pace == option.value ? AppTheme.ink : Color.primary)
            .padding(.horizontal, 15)
            .frame(height: 52)
            .background(vm.pace == option.value ? AppTheme.accent : AppTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
              RoundedRectangle(cornerRadius: 12)
                .stroke(vm.pace == option.value ? AppTheme.ink : AppTheme.stroke))
            .contentShape(Rectangle())
          }
          .buttonStyle(.plain)
        }
      }

      Spacer()

      HStack {
        Button("Back", action: vm.back)
          .buttonStyle(.plain)
          .font(.system(size: 13))
          .foregroundStyle(.secondary)
        Spacer()
        OnboardingButton(title: "Set goal", action: vm.next)
      }
    }
  }

  private func paceText(_ pace: Double) -> String {
    let displayed = vm.imperial ? pace * 2.204_622_621_8 : pace
    return displayed >= 1 ? String(format: "%.1f", displayed) : String(format: "%.2f", displayed)
  }

  private func goalDate(for pace: Double) -> String {
    vm.projectedDate(for: pace)?.formatted(.dateTime.month(.abbreviated).year()) ?? "—"
  }
}

#Preview {
  OnboardingGoalView(vm: OnboardingViewModel())
    .padding()
    .frame(width: 520, height: 650)
    .background(AppTheme.background)
}
