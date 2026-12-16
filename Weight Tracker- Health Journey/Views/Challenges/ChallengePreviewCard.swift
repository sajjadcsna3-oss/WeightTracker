//
//  ChallengePreviewCard.swift
//  Weight Tracker- Health Journey
//
//  Created by Mac Mini on 08/10/2026.
//

import SwiftUI

struct ChallengePreviewCard: View {
  let title: String
  let subtitle: String
  var isActive = true

  var body: some View {
    HStack(spacing: 12) {
      HStack(spacing: -8) {
        if isActive {
          avatar("Y", color: .brown)
          avatar("+", color: .pink)
        } else {
          Image(systemName: "person.2.badge.plus")
            .font(.system(size: 18))
            .frame(width: 52, height: 30)
            .foregroundStyle(AppTheme.accent)
        }
      }

      VStack(alignment: .leading, spacing: 4) {
        Text(title)
          .font(.system(size: 12, weight: .semibold))

        Text(subtitle)
          .font(.system(size: 11))
          .foregroundStyle(.secondary)
      }

      Spacer()
    }
    .padding(.horizontal, 16)
    .frame(maxWidth: .infinity, alignment: .leading)
    .frame(height: 64)
    .background(AppTheme.surface)
    .clipShape(RoundedRectangle(cornerRadius: 17))
    .overlay {
      RoundedRectangle(cornerRadius: 17)
        .stroke(AppTheme.border)
    }
  }

  private func avatar(_ letter: String, color: Color) -> some View {
    Text(letter)
      .font(.system(size: 12, weight: .bold))
      .foregroundStyle(.white)
      .frame(width: 30, height: 30)
      .background(color)
      .clipShape(Circle())
      .overlay {
        Circle().stroke(.white, lineWidth: 2)
      }
  }
}

#Preview {
  ChallengePreviewCard(title: "October Cut", subtitle: "Day 12 of 30 · Most % lost")
    .padding()
    .frame(width: 340)
    .background(AppTheme.background)
}
