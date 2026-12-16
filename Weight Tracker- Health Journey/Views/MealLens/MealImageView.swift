import AppKit
import SwiftUI

struct MealImageView: View {
  let image: NSImage?
  let pixelSize: CGSize?
  let detections: [FoodRecognitionResult]

  var body: some View {
    GeometryReader { proxy in
      ZStack {
        RoundedRectangle(cornerRadius: 18).fill(AppTheme.surface)
        if let image {
          Image(nsImage: image).resizable().interpolation(.high).antialiased(true).scaledToFill()
            .frame(width: proxy.size.width, height: proxy.size.height).clipped()
          ForEach(Array(detections.enumerated()), id: \.offset) { _, result in
            if let box = result.boundingBox {
              detectionBox(result, box: box, size: proxy.size)
            }
          }
          if let pixelSize {
            Text("\(Int(pixelSize.width)) × \(Int(pixelSize.height)) px")
              .font(.system(size: 10, weight: .medium, design: .monospaced))
              .foregroundStyle(.white)
              .padding(.horizontal, 8)
              .padding(.vertical, 5)
              .background(.black.opacity(0.68), in: Capsule())
              .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
              .padding(12)
              .accessibilityLabel("Original image dimensions: \(Int(pixelSize.width)) by \(Int(pixelSize.height)) pixels")
          }
        } else {
          VStack(spacing: 12) {
            Image(systemName: "camera.viewfinder").font(.system(size: 42)).foregroundStyle(AppTheme.violet)
            Text("Choose a food photo").font(.system(size: 18, weight: .semibold))
            Text("Recognition runs on-device when a compatible Core ML model is bundled.")
              .font(.system(size: 12)).foregroundStyle(.secondary).multilineTextAlignment(.center)
          }.padding(30)
        }
      }
      .clipShape(RoundedRectangle(cornerRadius: 18))
      .overlay(RoundedRectangle(cornerRadius: 18).stroke(AppTheme.stroke))
    }
  }

  private func detectionBox(_ result: FoodRecognitionResult, box: CGRect, size: CGSize) -> some View {
    let width = box.width * size.width
    let height = box.height * size.height
    let x = box.minX * size.width
    let y = (1 - box.maxY) * size.height
    return RoundedRectangle(cornerRadius: 10)
      .stroke(AppTheme.violet, lineWidth: 1.2)
      .frame(width: width, height: height)
      .overlay(alignment: .topLeading) {
        Text("\(displayName(for: result)) · \(Int((result.confidence * 100).rounded()))%")
          .font(.system(size: 10, weight: .semibold)).padding(.horizontal, 7).padding(.vertical, 3)
          .background(AppTheme.violet, in: RoundedRectangle(cornerRadius: 5)).offset(y: -11)
      }
      .position(x: x + width / 2, y: y + height / 2)
  }

  private func displayName(for result: FoodRecognitionResult) -> String {
    NutritionService.reference(matching: result.label)?.name ?? result.label
  }
}
