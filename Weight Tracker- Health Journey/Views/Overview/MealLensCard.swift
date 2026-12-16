//
//  MealLensCard.swift
//  Weight Tracker- Health Journey
//
//  Created by Mac Mini on 08/10/2026.
//

import SwiftUI

struct MealLensCard: View {
  let consumed: Double
  let target: Double
  let latestMeal: MealEntry?

  private var progress: Double {
    guard target > 0 else { return 0 }
    return min(max(consumed / target, 0), 1)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 15) {
      HStack {
        Label("Meal Lens", systemImage: "sparkles")
          .font(.system(size: 12, weight: .semibold))
        Spacer()
        Text("PRO").font(.system(size: 9, weight: .bold))
          .padding(4).background(AppTheme.purple, in: RoundedRectangle(cornerRadius: 4))
      }
      HStack(alignment: .firstTextBaseline, spacing: 5) {
        Text("\(Int(consumed.rounded()))").font(.system(size: 22, weight: .semibold))
        Text("/ \(Int(target.rounded())) kcal").font(.system(size: 11)).foregroundStyle(.white.opacity(0.7))
      }
      GeometryReader { proxy in
        ZStack(alignment: .leading) {
          Capsule().fill(.white.opacity(0.12)).frame(height: 6)
          Capsule().fill(AppTheme.violet).frame(width: proxy.size.width * progress, height: 6)
        }
      }.frame(height: 6)
      Text(summary)
        .font(.system(size: 11)).foregroundStyle(.white.opacity(0.7))
      Spacer()
    }
    .padding(16).foregroundStyle(.white)
    .frame(maxWidth: .infinity, alignment: .leading).frame(height: 224)
    .background(Color(red: 0.11, green: 0.09, blue: 0.19), in: RoundedRectangle(cornerRadius: 19))
  }

  private var summary: String {
    guard let latestMeal else { return "No meals logged today · open Meal Lens to add one" }
    return "\(latestMeal.category.rawValue): \(latestMeal.name) · \(Int(latestMeal.calories.rounded())) kcal"
  }
}

#Preview {
  MealLensCard(consumed: 1_420, target: 1_850, latestMeal: nil)
    .padding()
    .frame(width: 340)
    .background(AppTheme.background)
}
