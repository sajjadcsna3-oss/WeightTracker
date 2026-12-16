import AppKit
import Foundation
import ImageIO
import Observation

@MainActor @Observable
final class MealLensViewModel {
  enum RecognitionState: Equatable {
    case empty, loading, recognized, manualFallback(String), failed(String)
  }

  var image: NSImage?
  var imageData: Data?
  var imagePixelSize: CGSize?
  var ingredients: [FoodItem] = []
  var detections: [FoodRecognitionResult] = []
  var state: RecognitionState = .empty
  var selectedCategory: MealCategory = .lunch
  var showingAddMeal = false
  var errorMessage: String?
  private(set) var categoryImages: [MealCategory: NSImage] = [:]
  private(set) var categoryImagePixelSizes: [MealCategory: CGSize] = [:]
  private let recognizer = FoodRecognitionService()
  private var recognitionTask: Task<Void, Never>?

  var calories: Double { ingredients.reduce(0) { $0 + $1.calories } }
  var protein: Double { ingredients.reduce(0) { $0 + $1.protein } }
  var carbohydrates: Double { ingredients.reduce(0) { $0 + $1.carbohydrates } }
  var fat: Double { ingredients.reduce(0) { $0 + $1.fat } }
  var canSave: Bool {
    !ingredients.isEmpty && calories > 0
      && ingredients.allSatisfy { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && $0.grams > 0 }
  }

  func loadImage(from url: URL) {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    do {
      let data = try Data(contentsOf: url)
      guard let source = CGImageSourceCreateWithData(data as CFData, nil),
        let pixelSize = Self.pixelSize(of: source),
        let image = Self.fullResolutionImage(from: source, pixelSize: pixelSize)
      else { throw FoodRecognitionError.invalidImage }
      imageData = data
      imagePixelSize = pixelSize
      categoryImages[selectedCategory] = image
      categoryImagePixelSizes[selectedCategory] = pixelSize
      beginRecognition(of: image)
    } catch {
      state = .failed(error.localizedDescription)
    }
  }

  func selectCategory(_ category: MealCategory) {
    guard category != selectedCategory else { return }
    selectedCategory = category
    if let savedImage = categoryImages[category] {
      imagePixelSize = categoryImagePixelSizes[category]
      beginRecognition(of: savedImage)
    } else {
      recognitionTask?.cancel()
      image = nil
      imageData = nil
      imagePixelSize = nil
      ingredients = []
      detections = []
      state = .empty
    }
  }

  private func beginRecognition(of image: NSImage) {
      self.image = image
      ingredients = []
      detections = []
      state = .loading
      recognitionTask?.cancel()
      let category = selectedCategory
      recognitionTask = Task { await recognize(image, for: category) }
  }

  /// Decodes a single, full-pixel representation so SwiftUI cannot select a
  /// low-resolution preview embedded in the photo when drawing the large scan.
  private static func pixelSize(of source: CGImageSource) -> CGSize? {
    guard let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? Int,
      let height = properties[kCGImagePropertyPixelHeight] as? Int
    else { return nil }
    return CGSize(width: width, height: height)
  }

  private static func fullResolutionImage(from source: CGImageSource, pixelSize: CGSize) -> NSImage? {
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: Int(max(pixelSize.width, pixelSize.height)),
      kCGImageSourceShouldCacheImmediately: true
    ]
    guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
    return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
  }

  func add(_ reference: NutritionReference, grams: Double = 100) {
    ingredients.append(NutritionService.item(from: reference, grams: grams))
    if case .empty = state { state = .manualFallback("Enter ingredients and portions manually.") }
  }

  func remove(_ item: FoodItem) { ingredients.removeAll { $0.id == item.id } }

  func clearScan() {
    recognitionTask?.cancel()
    image = nil
    imageData = nil
    imagePixelSize = nil
    ingredients = []
    detections = []
    state = .empty
    categoryImages[selectedCategory] = nil
    categoryImagePixelSizes[selectedCategory] = nil
  }

  private func recognize(_ image: NSImage, for category: MealCategory) async {
    do {
      let results = try await Task.detached { [recognizer] in try await recognizer.recognize(image: image) }.value
      guard !Task.isCancelled, category == selectedCategory else { return }
      detections = results.filter { $0.boundingBox != nil }
      var recognizedNames = Set<String>()
      ingredients = results.compactMap { result -> FoodItem? in
        guard let reference = NutritionService.reference(matching: result.label),
          recognizedNames.insert(reference.name).inserted
        else { return nil }
        return NutritionService.item(from: reference, confidence: result.confidence)
      }
      if ingredients.isEmpty {
        state = .manualFallback("Apple Vision analyzed the photo but could not confidently match a supported food. Add or correct ingredients manually.")
      } else {
        state = .recognized
      }
    } catch FoodRecognitionError.modelUnavailable {
      guard !Task.isCancelled, category == selectedCategory else { return }
      state = .manualFallback(FoodRecognitionError.modelUnavailable.localizedDescription)
    } catch {
      guard !Task.isCancelled, category == selectedCategory else { return }
      state = .failed(error.localizedDescription)
    }
  }
}
