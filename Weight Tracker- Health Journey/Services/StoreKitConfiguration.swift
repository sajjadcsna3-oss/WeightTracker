import Foundation

enum StoreKitConfiguration {
  // DEVELOPMENT PLACEHOLDERS. Replace these three values with the exact IDs
  // created in App Store Connect before submitting the app.
  static let monthlyProductID = "com.weighttracker.pro.monthly"
  static let yearlyProductID = "com.weighttracker.pro.yearly"
  static let familyYearlyProductID = "com.weighttracker.pro.family.yearly"

  private static let placeholderPrefix = "com.example."

  static var productIDs: Set<String> {
    Set([monthlyProductID, yearlyProductID, familyYearlyProductID].filter { !$0.isEmpty })
  }

  static var isConfigured: Bool {
#if DEBUG
    // Debug builds may use the bundled WeightTracker.storekit test products.
    return !monthlyProductID.isEmpty && !yearlyProductID.isEmpty
#else
    [monthlyProductID, yearlyProductID].allSatisfy {
      !$0.isEmpty && !$0.hasPrefix(placeholderPrefix)
    }
#endif
  }

  static func productID(for plan: PremiumPlan) -> String {
    switch plan {
    case .monthly: monthlyProductID
    case .yearly: yearlyProductID
    case .family: familyYearlyProductID
    }
  }
}

enum PremiumPlan: String, CaseIterable, Identifiable {
  case yearly, monthly, family
  var id: String { rawValue }
  var title: String {
    switch self { case .yearly: "Yearly"; case .monthly: "Monthly"; case .family: "Family" }
  }
  var subtitle: String {
    switch self {
    case .yearly: "Best value"
    case .monthly: "Cancel anytime"
    case .family: "Family Sharing eligible"
    }
  }
}
